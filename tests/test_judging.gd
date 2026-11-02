extends "res://tests/_suite.gd"
## Stamping, picking a reason and handing over: the 판정 결과 table.


func _worker(id: int, eligible: bool, reasons: Array = []) -> Dictionary:
	return {"id": id, "documents": all_documents(), "planned": [], "patience": 600, "answer": {"eligible": eligible, "broken": broken_for(reasons), "reasons": reasons}}


## A day-1 game whose queue is: qualified #101, then unqualified #102 (이름 불일치, 신분증 만료).
func _game() -> GameState:
	var s := Sim.new_game(1)
	s.queue = [_worker(101, true), _worker(102, false, ["name_mismatch", "id_card_expired"]), _worker(103, true)]
	return s


## Calls the front worker and judges them.
func _judge(s: GameState, verdict: String, reason: String = "") -> Dictionary:
	act(s, "call_next")
	act(s, "stamp", {"verdict": verdict})
	if reason != "":
		point_out_reason(s, reason)
	return act(s, "hand_over")


func test_grade_table() -> void:
	var good := _worker(1, true)
	var bad := _worker(2, false, ["name_mismatch", "id_card_expired"])
	check_eq(Sim.grade(good, "approve", ""), "correct_approval", "approve qualified")
	check_eq(Sim.grade(bad, "approve", ""), "wrong_approval", "approve unqualified")
	check_eq(Sim.grade(bad, "deny", "id_card_expired"), "correct_denial", "deny with one real reason")
	check_eq(Sim.grade(bad, "deny", "origin_mismatch"), "wrong_denial", "deny with a wrong reason")
	check_eq(Sim.grade(bad, "deny", ""), "wrong_denial", "deny unqualified with no reason")
	check_eq(Sim.grade(good, "deny", ""), "wrong_denial", "deny qualified with no reason")
	check_eq(Sim.grade(good, "deny", "name_mismatch"), "wrong_denial", "deny qualified with a reason")


func test_correct_approval() -> void:
	var s := _game()
	var counter := s.counter
	var r := _judge(s, "approve")
	check_eq(r.get("outcome"), "correct_approval", "outcome")
	check_eq(s.counter, counter - 1, "counter")
	check_eq(s.hired.map(func(w): return w["id"]), [101], "hired")
	check_eq(s.queue[0]["id"], 102, "next worker")
	check_eq([s.called, s.stamp, s.findings], [false, "", []], "counter cleared for the next worker")


func test_wrong_approval_tells_why() -> void:
	var s := _game()
	_judge(s, "approve")
	var counter := s.counter
	var reputation := s.reputation
	var r := _judge(s, "approve")
	check_eq(r.get("outcome"), "wrong_approval", "outcome")
	check_eq(r.get("reasons"), ["name_mismatch", "id_card_expired"], "reasons the NPC gives")
	check_eq(s.counter, counter - 1, "counter")
	check_eq(s.hired.size(), 1, "not hired")
	check_eq(s.reputation, reputation, "reputation")


func test_denials_keep_the_counter() -> void:
	var s := _game()
	var counter := s.counter
	check_eq(_judge(s, "deny").get("outcome"), "wrong_denial", "qualified worker denied with no reason")
	check_eq(_judge(s, "deny", "id_card_expired").get("outcome"), "correct_denial", "denied with a real reason")
	check_eq(s.counter, counter, "counter")
	check_eq(s.hired.size(), 0, "hired")
	check_eq(s.verdicts.map(func(v): return [v["worker"]["id"], v["stamp"], v["reason"], v["outcome"]]),
		[[101, "deny", "", "wrong_denial"], [102, "deny", "id_card_expired", "correct_denial"]], "verdicts")


func test_stamp_and_evidence_in_any_order() -> void:
	var s := _game()
	s.queue.pop_front()
	act(s, "call_next")
	check(point_out_reason(s, "id_card_expired"), "evidence found before any stamp")
	act(s, "stamp", {"verdict": "approve"})
	check_eq(s.findings, ["id_card_valid"], "approving leaves the findings")
	check(point_out_reason(s, "name_mismatch"), "more evidence")
	check_eq(s.findings, ["id_card_valid", "same_name"], "in the order found")
	act(s, "stamp", {"verdict": "deny"})
	var r := act(s, "hand_over")
	check_eq(r.get("outcome"), "correct_denial", "final judgement counts")
	check_eq(s.verdicts[-1]["reason"], "id_card_expired", "the first finding gives the reason")


func test_refusals_change_nothing() -> void:
	var s := _game()
	var before := state_json(s)
	check_eq(act(s, "stamp", {"verdict": "approve"})["ok"], false, "stamp before calling the worker")
	check_eq(state_json(s), before, "state")
	act(s, "call_next")
	before = state_json(s)
	var steps := [
		["call_next", {}, "calling a worker who is already at the counter"],
		["hand_over", {}, "hand over without a stamp"],
		["stamp", {"verdict": "maybe"}, "unknown verdict"],
		["point_out", {"a": "application.name", "b": "application.name"}, "the same spot twice"],
		["point_out", {"a": "application.nmae", "b": "id_card.name"}, "no such spot"],
		["point_out", {"a": "id_card.origin", "b": GameData.NOTEBOOK_SPOT}, "the notebook isn't open"],
	]
	for step in steps:
		var r := act(s, step[0], step[1])
		check_eq(r["ok"], false, step[2])
		check(r.has("error"), step[2] + " has a message")
	check_eq(state_json(s), before, "state")
	act(s, "stamp", {"verdict": "deny"})
	before = state_json(s)
	var r := act(s, "point_out", {"a": "application.origin", "b": "id_card.origin"})
	check_eq([r["ok"], r.get("found")], [true, false], "spots that match: nothing found")
	check_eq(state_json(s), before, "state after a pair that matches")


func test_nothing_to_judge_with_an_empty_queue() -> void:
	var s := _game()
	s.queue = []
	for step in [["call_next", {}], ["stamp", {"verdict": "approve"}], ["point_out", {"a": "application.name", "b": "id_card.name"}], ["hand_over", {}]]:
		check_eq(act(s, step[0], step[1])["ok"], false, "%s with nobody waiting" % step[0])


func test_judging_a_generated_queue() -> void:
	var s := Sim.new_game(1)
	var qualified := s.queue.filter(func(w): return w["answer"]["eligible"]).size()
	while not s.queue.is_empty():
		var w: Dictionary = s.queue[0]
		var r: Dictionary
		if w["documents"].size() < GameData.documents().size():
			act(s, "call_next")
			r = act(s, "ask_documents")
			if r["reply"] == "sent_away":
				check_eq(r["outcome"], "correct_denial", "worker %d sent away" % w["id"])
				continue
			r = _judge_called(s, w)
		elif w["answer"]["eligible"]:
			r = _judge(s, "approve")
		else:
			r = _judge(s, "deny", w["answer"]["reasons"][0])
		check(r.get("outcome", "").begins_with("correct"), "worker %d: %s" % [w["id"], r])
	check_eq(s.hired.size(), mini(qualified, s.slots), "hired")


## Judges the worker already at the counter by their answer.
func _judge_called(s: GameState, w: Dictionary) -> Dictionary:
	if w["answer"]["eligible"]:
		act(s, "stamp", {"verdict": "approve"})
	else:
		act(s, "stamp", {"verdict": "deny"})
		point_out_reason(s, w["answer"]["reasons"][0])
	return act(s, "hand_over")
