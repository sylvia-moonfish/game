extends "res://tests/_suite.gd"
## Denial reason stickers on the application (plan step B5): stuck any time, one at a time,
## moved or peeled off, and counted only for a denial.


func _called() -> GameState:
	var s := Sim.new_game(complete_seed())
	act(s, "call_next")
	return s


func test_stick_move_and_peel() -> void:
	var s := _called()
	check_eq(act(s, "stick_reason", {"reason": "name_mismatch", "x": 10, "y": -20})["ok"], true, "stuck before any stamp")
	check_eq([s.reason, s.sticker], ["name_mismatch", {"x": 10, "y": -20}], "reason and place")
	check_eq(act(s, "move_reason", {"x": -30, "y": 5})["ok"], true, "moved")
	check_eq([s.reason, s.sticker], ["name_mismatch", {"x": -30, "y": 5}], "same reason, new place")
	check_eq(act(s, "peel_reason")["ok"], true, "peeled")
	check_eq([s.reason, s.sticker], ["", {}], "no reason")


func test_one_sticker_at_a_time() -> void:
	var s := _called()
	act(s, "stick_reason", {"reason": "name_mismatch"})
	var before := state_json(s)
	var r := act(s, "stick_reason", {"reason": "permit_expired"})
	check_eq(r["ok"], false, "a second sticker won't stick")
	check(str(r.get("error", "")).contains("peel it off first"), "says why: %s" % r.get("error", ""))
	check_eq(state_json(s), before, "nothing changed")


func test_stickers_stay_on_the_paper() -> void:
	var s := _called()
	var half := Sim.APPLICATION_SIZE / 2
	check_eq(act(s, "stick_reason", {"reason": "name_mismatch", "x": half.x, "y": -half.y})["ok"], true, "on the corner")
	act(s, "peel_reason")
	var before := state_json(s)
	for p in [Vector2i(half.x + 1, 0), Vector2i(0, -half.y - 1)]:
		check_eq(act(s, "stick_reason", {"reason": "name_mismatch", "x": p.x, "y": p.y})["ok"], false, "off the paper: %s" % p)
	check_eq(state_json(s), before, "nothing stuck")
	act(s, "stick_reason", {"reason": "name_mismatch"})
	check_eq(act(s, "move_reason", {"x": half.x + 1, "y": 0})["ok"], false, "can't be moved off the paper")
	check_eq(act(s, "move_reason", {})["ok"], false, "a move needs a place")


func test_a_sticker_counts_only_for_a_denial() -> void:
	var s := _called()
	act(s, "stick_reason", {"reason": "name_mismatch"})
	act(s, "stamp", {"verdict": "approve"})
	act(s, "hand_over")
	check_eq(s.verdicts[-1]["reason"], "", "an approval records no reason")
	check_eq([s.reason, s.sticker], ["", {}], "the sticker goes with the application")


func test_nothing_to_do_without_a_worker() -> void:
	var s := Sim.new_game(1)
	for step in [["stick_reason", {"reason": "name_mismatch"}], ["move_reason", {"x": 0, "y": 0}], ["peel_reason", {}]]:
		check_eq(act(s, step[0], step[1])["ok"], false, "%s with nobody at the counter" % step[0])
