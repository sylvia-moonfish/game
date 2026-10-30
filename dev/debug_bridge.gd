extends Node
## Debug bridge: a local TCP server that lets Claude (through tools/gd.py) drive a running game.
## Debug builds only and 127.0.0.1 only; dev/ is left out of release exports.
##
## Protocol: one JSON object per line in each direction.
##   request:  {"id": 1, "cmd": "state", "args": {"path": "queue/0"}}
##   response: {"id": 1, "ok": true, "result": ...}  or  {"id": 1, "ok": false, "error": "..."}
## Commands are the cmd_<name> methods below. Requests on one connection run one at a time.

const Capture := preload("res://dev/capture.gd")
const InputSim := preload("res://dev/input_sim.gd")

var port := 7777

var _server := TCPServer.new()
var _clients: Array = [] ## Each: {"peer": StreamPeerTCP, "buf": PackedByteArray, "busy": bool}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var err := _server.listen(port, "127.0.0.1")
	if err != OK:
		push_warning("[bridge] Could not listen on 127.0.0.1:%d (%s). Is another copy running?" % [port, error_string(err)])
		return
	print("[bridge] listening on 127.0.0.1:%d" % port)


func _exit_tree() -> void:
	_server.stop()


func _process(_delta: float) -> void:
	while _server.is_connection_available():
		_clients.append({"peer": _server.take_connection(), "buf": PackedByteArray(), "busy": false})
	for c in _clients.duplicate():
		var peer: StreamPeerTCP = c["peer"]
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_clients.erase(c)
			continue
		var available := peer.get_available_bytes()
		if available > 0:
			var got: Array = peer.get_data(available)
			if got[0] == OK:
				c["buf"] = c["buf"] + got[1]
		if not c["busy"]:
			_next_request(c)


func _next_request(c: Dictionary) -> void:
	var buf: PackedByteArray = c["buf"]
	var end := buf.find(10)
	if end < 0:
		return
	var line := buf.slice(0, end).get_string_from_utf8().strip_edges()
	c["buf"] = buf.slice(end + 1)
	if line.is_empty():
		return
	c["busy"] = true
	var reply: Dictionary = await _handle(line)
	var peer: StreamPeerTCP = c["peer"]
	if peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		peer.put_data((JSON.stringify(reply) + "\n").to_utf8_buffer())
	c["busy"] = false


func _handle(line: String) -> Dictionary:
	var req: Variant = Snapshot.normalize(JSON.parse_string(line))
	if typeof(req) != TYPE_DICTIONARY:
		return _err("Each request must be one JSON object on one line.")
	var reply := {"id": req.get("id")}
	var cmd := str(req.get("cmd", ""))
	var args: Variant = req.get("args", {})
	if typeof(args) != TYPE_DICTIONARY:
		reply.merge(_err("\"args\" must be an object."))
	elif not has_method("cmd_" + cmd):
		reply.merge(_err("Unknown cmd '%s'. Commands: %s." % [cmd, ", ".join(_commands())]))
	else:
		var result: Dictionary = await call("cmd_" + cmd, args)
		reply.merge(result)
	return reply


# --- Commands ---------------------------------------------------------------------------

## Lists bridge commands and game actions.
func cmd_help(_args: Dictionary) -> Dictionary:
	return _ok({"commands": _commands(), "actions": Game.actions.names()})


func cmd_ping(_args: Dictionary) -> Dictionary:
	var scene := get_tree().current_scene
	return _ok({
		"frame": Engine.get_process_frames(),
		"paused": Game.paused,
		"screen": App.current_screen(),
		"scene": scene.scene_file_path if scene else "",
	})


## {"screen": "menu" | "gameplay"}: switches screens without changing the game state.
func cmd_goto(args: Dictionary) -> Dictionary:
	return _from(await App.goto(str(args.get("screen", ""))))


