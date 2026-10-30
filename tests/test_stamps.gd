extends "res://tests/_suite.gd"
## Stamping the application (plan step B5): every mark stays on the paper, the last stamp is
## the verdict, and every worker has an application (perhaps forgotten at first).


func _called(seed_value: int = 1) -> GameState:
	var s := Sim.new_game(complete_seed(seed_value))
	act(s, "call_next")
	return s


func test_marks_pile_up_and_the_last_is_the_verdict() -> void:
	var s := _called()
	act(s, "stamp", {"verdict": "deny", "x": -20, "y": 26})
	act(s, "stick_reason", {"reason": "name_mismatch"})
	act(s, "stamp", {"verdict": "approve", "x": 14, "y": 30})
	check_eq(s.reason, "name_mismatch", "approving leaves the reason sticker on")
	act(s, "stamp", {"verdict": "deny", "x": 4, "y": 24})
	check_eq(s.stamp, "deny", "the verdict is the last stamp")
	check_eq(s.stamps, [
		{"verdict": "deny", "x": -20, "y": 26},
		{"verdict": "approve", "x": 14, "y": 30},
		{"verdict": "deny", "x": 4, "y": 24},
	], "every mark, oldest first")


func test_a_stamp_without_a_place_lands_in_the_box() -> void:
	var s := _called()
	act(s, "stamp", {"verdict": "approve"})
	var middle := Sim.STAMP_BOX.get_center()
	check_eq(s.stamps, [{"verdict": "approve", "x": middle.x, "y": middle.y}], "the box's centre")


## A mark counts if it overlaps the box at all, however little; one that misses it is not made.
func test_only_stamps_touching_the_box_count() -> void:
	var box := Sim.STAMP_BOX
	var half := Sim.STAMP_MARK / 2
	var touching := [
		box.get_center(),
		Vector2i(box.position.x - half.x + 1, box.get_center().y),
		Vector2i(box.end.x + half.x - 1, box.get_center().y),
		Vector2i(box.get_center().x, box.position.y - half.y + 1),
		Vector2i(box.end.x + half.x - 1, box.end.y + half.y - 1),
	]
	var missing := [
		Vector2i(box.position.x - half.x, box.get_center().y),
		Vector2i(box.end.x + half.x, box.get_center().y),
		Vector2i(box.get_center().x, box.position.y - half.y),
		Vector2i(0, 0),
		Vector2i(0, -40),
	]
	for p in touching:
		var s := _called()
		check_eq(act(s, "stamp", {"verdict": "deny", "x": p.x, "y": p.y})["ok"], true, "touches the box: %s" % p)
	for p in missing:
		var s := _called()
		var before := state_json(s)
		check_eq(act(s, "stamp", {"verdict": "deny", "x": p.x, "y": p.y})["ok"], false, "misses the box: %s" % p)
		check_eq(state_json(s), before, "nothing changed for %s" % p)


func test_bad_verdicts_are_refused() -> void:
	var s := _called()
	var before := state_json(s)
	check_eq(act(s, "stamp", {"verdict": "maybe"})["ok"], false, "maybe")
	check_eq(state_json(s), before, "nothing changed")


func test_marks_go_with_the_application() -> void:
	var s := _called()
	act(s, "stamp", {"verdict": "deny"})
	act(s, "hand_over")
	check_eq([s.stamp, s.stamps, s.reason], ["", [], ""], "after handing over")
	act(s, "call_next")
	act(s, "stamp", {"verdict": "deny"})
	act(s, "wait", {"ticks": int(s.queue[0]["patience"])})
	check_eq(s.stamps, [], "after the worker leaves")


func test_every_worker_hands_in_an_application() -> void:
	var missing := 0
	for seed_value in 200:
		var s := GameState.create(seed_value)
		var w := WorkerGen.make_worker(s, true)
		check(w["documents"].has(GameData.STAMPED_DOCUMENT) or w["held"].has(GameData.STAMPED_DOCUMENT), "seed %d: %s" % [seed_value, w["documents"].keys()])
		if w["documents"].size() < GameData.documents().size():
			missing += 1
	check(missing > 0, "documents still go missing (other than the application)")


func test_the_stamped_document_must_be_in_the_data() -> void:
	GameData.load_files()
	check(GameData.documents().any(func(d): return d["id"] == GameData.STAMPED_DOCUMENT), "documents.csv has %s" % GameData.STAMPED_DOCUMENT)
