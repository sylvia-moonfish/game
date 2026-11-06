extends "res://tests/ui/_ui_suite.gd"
## The pause menu (plan step B9): ESC stops the clock and covers the desk, and leaving asks first.


func _called() -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await frames(2)
	await click("CallBell")
	node("Gameplay").finish_animations()


func _esc() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	tree.root.push_input(ev)
	await frames(2)
	ev = ev.duplicate()
	ev.pressed = false
	tree.root.push_input(ev)
	await frames(2)


func _menu_open() -> bool:
	return (node("PauseMenu") as Control).visible


func test_esc_stops_the_clock_and_goes_on() -> void:
	await _called()
	var was_paused := Game.paused
	Game.paused = false
	await _esc()
	check(_menu_open(), "open")
	check(Game.paused, "the clock stops")
	var left := Game.state.patience_left
	await tree.create_timer(0.4).timeout
	check_eq(Game.state.patience_left, left, "patience holds")
	await _esc()
	check(not _menu_open(), "closed")
	check(not Game.paused, "the clock runs again")
	await tree.create_timer(0.4).timeout
	check(Game.state.patience_left < left, "patience runs down again")
	Game.paused = was_paused


func test_it_leaves_a_stopped_clock_stopped() -> void:
	await _called()
	Game.paused = true
	await _esc()
	await click("PauseResume")
	check(not _menu_open(), "closed by its button")
	check(Game.paused, "stopped before, stopped after")


func test_it_covers_the_desk() -> void:
	await _called()
	await _esc()
	var cover := node("PauseMenu") as ColorRect
	check_eq(cover.get_global_rect(), Rect2(0, 0, 640, 360), "the whole screen")
	check_eq(cover.color.a, 1.0, "nothing shows through")
	var bell_was: bool = Game.state.called
	var at := (node("ApplicationDoc") as Control).get_global_rect().get_center()
	var before: Array = Game.state.desk.duplicate(true)
	await drag([at.x, at.y], [at.x + 40, at.y + 40])
	check_eq(Game.state.desk, before, "the papers can't be moved")
	check_eq(Game.state.called, bell_was, "nothing else changed")


func test_a_held_tool_is_put_down() -> void:
	await _called()
	await click("StampApprove")
	check(node("HeldStamp") != null, "in hand")
	await _esc()
	check(node("HeldStamp") == null, "put back")
	await click("PauseResume")
	await click("QuillButton")
	check(node("HeldQuill") != null, "the quill too")
	await _esc()
	check(node("HeldQuill") == null, "put back")


func test_leaving_asks_first() -> void:
	await _called()
	var was_paused := Game.paused
	Game.paused = false
	await _esc()
	await click("PauseToMenu")
	check((node("PauseConfirm") as Control).visible, "asks")
	check(not (node("PauseRows") as Control).visible, "instead of the menu")
	await _esc()
	check(_menu_open() and (node("PauseRows") as Control).visible, "ESC goes back a step")
	await click("PauseToMenu")
	await click("PauseStay")
	check(_menu_open() and (node("PauseRows") as Control).visible, "staying goes back too")
	await click("PauseToMenu")
	await click("PauseLeave")
	await expect_screen("menu")
	check(not Game.paused, "the clock is as it was")
	Game.paused = was_paused


func test_it_opens_over_the_report() -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await frames(2)
	while Game.state.phase == "intake":
		Game.do_action("call_next")
		Game.do_action("wait", {"ticks": Game.state.patience_left})
	Game.do_action("close_booth")
	Game.do_action("end_afternoon")
	await frames(2)
	await _esc()
	check(_menu_open(), "open")
	await click("PauseResume")
	check(node("DayReport") != null, "the report is still there")
