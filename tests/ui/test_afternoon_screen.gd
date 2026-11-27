extends "res://tests/ui/_ui_suite.gd"
## The afternoon (오후 인력 배치) between closing the booth and the day's report: the village map
## with its places, today's staff as a hand of cards along the bottom left (the cursor over one
## pulls it up to read), and the button that ends it.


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


func _cards() -> Array:
	return node("StaffCards").get_children()


func test_nobody_taken_on_shows_a_note() -> void:
	await _day_over()
	Game.do_action("close_booth")
	await frames(1)
	check_eq(_cards().size(), 0, "no cards: everyone ran out of patience")
	check((node("StaffNone") as Control).is_visible_in_tree(), "the note says so")


## The scenarios these tests start from; tests/test_afternoon_scenarios.gd holds each to what
## its name promises.
const THREE_STAFF := "day1_afternoon_three_staff"
const ONE_BUILT := "day6_afternoon_one_built" ## Three staff too; one mission built, one a worker short of it.
const TWELVE_STAFF := "day1_afternoon_twelve_staff"


## The afternoon of `scenario` showing. Returns its staff.
func _afternoon(scenario: String) -> Array:
	await start_scenario(scenario)
	return Game.state.hired


## The afternoon of a day nobody was taken on, reached by actions.
func _afternoon_with_nobody() -> void:
	await _day_over()
	Game.do_action("close_booth")
	await frames(2)


## The first mission at `stage`, from `from` on in the missions' order.
func _mission_at(stage: String, from: int = 0) -> Dictionary:
	for m in Game.state.missions.slice(from):
		if Sim.mission_stage(m) == stage:
			return m
	failures.append("no mission is %s" % stage)
	return Game.state.missions[0]


## A point on the part of a card in the hand that shows: near its top left corner.
func _grip(card: Control) -> Array:
	var r := card.get_global_rect()
	return [r.position.x + 10, r.position.y + 6]


func _hover(target: Control) -> void:
	var at := target.get_global_rect().get_center()
	if target.name.begins_with("StaffCard"):
		at = Vector2(_grip(target)[0], _grip(target)[1])
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	tree.root.push_input(motion)
	await frames(2)


func test_the_map_has_its_places() -> void:
	await _afternoon_with_nobody()
	var lots := node("MapLots").get_children()
	check_eq(lots.size(), GameData.LOT_COUNT, "as many places as the data knows")
	var tray := (node("StaffCards") as Control).get_global_rect()
	var end := (node("EndAfternoonButton") as Control).get_global_rect()
	for lot in lots:
		var rect := (lot as Control).get_global_rect()
		check(Rect2(0, 0, 640, 360).encloses(rect), "%s is on the screen" % lot.name)
		check(not rect.intersects(tray) and not rect.intersects(end), "%s keeps clear of the cards and the button" % lot.name)


func _lot(i: int) -> Control:
	return node("MapLot%d" % i) as Control


func test_missions_show_on_their_places() -> void:
	await _afternoon_with_nobody()
	var with_mission := {}
	for m in Game.state.missions:
		with_mission[m["lot"]] = m
		var lot := _lot(m["lot"])
		check_eq(lot.get_meta("stage"), "open", "%s is open" % m["id"])
		check_eq((lot.get_node("Name") as Label).text, GameData.text_of("mission", m["id"]), "%s is named" % m["id"])
		check_eq((lot.get_node("State") as Label).text, Locale.text("map.lot_open"), "%s says it is new" % m["id"])
		check((lot.get_node("Bar") as Control).visible, "%s shows its progress" % m["id"])
		check_eq((lot.get_node("Bar/Fill") as Control).size.x, 0.0, "%s has none yet" % m["id"])
	for i in GameData.LOT_COUNT:
		if not with_mission.has(i):
			check_eq(_lot(i).get_meta("stage"), "empty", "place %d is an empty lot" % i)
			check_eq((_lot(i).get_node("State") as Label).text, Locale.text("map.lot_empty"), "place %d says so" % i)
			check(not (_lot(i).get_node("Bar") as Control).visible, "place %d has no bar" % i)


