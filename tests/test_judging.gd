extends "res://tests/_suite.gd"
## Stamping, picking a reason and handing over: the 판정 결과 table.


func _worker(id: int, eligible: bool, reasons: Array = []) -> Dictionary:
	return {"id": id, "documents": {"application": {}}, "planned": [], "patience": 600, "answer": {"eligible": eligible, "broken": [], "reasons": reasons}}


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
		act(s, "stick_reason", {"reason": reason})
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
	check_eq([s.called, s.stamp, s.reason], [false, "", ""], "counter cleared for the next worker")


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


func test_stamp_and_reason_can_change_before_handing_over() -> void:
	var s := _game()
	s.queue.pop_front()
	act(s, "call_next")
	act(s, "stick_reason", {"reason": "origin_mismatch"})
	check_eq(s.reason, "origin_mismatch", "a sticker goes on before any stamp")
	act(s, "stamp", {"verdict": "approve"})
	act(s, "stamp", {"verdict": "deny"})
	check_eq(act(s, "stick_reason", {"reason": "name_mismatch"})["ok"], false, "a second sticker won't stick")
	check_eq(s.reason, "origin_mismatch", "the first one stays")
	act(s, "peel_reason")
	check_eq([s.reason, s.sticker], ["", {}], "peeled off")
	act(s, "stick_reason", {"reason": "name_mismatch"})
	check_eq([s.stamp, s.reason], ["deny", "name_mismatch"], "after changes")
	act(s, "stamp", {"verdict": "approve"})
	check_eq([s.stamp, s.reason], ["approve", "name_mismatch"], "approving leaves the sticker on")
	act(s, "stamp", {"verdict": "deny"})
	check_eq(act(s, "hand_over").get("outcome"), "correct_denial", "final judgement counts")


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
		["peel_reason", {}, "peeling with no sticker on"],
		["move_reason", {"x": 0, "y": 0}, "moving with no sticker on"],
	]
	for step in steps:
		var r := act(s, step[0], step[1])
		check_eq(r["ok"], false, step[2])
		check(r.has("error"), step[2] + " has a message")
	check_eq(state_json(s), before, "state")
	act(s, "stamp", {"verdict": "deny"})
	before = state_json(s)
	check_eq(act(s, "stick_reason", {"reason": "bad_mood"})["ok"], false, "unknown reason")
	check_eq(act(s, "stick_reason", {"reason": Locale.text(GameData.NO_REASON_KEY)})["ok"], false, "사유 없음 is not a reason to pick")
	check_eq(state_json(s), before, "state after bad reasons")


func test_nothing_to_judge_with_an_empty_queue() -> void:
	var s := _game()
	s.queue = []
	for step in [["call_next", {}], ["stamp", {"verdict": "approve"}], ["peel_reason", {}], ["hand_over", {}]]:
		check_eq(act(s, step[0], step[1])["ok"], false, "%s with nobody waiting" % step[0])


func test_judging_a_generated_queue() -> void:
	var s := Sim.new_game(1)
	var qualified := s.queue.filter(func(w): return WorkerGen.qualified(w)).size()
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
		act(s, "stick_reason", {"reason": w["answer"]["reasons"][0]})
	return act(s, "hand_over")
