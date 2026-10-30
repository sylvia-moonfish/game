extends "res://tests/_suite.gd"
## When the morning intake ends (끝나는 조건).


func _worker(id: int, eligible: bool) -> Dictionary:
	var reasons := [] if eligible else ["name_mismatch"]
	return {"id": id, "documents": all_documents(), "planned": [], "patience": 600, "answer": {"eligible": eligible, "broken": broken_for(reasons), "reasons": reasons}}


## Day 1 with `slots`, `counter` and a queue of workers (true = qualified).
func _game(slots: int, counter: int, workers: Array) -> GameState:
	var s := Sim.new_game(1)
	s.slots = slots
	s.counter = counter
	s.queue = []
	for i in workers.size():
		s.queue.append(_worker(100 + i, workers[i]))
	return s


func _judge(s: GameState, verdict: String, reason: String = "") -> Dictionary:
	act(s, "call_next")
	act(s, "stamp", {"verdict": verdict})
	if reason != "":
		point_out_reason(s, reason)
	return act(s, "hand_over")


func test_filling_every_slot_ends_it() -> void:
	var s := _game(2, 8, [true, true, true, false])
	_judge(s, "approve")
	check_eq(s.phase, "intake", "one slot left")
	var r := _judge(s, "approve")
	check_eq(r.get("phase"), "intake_over", "hand_over reports the phase")
	check_eq(s.end_reasons, ["slots_full"], "reasons")
	check_eq(s.unseen, 2, "unseen")
	check_eq(s.queue.size(), 0, "the rest went home")


func test_using_the_counter_ends_it() -> void:
	var s := _game(6, 2, [false, true, false, true])
	_judge(s, "approve")
	_judge(s, "approve")
	check_eq(s.phase, "intake_over", "phase")
	check_eq(s.end_reasons, ["counter_empty"], "reasons")
	check_eq(s.hired.size(), 1, "hired")
	check_eq(s.unseen, 2, "unseen")


func test_denials_never_use_the_counter() -> void:
	var s := _game(6, 1, [false, false, true])
	_judge(s, "deny", "name_mismatch")
	_judge(s, "deny", "name_mismatch")
	check_eq(s.phase, "intake", "still open after two denials")


func test_running_out_of_workers_ends_it() -> void:
	var s := _game(6, 8, [true, false])
	_judge(s, "approve")
	_judge(s, "deny", "name_mismatch")
	check_eq(s.phase, "intake_over", "phase")
	check_eq(s.end_reasons, ["no_workers"], "reasons")
	check_eq(s.unseen, 0, "unseen")


func test_every_reason_that_holds_is_recorded() -> void:
	var s := _game(1, 1, [true])
	_judge(s, "approve")
	check_eq(s.end_reasons, ["slots_full", "counter_empty", "no_workers"], "reasons")


func test_nothing_to_judge_after_the_end() -> void:
	var s := _game(1, 8, [true, true])
	_judge(s, "approve")
	var before := state_json(s)
	for step in [["stamp", {"verdict": "approve"}], ["point_out", {"a": "application.name", "b": "id_card.name"}], ["hand_over", {}]]:
		check_eq(act(s, step[0], step[1])["ok"], false, "%s after the end" % step[0])
	check_eq(state_json(s), before, "state")


func test_unseen_workers_leave_no_verdict_or_reputation_change() -> void:
	var s := _game(1, 8, [true, false, false])
	var reputation := s.reputation
	_judge(s, "approve")
	check_eq(s.verdicts.size(), 1, "verdicts")
	check_eq(s.reputation, reputation, "reputation")


func test_a_day_with_nothing_to_do_ends_at_once() -> void:
	for setup in [[0, 8, [true]], [6, 0, [true]], [6, 8, []]]:
		var s := _game(setup[0], setup[1], setup[2])
		s.phase = "intake"
		s.end_reasons = []
		Sim.check_intake_end(s)
		check_eq(s.phase, "intake_over", "slots %d, counter %d, %d workers" % [setup[0], setup[1], setup[2].size()])


func test_a_normal_day_starts_open() -> void:
	var s := Sim.new_game(1)
	check_eq(s.phase, "intake", "phase")
	check_eq(s.end_reasons, [], "reasons")
