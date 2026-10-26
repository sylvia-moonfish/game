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
const ALWAYS_ALLOWED := ["goto"]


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


func act_approve(s: GameState, _args: Dictionary) -> Dictionary:
	return Sim.judge(s, true)


func act_deny(s: GameState, _args: Dictionary) -> Dictionary:
	return Sim.judge(s, false)


## {"ticks": n}: let n in-game minutes pass.
func act_wait(s: GameState, args: Dictionary) -> Dictionary:
	var ticks := int(args.get("ticks", 1))
	if ticks < 1:
		return Sim.fail("ticks must be at least 1.")
	Sim.advance(s, ticks)
	return Sim.ok({"minute": s.minute})


func act_end_day(s: GameState, _args: Dictionary) -> Dictionary:
	return Sim.end_day(s)


## {"role": "clerk" | "guard"}
func act_hire(s: GameState, args: Dictionary) -> Dictionary:
	return Sim.hire(s, str(args.get("role", "")))


## {"id": staff id}
func act_fire(s: GameState, args: Dictionary) -> Dictionary:
	return Sim.fire(s, int(args.get("id", -1)))


## {"screen": "booth" | "office"}
func act_goto(s: GameState, args: Dictionary) -> Dictionary:
	return Sim.goto(s, str(args.get("screen", "")))