## {"path": "day"} returns part of the state; no path returns all of it.
func cmd_state(args: Dictionary) -> Dictionary:
	var value: Variant = Game.state.to_dict()
	var path := str(args.get("path", "")).replace(".", "/")
	for part in path.split("/", false):
		if value is Dictionary and value.has(part):
			value = value[part]
		elif value is Array and part.is_valid_int() and absi(int(part)) < value.size():
			value = value[int(part)]
		else:
			return _err("No '%s' in state path '%s'." % [part, path])
	return _ok(value)


## {"fields": {"reputation": -3}} overwrites state fields directly. This is not an action, so the
## replay restarts from the changed state.
func cmd_set(args: Dictionary) -> Dictionary:
	var fields: Variant = args.get("fields")
	if typeof(fields) != TYPE_DICTIONARY:
		return _err("Pass {\"fields\": {name: value, ...}}.")
	var warnings := Game.state.apply_dict(fields)
	Game.rebase()
	return _ok({"warnings": warnings})


## Rereads data/*.csv and restarts today's intake with the new values (same as F5).
func cmd_reload_data(_args: Dictionary) -> Dictionary:
	var r: Dictionary = load("res://dev/dev_tools.gd").reload_data()
	return _ok({"day": Game.state.day}) if r["ok"] else _err("; ".join(r["errors"]))


## Rereads locale/*.csv only: the screen's words change, and the game goes on where it is.
func cmd_reload_texts(_args: Dictionary) -> Dictionary:
	var r := Locale.load_files()
	return _ok() if r["ok"] else _err("; ".join(r["errors"]))


## {"type": "wait", "args": {"ticks": 30}}
func cmd_action(args: Dictionary) -> Dictionary:
	var action_args: Variant = args.get("args", {})
	if typeof(action_args) != TYPE_DICTIONARY:
		return _err("\"args\" of the action must be an object.")
	return _from(Game.do_action(str(args.get("type", "")), action_args))


## {"ticks": n} advances the clock n minutes (works while paused).
func cmd_tick(args: Dictionary) -> Dictionary:
	return _from(Game.tick(int(args.get("ticks", 1))))


func cmd_pause(_args: Dictionary) -> Dictionary:
	Game.paused = true
	return _ok()


func cmd_resume(_args: Dictionary) -> Dictionary:
	Game.paused = false
	return _ok()


## {"scenario": "new_game" or a path} or {"snapshot": {...}}; optional "seed" overrides.
## Shows the gameplay screen afterwards.
func cmd_load(args: Dictionary) -> Dictionary:
	var snap: Dictionary
	if args.has("snapshot"):
		if typeof(args["snapshot"]) != TYPE_DICTIONARY:
			return _err("\"snapshot\" must be an object.")
		snap = args["snapshot"]
	elif args.has("scenario"):
		var read := Snapshot.read(Snapshot.resolve_scenario(str(args["scenario"])))
		if not read["ok"]:
			return _from(read)
		snap = read["snapshot"]
	else:
		return _err("Pass \"scenario\" or \"snapshot\".")
	if args.has("seed"):
		snap["seed"] = int(args["seed"])
	var loaded := Game.load_snapshot(snap)
	if loaded["ok"] and App.current_screen() != "gameplay":
		var shown: Dictionary = await App.goto("gameplay")
		if not shown["ok"]:
			return _from(shown)
	return _from(loaded)


## {"path": "scenarios/new_thing.json", "name": "...", "description": "..."} saves the current
## state. Default path: out/snapshots/<time>.json.
func cmd_save(args: Dictionary) -> Dictionary:
	var meta := {"kind": "snapshot"}
	for key in ["name", "description"]:
		if args.has(key):
			meta[key] = str(args[key])
	return _write(args, "out/snapshots/snapshot_%d.json", Game.make_snapshot(meta))


## {"path": ...} saves the replay: the state this run started from plus every action since.
## Load it like any scenario to reproduce the run. Default path: out/replays/<time>.json.
func cmd_replay(args: Dictionary) -> Dictionary:
	return _write(args, "out/replays/replay_%d.json", Game.make_replay())