func test_progress_and_a_finished_building_show() -> void:
	await _afternoon(ONE_BUILT)
	var building := _mission_at("building")
	var done := _mission_at("done")
	var lot := _lot(building["lot"])
	check_eq(lot.get_meta("stage"), "building", "under construction")
	var bar := lot.get_node("Bar") as Control
	check_eq((bar.get_node("Fill") as Control).size.x, roundf(bar.size.x * float(building["progress"]) / building["work"]), "the bar shows how far")
	check_eq((lot.get_node("State") as Label).text, Locale.text("map.lot_building"), "says so")
	lot = _lot(done["lot"])
	check_eq(lot.get_meta("stage"), "done", "built")
	check(not (lot.get_node("Bar") as Control).visible, "no bar once built")
	check_eq((lot.get_node("State") as Label).text, Locale.text("map.lot_done"), "says so")


## The part of a card that shows on the screen.
func _showing(card: Control) -> Rect2:
	return card.get_global_rect().intersection(Rect2(0, 0, 640, 360))


func test_a_hand_of_cards_for_the_workers_taken_on() -> void:
	var workers: Array = await _afternoon(THREE_STAFF)
	var cards := _cards()
	check_eq(cards.size(), workers.size(), "one card each")
	check(not (node("StaffNone") as Control).visible, "no note")
	var tray := (node("StaffCards") as Control).get_global_rect()
	for i in workers.size():
		var card := cards[i] as Control
		check_eq((card.get_node("Name") as Label).text, Sim.worker_name(workers[i]), "card %d is in order" % i)
		var top := _showing(card)
		check(tray.encloses(top), "card %d lies along the bottom left: %s" % [i, top])
		check(top.size.y < card.size.y, "card %d shows only its top" % i)
		var name_line := (card.get_node("Name") as Control).get_global_rect()
		var species := (card.get_node("Species") as Control).get_global_rect()
		check(top.encloses(name_line), "card %d shows its name" % i)
		check(not top.intersects(species), "card %d hides the rest" % i)
		if i > 0:
			check(card.position.x < (cards[i - 1] as Control).get_rect().end.x, "card %d is over the last" % i)
	var middle := _showing(cards[1]).size.y
	check(middle > _showing(cards[0]).size.y and middle > _showing(cards[2]).size.y, "the tops make an arc")
	check_eq(_showing(cards[0]).size.y, _showing(cards[2]).size.y, "the same at both ends")


func test_many_cards_stay_in_their_strip() -> void:
	await _afternoon(TWELVE_STAFF)
	var tray := (node("StaffCards") as Control).get_global_rect()
	for card in _cards():
		check(tray.encloses(_showing(card)), "%s stays in the strip" % card.name)


func test_the_cursor_pulls_a_card_up() -> void:
	var workers: Array = await _afternoon(THREE_STAFF)
	var card := _cards()[1] as Control
	var rest := card.get_global_rect()
	await _hover(card)
	card = node("StaffCard1") as Control
	check(card.get_meta("pulled", false), "pulled up")
	check_eq(card.get_index(), card.get_parent().get_child_count() - 1, "in front of the others")
	var pulled := card.get_global_rect()
	check(pulled.size.x > rest.size.x and pulled.size.y > rest.size.y, "a little larger: %s" % pulled)
	check(Rect2(0, 0, 640, 360).encloses(pulled), "all of it shows: %s" % pulled)
	check(pulled.encloses(_showing_rect(rest)), "still under the cursor that pulled it")
	check_eq((card.get_node("Name") as Label).text, Sim.worker_name(workers[1]), "that worker's")
	for line in ["Species", "Origin"]:
		var l := card.get_node(line) as Label
		check(l.text != "" and pulled.encloses(l.get_global_rect()), "with the %s" % line)
	check(node("StaffCardLarge") == null, "no other large card")
	await _hover(node("MapLot0"))
	card = node("StaffCard1") as Control
	check(not card.get_meta("pulled", false), "back in the hand when the cursor leaves")
	check_eq(card.get_global_rect(), rest, "where it was")
	check_eq(card.get_index(), 1, "in its place")


