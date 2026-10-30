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
	point_out_reason(s, "name_mismatch")
	act(s, "stamp", {"verdict": "approve", "x": 14, "y": 30})
	check_eq(s.stamp, "approve", "approved for now")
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


## A mark counts when at least stamp_min_overlap_percent of it lies in the box; a stamp
## short of that is not made and changes nothing.
func test_only_stamps_far_enough_into_the_box_count() -> void:
	var box := Sim.STAMP_BOX
	var middle := box.get_center()
	var need := GameData.balance("stamp_min_overlap_percent")
	# Where the mark's centre goes, and how much of the mark is then in the box (%).
	var cases := [
		[middle, 100.0],
		[Vector2i(box.end.x, middle.y), 50.0],
		[Vector2i(box.position.x, middle.y), 50.0],
		[Vector2i(middle.x, box.end.y), 50.0],
		[Vector2i(box.end.x + 1, middle.y), 100.0 * 23 / 48],
		[Vector2i(box.end.x, box.end.y), 25.0],
		[Vector2i(0, 0), 0.0],
	]
	for c in cases:
		var p: Vector2i = c[0]
		var s := _called()
		var before := state_json(s)
		var made: bool = act(s, "stamp", {"verdict": "deny", "x": p.x, "y": p.y})["ok"]
		check_eq(made, c[1] >= need, "%s%% of the mark in the box at %s (need %d%%)" % [c[1], p, need])
		if not made:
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
	check_eq([s.stamp, s.stamps, s.findings], ["", [], []], "after handing over")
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
