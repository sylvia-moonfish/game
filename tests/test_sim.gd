extends "res://tests/_suite.gd"
## Game rules.


func test_correct_verdict_pays() -> void:
	var s := Sim.new_game(11)
	var right := Sim.is_admissible(s, Sim.current_entrant(s))
	var before := s.money
	var r := act(s, "approve" if right else "deny")
	check_eq(r.get("correct"), true, "correct")
	check_eq(s.money, before + Sim.PAY_CORRECT, "money")
	check_eq(s.queue.size(), Sim.ENTRANTS_PER_DAY - 1, "queue size")


func test_wrong_verdict_fines() -> void:
	var s := Sim.new_game(11)
	var right := Sim.is_admissible(s, Sim.current_entrant(s))
	var before := s.money
	act(s, "deny" if right else "approve")
	check_eq(s.money, before - Sim.FINE_WRONG, "money")
	check_eq(s.reputation, -1, "reputation")


func test_staff_change_pay_and_fines() -> void:
	var s := Sim.new_game(11)
	act(s, "hire", {"role": "clerk"})
	act(s, "hire", {"role": "guard"})
	var right := Sim.is_admissible(s, Sim.current_entrant(s))
	var before := s.money
	act(s, "approve" if right else "deny")
	check_eq(s.money, before + Sim.PAY_CORRECT + Sim.CLERK_BONUS, "pay with a clerk")
	right = Sim.is_admissible(s, Sim.current_entrant(s))
	before = s.money
	act(s, "deny" if right else "approve")
	check_eq(s.money, before - (Sim.FINE_WRONG - Sim.GUARD_FINE_CUT), "fine with a guard")


func test_end_day_charges_and_advances() -> void:
	var s := Sim.new_game(4)
	act(s, "hire", {"role": "clerk"})
	act(s, "wait", {"ticks": 30})
	var before := s.money
	check_eq(act(s, "end_day")["ok"], true, "ok")
	check_eq(s.day, 2, "day")
	check_eq(s.money, before - Sim.RENT - Sim.ROLES["clerk"]["wage"], "money")
	check_eq(s.minute, 0, "minute")
	check_eq(s.queue.size(), Sim.ENTRANTS_PER_DAY, "queue size")


func test_bankrupt_ends_play() -> void:
	var s := Sim.new_game(4)
	s.money = 0
	check_eq(act(s, "end_day").get("bankrupt"), true, "bankrupt")
	check_eq(s.status, "bankrupt", "status")
	check_eq(act(s, "approve")["ok"], false, "approve after game over")
	check_eq(act(s, "goto", {"screen": "office"})["ok"], true, "goto after game over")


func test_shift_end_blocks_verdicts() -> void:
	var s := Sim.new_game(4)
	act(s, "wait", {"ticks": s.shift_minutes + 10})
	check_eq(s.minute, s.shift_minutes, "clock stops at shift end")
	check_eq(act(s, "approve")["ok"], false, "approve after shift")
	check_eq(act(s, "end_day")["ok"], true, "end_day after shift")


func test_refused_actions_change_nothing() -> void:
	var s := Sim.new_game(4)
	var before := state_json(s)
	for step in [["teleport", {}], ["fire", {"id": 999}], ["hire", {"role": "wizard"}], ["goto", {"screen": "moon"}], ["wait", {"ticks": 0}]]:
		var r := act(s, step[0], step[1])
		check_eq(r["ok"], false, "%s ok" % step[0])
		check(r.has("error"), "%s has an error message" % step[0])
	check_eq(state_json(s), before, "state")
