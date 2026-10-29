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


## Calls the front worker to the counter; their patience starts running down.
func act_call_next(s: GameState, _args: Dictionary) -> Dictionary:
	return Sim.call_next(s)


## {"verdict": "approve" | "deny"}: stamps the front worker's application.
func act_stamp(s: GameState, args: Dictionary) -> Dictionary:
	return Sim.stamp(s, str(args.get("verdict", "")))


## {"reason": "이름 불일치"}: picks the denial reason; "" or no reason clears it (사유 없음).
func act_set_reason(s: GameState, args: Dictionary) -> Dictionary:
	return Sim.set_reason(s, str(args.get("reason", "")))


## {"doc": "id_card", "x": 120, "y": 80}: moves a document on the desk (its centre, in
## desk pixels) and puts it on top.
func act_move_document(s: GameState, args: Dictionary) -> Dictionary:
	return Sim.move_document(s, str(args.get("doc", "")), int(args.get("x", -1)), int(args.get("y", -1)))


## Hands the stamped application over; the judgement is final.
func act_hand_over(s: GameState, _args: Dictionary) -> Dictionary:
	return Sim.hand_over(s)


## Closes the 하루 끝 알림 and opens the next day's morning intake.
func act_next_day(s: GameState, _args: Dictionary) -> Dictionary:
	return Sim.next_day(s)


## {"ticks": n}: let n ticks pass (Sim.TICKS_PER_SECOND a second).
func act_wait(s: GameState, args: Dictionary) -> Dictionary:
	var ticks := int(args.get("ticks", 1))
	if ticks < 1:
		return Sim.fail("ticks must be at least 1.")
	Sim.advance(s, ticks)
	return Sim.ok({"total_ticks": s.total_ticks})
