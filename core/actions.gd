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


## Asks the worker at the counter for missing documents (서류 요청); see Sim.ask_documents.
func act_ask_documents(s: GameState, _args: Dictionary) -> Dictionary:
	return Sim.ask_documents(s)


## {"verdict": "approve" | "deny", "x": 10, "y": 30}: stamps the front worker's application, the
## mark centred (x, y) pixels from the application's centre; it must overlap the stamp box
## (Sim.STAMP_BOX). Left out, x and y are the box's centre.
func act_stamp(s: GameState, args: Dictionary) -> Dictionary:
	var middle := Sim.STAMP_BOX.get_center()
	return Sim.stamp(s, str(args.get("verdict", "")), int(args.get("x", middle.x)), int(args.get("y", middle.y)))


## {"a": "application.name", "b": "id_card.name"}: points the quill at two spots (증거 짚기);
## see Sim.point_out. Returns {"found": true/false, ...}.
func act_point_out(s: GameState, args: Dictionary) -> Dictionary:
	return Sim.point_out(s, str(args.get("a", "")), str(args.get("b", "")))


## {"doc": "id_card", "x": 120, "y": 80}: moves a document, or the notebook, on the desk (its
## centre, in desk pixels) and puts it on top. The notebook comes out of its tray this way.
func act_move_document(s: GameState, args: Dictionary) -> Dictionary:
	if not (args.has("x") and args.has("y")):
		return Sim.fail("Say where: x and y, the new centre in desk pixels.")
	return Sim.move_document(s, str(args.get("doc", "")), int(args["x"]), int(args["y"]))


## Puts the scroll back in its place, only its head showing.
func act_store_scroll(s: GameState, _args: Dictionary) -> Dictionary:
	return Sim.store_scroll(s)


## Puts the notebook back in its tray.
func act_store_notebook(s: GameState, _args: Dictionary) -> Dictionary:
	return Sim.store_notebook(s)


## Opens the notebook of basic rules (수첩) lying on the desk, on top of everything.
func act_open_notebook(s: GameState, _args: Dictionary) -> Dictionary:
	return Sim.open_notebook(s)


## {"page": 1}: turns the open notebook to that page (0 is page 1).
func act_turn_notebook_page(s: GameState, args: Dictionary) -> Dictionary:
	return Sim.turn_notebook_page(s, int(args.get("page", -1)))


## Closes the open notebook; it stays on the desk as its cover.
func act_close_notebook(s: GameState, _args: Dictionary) -> Dictionary:
	return Sim.close_notebook(s)


## {"to": "officer" | "worker"}: hands the stamped application over; see Sim.hand_over. Left
## out, it goes where the stamp says.
func act_hand_over(s: GameState, args: Dictionary) -> Dictionary:
	return Sim.hand_over(s, str(args.get("to", "")))


## Closes the booth when the day's work is over, and the afternoon begins.
func act_close_booth(s: GameState, _args: Dictionary) -> Dictionary:
	return Sim.close_booth(s)


## {"worker": id, "mission": id}: sends one of today's staff to a mission in the afternoon.
func act_assign(s: GameState, args: Dictionary) -> Dictionary:
	return Sim.assign(s, int(args.get("worker", -1)), str(args.get("mission", "")))


## {"worker": id}: takes a worker off the mission they were sent to.
func act_unassign(s: GameState, args: Dictionary) -> Dictionary:
	return Sim.unassign(s, int(args.get("worker", -1)))


## Ends the afternoon and shows the 하루 끝 알림.
func act_end_afternoon(s: GameState, _args: Dictionary) -> Dictionary:
	return Sim.end_afternoon(s)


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
