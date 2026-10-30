extends "res://tests/ui/_ui_suite.gd"
## The quill (점검 깃펜): pick it up from the tray, click two spots, see the evidence.

const DESK_ORIGIN := Vector2(180, 24)


## The first seed whose first worker handed everything in and broke `rule`.
func _seed_breaking(rule: String) -> int:
	for seed_value in 3000:
		var w: Dictionary = Sim.new_game(seed_value).queue[0]
		if w["held"].is_empty() and w["documents"].size() == GameData.documents().size() and rule in w["answer"]["broken"]:
			return seed_value
	failures.append("no seed whose first worker breaks %s" % rule)
	return 0


## Calls that worker and spreads the papers out (away from the calendar).
func _call_worker(rule: String) -> void:
	await App.start_new_game(_seed_breaking(rule))
	await expect_screen("gameplay")
	await frames(2)
	await click("CallBell")
	node("Gameplay").finish_animations()
	for place in [["application", 200, 80], ["id_card", 100, 205], ["permit", 300, 235]]:
		Game.do_action("move_document", {"doc": place[0], "x": place[1], "y": place[2]})
	await frames(1)


## The middle of a field's line on a paper, in game pixels.
func _line(doc: String, line: String) -> Array:
	var c := (node(doc.to_pascal_case() + "Doc") as Control).find_child(line, true, false) as Control
	var p := c.get_global_rect().get_center()
	return [p.x, p.y]


func test_finding_a_name_mismatch() -> void:
	await _call_worker("same_name")
	await click("QuillButton")
	check(node("HeldQuill") != null, "the quill is in hand")
	await click(_line("application", "Name"))
	check(node("QuillMark") != null, "the first spot is framed")
	await click(_line("id_card", "Name"))
	check_eq(Game.state.findings, ["same_name"], "found")
	check(node("EvidenceFlash") != null, "shown with a red line")
	check(node("QuillMark") == null, "the frame clears")
	check(node("HeldQuill") == null, "the quill goes back after a pair, even when it found something")
	var memo := node("ApplicationDoc").get_node_or_null("Findings") as Label
	check(memo != null and memo.text.contains(GameData.reason_name("name_mismatch")), "written on the application: %s" % (memo.text if memo else "none"))

	await click("QuillButton")
	await click(_line("application", "Origin"))
	await click(_line("id_card", "Origin"))
	check_eq(Game.state.findings, ["same_name"], "the origins match: nothing more found")
	check(node("QuillMark1") != null and node("QuillMark2") != null, "both spots framed")
	check(node("QuillShake") != null, "the quill shakes")
	check(node("HeldQuill") == null, "and goes back")

	await click("QuillButton")
	await click(_line("application", "Name"))
	await click(_line("application", "Name"))
	check(node("QuillMark") == null, "the same spot again lets it go")
	check(node("HeldQuill") != null, "the quill stays")

	await click("StampDeny")
	check(node("HeldQuill") == null, "picking up a stamp puts the quill back")
	await click([DESK_ORIGIN.x + 200, DESK_ORIGIN.y + 80 + Sim.STAMP_BOX.get_center().y])
	await drag(_line("application", "Title"), [90, 150])
	await frames(1)
	check_eq(Game.state.verdicts[-1]["outcome"], "correct_denial", "denied with the evidence")


func test_an_unrelated_pair_shakes_the_quill_away() -> void:
	await _call_worker("same_name")
	await click("QuillButton")
	await click(_line("application", "Name"))
	await click(_line("application", "Origin"))
	check(node("QuillMark1") != null and node("QuillMark2") != null, "both spots framed")
	check(node("QuillShake") != null, "the quill shakes")
	check(node("HeldQuill") == null, "and goes back: pick it up again")
	check_eq(Game.state.findings, [], "nothing found")
	await tree.create_timer(0.6).timeout
	await frames(2)
	for gone in ["QuillShake", "QuillMark1", "QuillMark2"]:
		check(node(gone) == null, "%s gone after the shake" % gone)
	check((node("QuillButton").get_node("Body") as Control).visible, "the quill is back in its place")


func test_a_click_on_no_spot_only_shakes() -> void:
	await _call_worker("same_name")
	await click("QuillButton")
	await click(_line("application", "Name"))
	var quill := node("HeldQuill") as Control
	await click([DESK_ORIGIN.x + 380, DESK_ORIGIN.y + 300])
	if not is_instance_valid(quill) or node("HeldQuill") != quill:
		failures.append("a click on the desk put the quill back; it should stay in hand")
		return
	check_eq(int(quill.get_meta("shakes", 0)), 1, "it shook")
	check(node("QuillMark") != null, "the first spot stays picked")
	var title := (node("ApplicationDoc") as Control).find_child("Title", true, false) as Control
	await click([title.get_global_rect().get_center().x, title.get_global_rect().get_center().y])
	check_eq(int(quill.get_meta("shakes", 0)), 2, "a paper's title is no spot either")
	await click(_line("id_card", "Name"))
	check_eq(Game.state.findings, ["same_name"], "then the second name is compared as usual")


func test_a_date_against_the_calendar() -> void:
	await _call_worker("id_card_valid")
	await click("QuillButton")
	await click(_line("id_card", "ExpiresDate"))
	var cal := (node("DateCalendar") as Control).get_global_rect().get_center()
	await click([cal.x, cal.y])
	check_eq(Game.state.findings, ["id_card_valid"], "the expired ID card against today")


func test_an_origin_against_the_notebook() -> void:
	await _call_worker("permit_origin")
	Game.do_action("move_document", {"doc": Sim.NOTEBOOK, "x": 330, "y": 160})
	Game.do_action("open_notebook")
	await frames(1)
	var page := (node("Notebook") as Control).get_global_rect().get_center() + Vector2(-40, 40)
	await click("QuillButton")
	await click(_line("id_card", "Origin"))
	await click([page.x, page.y])
	check(node("HeldQuill") != null, "the rules page is no spot: the quill only shakes")
	check_eq(Game.state.findings, [], "nothing found")
	await InputSim.click(tree, [page.x, page.y], MOUSE_BUTTON_RIGHT)
	await click("NotebookNext")
	await click("QuillButton")
	await click(_line("id_card", "Origin"))
	await click([page.x, page.y])
	check_eq(Game.state.findings, ["permit_origin"], "the origin against the permit origins page")


func test_putting_the_quill_back() -> void:
	await _call_worker("same_name")
	await click("QuillButton")
	var r: Dictionary = await InputSim.click(tree, _line("application", "Name"), MOUSE_BUTTON_RIGHT)
	check(node("HeldQuill") == null, "a right click puts it back")
	await click("QuillButton")
	await click("QuillButton")
	check(node("HeldQuill") == null, "picking it up again puts it back")
	check_eq(Game.state.findings, [], "nothing pointed out")
