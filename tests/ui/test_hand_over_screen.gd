extends "res://tests/ui/_ui_suite.gd"
## Handing over by hand (plan step B6): the officer's arm comes out only for an approved
## application, its hand takes one let go near it; a denied one goes on the booth.

const DESK_ORIGIN := Vector2(180, 24)
const Gameplay := preload("res://scenes/gameplay.gd")
## Where the test puts the application, in desk pixels, and where it grabs it.
const APP_AT := Vector2(150, 100)
## The hand's middle with the arm out, and spots in the corner: by the hand, and far from it.
const HAND := Gameplay.OFFICER_HAND_AT
const CORNER_FAR := Vector2(445, 205)


func _game(stamp: String) -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await frames(2)
	await click("CallBell")
	node("Gameplay").finish_animations()
	Game.do_action("move_document", {"doc": "application", "x": int(APP_AT.x), "y": int(APP_AT.y)})
	if stamp != "":
		Game.do_action("stamp", {"verdict": stamp})
	await frames(1)


## Moves the mouse there, in desk pixels, with the button held, and gives the arm time.
func _move(desk: Vector2) -> void:
	InputSim.mouse_move(tree, DESK_ORIGIN + desk, MOUSE_BUTTON_MASK_LEFT)
	await frames(1)
	await tree.create_timer(Gameplay.ARM_TIME + 0.05).timeout


## Presses at `from` and moves to `desk`, still holding.
func _hold(from: Vector2, desk: Vector2) -> void:
	InputSim.mouse_move(tree, DESK_ORIGIN + from, 0)
	await frames(1)
	InputSim.mouse_button(tree, DESK_ORIGIN + from, MOUSE_BUTTON_LEFT, true)
	await frames(1)
	await _move(desk)


## Presses on the application's top and moves there, still holding.
func _hold_at(desk: Vector2) -> void:
	await _hold(APP_AT + Vector2(0, -40), desk)


func _let_go(desk: Vector2) -> void:
	InputSim.mouse_button(tree, DESK_ORIGIN + desk, MOUSE_BUTTON_LEFT, false)
	await frames(2)


func _arm_shown() -> bool:
	var arm := node("OfficerArm") as Control
	return arm != null and arm.visible and arm.position.distance_to(HAND) < 2.0


func test_no_arm_without_an_approval() -> void:
	for stamp in ["", "deny"]:
		await _game(stamp)
		await _hold_at(HAND)
		check(not _arm_shown(), "no arm for a stamp of '%s'" % stamp)
		await _let_go(HAND)
		check(Game.state.called, "nothing was handed over")


func test_no_arm_for_other_papers() -> void:
	await _game("approve")
	Game.do_action("move_document", {"doc": "id_card", "x": 100, "y": 200})
	await frames(1)
	await _hold(Vector2(100, 200), HAND)
	check(not _arm_shown(), "the ID card brings no arm")
	await _let_go(HAND)
	check(Game.state.called, "and is not taken")


func test_the_arm_comes_and_goes() -> void:
	await _game("approve")
	await _hold_at(Vector2(200, 120))
	check(not _arm_shown(), "not out away from the corner")
	await _move(CORNER_FAR)
	check(_arm_shown(), "out in the corner")
	await _move(Vector2(200, 120))
	check(not _arm_shown(), "back when the paper moves away")
	await _let_go(Vector2(200, 120))
	check(Game.state.called, "nothing handed over")


func test_let_go_far_from_the_hand_stays_on_the_desk() -> void:
	await _game("approve")
	await _hold_at(CORNER_FAR)
	await _let_go(CORNER_FAR)
	check(Game.state.called, "not taken")
	await tree.create_timer(Gameplay.ARM_TIME + 0.05).timeout
	check(not _arm_shown(), "the arm goes back")


