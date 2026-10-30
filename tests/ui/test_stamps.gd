extends "res://tests/ui/_ui_suite.gd"
## The stamp tray (plan step B5): pick up a stamp, stamp the application where you click,
## hand over. Reason stickers have their own test (test_stickers.gd).

const DESK_ORIGIN := Vector2(180, 24)
const DeskDocument := preload("res://scenes/desk_document.gd")
## Where the test puts the application, on top, in desk pixels.
const APP_AT := Vector2(150, 150)
## The middle of its stamp box, in desk pixels.
var BOX := APP_AT + Vector2(Sim.STAMP_BOX.get_center())


func _game_with_worker() -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await frames(2)
	await click("CallBell")
	node("Gameplay").finish_animations()
	Game.do_action("move_document", {"doc": "application", "x": int(APP_AT.x), "y": int(APP_AT.y)})
	await frames(1)


func _press(p: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await click([p.x, p.y]) if button == MOUSE_BUTTON_LEFT else await _right_click(p)


func _right_click(p: Vector2) -> void:
	var r: Dictionary = await InputSim.click(tree, [p.x, p.y], MOUSE_BUTTON_RIGHT)
	check(r["ok"], "right click")


func _held() -> bool:
	return node("HeldStamp") != null


func test_stamps_wait_for_a_worker() -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await frames(2)
	check((node("StampDeny") as Button).disabled, "nobody at the counter")


func test_stamping_where_you_click() -> void:
	await _game_with_worker()
	await click("StampDeny")
	check(_held(), "the deny stamp is in hand")
	var spot := DESK_ORIGIN + BOX + Vector2(-15, 4)
	await _press(spot)
	check_eq(Game.state.stamp, "deny", "stamped deny")
	check_eq(Game.state.stamps.size(), 1, "one mark")
	var mark: Dictionary = Game.state.stamps[0]
	check(Vector2(mark["x"], mark["y"]).distance_to(Vector2(Sim.STAMP_BOX.get_center()) + Vector2(-15, 4)) <= 1.5, "where it was clicked: %s" % mark)
	check(not _held(), "the stamp goes back after stamping")
	var app := node("ApplicationDoc") as Control
	var drawn := app.get_node_or_null("StampMark0") as Control
	check(drawn != null and drawn.is_visible_in_tree(), "the mark is drawn on the application")
	if drawn:
		check(drawn.get_global_rect().get_center().distance_to(spot) <= 1.5, "under the click: %s" % drawn.get_global_rect())

	await click("StampApprove")
	await _press(DESK_ORIGIN + BOX + Vector2(20, -2))
	check_eq(Game.state.stamp, "approve", "the last stamp is the verdict")
	check_eq(Game.state.stamps.size(), 2, "the first mark stays")
	check(app.get_node_or_null("StampMark1") != null, "both marks drawn")


func test_a_tool_leaves_its_place_on_the_desk() -> void:
	await _game_with_worker()
	var tray := (node("NotebookTray") as Control).get_global_rect()
	for n in ["StampApprove", "StampDeny", "QuillButton"]:
		var rect := (node(n) as Control).get_global_rect()
		check(rect.position.x >= tray.end.x and rect.end.y <= tray.end.y + 1, "%s lies beside the notebook's tray: %s" % [n, rect])
	var body := node("StampDeny").get_node("Body") as Control
	await click("StampDeny")
	check(not body.visible, "the stamp left its place")
	check((node("StampApprove").get_node("Body") as Control).visible, "the other one stays")
	await click("StampApprove")
	check(body.visible, "picking the other one brings it back")
	check(not (node("StampApprove").get_node("Body") as Control).visible, "and takes that one")
	await click("QuillButton")
	check((node("StampApprove").get_node("Body") as Control).visible, "the stamp goes back for the quill")
	check(not (node("QuillButton").get_node("Body") as Control).visible, "the quill left its pot")
	await click("QuillButton")
	check((node("QuillButton").get_node("Body") as Control).visible, "and goes back")


func test_tools_lie_over_the_papers() -> void:
	await _game_with_worker()
	var deny := (node("StampDeny") as Control).get_global_rect().get_center() - DESK_ORIGIN
	Game.do_action("move_document", {"doc": "application", "x": int(deny.x), "y": int(deny.y)})
	await frames(1)
	await click("StampDeny")
	check(_held(), "a paper lying there does not hide the stamp")


func test_a_held_stamp_can_be_put_back() -> void:
	await _game_with_worker()
	await click("StampDeny")
	await _press(DESK_ORIGIN + Vector2(300, 290))
	check(not _held(), "a click off the application puts it back")
	check_eq(Game.state.stamps, [], "and stamps nothing")
	await click("StampApprove")
	await _right_click(DESK_ORIGIN + BOX)
	check(not _held(), "a right click puts it back")
	check_eq(Game.state.stamps, [], "without stamping")
	await click("StampApprove")
	await click("StampApprove")
	check(not _held(), "picking the held stamp again puts it back")
	await click("StampApprove")
	await click("StampDeny")
	check(_held(), "picking the other stamp swaps them")
	await _press(DESK_ORIGIN + BOX)
	check_eq(Game.state.stamp, "deny", "the swapped-in stamp is used")


func test_the_stamp_box_on_the_application() -> void:
	await _game_with_worker()
	var app := node("ApplicationDoc") as Control
	check_eq(app.size, Vector2(Sim.APPLICATION_SIZE), "the application's fixed size")
	var box := app.get_node_or_null("StampBox") as Control
	check(box != null and box.is_visible_in_tree(), "the stamp box is drawn")
	if box:
		var expected := Rect2(DESK_ORIGIN + APP_AT + Vector2(Sim.STAMP_BOX.position), Vector2(Sim.STAMP_BOX.size))
		check_eq(box.get_global_rect(), expected, "where the rules say")
	var lines := app.get_node("Lines") as Control
	check(lines.get_global_rect().end.y <= box.get_global_rect().position.y, "the text ends above the box")
	await click("StampDeny")
	var stamp := node("HeldStamp") as Control
	await _press(DESK_ORIGIN + APP_AT + Vector2(0, -30))
	check_eq(Game.state.stamps, [], "a stamp on the text, away from the box, is not made")
	check(_held() and node("HeldStamp") == stamp, "the stamp stays in hand")
	check_eq(int(stamp.get_meta("shakes", 0)), 1, "and shakes")
	var edge := DESK_ORIGIN + BOX + Vector2(Sim.STAMP_BOX.size.x / 2 + Sim.STAMP_MARK.x / 2 - 4, 0)
	await _press(edge)
	check_eq(Game.state.stamps, [], "a stamp mostly outside the box is not made either")
	check_eq(int(stamp.get_meta("shakes", 0)), 2, "it shakes again")
	await _press(DESK_ORIGIN + BOX + Vector2(4, 2))
	check_eq(Game.state.stamps.size(), 1, "well inside the box, it stamps")
	check(not _held(), "and the stamp goes back")


func test_a_paper_on_top_gets_in_the_way() -> void:
	await _game_with_worker()
	Game.do_action("move_document", {"doc": "id_card", "x": int(BOX.x), "y": int(BOX.y)})
	await frames(1)
	await click("StampApprove")
	await _press(DESK_ORIGIN + BOX)
	check_eq(Game.state.stamps, [], "the ID card on top was not stamped through")


## Each new stamp greys out the ones under it, fainter step by step, until they are no longer
## drawn; only the latest (the verdict) keeps its colour.
func test_older_stamps_fade_away() -> void:
	await _game_with_worker()
	var verdicts := ["deny", "approve", "deny", "deny", "approve"]
	for i in verdicts.size():
		Game.do_action("stamp", {"verdict": verdicts[i], "x": -12 + i * 6, "y": int(BOX.y - APP_AT.y)})
	await frames(1)
	check_eq(Game.state.stamps.size(), 5, "every stamp is kept in the state")
	var app := node("ApplicationDoc") as Control
	check(app.get_node_or_null("StampMark0") == null, "four stamps back: no longer drawn")
	var ink := DeskDocument.STAMP_INK
	var expected := [[1, 3, DeskDocument.OLD_STAMP_ALPHA[2]], [2, 2, DeskDocument.OLD_STAMP_ALPHA[1]], [3, 1, DeskDocument.OLD_STAMP_ALPHA[0]], [4, 0, 1.0]]
	for e in expected:
		var mark := app.get_node_or_null("StampMark%d" % e[0]) as Control
		check(mark != null, "mark %d drawn" % e[0])
		if mark == null:
			continue
		check_eq(mark.get_meta("age"), e[1], "mark %d is %d stamps old" % [e[0], e[1]])
		check(absf(mark.modulate.a - e[2]) < 0.01, "mark %d's fade: %s, want %s" % [e[0], mark.modulate.a, e[2]])
		var colour: Color = ((mark.get_node("Word") as Label).get_theme_color("font_color"))
		if e[1] == 0:
			check_eq(colour, ink["approve"], "the latest keeps its colour")
		else:
			check_eq(colour, DeskDocument.OLD_STAMP_INK, "older ones are grey")
	check(DeskDocument.OLD_STAMP_ALPHA[0] > DeskDocument.OLD_STAMP_ALPHA[1] and DeskDocument.OLD_STAMP_ALPHA[1] > DeskDocument.OLD_STAMP_ALPHA[2], "fainter with age")