func _showing_rect(r: Rect2) -> Rect2:
	return r.intersection(Rect2(0, 0, 640, 360))


func _center(c: Control) -> Array:
	var at := c.get_global_rect().get_center()
	return [at.x, at.y]


func _mission_lot(i: int) -> Control:
	return _lot(Game.state.missions[i]["lot"])


func _marks(lot: Control) -> Array:
	return lot.get_node("Crew").get_children()


func test_dragging_a_card_to_a_mission_sends_the_worker() -> void:
	var workers: Array = await _afternoon(THREE_STAFF)
	var lot := _mission_lot(0)
	await drag(_grip(_cards()[1]), _center(lot))
	await frames(2)
	check_eq(Game.state.dispatch, [{"worker": workers[1]["id"], "mission": Game.state.missions[0]["id"]}], "sent")
	check_eq(_cards().size(), 2, "the card leaves the strip")
	var marks := _marks(lot)
	check_eq(marks.size(), 1, "a mark under the place")
	if marks.is_empty():
		return
	check_eq((marks[0].get_node("Name") as Label).text, Sim.worker_name(workers[1]).left(1), "their first letter")
	check(node("StaffDragged") == null, "nothing left carried")
	var expect := lot.get_node("Bar/Expect") as Control
	check(expect.size.x > 0, "the bar shows what they will add: %s" % expect.size)
	await _hover(marks[0])
	var large := node("StaffCardLarge")
	check(large != null, "the mark shows their large card")
	if large:
		check_eq((large.get_node("Name") as Label).text, Sim.worker_name(workers[1]), "theirs")
		var mark_card: Vector2 = (large as Control).size
		await _hover(_cards()[0])
		check_eq(mark_card, (node("StaffCard0") as Control).size, "the same card a pulled one is")


func test_a_mark_moves_to_another_mission_or_back_to_the_strip() -> void:
	var workers: Array = await _afternoon(THREE_STAFF)
	await drag(_grip(_cards()[0]), _center(_mission_lot(0)))
	await frames(2)
	await drag(_center(_marks(_mission_lot(0))[0]), _center(_mission_lot(1)))
	await frames(2)
	check_eq(Game.state.dispatch, [{"worker": workers[0]["id"], "mission": Game.state.missions[1]["id"]}], "moved")
	check_eq([_marks(_mission_lot(0)).size(), _marks(_mission_lot(1)).size()], [0, 1], "the mark moved too")
	var strip := (node("StaffCards") as Control).get_global_rect()
	await drag(_center(_marks(_mission_lot(1))[0]), [strip.position.x + 300, strip.get_center().y])
	await frames(2)
	check_eq(Game.state.dispatch, [], "back with the others")
	check_eq(_cards().size(), 3, "the card is back in the strip")


func test_letting_go_elsewhere_changes_nothing() -> void:
	await _afternoon(ONE_BUILT)
	var empty_lot := -1
	for i in GameData.LOT_COUNT:
		if _lot(i).get_meta("stage") == "empty":
			empty_lot = i
	await drag(_grip(_cards()[0]), _center(_lot(empty_lot)))
	await frames(2)
	check_eq(Game.state.dispatch, [], "an empty lot takes nobody")
	await drag(_grip(_cards()[0]), [320, 270])
	await frames(2)
	check_eq(Game.state.dispatch, [], "nor the open ground")
	check_eq(_cards().size(), 3, "the card is back")
	check_eq((_cards()[0] as Control).modulate.a, 1.0, "and not left faint")
	var built := _mission_at("done")
	await drag(_grip(_cards()[0]), _center(_lot(built["lot"])))
	await frames(2)
	check_eq(Game.state.dispatch, [], "a building already built takes nobody")


