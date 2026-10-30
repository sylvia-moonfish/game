extends "res://tests/ui/_ui_suite.gd"
## The day screen during the morning intake: the layout, the icon row (waiting workers and
## slots), the bell, the called worker, the calendar and the approval counter.

const GAMEPLAY := preload("res://scenes/gameplay.gd")
const ITEMS := ["WorkerPortrait", "CallBell", "DateCalendar", "CounterIcons", "IconRow", "FeedbackLine"]


func _open() -> void:
	await click("NewGameButton")
	await expect_screen("gameplay")
	await frames(2)


func _icons(box_name: String) -> Array:
	var box := node(box_name)
	return box.get_children() if box else []


func _filled(icons: Array) -> int:
	return icons.filter(func(i): return i.get_meta("filled", false)).size()


func _text(node_name: String) -> String:
	var l := node(node_name) as Label
	return l.text if l else ""


func test_morning_shows_everyone_waiting() -> void:
	await _open()
	var s := Game.state
	check_eq(_icons("QueueIcons").size(), s.visitors, "one icon per waiting worker")
	check_eq(_icons("SlotIcons").size(), s.slots, "one icon per slot")
	check_eq(_filled(_icons("SlotIcons")), 0, "no slot filled yet")
	check_eq(_icons("CounterIcons").size(), s.counter, "one icon per approval left")
	check_eq((node("WorkerPortrait") as Control).visible, false, "nobody at the counter")
	check_eq((node("CallBell") as BaseButton).disabled, false, "bell ready")
	var d := GameData.date_parts(1)
	check_eq([_text("CalendarYear"), _text("CalendarMonth"), _text("CalendarDay")], ["%d년" % d["year"], "%d월" % d["month"], str(d["day"])], "calendar")


func test_bell_calls_the_next_worker() -> void:
	await _open()
	await click("CallBell")
	await frames(1)
	var s := Game.state
	check_eq(s.called, true, "called")
	check_eq((node("WorkerPortrait") as Control).visible, true, "worker at the counter")
	check_eq((node("CallBell") as BaseButton).disabled, true, "bell off while someone is at the counter")
	var before := state_json(s)
	await click("CallBell")
	await frames(1)
	check_eq(state_json(Game.state), before, "a disabled bell does nothing")
	var first: TextureRect = _icons("QueueIcons")[0]
	var second: TextureRect = _icons("QueueIcons")[1]
	check(first.texture != second.texture, "the called worker's icon is lit")


func test_icons_follow_judging() -> void:
	await _open()
	var s := Game.state
	var visitors := s.visitors
	var counter := s.counter
	await click("CallBell")
	# New Game's seed is random: a worker who forgot the application hands it over first.
	if not s.queue[0]["documents"].has(GameData.STAMPED_DOCUMENT):
		Game.do_action("ask_documents")
	Game.do_action("stamp", {"verdict": "approve"})
	Game.do_action("hand_over")
	await frames(1)
	check_eq(_icons("QueueIcons").size(), visitors - 1, "one fewer waiting")
	check_eq(_icons("CounterIcons").size(), counter - 1, "one approval used")
	check_eq(_filled(_icons("SlotIcons")), s.hired.size(), "slots filled match the hired")
	check_eq((node("WorkerPortrait") as Control).visible, false, "counter empty again")
	check_eq((node("CallBell") as BaseButton).disabled, false, "bell ready again")


func test_intake_over_turns_the_bell_off() -> void:
	await _open()
	Game.state.phase = "intake_over"
	Game.state.queue = []
	Game.state_changed.emit()
	await frames(1)
	check_eq((node("CallBell") as BaseButton).disabled, true, "bell")
	check_eq(_icons("QueueIcons").size(), 0, "nobody waiting")
	check_eq(_text("FeedbackLine"), "(임시) 오전 심사 끝", "end line")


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


func test_items_fit_their_area_when_full() -> void:
	await _open()
	var s := Game.state
	s.day = 261 # 312년 12월 30일: the widest month and day
	s.queue = []
	for i in 14:
		s.queue.append({"id": i, "documents": {}, "patience": 600, "answer": {"eligible": true, "reasons": []}})
	s.visitors = 14
	s.slots = 8
	s.counter = 8
	s.called = true
	s.patience_left = 600
	Game.state_changed.emit()
	await frames(2)
	for n in ITEMS:
		var c := node(n) as Control
		check(c != null, "%s missing" % n)
		if c == null:
			continue
		var parent := c.get_parent() as Control
		while parent and not GAMEPLAY.AREAS.has(str(parent.name)):
			parent = parent.get_parent() as Control
		check(parent != null and parent.get_global_rect().encloses(c.get_global_rect()), "%s spills out of its area: %s" % [n, c.get_global_rect()])
	var row := node("IconRow") as Control
	for box in ["QueueIcons", "SlotIcons"]:
		for icon in _icons(box):
			check(row.get_global_rect().encloses(icon.get_global_rect()), "%s spills out of the icon row" % icon.name)
	var calendar := node("DateCalendar") as Control
	for n in ["CalendarYear", "CalendarMonth", "CalendarDay"]:
		var l := node(n) as Label
		check(l.get_minimum_size().x <= 48, "%s '%s' is wider than the calendar page (48 px)" % [n, l.text])
