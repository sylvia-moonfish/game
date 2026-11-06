extends "res://tests/ui/_ui_suite.gd"
## The end of the day (plan step B10): close the booth, end the (empty) afternoon, read the long
## report, go on.


## Everyone runs out of patience, so every worker is on the report.
func _day_over() -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await frames(2)
	while Game.state.phase == "intake":
		Game.do_action("call_next")
		Game.do_action("wait", {"ticks": Game.state.patience_left})
	await frames(2)


## Closes the booth and ends the afternoon, by their buttons.
func _to_report() -> void:
	await click("CloseBoothButton")
	await frames(1)
	await click("EndAfternoonButton")
	await frames(2)


func test_the_booth_closes_when_the_work_is_over() -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await frames(2)
	check((node("CloseBoothButton") as Button).disabled, "not while workers wait")
	await _day_over()
	check(not (node("CloseBoothButton") as Button).disabled, "now it can close")
	check(node("DayReport") == null, "the report waits for that")
	await click("CloseBoothButton")
	await frames(1)
	check_eq(Game.state.phase, "afternoon", "closed")
	check(node("DayReport") == null, "the afternoon comes first")
	await click("EndAfternoonButton")
	await frames(1)
	check_eq(Game.state.phase, "report", "the afternoon is over")
	check(node("DayReport") != null, "the report is on the desk")
	check_eq((node("ReportClip") as Control).get_global_rect(), Rect2(0, 0, 640, 360), "nothing but the desk and the report")
	var day := Game.state.day
	check(node("DayReport").is_ancestor_of(node("NextDayButton")), "the button is on the report")
	await click("NextDayButton")
	await frames(1)
	check_eq([Game.state.day, Game.state.phase], [day + 1, "intake"], "the next morning")
	check(node("DayReport") == null, "the report is gone")
	check(not (node("ReportClip") as Control).visible, "and the booth is back")


func _report_text() -> String:
	var text := ""
	for l in node("ReportLines").get_children():
		if l is Label:
			text += (l as Label).text + "\n"
	return text


func test_the_report_sums_up_the_day() -> void:
	await _day_over()
	var left: int = Game.state.verdicts.size()
	await _to_report()
	var text := _report_text()
	check(text.contains(Locale.text("report.served", {"count": left})), "workers seen: %s" % text)
	check(text.contains(Locale.text("report.left", {"count": left})), "all ran out of patience: %s" % text)
	check(text.contains(Locale.text("report.denials", {"right": 0, "wrong": 0})), "no denials: %s" % text)
	check(text.contains(Locale.text("report.reputation_down")), "reputation in words: %s" % text)
	check(text.contains(Locale.text("report.roster_none")), "no new staff: %s" % text)
	check(not (node("NextDayButton") as Control).get_global_rect().end.y > 360, "it fits, button and all")


## A report too long for the screen (not possible yet, but the staff list can grow).
func test_a_long_report_is_pulled_up_to_read() -> void:
	await _day_over()
	var worker: Dictionary = Game.state.verdicts[0]["worker"]
	for _i in 40:
		Game.state.hired.append(worker)
	await _to_report()
	var paper := node("DayReport") as Control
	var clip := (node("ReportClip") as Control).get_global_rect()
	check(paper.get_global_rect().end.y > clip.end.y, "longer than the desk: %s" % paper.get_global_rect())
	check((node("NextDayButton") as Control).get_global_rect().position.y > clip.end.y, "the button waits at its end")
	var top := paper.global_position.y
	var at := clip.get_center()
	await drag([at.x, at.y], [at.x, at.y - 20])
	check_eq(paper.global_position.y, top - 20, "pulled up")
	await drag([at.x, at.y], [at.x + 50, at.y + 200])
	check_eq(paper.global_position.y, top, "no further down than its top")
	for _i in 6:
		await drag([at.x, at.y + 150], [at.x, at.y - 150])
	check(paper.get_global_rect().end.y <= clip.end.y, "its end can be read")
	check(paper.get_global_rect().end.y > clip.end.y - 20, "and no further: %s" % paper.get_global_rect())


func test_a_fresh_scene_shows_the_report() -> void:
	await _day_over()
	Game.do_action("close_booth")
	Game.do_action("end_afternoon")
	App.goto("menu")
	await expect_screen("menu")
	App.goto("gameplay")
	await expect_screen("gameplay")
	await frames(2)
	check(node("DayReport") != null, "built from the state")
