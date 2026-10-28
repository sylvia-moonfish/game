extends "res://tests/_suite.gd"
## Stamping, picking a reason and handing over: the 판정 결과 table.


func _worker(id: int, eligible: bool, reasons: Array = []) -> Dictionary:
	return {"id": id, "documents": {}, "planned": [], "answer": {"eligible": eligible, "broken": [], "reasons": reasons}}


## A day-1 game whose queue is: qualified #101, then unqualified #102 (이름 불일치, 신분증 만료).
func _game() -> GameState:
	var s := Sim.new_game(1)
	s.queue = [_worker(101, true), _worker(102, false, ["이름 불일치", "신분증 만료"]), _worker(103, true)]
	return s


func test_grade_table() -> void:
	var good := _worker(1, true)
	var bad := _worker(2, false, ["이름 불일치", "신분증 만료"])
	check_eq(Sim.grade(good, "approve", ""), "correct_approval", "approve qualified")
	check_eq(Sim.grade(bad, "approve", ""), "wrong_approval", "approve unqualified")
	check_eq(Sim.grade(bad, "deny", "신분증 만료"), "correct_denial", "deny with one real reason")
	check_eq(Sim.grade(bad, "deny", "출신지 불일치"), "wrong_denial", "deny with a wrong reason")
	check_eq(Sim.grade(bad, "deny", ""), "wrong_denial", "deny unqualified with no reason")
	check_eq(Sim.grade(good, "deny", ""), "wrong_denial", "deny qualified with no reason")
	check_eq(Sim.grade(good, "deny", "이름 불일치"), "wrong_denial", "deny qualified with a reason")


func test_correct_approval() -> void:
	var s := _game()
	var counter := s.counter
	act(s, "stamp", {"verdict": "approve"})
	var r := act(s, "hand_over")
	check_eq(r.get("outcome"), "correct_approval", "outcome")
	check_eq(s.counter, counter - 1, "counter")
	check_eq(s.hired.map(func(w): return w["id"]), [101], "hired")
	check_eq(s.queue[0]["id"], 102, "next worker")
	check_eq([s.stamp, s.reason], ["", ""], "stamp and reason reset")


func test_wrong_approval_tells_why() -> void:
	var s := _game()
	act(s, "stamp", {"verdict": "approve"})
	act(s, "hand_over")
	var counter := s.counter
	var reputation := s.reputation
	act(s, "stamp", {"verdict": "approve"})
	var r := act(s, "hand_over")
	check_eq(r.get("outcome"), "wrong_approval", "outcome")
	check_eq(r.get("reasons"), ["이름 불일치", "신분증 만료"], "reasons the NPC gives")
	check_eq(s.counter, counter - 1, "counter")
	check_eq(s.hired.size(), 1, "not hired")
	check_eq(s.reputation, reputation, "reputation")


func test_denials_keep_the_counter() -> void:
	var s := _game()
	var counter := s.counter
	act(s, "stamp", {"verdict": "deny"})
	check_eq(act(s, "hand_over").get("outcome"), "wrong_denial", "qualified worker denied with no reason")
	act(s, "stamp", {"verdict": "deny"})
	act(s, "set_reason", {"reason": "신분증 만료"})
	check_eq(act(s, "hand_over").get("outcome"), "correct_denial", "denied with a real reason")
	check_eq(s.counter, counter, "counter")
	check_eq(s.hired.size(), 0, "hired")
	check_eq(s.verdicts.map(func(v): return [v["worker"]["id"], v["stamp"], v["reason"], v["outcome"]]),
		[[101, "deny", "", "wrong_denial"], [102, "deny", "신분증 만료", "correct_denial"]], "verdicts")


func test_stamp_and_reason_can_change_before_handing_over() -> void:
	var s := _game()
	s.queue.pop_front()
	act(s, "stamp", {"verdict": "approve"})
	act(s, "stamp", {"verdict": "deny"})
	act(s, "set_reason", {"reason": "출신지 불일치"})
	act(s, "set_reason", {"reason": "이름 불일치"})
	check_eq([s.stamp, s.reason], ["deny", "이름 불일치"], "after changes")
	act(s, "set_reason", {"reason": ""})
	check_eq(s.reason, "", "reason cleared")
	act(s, "set_reason", {"reason": "이름 불일치"})
	act(s, "stamp", {"verdict": "approve"})
	check_eq([s.stamp, s.reason], ["approve", ""], "approve clears the reason")
	act(s, "stamp", {"verdict": "deny"})
	act(s, "set_reason", {"reason": "이름 불일치"})
	check_eq(act(s, "hand_over").get("outcome"), "correct_denial", "final judgement counts")


func test_refusals_change_nothing() -> void:
	var s := _game()
	var before := state_json(s)
	var steps := [
		["hand_over", {}, "hand over without a stamp"],
		["stamp", {"verdict": "maybe"}, "unknown verdict"],
		["set_reason", {"reason": "이름 불일치"}, "reason without a deny stamp"],
	]
	for step in steps:
		var r := act(s, step[0], step[1])
		check_eq(r["ok"], false, step[2])
		check(r.has("error"), step[2] + " has a message")
	check_eq(state_json(s), before, "state")
	act(s, "stamp", {"verdict": "deny"})
	before = state_json(s)
	check_eq(act(s, "set_reason", {"reason": "기분 나쁨"})["ok"], false, "unknown reason")
	check_eq(act(s, "set_reason", {"reason": GameData.NO_REASON})["ok"], false, "사유 없음 is not a reason to pick")
	check_eq(state_json(s), before, "state after bad reasons")


func test_nothing_to_judge_with_an_empty_queue() -> void:
	var s := _game()
	s.queue = []
	for step in [["stamp", {"verdict": "approve"}], ["set_reason", {"reason": ""}], ["hand_over", {}]]:
		check_eq(act(s, step[0], step[1])["ok"], false, "%s with nobody waiting" % step[0])


func test_judging_a_generated_queue() -> void:
	var s := Sim.new_game(1)
	while not s.queue.is_empty():
		var w: Dictionary = s.queue[0]
		if w["answer"]["eligible"]:
			act(s, "stamp", {"verdict": "approve"})
		else:
			act(s, "stamp", {"verdict": "deny"})
			act(s, "set_reason", {"reason": w["answer"]["reasons"][0]})
		var r := act(s, "hand_over")
		check(r.get("outcome", "").begins_with("correct"), "worker %d: %s" % [w["id"], r])
	check_eq(s.hired.size(), GameData.day_row(1)["visitors"] - GameData.day_row(1)["unqualified"], "hired")
