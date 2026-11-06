extends "res://tests/_suite.gd"
## Closing the booth (plan step B10): only when the work is over, then the afternoon, then the
## report, then the next day.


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
	check_eq(s.phase, "afternoon", "the afternoon begins")
	check(not act(s, "close_booth")["ok"], "it closes only once")


func test_the_afternoon_ends_in_the_report() -> void:
	var s := Sim.new_game(4)
	var before := state_json(s)
	check(not act(s, "end_afternoon")["ok"], "not in the morning")
	check_eq(state_json(s), before, "refused without changing anything")
	s = _day_over()
	check(not act(s, "end_afternoon")["ok"], "not before the booth closes")
	act(s, "close_booth")
	check(not act(s, "next_day")["ok"], "the day isn't over in the afternoon")
	check(act(s, "end_afternoon")["ok"], "ends")
	check_eq(s.phase, "report", "the report shows")
	check(not act(s, "end_afternoon")["ok"], "only once")


func test_the_next_day_follows_the_report() -> void:
	var s := _day_over()
	act(s, "close_booth")
	act(s, "end_afternoon")
	var day := s.day
	check(act(s, "next_day")["ok"], "moves on")
	check_eq([s.day, s.phase, s.reply], [day + 1, "intake", ""], "a new morning")
	check(not act(s, "next_day")["ok"], "not again until the day is over")
