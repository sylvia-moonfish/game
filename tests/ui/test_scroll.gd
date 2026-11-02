extends "res://tests/ui/_ui_suite.gd"
## The scroll (두루마리) with what was said at the counter: its head beside the quill, dragged
## out to read and point at with the quill, stored again by bringing its head back.

const DESK_ORIGIN := Vector2(180, 24)
const HEAD := 18.0


func _call_lacking() -> void:
	var found := 0
	for seed_value in 500:
		var w: Dictionary = Sim.new_game(seed_value).queue[0]
		if w["documents"].size() < GameData.documents().size() and w["held"].is_empty():
			found = seed_value
			break
	await App.start_new_game(found)
	await expect_screen("gameplay")
	await frames(2)
	await click("CallBell")
	node("Gameplay").finish_animations()
	await frames(1)


func _scroll() -> Control:
	return node("Scroll") as Control


## [x, y] in game pixels, as click() and drag() take them.
func _at(point: Vector2) -> Array:
	return [point.x, point.y]


func _head() -> Array:
	return _at((_scroll().get_node("ScrollHead") as Control).get_global_rect().get_center())


func _on_desk(x: float, y: float) -> Array:
	return _at(DESK_ORIGIN + Vector2(x, y))


func _line(i: int) -> Array:
	return _at((_scroll().find_child("ScrollLine%d" % i, true, false) as Control).get_global_rect().get_center())


func _is_out() -> bool:
	return Game.state.desk.any(func(d): return d["doc"] == Sim.SCROLL)


func _open_notebook() -> Array:
	Game.do_action("move_document", {"doc": Sim.NOTEBOOK, "x": 90, "y": 110})
	Game.do_action("open_notebook")
	await frames(1)
	return _at(((node("Notebook") as Control).find_child("RuleDocuments", true, false) as Control).get_global_rect().get_center())


func test_only_its_head_shows_in_its_place() -> void:
	await _call_lacking()
	check_eq(_scroll().size.y, HEAD, "just the head")
	check_eq(_scroll().get_rect().end.y, float(Sim.DESK_SIZE.y), "at the desk's bottom edge")
	check(_scroll().position.x >= (node("StampTray") as Control).get_rect().end.x, "beside the quill")
	check(not (_scroll().get_node("Lines") as Control).visible, "no lines showing")


func test_dragged_out_it_shows_what_was_said_then_goes_back() -> void:
	await _call_lacking()
	await click("AskButton")
	check(int(_scroll().get_node("ScrollHead").get_meta("nudges", 0)) > 0, "the head says a line was added")
	await drag(_head(), _on_desk(300, 60))
	await frames(1)
	check(_is_out(), "out on the desk")
	check((_scroll().get_node("Lines") as Control).is_visible_in_tree(), "its lines show")
	check_eq(Game.state.dialogue, [Sim.ASK_LINE, Sim.LACKS_LINE], "question and answer")
	check_eq((_scroll().find_child("ScrollLine1", true, false) as Label).text.replace("\n  ", " "), Locale.text(Sim.LACKS_LINE), "written out")
	await drag(_head(), _on_desk(308, 300))
	await frames(1)
	check(not _is_out(), "stored again")
	check_eq(_scroll().size.y, HEAD, "just the head again")


func test_a_long_one_runs_off_the_desk_and_can_be_pulled_up() -> void:
	await _call_lacking()
	for i in 12:
		await click("AskButton")
	await drag(_head(), _on_desk(300, 150))
	await frames(1)
	check(_scroll().get_rect().end.y > Sim.DESK_SIZE.y, "it runs off the bottom: %s" % _scroll().get_rect())
	await drag(_on_desk(300, 200), _on_desk(300, 20))
	await frames(1)
	await drag(_on_desk(300, 200), _on_desk(300, 20))
	await frames(1)
	check(Game.state.desk.any(func(d): return d["doc"] == Sim.SCROLL and d["y"] < 0), "the head went above the desk: %s" % [Game.state.desk])
	check(_scroll().get_rect().end.y >= Sim.KEEP_ON_DESK, "its end stays reachable")


func test_a_held_scroll_low_on_the_desk_stays_open() -> void:
	await _call_lacking()
	for i in 12:
		await click("AskButton")
	await drag(_head(), _on_desk(300, 60))
	await frames(1)
	await drag(_on_desk(308, 290), _on_desk(308, 280))
	await frames(1)
	check(_is_out(), "only the head brings it back, not the cursor")


func test_it_goes_back_when_the_worker_goes() -> void:
	await _call_lacking()
	await click("AskButton")
	await drag(_head(), _on_desk(300, 60))
	await frames(1)
	Game.do_action("stamp", {"verdict": "deny"})
	Game.do_action("hand_over")
	await frames(1)
	check_eq(_scroll().size.y, HEAD, "just the head")
	check_eq(_scroll().get_rect().end.y, float(Sim.DESK_SIZE.y), "in its place")
	check_eq(Game.state.dialogue, [], "and empty for the next worker")


func test_pointing_at_the_line_and_the_notebook() -> void:
	await _call_lacking()
	await click("AskButton")
	var rule: Array = await _open_notebook()
	await drag(_head(), _on_desk(330, 40))
	await frames(1)
	await click("QuillButton")
	await click(rule)
	check(node("QuillMark") != null, "the notebook's line is a spot")
	await click(_line(1))
	await frames(1)
	check_eq(Game.state.findings, ["all_documents"], "evidence found")
	check(node("HeldQuill") == null, "the quill goes back")


func test_the_question_is_no_evidence() -> void:
	await _call_lacking()
	await click("AskButton")
	var rule: Array = await _open_notebook()
	await drag(_head(), _on_desk(330, 40))
	await frames(1)
	await click("QuillButton")
	await click(_line(0))
	await click(rule)
	check_eq(Game.state.findings, [], "nothing found")
	check(node("QuillShake") != null, "the quill shakes")
