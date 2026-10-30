extends "res://tests/ui/_ui_suite.gd"
## The end of the day (plan step B10): close the booth, read the long report, go on.


## Everyone runs out of patience, so every worker is on the report.
func _day_over() -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await frames(2)
	while Game.state.phase == "intake":
		Game.do_action("call_next")
		Game.do_action("wait", {"ticks": Game.state.patience_left})
	await frames(2)


func _pull_to_the_end() -> void:
	for _i in 4:
		await drag([320, 40], [320, 1])
		await drag([320, 300], [320, 40])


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
	check_eq(Game.state.phase, "report", "closed")
	check(node("DayReport") != null, "the report is on the desk")
	check_eq((node("ReportClip") as Control).get_global_rect(), Rect2(0, 0, 640, 360), "nothing but the desk and the report")
	var day := Game.state.day
	check(node("DayReport").is_ancestor_of(node("NextDayButton")), "the button is on the report")
	await _pull_to_the_end()
	await click("NextDayButton")
	await frames(1)
	check_eq([Game.state.day, Game.state.phase], [day + 1, "intake"], "the next morning")
	check(node("DayReport") == null, "the report is gone")
	check(not (node("ReportClip") as Control).visible, "and the booth is back")


func test_the_report_says_who_was_wrongly_turned_away() -> void:
	await _day_over()
	var names: Array = Sim.day_report(Game.state)["wrong_denials"].map(func(w): return w["name"])
	await click("CloseBoothButton")
	await frames(2)
	var text := ""
	for l in node("ReportLines").get_children():
		if l is Label:
			text += (l as Label).text + "\n"
	check(names.size() > 0, "someone left")
	for n in names:
		check(text.contains(n), "%s is on it" % n)
	check(text.contains(Locale.text("report.left")), "as having left: %s" % text)


func test_a_long_report_is_pulled_up_to_read() -> void:
	await _day_over()
	await click("CloseBoothButton")
	await frames(2)
	var paper := node("DayReport") as Control
	var clip := (node("ReportClip") as Control).get_global_rect()
	check(paper.get_global_rect().end.y > clip.end.y, "longer than the desk: %s" % paper.get_global_rect())
	check((node("NextDayButton") as Control).get_global_rect().position.y > clip.end.y, "the button waits at its end")
	var top := paper.global_position.y
	var at := Vector2(clip.get_center().x, clip.get_center().y)
	await drag([at.x, at.y], [at.x, at.y - 20])
	check_eq(paper.global_position.y, top - 20, "pulled up")
	await drag([at.x, at.y], [at.x + 50, at.y + 200])
	check_eq(paper.global_position.y, top, "no further down than its top")
	await _pull_to_the_end()
	check(paper.get_global_rect().end.y <= clip.end.y, "its end can be read")
	check(paper.get_global_rect().end.y > clip.end.y - 20, "and no further: %s" % paper.get_global_rect())


func test_a_fresh_scene_shows_the_report() -> void:
	await _day_over()
	Game.do_action("close_booth")
	App.goto("menu")
	await expect_screen("menu")
	App.goto("gameplay")
	await expect_screen("gameplay")
	await frames(2)
	check(node("DayReport") != null, "built from the state")
