extends "res://tests/_suite.gd"
## Reputation (평판): wrong denials and leaving lower it, a clean day recovers it, and low
## reputation means fewer qualified workers the next day.


func _worker(id: int, eligible: bool, patience: int = 600) -> Dictionary:
	var reasons := [] if eligible else ["name_mismatch"]
	return {"id": id, "documents": {"application": {}}, "planned": [], "patience": patience, "answer": {"eligible": eligible, "broken": [], "reasons": reasons}}


## Day 1 with reputation `reputation` and a queue of workers (true = qualified).
func _game(reputation: int, workers: Array) -> GameState:
	var s := Sim.new_game(1)
	s.reputation = reputation
	s.queue = []
	for i in workers.size():
		s.queue.append(_worker(100 + i, workers[i]))
	return s


func _judge(s: GameState, verdict: String, reason: String = "") -> Dictionary:
	act(s, "call_next")
	act(s, "stamp", {"verdict": verdict})
	if reason != "":
		act(s, "stick_reason", {"reason": reason})
	return act(s, "hand_over")


func _drop() -> int:
	return GameData.balance("reputation_wrong_denial")


func test_wrong_denial_lowers_it() -> void:
	var s := _game(0, [true, false, true])
	_judge(s, "deny")
	check_eq(s.reputation, -_drop(), "denying a qualified worker")
	_judge(s, "deny", "origin_mismatch")
	check_eq(s.reputation, -2 * _drop(), "denying with a wrong reason")


func test_other_verdicts_leave_it_alone() -> void:
	var s := _game(-5, [true, false, false, true])
	_judge(s, "approve")
	_judge(s, "approve")
	_judge(s, "deny", "name_mismatch")
	check_eq(s.verdicts.map(func(v): return v["outcome"]), ["correct_approval", "wrong_approval", "correct_denial"], "outcomes")
	check_eq(s.reputation, -5, "reputation during the day")


func test_leaving_counts_as_a_wrong_denial() -> void:
	var s := _game(0, [true, true])
	act(s, "call_next")
	act(s, "wait", {"ticks": 600})
	check_eq(s.verdicts[-1]["outcome"], "left", "left")
	check_eq(s.reputation, -_drop(), "reputation")


func test_it_stops_at_the_lower_limit() -> void:
	var lowest := GameData.balance("reputation_min")
	var s := _game(lowest + 1, [true, true])
	_judge(s, "deny")
	check_eq(s.reputation, lowest, "clamped")


func test_a_clean_day_recovers_at_the_end() -> void:
	var s := _game(-7, [true, false])
	_judge(s, "approve")
	check_eq(s.reputation, -7, "no recovery while the intake is open")
	_judge(s, "deny", "name_mismatch")
	check_eq(s.phase, "intake_over", "day over")
	check_eq(s.reputation, -7 + GameData.balance("reputation_daily_recovery"), "recovered")


func test_a_wrong_denial_means_no_recovery_that_day() -> void:
	var s := _game(-7, [true, false])
	_judge(s, "deny")
	_judge(s, "deny", "name_mismatch")
	check_eq(s.reputation, -7 - _drop(), "only the drop")


func test_leaving_means_no_recovery_that_day() -> void:
	var s := _game(-7, [true])
	act(s, "call_next")
	act(s, "wait", {"ticks": 600})
	check_eq(s.phase, "intake_over", "day over")
	check_eq(s.reputation, -7 - _drop(), "only the drop")


func test_recovery_stops_at_the_upper_limit() -> void:
	var highest := GameData.balance("reputation_max")
	var s := _game(highest, [true])
	_judge(s, "approve")
	check_eq(s.reputation, highest, "clamped")


func test_lost_visitors() -> void:
	var start := GameData.balance("reputation_start")
	var per := GameData.balance("reputation_per_lost_visitor")
	check_eq(Sim.lost_visitors(start), 0, "at the baseline")
	check_eq(Sim.lost_visitors(start + 5), 0, "above the baseline")
	check_eq(Sim.lost_visitors(start - per + 1), 0, "just short of one step")
	check_eq(Sim.lost_visitors(start - per), 1, "one step")
	check_eq(Sim.lost_visitors(start - 2 * per - 1), 2, "two steps and a bit")


func test_low_reputation_brings_fewer_qualified_workers() -> void:
	var per := GameData.balance("reputation_per_lost_visitor")
	var full := {}
	for lost in [0, 1, 2]:
		var s := Sim.new_game(3)
		s.reputation = GameData.balance("reputation_start") - lost * per
		Sim.start_day(s)
		var unqualified := s.queue.filter(func(w): return not WorkerGen.qualified(w)).size()
		if lost == 0:
			full = {"visitors": s.visitors, "unqualified": unqualified}
		check_eq(s.visitors, full["visitors"] - lost, "visitors with %d lost" % lost)
		check_eq(s.queue.size(), s.visitors, "queue with %d lost" % lost)
		check_eq(unqualified, full["unqualified"], "unqualified unchanged with %d lost" % lost)


func test_qualified_workers_never_go_below_zero() -> void:
	var s := Sim.new_game(3)
	s.reputation = -1000
	Sim.start_day(s)
	check_eq(s.queue.filter(func(w): return WorkerGen.qualified(w)).size(), 0, "only the unqualified come")
	check(s.visitors > 0, "the unqualified still come")