## {"path", "scale", "node"}: saves a PNG of the game view, optionally cropped to a Control.
## Default path: out/screenshots/<time>.png.
func cmd_screenshot(args: Dictionary) -> Dictionary:
	var path := Snapshot.resolve_path(str(args.get("path", "out/screenshots/shot_%d.png" % _stamp())))
	var crop := Rect2i()
	if args.has("node"):
		var n := _find_node(str(args["node"]))
		if not (n is Control):
			return _err("No Control node '%s' to crop to." % args["node"])
		crop = Rect2i((n as Control).get_global_rect())
	return _from(await Capture.screenshot(get_viewport(), path, int(args.get("scale", 1)), crop))


## {"root": node, "depth": 6}: the scene tree as text lines with class, rect, text and state.
func cmd_tree(args: Dictionary) -> Dictionary:
	var root := _find_node(str(args.get("root", "")))
	if root == null:
		return _err("No node '%s'." % args.get("root"))
	var lines := PackedStringArray()
	_dump(root, 0, int(args.get("depth", 6)), lines)
	return _ok(lines)


## {"path": node, "props": ["modulate", ...]}: details of one node plus any properties asked for.
func cmd_node(args: Dictionary) -> Dictionary:
	var n := _find_node(str(args.get("path", "")))
	if n == null:
		return _err("No node '%s'." % args.get("path"))
	var info := {"path": str(n.get_path()), "class": n.get_class()}
	var script: Script = n.get_script()
	if script:
		info["script"] = script.resource_path
	if n is CanvasItem:
		info["visible"] = (n as CanvasItem).is_visible_in_tree()
	if n is Control:
		info["rect"] = (n as Control).get_global_rect()
	for prop in ["text", "disabled", "value"]:
		if n.get(prop) != null:
			info[prop] = n.get(prop)
	for prop in args.get("props", []):
		info[prop] = n.get(prop)
	return _ok(info)


## {"node": name or path} clicks the node's centre; {"x", "y"} clicks game pixels.
## "button": "right" for a right click.
func cmd_click(args: Dictionary) -> Dictionary:
	var target: Variant = args.get("node", [args.get("x"), args.get("y")] if args.has("x") else null)
	var button := MOUSE_BUTTON_RIGHT if str(args.get("button", "left")) == "right" else MOUSE_BUTTON_LEFT
	return _from(await InputSim.click(get_tree(), target, button))


## {"from": node or [x, y], "to": node or [x, y], "steps": 8}: press, move, release.
func cmd_drag(args: Dictionary) -> Dictionary:
	return _from(await InputSim.drag(get_tree(), args.get("from"), args.get("to"), int(args.get("steps", 8))))


## {"key": "Enter"} presses and releases a key; {"action": "ui_accept"} an input action.
func cmd_key(args: Dictionary) -> Dictionary:
	var events: Array[InputEvent] = []
	if args.has("action"):
		var action := str(args["action"])
		if not InputMap.has_action(action):
			return _err("No input action '%s'." % action)
		for pressed in [true, false]:
			var ev := InputEventAction.new()
			ev.action = action
			ev.pressed = pressed
			events.append(ev)
	else:
		var code := OS.find_keycode_from_string(str(args.get("key", "")))
		if code == KEY_NONE:
			return _err("Unknown key '%s'." % args.get("key", ""))
		for pressed in [true, false]:
			var ev := InputEventKey.new()
			ev.keycode = code
			ev.physical_keycode = code
			ev.pressed = pressed
			events.append(ev)
	for ev in events:
		Input.parse_input_event(ev)
		await get_tree().process_frame
	return _ok()


## {"frames": n}: lets n frames render (animations, tweens, layout).
func cmd_wait(args: Dictionary) -> Dictionary:
	for _i in clampi(int(args.get("frames", 1)), 1, 6000):
		await get_tree().process_frame
	return _ok({"frame": Engine.get_process_frames()})


