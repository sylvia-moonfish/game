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


## {"reason": "name_mismatch", "x": 0, "y": -14}: sticks that reason sticker (an id in
## data/reasons.csv) on the front worker's application, centred (x, y) from its centre
## (Sim.STICKER_SPOT if left out). Refused while another sticker is on it.
func act_stick_reason(s: GameState, args: Dictionary) -> Dictionary:
	var spot := Sim.STICKER_SPOT
	return Sim.stick_reason(s, str(args.get("reason", "")), int(args.get("x", spot.x)), int(args.get("y", spot.y)))


## {"x": 10, "y": 0}: moves the reason sticker on the application.
func act_move_reason(s: GameState, args: Dictionary) -> Dictionary:
	if not (args.has("x") and args.has("y")):
		return Sim.fail("Say where: x and y, from the application's centre.")
	return Sim.move_reason(s, int(args["x"]), int(args["y"]))


## Peels the reason sticker off the application (사유 없음).
func act_peel_reason(s: GameState, _args: Dictionary) -> Dictionary:
	return Sim.peel_reason(s)


## {"doc": "id_card", "x": 120, "y": 80}: moves a document, or the notebook, on the desk (its
## centre, in desk pixels) and puts it on top. The notebook comes out of its tray this way.
func act_move_document(s: GameState, args: Dictionary) -> Dictionary:
	if not (args.has("x") and args.has("y")):
		return Sim.fail("Say where: x and y, the new centre in desk pixels.")
	return Sim.move_document(s, str(args.get("doc", "")), int(args["x"]), int(args["y"]))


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
