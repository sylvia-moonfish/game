extends "res://tests/ui/_ui_suite.gd"
## The stamp tray (plan step B5): pick up a stamp, stamp the application where you click,
## pick a denial reason, hand over.

const DESK_ORIGIN := Vector2(180, 24)
## Where the test puts the application, on top, in desk pixels.
const APP_AT := Vector2(150, 150)


func _game_with_worker() -> void:
	await App.start_new_game(1)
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
	await App.start_new_game(1)
	await expect_screen("gameplay")
	await frames(2)
	check((node("StampDeny") as Button).disabled, "nobody at the counter")
	check((node("HandOverButton") as Button).disabled, "nothing to hand over")
	check(not (node("ReasonList") as Control).visible, "no reasons")


func test_stamping_and_picking_a_reason() -> void:
	await _game_with_worker()
	await click("StampDeny")
	check(_held(), "the deny stamp is in hand")
	var spot := DESK_ORIGIN + APP_AT + Vector2(-15, 4)
	await _press(spot)
	check_eq(Game.state.stamp, "deny", "stamped deny")
	check_eq(Game.state.stamps.size(), 1, "one mark")
	var mark: Dictionary = Game.state.stamps[0]
	check(Vector2(mark["x"], mark["y"]).distance_to(Vector2(-15, 4)) <= 1.5, "where it was clicked: %s" % mark)
	check(not _held(), "the stamp goes back after stamping")
	var app := node("ApplicationDoc") as Control
	var drawn := app.get_node_or_null("StampMark0") as Control
	check(drawn != null and drawn.is_visible_in_tree(), "the mark is drawn on the application")
	if drawn:
		check(drawn.get_global_rect().get_center().distance_to(spot) <= 1.5, "under the click: %s" % drawn.get_global_rect())
	check((node("ReasonList") as Control).visible, "reasons open for a denial")
	check(not (node("HandOverButton") as Button).disabled, "it can be handed over")

	await click("ReasonNameMismatch")
	check_eq(Game.state.reason, "name_mismatch", "reason picked")
	check((node("ReasonNameMismatch") as Button).button_pressed, "and shown picked")
	await click("ReasonIdCardExpired")
	check_eq(Game.state.reason, "id_card_expired", "another reason replaces it")
	await click("ReasonIdCardExpired")
	check_eq(Game.state.reason, "", "the same one again clears it (사유 없음)")
	await click("ReasonOriginMismatch")

	await click("StampApprove")
	await _press(DESK_ORIGIN + APP_AT + Vector2(20, -2))
	check_eq(Game.state.stamp, "approve", "the last stamp is the verdict")
	check_eq(Game.state.stamps.size(), 2, "the first mark stays")
	check(app.get_node_or_null("StampMark1") != null, "both marks drawn")
	check_eq(Game.state.reason, "", "approving clears the reason")
	check(not (node("ReasonList") as Control).visible, "reasons close")


func test_a_held_stamp_can_be_put_back() -> void:
	await _game_with_worker()
	await click("StampDeny")
	await _press(DESK_ORIGIN + Vector2(300, 290))
	check(not _held(), "a click off the application puts it back")
	check_eq(Game.state.stamps, [], "and stamps nothing")
	await click("StampApprove")
	await _right_click(DESK_ORIGIN + APP_AT)
	check(not _held(), "a right click puts it back")
	check_eq(Game.state.stamps, [], "without stamping")
	await click("StampApprove")
	await click("StampApprove")
	check(not _held(), "picking the held stamp again puts it back")
	await click("StampApprove")
	await click("StampDeny")
	check(_held(), "picking the other stamp swaps them")
	await _press(DESK_ORIGIN + APP_AT)
	check_eq(Game.state.stamp, "deny", "the swapped-in stamp is used")


func test_a_paper_on_top_gets_in_the_way() -> void:
	await _game_with_worker()
	Game.do_action("move_document", {"doc": "id_card", "x": int(APP_AT.x), "y": int(APP_AT.y)})
	await frames(1)
	await click("StampApprove")
	await _press(DESK_ORIGIN + APP_AT)
	check_eq(Game.state.stamps, [], "the ID card on top was not stamped through")


func test_handing_over_moves_on() -> void:
	await _game_with_worker()
	var first: int = Game.state.queue[0]["id"]
	await click("StampApprove")
	await _press(DESK_ORIGIN + APP_AT)
	await click("HandOverButton")
	await frames(1)
	check(Game.state.queue.is_empty() or Game.state.queue[0]["id"] != first, "the next worker is up")
	check_eq([Game.state.called, Game.state.stamps], [false, []], "the counter is clear")
	check(node("ApplicationDoc") == null, "the papers are gone")
