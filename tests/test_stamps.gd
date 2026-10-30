extends "res://tests/_suite.gd"
## Stamping the application (plan step B5): every mark stays on the paper, the last stamp is
## the verdict, and every worker hands an application in.


func _called(seed_value: int = 1) -> GameState:
	var s := Sim.new_game(seed_value)
	act(s, "call_next")
	return s


func test_marks_pile_up_and_the_last_is_the_verdict() -> void:
	var s := _called()
	act(s, "stamp", {"verdict": "deny", "x": -20, "y": 6})
	act(s, "set_reason", {"reason": "name_mismatch"})
	act(s, "stamp", {"verdict": "approve", "x": 30, "y": -2})
	check_eq(s.reason, "", "approving clears the reason")
	act(s, "stamp", {"verdict": "deny", "x": 10, "y": 12})
	check_eq(s.stamp, "deny", "the verdict is the last stamp")
	check_eq(s.stamps, [
		{"verdict": "deny", "x": -20, "y": 6},
		{"verdict": "approve", "x": 30, "y": -2},
		{"verdict": "deny", "x": 10, "y": 12},
	], "every mark, oldest first")


func test_a_stamp_without_a_place_lands_in_the_middle() -> void:
	var s := _called()
	act(s, "stamp", {"verdict": "approve"})
	check_eq(s.stamps, [{"verdict": "approve", "x": 0, "y": 0}], "centre")


func test_stamps_off_the_paper_are_refused() -> void:
	var s := _called()
	var before := state_json(s)
	var far := Sim.MAX_STAMP_OFFSET + 1
	for args in [{"verdict": "deny", "x": far, "y": 0}, {"verdict": "deny", "x": 0, "y": -far}, {"verdict": "maybe"}]:
		check_eq(act(s, "stamp", args)["ok"], false, "refused: %s" % args)
	check_eq(state_json(s), before, "nothing changed")


func test_marks_go_with_the_application() -> void:
	var s := _called()
	act(s, "stamp", {"verdict": "deny", "x": 5, "y": 5})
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
		check(w["documents"].has(GameData.STAMPED_DOCUMENT), "seed %d: %s" % [seed_value, w["documents"].keys()])
		if w["documents"].size() < GameData.documents().size():
			missing += 1
	check(missing > 0, "documents still go missing (other than the application)")


func test_the_stamped_document_must_be_in_the_data() -> void:
	GameData.load_files()
	check(GameData.documents().any(func(d): return d["id"] == GameData.STAMPED_DOCUMENT), "documents.csv has %s" % GameData.STAMPED_DOCUMENT)
