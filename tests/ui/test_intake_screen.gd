extends "res://tests/ui/_ui_suite.gd"
## The day screen during the morning intake: the B1 layout (placeholder areas) and the numbers
## in the status bar.

const LABELS := ["PhaseTitle", "SlotsLabel", "CounterLabel", "VisitorsLabel", "ReputationLabel", "FeedbackLine"]
const GAMEPLAY := preload("res://scenes/gameplay.gd")


func _open() -> void:
	await click("NewGameButton")
	await expect_screen("gameplay")
	await frames(2)


func _text(node_name: String) -> String:
	var l := node(node_name) as Label
	check(l != null and l.is_visible_in_tree(), "%s missing or hidden" % node_name)
	return l.text if l else ""


func test_new_game_shows_day_one_numbers() -> void:
	await _open()
	var s := Game.state
	check_eq(_text("PhaseTitle"), "1일차 · %s · 오전 접수 심사" % GameData.date_text(1), "title")
	check_eq(_text("SlotsLabel"), "인력 슬롯 0/%d" % s.slots, "slots")
	check_eq(_text("CounterLabel"), "카운터 %d" % s.counter, "counter")
	check_eq(_text("VisitorsLabel"), "찾아온 일꾼 %d명" % s.visitors, "visitors")
	check_eq(_text("ReputationLabel"), "평판 %d" % s.reputation, "reputation")


func test_labels_follow_state() -> void:
	await _open()
	Game.state.day = 4
	Game.state.counter = 2
	Game.state.hired = [{}, {}]
	Game.state_changed.emit()
	await frames(1)
	check_eq(_text("PhaseTitle"), "4일차 · %s · 오전 접수 심사" % GameData.date_text(4), "title")
	check_eq(_text("CounterLabel"), "카운터 2", "counter")
	check_eq(_text("SlotsLabel"), "인력 슬롯 2/%d" % Game.state.slots, "slots filled")
	Game.state.phase = "intake_over"
	Game.state_changed.emit()
	await frames(1)
	check(_text("PhaseTitle").ends_with("오전 심사 끝"), "title after the intake")


func test_areas_are_laid_out() -> void:
	await _open()
	var total := 0.0
	for n in GAMEPLAY.AREAS:
		var c := node(n) as Control
		check(c != null and c.is_visible_in_tree(), "%s missing or hidden" % n)
		if c:
			check_eq(c.get_global_rect(), GAMEPLAY.AREAS[n], "%s rect" % n)
			total += c.get_global_rect().get_area()
	var names: Array = GAMEPLAY.AREAS.keys()
	for i in names.size():
		for j in range(i + 1, names.size()):
			check(not GAMEPLAY.AREAS[names[i]].intersects(GAMEPLAY.AREAS[names[j]]), "%s overlaps %s" % [names[i], names[j]])
	check_eq(total, 640.0 * 360.0, "the areas cover the whole screen")


func test_text_fits_its_area() -> void:
	await _open()
	Game.state.day = 300
	Game.state.reputation = -15
	Game.state.visitors = 12
	Game.state.phase = "intake_over"
	Game.state_changed.emit()
	await frames(2)
	var screen := Rect2(Vector2.ZERO, Vector2(640, 360))
	for n in LABELS:
		var c := node(n) as Control
		if c:
			check(screen.encloses(c.get_global_rect()), "%s is outside the screen: %s" % [n, c.get_global_rect()])
			var parent := c.get_parent() as Control
			while parent and not GAMEPLAY.AREAS.has(str(parent.name)):
				parent = parent.get_parent() as Control
			if parent:
				check(parent.get_global_rect().encloses(c.get_global_rect()), "%s spills out of %s: %s" % [n, parent.name, c.get_global_rect()])
			var l := c as Label
			if l:
				check(l.get_minimum_size().x <= l.size.x + 0.5, "%s text is cut off: needs %s, has %s" % [n, l.get_minimum_size().x, l.size.x])
