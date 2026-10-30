extends "res://tests/ui/_ui_suite.gd"
## Patience on screen (plan step B8): the mark and line for each stage, and the worker leaving.


func _called() -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await frames(2)
	await click("CallBell")
	node("Gameplay").finish_animations()


func _wait_until_left(percent: float) -> void:
	var total: int = Game.state.queue[0]["patience"]
	Game.do_action("wait", {"ticks": Game.state.patience_left - int(total * percent / 100.0)})
	await frames(1)


func _line() -> String:
	return (node("FeedbackLine") as Label).text


func test_the_stages_show() -> void:
	await _called()
	check(not (node("PatienceMark") as Control).visible, "calm: no mark")
	check(not _line().contains(Locale.text("patience.nervous")), "calm: no line")
	await _wait_until_left(40)
	check_eq(Sim.patience_stage(Game.state), "nervous", "nervous")
	check((node("PatienceMark") as Control).visible, "a mark by the face")
	check_eq((node("PatienceWord") as Label).text, "...", "the nervous mark")
	check(_line().contains(Locale.text("patience.nervous")), "and a line: %s" % _line())
	await _wait_until_left(10)
	check_eq(Sim.patience_stage(Game.state), "angry", "angry")
	check_eq((node("PatienceWord") as Label).text, "!!", "the angry mark")
	check(_line().contains(Locale.text("patience.angry")), "and its line: %s" % _line())
	check_eq((node("WorkerPortrait") as Control).modulate, node("Gameplay").ANGRY_TINT, "the face is tinted")


func test_handed_over_they_sink_away() -> void:
	await _called()
	Game.do_action("stamp", {"verdict": "deny"})
	Game.do_action("hand_over")
	await frames(1)
	var ghost := node("WorkerLeaving") as Control
	check(ghost != null and ghost.visible, "a copy of the face leaves")
	check(not (node("WorkerPortrait") as Control).visible, "the worker is gone from the state's picture")
	check(not (node("PatienceMark") as Control).visible, "no mark")
	if ghost:
		check_eq(int(ghost.get_meta("shakes", 0)), 0, "no shake when calm")
	await tree.create_timer(node("Gameplay").LEAVE_TIME + 0.1).timeout
	check(node("WorkerLeaving") == null, "and is gone")


func test_out_of_patience_they_shake_and_say_so() -> void:
	await _called()
	Game.do_action("wait", {"ticks": Game.state.patience_left})
	await frames(1)
	check_eq(Game.state.verdicts[-1]["outcome"], "left", "they left")
	var ghost := node("WorkerLeaving") as Control
	check(ghost != null and int(ghost.get_meta("shakes", 0)) == 1, "an angry worker shakes first")
	check(_line().contains(Locale.text("reply.left")), "and says so: %s" % _line())
	await tree.create_timer(1.0).timeout
	check(node("WorkerLeaving") == null, "then is gone")


func test_the_bell_clears_a_leaving_face() -> void:
	await _called()
	Game.do_action("stamp", {"verdict": "deny"})
	Game.do_action("hand_over")
	await frames(1)
	await click("CallBell")
	check(node("WorkerLeaving") == null, "the next worker does not stand behind the last")
	check((node("WorkerPortrait") as Control).visible, "the next worker is there")
