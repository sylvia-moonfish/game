extends "res://tests/ui/_ui_suite.gd"
## The afternoon (오후 인력 배치) between closing the booth and the day's report: the village map
## with its empty lots, today's staff as small cards along the bottom left (the cursor over one
## shows it large), and the button that ends it.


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


## The day over with `count` of its workers taken on, and the afternoon showing.
func _afternoon_with_staff(count: int) -> Array:
	await _day_over()
	var workers: Array = []
	for i in count:
		workers.append(Game.state.verdicts[i % Game.state.verdicts.size()]["worker"])
	Game.state.hired.append_array(workers)
	Game.do_action("close_booth")
	await frames(2)
	return workers


func _hover(target: Control) -> void:
	var at := target.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	tree.root.push_input(motion)
	await frames(2)


func test_the_map_has_its_places() -> void:
	await _afternoon_with_staff(0)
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
	await _afternoon_with_staff(0)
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
	await _afternoon_with_staff(0)
	var building: Dictionary = Game.state.missions[0]
	var done: Dictionary = Game.state.missions[1]
	building["progress"] = building["work"] / 2
	done["progress"] = done["work"]
	Game.state_changed.emit()
	await frames(1)
	var lot := _lot(building["lot"])
	check_eq(lot.get_meta("stage"), "building", "under construction")
	var bar := lot.get_node("Bar") as Control
	check_eq((bar.get_node("Fill") as Control).size.x, roundf(bar.size.x * float(building["progress"]) / building["work"]), "the bar shows how far")
	check_eq((lot.get_node("State") as Label).text, Locale.text("map.lot_building"), "says so")
	lot = _lot(done["lot"])
	check_eq(lot.get_meta("stage"), "done", "built")
	check(not (lot.get_node("Bar") as Control).visible, "no bar once built")
	check_eq((lot.get_node("State") as Label).text, Locale.text("map.lot_done"), "says so")


func test_a_small_card_for_each_worker_taken_on() -> void:
	var workers: Array = await _afternoon_with_staff(3)
	var cards := _cards()
	check_eq(cards.size(), workers.size(), "one card each")
	check(not (node("StaffNone") as Control).visible, "no note")
	var tray := (node("StaffCards") as Control).get_global_rect()
	for i in workers.size():
		var card := cards[i] as Control
		check_eq((card.get_node("Name") as Label).text, Sim.worker_name(workers[i]), "card %d is in order" % i)
		check(card.get_node_or_null("Species") == null, "card %d is small: the name only" % i)
		check(tray.encloses(card.get_global_rect()), "card %d lies along the bottom left: %s" % [i, card.get_global_rect()])
	check((cards[1] as Control).position.x > (cards[0] as Control).get_rect().end.x, "side by side while they fit")


func test_many_cards_overlap_in_their_strip() -> void:
	await _afternoon_with_staff(12)
	var cards := _cards()
	var tray := (node("StaffCards") as Control).get_global_rect()
	for card in cards:
		check(tray.encloses((card as Control).get_global_rect()), "%s stays in the strip" % card.name)
	check((cards[1] as Control).position.x < (cards[0] as Control).get_rect().end.x, "each a little over the last")


func test_the_cursor_over_a_card_shows_it_large() -> void:
	var workers: Array = await _afternoon_with_staff(3)
	check(not (node("StaffZoom") as Control).visible, "nothing large at first")
	await _hover(_cards()[1])
	var large := node("StaffCardLarge") as Control
	check(large != null and large.is_visible_in_tree(), "the large card shows")
	if large == null:
		return
	check_eq((large.get_node("Name") as Label).text, Sim.worker_name(workers[1]), "for that worker")
	for line in ["Species", "Origin"]:
		check((large.get_node(line) as Label).text != "", "with the %s" % line)
	check(large.size.x > (_cards()[1] as Control).size.x, "larger than the small card")
	check(Rect2(0, 0, 640, 360).encloses(large.get_global_rect()), "on the screen: %s" % large.get_global_rect())
	check(large.get_global_rect().end.y <= (_cards()[1] as Control).get_global_rect().position.y, "above the small one")
	await _hover(node("MapLot0"))
	check(not (node("StaffZoom") as Control).visible, "gone when the cursor leaves")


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