func test_the_hand_snaps_and_takes_it() -> void:
	await _game("approve")
	# Held by its top, so the paper's centre is 40 below the cursor: off the hand, but near.
	var near := HAND + Vector2(40, -15)
	await _hold_at(near)
	check(_arm_shown(), "the arm is out")
	var paper := node("ApplicationDoc") as Control
	check_eq(Vector2((paper.get_global_rect().get_center() - DESK_ORIGIN).floor()), HAND, "the paper snaps onto the hand")
	var reasons: Array = Game.state.queue[0]["answer"]["reasons"]
	var eligible: bool = Game.state.queue[0]["answer"]["eligible"]
	await _let_go(near)
	check(not Game.state.called, "taken: the worker is done")
	check(node("ApplicationDoc") == null and node("IdCardDoc") == null, "all the papers are gone")
	check_eq(Game.state.verdicts[-1]["stamp"], "approve", "graded")
	var line := (node("FeedbackLine") as Label).text
	if eligible:
		check(line.contains(Locale.text("reply.approved_ok")), "the officer confirms: %s" % line)
	else:
		for r in reasons:
			check(line.contains(GameData.reason_name(r)), "the officer says why: %s" % line)
	await tree.create_timer(Gameplay.ARM_TIME + 0.1).timeout
	check(not _arm_shown(), "the arm leaves with it")
	check(node("OfficerPaper") == null, "and the paper in its hand is gone")


func test_a_denied_application_goes_on_the_booth() -> void:
	await _game("deny")
	var booth := Vector2(-90, 150)
	await _hold_at(booth)
	await _let_go(booth)
	check(not Game.state.called, "given back")
	check_eq(Game.state.verdicts[-1]["stamp"], "deny", "graded")
	check(node("ApplicationDoc") == null, "the papers are gone")
	check((node("FeedbackLine") as Label).text.contains(Locale.text("reply.denied")), "the worker answers")


func test_a_denied_application_shrinks_over_the_booth() -> void:
	await _game("deny")
	await _hold_at(Vector2(100, 150))
	var small := node("BoothPaper") as Control
	var paper := node("ApplicationDoc") as Control
	check((node("BoothHint") as Control).visible, "the booth shows it can go there")
	check(not small.visible and paper.modulate.a == 1.0, "on the desk: full size")
	await _move(Vector2(-90, 150))
	check(small.visible, "over the booth: small")
	check(small.size.x < paper.size.x / 2, "the size of what the worker holds: %s" % small.size)
	check_eq(paper.modulate.a, 0.0, "the full paper is not shown")
	check(small.get_global_rect().has_point(DESK_ORIGIN + Vector2(-90, 150)), "under the cursor")
	check((node("DeskDocs") as Control).clip_contents, "the desk keeps cutting off its papers")
	await _move(Vector2(100, 150))
	check(not small.visible and paper.modulate.a == 1.0, "back on the desk: full size again")
	await _move(Vector2(-90, 150))
	await _let_go(Vector2(-90, 150))
	check(not Game.state.called, "given back")
	check(not small.visible and not (node("BoothHint") as Control).visible, "nothing left behind")


func test_let_go_past_the_desk_edge_needs_the_cursor_there() -> void:
	await _game("deny")
	await _hold(APP_AT + Vector2(70, -40), Vector2(20, 150))
	await _let_go(Vector2(20, 150))
	check(Game.state.called, "the cursor stayed on the desk, so it stays too")


func test_let_go_on_the_desk_a_denied_application_stays() -> void:
	await _game("deny")
	await _hold_at(Vector2(120, 150))
	await _let_go(Vector2(120, 150))
	check(Game.state.called, "still on the desk")
	check(not (node("BoothHint") as Control).visible, "the frame goes")


func test_anything_else_stays_off_the_booth() -> void:
	for stamp in ["", "approve"]:
		await _game(stamp)
		var booth := Vector2(-90, 150)
		await _hold_at(booth)
		var paper := node("ApplicationDoc") as Control
		await _let_go(booth)
		check(Game.state.called, "'%s' is not given back" % stamp)
		check(is_instance_valid(paper) and int(paper.get_meta("shakes", 0)) == 1, "it shakes")
		await tree.create_timer(0.4).timeout
