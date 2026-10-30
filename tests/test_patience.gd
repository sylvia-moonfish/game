extends "res://tests/_suite.gd"
## Calling a worker, patience running down and running out (참지 못하고 떠남).


func _worker(id: int, eligible: bool, patience: int) -> Dictionary:
	var reasons := [] if eligible else ["name_mismatch"]
	return {"id": id, "documents": all_documents(), "planned": [], "patience": patience, "answer": {"eligible": eligible, "broken": broken_for(reasons), "reasons": reasons}}


## Day 1 with workers #101 (patience 100 ticks) and #102 (patience 50 ticks).
func _game() -> GameState:
	var s := Sim.new_game(1)
	s.queue = [_worker(101, true, 100), _worker(102, false, 50)]
	return s


func test_waiting_in_line_costs_no_patience() -> void:
	var s := _game()
	var queue := JSON.stringify(s.queue)
	act(s, "wait", {"ticks": 100000})
	check_eq(JSON.stringify(s.queue), queue, "queue")
	check_eq(s.verdicts.size(), 0, "verdicts")
	check_eq(s.phase, "intake", "phase")


func test_patience_runs_down_once_called() -> void:
	var s := _game()
	act(s, "call_next")
	check_eq(s.patience_left, 100, "full at the start")
	act(s, "wait", {"ticks": 30})
	check_eq(s.patience_left, 70, "after 30 ticks")
	check_eq(s.queue[1]["patience"], 50, "the next worker's patience is untouched")


func test_running_out_counts_as_leaving() -> void:
	var s := _game()
	var counter := s.counter
	act(s, "call_next")
	act(s, "stamp", {"verdict": "approve"})
	act(s, "wait", {"ticks": 99})
	check_eq(s.queue[0]["id"], 101, "still there with 1 tick left")
	act(s, "wait", {"ticks": 1})
	check_eq(s.queue[0]["id"], 102, "gone when patience hits 0")
	var v: Dictionary = s.verdicts[-1]
	check_eq([v["worker"]["id"], v["stamp"], v["outcome"]], [101, "approve", "left"], "recorded as left, with the stamp they had")
	check_eq(s.counter, counter, "an approval stamp that was never handed over uses no counter")
	check_eq(s.hired.size(), 0, "not hired")
	check_eq([s.called, s.stamp, s.findings], [false, "", []], "counter cleared")


func test_handing_over_stops_the_clock() -> void:
	var s := _game()
	act(s, "call_next")
	act(s, "wait", {"ticks": 90})
	act(s, "stamp", {"verdict": "approve"})
	act(s, "hand_over")
	act(s, "wait", {"ticks": 1000})
	check_eq(s.queue[0]["id"], 102, "next worker waits uncalled")
	check_eq(s.verdicts.map(func(v): return v["outcome"]), ["correct_approval"], "verdicts")


func test_last_worker_leaving_ends_the_intake() -> void:
	var s := _game()
	act(s, "call_next")
	act(s, "wait", {"ticks": 100})
	act(s, "call_next")
	act(s, "wait", {"ticks": 500})
	check_eq(s.phase, "intake_over", "phase")
	check_eq(s.end_reasons, ["no_workers"], "reasons")
	check_eq(s.verdicts.map(func(v): return v["outcome"]), ["left", "left"], "both left")


func test_waiting_past_a_leaving_worker_does_not_touch_the_next() -> void:
	var s := _game()
	act(s, "call_next")
	act(s, "wait", {"ticks": 400})
	check_eq(s.queue[0]["id"], 102, "next worker")
	check_eq(s.called, false, "next worker not called")


func test_patience_stages() -> void:
	var s := _game()
	check_eq(Sim.patience_stage(s), "", "nobody at the counter")
	act(s, "call_next")
	var nervous := GameData.balance("nervous_percent")
	var angry := GameData.balance("angry_percent")
	var seen := {}
	for left in range(100, 0, -1):
		s.patience_left = left
		var stage := Sim.patience_stage(s)
		seen[stage] = true
		var expected := "angry" if left <= angry else ("nervous" if left <= nervous else "calm")
		check_eq(stage, expected, "%d of 100 left" % left)
	check_eq(seen.size(), 3, "all three stages seen")


func test_generated_patience_is_in_range() -> void:
	var lo := GameData.balance("patience_min_seconds") * Sim.TICKS_PER_SECOND
	var hi := GameData.balance("patience_max_seconds") * Sim.TICKS_PER_SECOND
	for seed_value in 30:
		for w in Sim.new_game(seed_value).queue:
			check(w["patience"] >= lo and w["patience"] <= hi, "seed %d worker %d patience %d" % [seed_value, w["id"], w["patience"]])


func test_a_run_with_patience_replays_exactly() -> void:
	var steps := [
		["call_next", {}], ["ask_documents", {}], ["wait", {"ticks": 250}], ["stamp", {"verdict": "deny"}], ["wait", {"ticks": 2000}],
		["call_next", {}], ["ask_documents", {}], ["stamp", {"verdict": "approve"}], ["hand_over", {}], ["call_next", {}], ["wait", {"ticks": 37}],
	]
	var a := Sim.new_game(8)
	var b := Sim.new_game(8)
	for step in steps:
		act(a, step[0], step[1])
	for step in steps:
		act(b, step[0], step[1])
	check_eq(state_json(a), state_json(b), "state")
	check(a.verdicts.size() >= 2, "the run judged someone")
