extends "res://tests/_suite.gd"
## The 하루 끝 알림 data: the day's wrong denials, the slots filled and the reputation change.


func _worker(id: int, name: String, reasons: Array, patience: int = 600) -> Dictionary:
	var docs := {"application": {"name": name, "origin": "벨모어"}, "id_card": {"name": name}}
	return {"id": id, "documents": docs, "planned": [], "patience": patience, "answer": {"eligible": reasons.is_empty(), "broken": [], "reasons": reasons}}


## Day 1 at reputation -4 with a queue of five workers.
func _game() -> GameState:
	var s := Sim.new_game(1)
	s.reputation = -4
	s.reputation_at_start = -4
	s.slots = 6
	s.counter = 8
	s.queue = [
		_worker(101, "아렌 벨", []),
		_worker(102, "미라 토", ["신분증 만료"]),
		_worker(103, "로안 키", []),
		_worker(104, "세나 우", ["이름 불일치", "허가증 만료"]),
		_worker(105, "다인 호", ["출신지 불일치"], 50),
	]
	return s


func _judge(s: GameState, verdict: String, reason: String = "") -> void:
	act(s, "call_next")
	act(s, "stamp", {"verdict": verdict})
	if reason != "":
		act(s, "set_reason", {"reason": reason})
	act(s, "hand_over")


func test_report_lists_every_wrong_denial() -> void:
	var s := _game()
	_judge(s, "approve")                       # 101 correct approval
	_judge(s, "deny", "이름 불일치")            # 102 wrong reason
	_judge(s, "deny")                          # 103 qualified, no reason
	_judge(s, "deny", "허가증 만료")            # 104 correct denial
	act(s, "call_next")
	act(s, "stamp", {"verdict": "deny"})
	act(s, "set_reason", {"reason": "출신지 불일치"})
	act(s, "wait", {"ticks": 50})               # 105 leaves before handing over
	check_eq(s.phase, "intake_over", "day over")
	var r := Sim.day_report(s)
	check_eq(r["day"], 1, "day")
	check_eq(r["hired"], 1, "slots filled")
	var rows: Array = r["wrong_denials"]
	check_eq(rows.map(func(x): return x["id"]), [102, 103, 105], "in the order they happened")
	check_eq(rows[0], {"id": 102, "name": "미라 토", "kind": "wrong_reason", "reason": "이름 불일치", "eligible": false, "reasons": ["신분증 만료"]}, "wrong reason")
	check_eq(rows[1], {"id": 103, "name": "로안 키", "kind": "no_reason", "reason": "", "eligible": true, "reasons": []}, "qualified worker denied")
	check_eq(rows[2], {"id": 105, "name": "다인 호", "kind": "left", "reason": "", "eligible": false, "reasons": ["출신지 불일치"]}, "left, even with a right reason picked")


func test_report_shows_the_reputation_change() -> void:
	var s := _game()
	_judge(s, "deny")
	var drop := GameData.balance("reputation_wrong_denial")
	var r := Sim.day_report(s)
	check_eq([r["reputation_before"], r["reputation_after"]], [-4, -4 - drop], "during the day")


func test_a_clean_day_reports_the_recovery() -> void:
	var s := _game()
	s.queue = s.queue.slice(0, 2)
	_judge(s, "approve")
	_judge(s, "deny", "신분증 만료")
	var r := Sim.day_report(s)
	check_eq(r["wrong_denials"], [], "no wrong denials")
	check_eq([r["reputation_before"], r["reputation_after"]], [-4, -4 + GameData.balance("reputation_daily_recovery")], "recovered")


func test_start_day_records_the_reputation() -> void:
	var s := Sim.new_game(2)
	check_eq(s.reputation_at_start, s.reputation, "new game")
	s.reputation = -9
	Sim.start_day(s)
	check_eq(s.reputation_at_start, -9, "next start")


func test_name_falls_back_when_documents_are_missing() -> void:
	var w := _worker(7, "아렌 벨", [])
	w["documents"].erase("application")
	check_eq(Sim.worker_name(w), "아렌 벨", "from the ID card")
	w["documents"].erase("id_card")
	check_eq(Sim.worker_name(w), "#7", "no name anywhere")


func test_scenario_reputation_counts_as_the_start() -> void:
	var r := Snapshot.base_state({"format": 6, "seed": 1, "state": {"reputation": -6}})
	check_eq((r["state"] as GameState).reputation_at_start, -6, "old file")
	r = Snapshot.base_state({"seed": 1, "state": {"reputation": -6, "reputation_at_start": -3}})
	check_eq((r["state"] as GameState).reputation_at_start, -3, "given explicitly")