func test_the_place_a_carried_card_would_go_to_is_framed() -> void:
	await _afternoon(THREE_STAFF)
	var lot := _mission_lot(0)
	var from: Array = _grip(_cards()[0])
	var to: Array = _center(lot)
	InputSim.mouse_move(tree, Vector2(from[0], from[1]), 0)
	await frames(1)
	InputSim.mouse_button(tree, Vector2(from[0], from[1]), MOUSE_BUTTON_LEFT, true)
	await frames(1)
	InputSim.mouse_move(tree, Vector2(to[0], to[1]), MOUSE_BUTTON_MASK_LEFT)
	await frames(1)
	check(node("StaffDragged") != null, "the large card is carried")
	check_eq((lot.get_theme_stylebox("panel") as StyleBoxFlat).border_color, Color(1, 1, 1), "the place is framed")
	InputSim.mouse_button(tree, Vector2(to[0], to[1]), MOUSE_BUTTON_LEFT, false)
	await frames(2)
	check(node("StaffDragged") == null, "let go")


func test_a_fresh_scene_shows_who_is_sent_where() -> void:
	var workers: Array = await _afternoon(THREE_STAFF)
	Game.do_action("assign", {"worker": workers[0]["id"], "mission": Game.state.missions[0]["id"]})
	App.goto("menu")
	await expect_screen("menu")
	App.goto("gameplay")
	await expect_screen("gameplay")
	await frames(2)
	check_eq(_marks(_mission_lot(0)).size(), 1, "the mark is there")
	check_eq(_cards().size(), 2, "and the other two cards wait")


func test_ending_the_afternoon_shows_the_report() -> void:
	await _day_over()
	Game.do_action("close_booth")
	await frames(1)
	await click("EndAfternoonButton")
	await frames(1)
	check_eq(Game.state.phase, "report", "the afternoon is over")
	check(not (node("AfternoonScreen") as Control).visible, "gone")
	check(node("DayReport") != null, "the report is on the desk")


func test_the_bars_fill_one_after_another_before_the_report() -> void:
	var workers: Array = await _afternoon(ONE_BUILT)
	var first := _mission_at("building")
	var second := _mission_at("open", Game.state.missions.find(first) + 1)
	var left: int = first["work"] - first["progress"]
	Game.do_action("assign", {"worker": workers[0]["id"], "mission": first["id"]})
	Game.do_action("assign", {"worker": workers[1]["id"], "mission": second["id"]})
	await frames(1)
	var fill_a := _lot(first["lot"]).get_node("Bar/Fill") as Control
	var fill_b := _lot(second["lot"]).get_node("Bar/Fill") as Control
	var b_before := fill_b.size.x
	await click("EndAfternoonButton")
	check_eq(Game.state.phase, "afternoon", "not over while the bars fill")
	check((node("WorkCover") as Control).visible, "nothing can be touched meanwhile")
	var saw_first_alone := false
	var saw_built := false
	for i in 100:
		await tree.create_timer(0.05).timeout
		if Game.state.phase != "afternoon":
			break
		if _lot(first["lot"]).get_meta("stage") == "done" and fill_b.size.x == b_before:
			saw_first_alone = true
		if _lot(first["lot"]).get_meta("stage") == "done":
			saw_built = true
	check(saw_first_alone, "the first fills and turns built before the second starts")
	check(saw_built, "a finished one shows built")
	check_eq(Game.state.phase, "report", "then the report")
	check_eq(first["progress"], first["work"], "the progress is added")
	var lines := (node("ReportLines") as Control).get_children().map(func(l): return l.text if l is Label else "")
	var built_line := Locale.text("report.work_built", {"mission": GameData.text_of("mission", first["id"]), "added": left, "progress": first["work"], "work": first["work"]})
	check(built_line in lines, "the report tells the work: %s" % [lines])


func test_with_nobody_sent_the_report_comes_at_once() -> void:
	await _afternoon(THREE_STAFF)
	await click("EndAfternoonButton")
	await frames(1)
	check_eq(Game.state.phase, "report", "no bars to fill")
	var lines := (node("ReportLines") as Control).get_children().map(func(l): return l.text if l is Label else "")
	check(Locale.text("report.work_none") in lines, "the report says nobody was sent")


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
