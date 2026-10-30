extends "res://tests/_suite.gd"
## Handing over (plan step B6): an approved application goes to the officer, a denied one back
## to the worker, and each leaves an answer for the feedback line.


## A new game with a worker called who handed everything in; `eligible` says which kind.
func _called(eligible: bool) -> GameState:
	for seed_value in range(1, 3000):
		var w: Dictionary = Sim.new_game(seed_value).queue[0]
		if w["held"].is_empty() and w["documents"].size() == GameData.documents().size() and w["answer"]["eligible"] == eligible:
			var s := Sim.new_game(seed_value)
			act(s, "call_next")
			return s
	failures.append("no such first worker")
	return Sim.new_game(1)


func test_the_stamp_says_where_it_goes() -> void:
	var s := _called(true)
	check(not act(s, "hand_over", {"to": "officer"})["ok"], "nothing stamped yet")
	act(s, "stamp", {"verdict": "approve"})
	var before := state_json(s)
	check(not act(s, "hand_over", {"to": "worker"})["ok"], "an approved application is not given back")
	check_eq(state_json(s), before, "refused without changing anything")
	check(act(s, "hand_over", {"to": "officer"})["ok"], "the officer takes it")

	s = _called(false)
	act(s, "stamp", {"verdict": "deny"})
	check(not act(s, "hand_over", {"to": "officer"})["ok"], "a denied application is not for the officer")
	check(act(s, "hand_over", {"to": "worker"})["ok"], "it goes back to the worker")


func test_a_right_approval_is_confirmed() -> void:
	var s := _called(true)
	act(s, "stamp", {"verdict": "approve"})
	check_eq(act(s, "hand_over", {"to": "officer"})["outcome"], "correct_approval", "right")
	check_eq([s.reply, s.reply_reasons], ["approved_ok", []], "the officer confirms")
	check_eq([s.called, s.desk.filter(func(d): return d["doc"] != Sim.NOTEBOOK)], [false, []], "the other papers went back with the worker")


func test_a_wrong_approval_says_why() -> void:
	var s := _called(false)
	var reasons: Array = s.queue[0]["answer"]["reasons"].duplicate()
	act(s, "stamp", {"verdict": "approve"})
	check_eq(act(s, "hand_over", {"to": "officer"})["outcome"], "wrong_approval", "wrong")
	check_eq([s.reply, s.reply_reasons], ["approved_wrong", reasons], "the officer gives every real reason, as ids")


func test_a_denial_gives_no_hint() -> void:
	for eligible in [true, false]:
		var s := _called(eligible)
		act(s, "stamp", {"verdict": "deny"})
		act(s, "hand_over", {"to": "worker"})
		check_eq([s.reply, s.reply_reasons], ["denied", []], "the same answer, right or wrong")


func test_the_answer_lasts_until_the_next_call() -> void:
	var s := _called(false)
	act(s, "stamp", {"verdict": "approve"})
	act(s, "hand_over")
	if s.phase == "intake":
		act(s, "call_next")
		check_eq([s.reply, s.reply_reasons], ["", []], "cleared by the next call")
