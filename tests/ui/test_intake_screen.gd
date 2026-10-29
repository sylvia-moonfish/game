extends "res://tests/ui/_ui_suite.gd"
## The day screen during the morning intake (text only for now).

const LABELS := ["PhaseTitle", "SlotsLabel", "CounterLabel", "VisitorsLabel", "ReputationLabel"]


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
	check_eq(_text("PhaseTitle"), "1일차 · 오전 접수 심사", "title")
	check_eq(_text("SlotsLabel"), "인력 슬롯: %d" % s.slots, "slots")
	check_eq(_text("CounterLabel"), "승인 확인 카운터: %d" % s.counter, "counter")
	check_eq(_text("VisitorsLabel"), "찾아온 일꾼: %d명" % s.visitors, "visitors")
	check_eq(_text("ReputationLabel"), "평판: %d" % s.reputation, "reputation")


func test_labels_follow_state() -> void:
	await _open()
	Game.state.day = 4
	Game.state.counter = 2
	Game.state_changed.emit()
	await frames(1)
	check_eq(_text("PhaseTitle"), "4일차 · 오전 접수 심사", "title")
	check_eq(_text("CounterLabel"), "승인 확인 카운터: 2", "counter")
	Game.state.phase = "intake_over"
	Game.state_changed.emit()
	await frames(1)
	check_eq(_text("PhaseTitle"), "4일차 · 오전 심사 끝", "title after the intake")


func test_screen_fits() -> void:
	await _open()
	var screen := Rect2(Vector2.ZERO, Vector2(640, 360))
	for n in LABELS:
		var c := node(n) as Control
		if c:
			check(screen.encloses(c.get_global_rect()), "%s is outside the screen: %s" % [n, c.get_global_rect()])
