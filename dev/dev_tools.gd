extends Node
## Dev-only startup, loaded by autoload/boot.gd in debug builds (dev/ is left out of release
## exports). Reads the flags after `--`, runs the requested steps in order, then either quits
## or starts the debug bridge. Example:
##   godot --path . -- --scenario=new_game --paused --action=wait:ticks=5 --screenshot=out/a.png --quit
## Flag reference: docs/programmer/code/dev-tools.md. Relative paths are relative to the project folder.

const Capture := preload("res://dev/capture.gd")
const Bridge := preload("res://dev/debug_bridge.gd")
const UI_TESTS := "res://tests/ui/run_ui_tests.gd"
const DEFAULT_PORT := 7777


func _ready() -> void:
	_run.call_deferred()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F5:
		var r := reload_data()
		print("[data] reloaded" if r["ok"] else "[data] not reloaded: %s" % "; ".join(r["errors"]))


## Rereads data/*.csv and locale/*.csv and restarts today's intake with the new values. This
## is not an action, so the replay restarts from the new state. On a file error nothing
## changes.
static func reload_data() -> Dictionary:
	var texts := Locale.load_files()
	if not texts["ok"]:
		return texts
	var r := GameData.load_files()
	if r["ok"]:
		Sim.start_day(Game.state)
		Game.rebase()
	return r


func _run() -> void:
	await get_tree().process_frame
	_ensure_out_dir()
	var flags := parse_flags(OS.get_cmdline_user_args())
	if flags.has("test-ui"):
		# UI tests read the Korean texts, whatever the system's language.
		Locale.set_language(Locale.SOURCE)
		var filter: String = "" if flags["test-ui"] == "true" else flags["test-ui"]
		get_tree().quit(await load(UI_TESTS).run(get_tree(), filter))
		return
	var failed := false
	if flags.has("lang") and not Locale.set_language(flags["lang"]):
		_report("lang", Sim.fail("Unknown language '%s'. Languages: %s, pseudo." % [flags["lang"], ", ".join(Locale.languages())]))
		failed = true
	Game.paused = flags.has("paused")

	if flags.has("scenario"):
		var path := Snapshot.resolve_scenario(flags["scenario"])
		var read := Snapshot.read(path)
		if read["ok"]:
			var snap: Dictionary = read["snapshot"]
			if flags.has("seed"):
				snap["seed"] = int(flags["seed"])
			if not _report("scenario " + path, Game.load_snapshot(snap)):
				failed = true
		else:
			_report("scenario " + path, read)
			failed = true
	else:
		Game.new_game(int(flags["seed"]) if flags.has("seed") else randi())

	for spec in flags["action"]:
		var a := parse_action(spec)
		if not _report("action " + spec, Game.do_action(a["type"], a["args"])):
			failed = true

	if flags.has("ticks"):
		if not _report("ticks", Game.tick(int(flags["ticks"]))):
			failed = true

	var screen := str(flags.get("screen", "gameplay" if _wants_gameplay(flags) else "menu"))
	if screen != App.current_screen():
		if not _report("screen " + screen, await App.goto(screen)):
			failed = true

	for _i in int(flags.get("settle-frames", "2")):
		await get_tree().process_frame
	# A command-line capture shows the resting picture: any animation (such as a hand-over)
	# jumps to its end.
	for n in get_tree().root.find_children("*", "", true, false):
		if n.has_method("finish_animations"):
			n.finish_animations()
	await get_tree().process_frame

	if flags.has("screenshot"):
		var path := Snapshot.resolve_path(flags["screenshot"])
		var shot: Dictionary = await Capture.screenshot(get_viewport(), path, int(flags.get("shot-scale", "1")))
		if _report("screenshot", shot):
			print("SCREENSHOT ", shot["path"])
		else:
			failed = true

	if flags.has("dump-state"):
		var snap := Game.make_snapshot({"kind": "dump"})
		if flags["dump-state"] == "-":
			print("STATE ", JSON.stringify(snap))
		else:
			var path := Snapshot.resolve_path(flags["dump-state"])
			var err := Snapshot.write(path, snap)
			if not _report("dump-state", Sim.ok({"path": path}) if err == OK else Sim.fail(error_string(err))):
				failed = true

	if flags.has("quit"):
		get_tree().quit(1 if failed else 0)
		return

	if not flags.has("no-bridge"):
		var bridge := Bridge.new()
		bridge.port = int(flags.get("bridge-port", str(DEFAULT_PORT)))
		bridge.name = "DebugBridge"
		add_child(bridge)


## Flags that set up a game state mean the run is about gameplay, so it skips the menu.
static func _wants_gameplay(flags: Dictionary) -> bool:
	return flags.has("scenario") or flags.has("seed") or flags.has("ticks") or not flags["action"].is_empty()


## "--key=value" -> {"key": "value"}, "--flag" -> {"flag": "true"}. --action may repeat and is
## collected in order under "action".
static func parse_flags(raw: PackedStringArray) -> Dictionary:
	var flags := {"action": []}
	for arg in raw:
		if not arg.begins_with("--"):
			push_warning("[dev] Ignoring argument '%s' (flags look like --name=value)." % arg)
			continue
		var parts := arg.substr(2).split("=", true, 1)
		var value := parts[1] if parts.size() > 1 else "true"
		if parts[0] == "action":
			flags["action"].append(value)
		else:
			flags[parts[0]] = value
	return flags


## "wait:ticks=5" -> {"type": "wait", "args": {"ticks": 5}}.
## Numbers and true/false are converted.
static func parse_action(spec: String) -> Dictionary:
	var parts := spec.split(":", true, 1)
	var args := {}
	if parts.size() > 1:
		for pair in parts[1].split(",", false):
			var kv := pair.split("=", true, 1)
			args[kv[0].strip_edges()] = parse_value(kv[1].strip_edges() if kv.size() > 1 else "true")
	return {"type": parts[0].strip_edges(), "args": args}


static func parse_value(text: String) -> Variant:
	if text.is_valid_int():
		return text.to_int()
	if text.is_valid_float():
		return text.to_float()
	if text == "true" or text == "false":
		return text == "true"
	return text


## Prints one result line and any warnings. Returns whether it succeeded.
func _report(label: String, result: Dictionary) -> bool:
	if result.get("ok", false):
		print("[dev] %s: ok" % label)
	else:
		printerr("[dev] %s FAILED: %s" % [label, result.get("error", "unknown error")])
	for w in result.get("warnings", []):
		push_warning("[dev] %s: %s" % [label, w])
	return result.get("ok", false)


## out/ holds screenshots and dumps; .gdignore stops Godot importing them as assets.
func _ensure_out_dir() -> void:
	var out := Snapshot.resolve_path("out")
	DirAccess.make_dir_recursive_absolute(out)
	var ignore := out.path_join(".gdignore")
	if not FileAccess.file_exists(ignore):
		FileAccess.open(ignore, FileAccess.WRITE)
