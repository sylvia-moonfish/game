extends "res://tests/ui/_ui_suite.gd"
## Denial reason stickers (plan step B5): drag one from the sheet onto the application, move
## it, peel it off; only one at a time.

const DESK_ORIGIN := Vector2(180, 24)
## Where the test puts the application, on top, in desk pixels.
const APP_AT := Vector2(150, 140)


func _game_with_worker() -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await frames(2)
	await click("CallBell")
	node("Gameplay").finish_animations()
	Game.do_action("move_document", {"doc": "application", "x": int(APP_AT.x), "y": int(APP_AT.y)})
	await frames(1)


## A spot on the application, `offset` from its centre, in game pixels.
func _on_app(offset: Vector2) -> Array:
	var p := DESK_ORIGIN + APP_AT + offset
	return [p.x, p.y]


func _sheet_sticker(reason: String) -> Control:
	return node("StickerSheet").get_node("Sticker" + reason.to_pascal_case()) as Control


func _paper_sticker() -> Control:
	return node("ApplicationDoc").get_node_or_null("ReasonSticker") as Control


func _from_sheet(reason: String, to: Array) -> void:
	var c := _sheet_sticker(reason).get_global_rect().get_center()
	await drag([c.x, c.y], to, 8)
	await frames(1)


func test_the_sheet_is_always_there() -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await frames(2)
	var sheet := node("StickerSheet") as Control
	check(sheet != null and sheet.is_visible_in_tree(), "shown with nobody at the counter")
	check_eq(sheet.get_children().filter(func(c): return c.name.begins_with("Sticker")).size(), GameData.pickable_reasons().size(), "one sticker per reason, but not missing documents (asked for instead)")
	check(Rect2(Vector2.ZERO, Vector2(Sim.DESK_SIZE)).encloses(Rect2(sheet.position, sheet.size)), "on the desk")
	var c := _sheet_sticker("name_mismatch").get_global_rect().get_center()
	await drag([c.x, c.y], [c.x - 200, c.y - 100], 8)
	await frames(1)
	check_eq(Game.state.reason, "", "nothing to stick it on yet")
	check(node("CarriedSticker") == null, "and nothing carried")


func test_stick_move_and_peel() -> void:
	await _game_with_worker()
	await _from_sheet("name_mismatch", _on_app(Vector2(20, -20)))
	check_eq(Game.state.reason, "name_mismatch", "stuck before any stamp")
	check(Vector2(Game.state.sticker["x"], Game.state.sticker["y"]).distance_to(Vector2(20, -20)) <= 1.5, "where it was let go: %s" % Game.state.sticker)
	var stuck := _paper_sticker()
	check(stuck != null and stuck.is_visible_in_tree(), "shown on the application")
	if stuck:
		check(stuck.get_global_rect().get_center().distance_to(Vector2(_on_app(Vector2(20, -20))[0], _on_app(Vector2(20, -20))[1])) <= 1.5, "under the cursor")
	check(node("CarriedSticker") == null, "the dragged copy is gone")

	await _from_sheet("permit_expired", _on_app(Vector2(-30, 10)))
	check_eq(Game.state.reason, "name_mismatch", "a second sticker won't stick")

	var from := _paper_sticker().get_global_rect().get_center()
	await drag([from.x, from.y], _on_app(Vector2(-40, 0)), 8)
	await frames(1)
	check_eq(Game.state.reason, "name_mismatch", "moved, not peeled")
	check(Vector2(Game.state.sticker["x"], Game.state.sticker["y"]).distance_to(Vector2(-40, 0)) <= 1.5, "moved: %s" % Game.state.sticker)
	check(_paper_sticker().visible, "shown again after the move")

	await click("StampApprove")
	await click(_on_app(Vector2(Sim.STAMP_BOX.get_center())))
	check_eq(Game.state.reason, "name_mismatch", "approving leaves it on")

	from = _paper_sticker().get_global_rect().get_center()
	await drag([from.x, from.y], [DESK_ORIGIN.x + 300, DESK_ORIGIN.y + 20], 8)
	await frames(1)
	check_eq([Game.state.reason, Game.state.sticker], ["", {}], "dragged off the paper, it peels off")
	check(_paper_sticker() == null, "gone from the application")

	await _from_sheet("permit_expired", _on_app(Vector2(-30, 10)))
	check_eq(Game.state.reason, "permit_expired", "now another one sticks")


func test_let_go_off_the_paper_goes_back() -> void:
	await _game_with_worker()
	await _from_sheet("name_mismatch", [DESK_ORIGIN.x + 300, DESK_ORIGIN.y + 20])
	check_eq(Game.state.reason, "", "not stuck")
	Game.do_action("move_document", {"doc": "id_card", "x": int(APP_AT.x), "y": int(APP_AT.y)})
	await frames(1)
	await _from_sheet("name_mismatch", _on_app(Vector2.ZERO))
	check_eq(Game.state.reason, "", "a paper on top of the application gets in the way")


func test_stickers_count_only_for_a_denial() -> void:
	await _game_with_worker()
	var w: Dictionary = Game.state.queue[0]
	await _from_sheet("name_mismatch", _on_app(Vector2(0, -20)))
	await click("StampDeny")
	await click(_on_app(Vector2(Sim.STAMP_BOX.get_center())))
	await click("HandOverButton")
	await frames(1)
	var v: Dictionary = Game.state.verdicts[-1]
	check_eq([v["worker"]["id"], v["stamp"], v["reason"]], [w["id"], "deny", "name_mismatch"], "denied with the sticker's reason")
