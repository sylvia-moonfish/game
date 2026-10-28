class_name Actions
extends RefCounted
## Every player decision is a named action with a Dictionary of args. Methods named
## act_<name> are the actions. The UI, the dev command-line flags, the debug bridge,
## scenario files and replays all go through Game.do_action() -> run(), so anything a
## player can do can also be done by name, logged and replayed.
##
## Rules: validate first and return Sim.fail() without touching state when the action is
## not allowed. Never read real time or global randomness (use GameState.roll()).

## Actions still allowed after the game has ended.
const ALWAYS_ALLOWED: Array = []


func run(s: GameState, type: String, args: Dictionary = {}) -> Dictionary:
	var method := "act_" + type
	if not has_method(method):
		return Sim.fail("Unknown action '%s'. Actions: %s." % [type, ", ".join(names())])
	if s.status != "playing" and type not in ALWAYS_ALLOWED:
		return Sim.fail("The game is over (%s)." % s.status)
	return call(method, s, args)


func names() -> PackedStringArray:
	var out := PackedStringArray()
	for m in get_method_list():
		var method := str(m["name"])
		if method.begins_with("act_"):
			out.append(method.substr(4))
	return out


## {"ticks": n}: let n ticks pass.
func act_wait(s: GameState, args: Dictionary) -> Dictionary:
	var ticks := int(args.get("ticks", 1))
	if ticks < 1:
		return Sim.fail("ticks must be at least 1.")
	Sim.advance(s, ticks)
	return Sim.ok({"total_ticks": s.total_ticks})