## {"expr": "Game.state.money * 2"}: evaluates a GDScript expression. Inputs available:
## Game, Sim, tree (the SceneTree) and scene (the current scene).
func cmd_eval(args: Dictionary) -> Dictionary:
	var e := Expression.new()
	var err := e.parse(str(args.get("expr", "")), PackedStringArray(["Game", "Sim", "tree", "scene"]))
	if err != OK:
		return _err(e.get_error_text())
	var value: Variant = e.execute([Game, Sim, get_tree(), get_tree().current_scene], self, false)
	if e.has_execute_failed():
		return _err(e.get_error_text())
	Game.state_changed.emit()
	return _ok(value)


## {"language": "en"} shows the game in that language ("pseudo": the made-up long one for
## finding text that overflows). No language: says which is shown and which there are.
func cmd_lang(args: Dictionary) -> Dictionary:
	if args.has("language") and not Locale.set_language(str(args["language"])):
		return _err("Unknown language '%s'. Languages: %s, pseudo." % [args["language"], ", ".join(Locale.languages())])
	await get_tree().process_frame
	return _ok({"language": Locale.language(), "languages": Locale.languages()})


func cmd_quit(_args: Dictionary) -> Dictionary:
	get_tree().create_timer(0.1).timeout.connect(get_tree().quit)
	return _ok()


# --- Helpers ----------------------------------------------------------------------------

func _commands() -> PackedStringArray:
	var out := PackedStringArray()
	for m in get_method_list():
		var method := str(m["name"])
		if method.begins_with("cmd_"):
			out.append(method.substr(4))
	return out


func _ok(result: Variant = null) -> Dictionary:
	return {"ok": true, "result": _plain(result)}


func _err(message: String) -> Dictionary:
	return {"ok": false, "error": message}


## Converts a Sim-style result ({"ok": true, ...fields}) into a bridge reply.
func _from(r: Dictionary) -> Dictionary:
	if not r.get("ok", false):
		return _err(str(r.get("error", "unknown error")))
	var fields := r.duplicate()
	fields.erase("ok")
	return _ok(fields)


func _write(args: Dictionary, default_path: String, snap: Dictionary) -> Dictionary:
	var path := Snapshot.resolve_path(str(args.get("path", default_path % _stamp())))
	var err := Snapshot.write(path, snap)
	if err != OK:
		return _err("Could not write %s: %s" % [path, error_string(err)])
	return _ok({"path": path})


func _stamp() -> int:
	return int(Time.get_unix_time_from_system() * 1000)


func _find_node(path: String) -> Node:
	return InputSim.find_node(get_tree(), path)


func _dump(n: Node, level: int, max_depth: int, lines: PackedStringArray) -> void:
	var line := "%s%s (%s)" % ["  ".repeat(level), n.name, n.get_class()]
	if n is Control:
		var r := (n as Control).get_global_rect()
		line += " @%d,%d %dx%d" % [int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)]
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
		line += " [hidden]"
	if n is BaseButton and (n as BaseButton).disabled:
		line += " [disabled]"
	var text: Variant = n.get("text")
	if text is String and not text.is_empty():
		# What is on screen: a scene label's text may be a locale key, translated when shown.
		var shown: String = n.atr(text) if n is Control else text
		line += " \"%s\"" % shown.replace("\n", "\\n").left(80)
	lines.append(line)
	if level < max_depth:
		for child in n.get_children():
			_dump(child, level + 1, max_depth, lines)


## Makes values JSON-safe: objects, vectors and rects become plain data.
func _plain(v: Variant) -> Variant:
	match typeof(v):
		TYPE_OBJECT:
			if not is_instance_valid(v):
				return null
			if v.has_method("to_dict"):
				return v.to_dict()
			if v is Node:
				return str(v.get_path())
			return str(v)
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return [v.x, v.y]
		TYPE_RECT2, TYPE_RECT2I:
			return {"x": v.position.x, "y": v.position.y, "w": v.size.x, "h": v.size.y}
		TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			return Array(v).map(_plain)
		TYPE_DICTIONARY:
			var d := {}
			for k in v:
				d[str(k)] = _plain(v[k])
			return d
	return v
