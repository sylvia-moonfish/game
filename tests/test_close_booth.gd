extends "res://tests/_suite.gd"
## Closing the booth (plan step B10): only when the work is over, then the report, then the next day.


func _day_over() -> GameState:
	var s := Sim.new_game(4)
	while s.phase == "intake":
		act(s, "call_next")
		act(s, "wait", {"ticks": s.patience_left})
	return s


func test_only_when_the_work_is_over() -> void:
	var s := Sim.new_game(4)
	var before := state_json(s)
	check(not act(s, "close_booth")["ok"], "the morning has only begun")
	check_eq(state_json(s), before, "refused without changing anything")
	s = _day_over()
	check_eq(s.phase, "intake_over", "the work is over")
	check(act(s, "close_booth")["ok"], "now it closes")
	check_eq(s.phase, "report", "the report shows")
	check(not act(s, "close_booth")["ok"], "it closes only once")


func test_the_next_day_follows_the_report() -> void:
	var s := _day_over()
	act(s, "close_booth")
	var day := s.day
	check(act(s, "next_day")["ok"], "moves on")
	check_eq([s.day, s.phase, s.reply], [day + 1, "intake", ""], "a new morning")
	check(not act(s, "next_day")["ok"], "not again until the day is over")


func test_the_report_tells_the_truth_about_a_forgetful_worker() -> void:
	for seed_value in 500:
		var s := Sim.new_game(seed_value)
		var w: Dictionary = s.queue[0]
		if w["held"].is_empty() or not WorkerGen.qualified(w):
			continue
		act(s, "call_next")
		act(s, "wait", {"ticks": s.patience_left})
		var entry: Dictionary = Sim.day_report(s)["wrong_denials"][0]
		check_eq([entry["eligible"], entry["reasons"]], [true, []], "had everything, only forgot it")
		return
	failures.append("no seed with a forgetful qualified first worker")

