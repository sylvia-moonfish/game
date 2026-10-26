extends Node
## Holds the live GameState and is the only place that changes it at runtime.
## The UI reads Game.state and listens to state_changed; it changes state only with do_action().

signal state_changed
signal action_done(type: String, args: Dictionary, result: Dictionary)

## Real seconds per simulation tick (one in-game minute) while the clock runs.
const SECONDS_PER_TICK := 0.25

var state: GameState = Sim.new_game(1)
var actions := Actions.new()
## When true the clock stops; time then only moves with tick() or "wait" actions.
var paused := false
## The snapshot this run started from and every successful action since: together, a replay.
var base_snapshot: Dictionary = {}
var action_log: Array = []

var _accum := 0.0


func _physics_process(delta: float) -> void:
	if paused or state.status != "playing" or state.minute >= state.shift_minutes:
		return
	_accum += delta
	var ticks := 0
	while _accum >= SECONDS_PER_TICK:
		_accum -= SECONDS_PER_TICK
		ticks += 1
	if ticks > 0:
		tick(ticks)


func new_game(seed_value: int) -> void:
	load_snapshot({"seed": seed_value})


func do_action(type: String, args: Dictionary = {}) -> Dictionary:
	var result := actions.run(state, type, args)
	if result.get("ok", false):
		_log(type, args)
	action_done.emit(type, args, result)
	state_changed.emit()
	return result


func tick(ticks: int = 1) -> Dictionary:
	return do_action("wait", {"ticks": ticks})


## Replaces the running game with a snapshot / scenario / replay (format in core/snapshot.gd).
func load_snapshot(snap: Dictionary) -> Dictionary:
	var built := Snapshot.base_state(snap)
	if not built["ok"]:
		return built
	state = built["state"]
	_accum = 0.0
	rebase()
	for a in snap.get("actions", []):
		if typeof(a) != TYPE_DICTIONARY or typeof(a.get("args", {})) != TYPE_DICTIONARY:
			return Sim.fail("Bad action entry %s." % JSON.stringify(a))
		var r := do_action(str(a.get("type", "")), a.get("args", {}))
		if not r["ok"]:
			return Sim.fail("Action %s failed: %s" % [JSON.stringify(a), r["error"]])
	return Sim.ok({"warnings": built["warnings"]})


## Makes the current state the start of the replay and clears the action log.
func rebase() -> void:
	base_snapshot = make_snapshot({"kind": "replay"})
	action_log = []
	state_changed.emit()


func make_snapshot(meta: Dictionary = {}) -> Dictionary:
	var m := {"saved_at": Time.get_datetime_string_from_system()}
	m.merge(meta, true)
	return {"format": GameState.FORMAT, "meta": m, "state": state.to_dict()}


func make_replay() -> Dictionary:
	var r := base_snapshot.duplicate(true)
	r["actions"] = action_log.duplicate(true)
	return r


func _log(type: String, args: Dictionary) -> void:
	if type == "wait":
		var ticks := int(args.get("ticks", 1))
		if not action_log.is_empty() and action_log[-1]["type"] == "wait":
			action_log[-1]["args"]["ticks"] += ticks
		else:
			action_log.append({"type": "wait", "args": {"ticks": ticks}})
		return
	var entry := {"type": type}
	if not args.is_empty():
		entry["args"] = args.duplicate(true)
	action_log.append(entry)
