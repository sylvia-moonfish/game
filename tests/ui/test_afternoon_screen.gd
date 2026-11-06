extends "res://tests/ui/_ui_suite.gd"
## The afternoon (오후 인력 배치) between closing the booth and the day's report. Empty for now:
## its name, a note and the button that ends it.


func _day_over() -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await frames(2)
	while Game.state.phase == "intake":
		Game.do_action("call_next")
		Game.do_action("wait", {"ticks": Game.state.patience_left})
	await frames(2)


func test_closing_the_booth_opens_the_afternoon() -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await frames(2)
	check(not (node("AfternoonScreen") as Control).visible, "not in the morning")
	await _day_over()
	await click("CloseBoothButton")
	await frames(1)
	var screen := node("AfternoonScreen") as Control
	check(screen.visible, "the afternoon shows")
	check_eq(screen.get_global_rect(), Rect2(0, 0, 640, 360), "covering the screen")
	check(screen.is_ancestor_of(node("EndAfternoonButton")), "with its button")
	var button := (node("EndAfternoonButton") as Control).get_global_rect()
	check(Rect2(0, 0, 640, 360).encloses(button), "the button is on the screen: %s" % button)


func test_ending_the_afternoon_shows_the_report() -> void:
	await _day_over()
	Game.do_action("close_booth")
	await frames(1)
	await click("EndAfternoonButton")
	await frames(1)
	check_eq(Game.state.phase, "report", "the afternoon is over")
	check(not (node("AfternoonScreen") as Control).visible, "gone")
	check(node("DayReport") != null, "the report is on the desk")


func test_a_fresh_scene_shows_the_afternoon() -> void:
	await _day_over()
	Game.do_action("close_booth")
	App.goto("menu")
	await expect_screen("menu")
	App.goto("gameplay")
	await expect_screen("gameplay")
	await frames(2)
	check((node("AfternoonScreen") as Control).visible, "built from the state")


func test_the_pause_menu_opens_over_it() -> void:
	await _day_over()
	Game.do_action("close_booth")
	await frames(1)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	tree.root.push_input(esc)
	await frames(2)
	check((node("PauseMenu") as Control).visible, "paused")
	await click("PauseResume")
	check((node("AfternoonScreen") as Control).visible, "still the afternoon")
