extends "res://tests/_suite.gd"
## The 하루 끝 알림 data: the day's work in numbers, the new staff and the reputation change.


func _worker(id: int, given: String, family: String, reasons: Array, patience: int = 600) -> Dictionary:
	var name := {"given": given, "family": family}
	var docs := {"application": {"name": name, "origin": "philonia"}, "id_card": {"name": name.duplicate()}, "permit": {}}
	return {"id": id, "documents": docs, "planned": [], "patience": patience, "answer": {"eligible": reasons.is_empty(), "broken": broken_for(reasons), "reasons": reasons}}


## Day 1 at reputation -4 with a queue of five workers.
func _game() -> GameState:
	var s := Sim.new_game(1)
	s.reputation = -4
	s.reputation_at_start = -4
	s.slots = 6
	s.counter = 8
	s.queue = [
		_worker(101, "aren", "ben", []),
		_worker(102, "mira", "so", ["id_card_expired"]),
		_worker(103, "owen", "kas", []),
		_worker(104, "sera", "mei", ["name_mismatch", "permit_expired"]),
		_worker(105, "danil", "bran", ["origin_mismatch"], 50),
	]
	return s


func _judge(s: GameState, verdict: String, reason: String = "") -> void:
	act(s, "call_next")
	act(s, "stamp", {"verdict": verdict})
	if reason != "":
		point_out_reason(s, reason)
	act(s, "hand_over")


func test_report_counts_the_days_work() -> void:
	var s := _game()
	_judge(s, "approve")                       # 101 correct approval
	_judge(s, "deny", "name_mismatch")            # 102 nothing to find: a denial with no reason
	_judge(s, "deny")                          # 103 qualified, no reason
	_judge(s, "deny", "permit_expired")            # 104 correct denial
	act(s, "call_next")
	act(s, "stamp", {"verdict": "deny"})
	point_out_reason(s, "origin_mismatch")
	act(s, "wait", {"ticks": 50})               # 105 leaves before handing over
	check_eq(s.phase, "intake_over", "day over")
	var r := Sim.day_report(s)
	check_eq(r["day"], 1, "day")
	check_eq(r["served"], 5, "everyone called")
	check_eq([r["approved_right"], r["approved_wrong"]], [1, 0], "approvals")
	check_eq([r["denied_right"], r["denied_wrong"]], [1, 2], "denials")
	check_eq(r["left"], 1, "left, even with a right reason picked")
	check_eq([r["hired"], r["hired_names"]], [1, ["아렌 벤"]], "the new staff, by name")


func test_a_wrong_approval_counts_and_hires_nobody() -> void:
	var s := _game()
	s.queue = [s.queue[1]]
	_judge(s, "approve")
	var r := Sim.day_report(s)
	check_eq([r["approved_right"], r["approved_wrong"], r["hired"], r["hired_names"]], [0, 1, 0, []], "wrong approval")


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
	_judge(s, "deny", "id_card_expired")
	var r := Sim.day_report(s)
	check_eq(r["denied_wrong"], 0, "no wrong denials")
	check_eq([r["reputation_before"], r["reputation_after"]], [-4, -4 + GameData.balance("reputation_daily_recovery")], "recovered")


func test_start_day_records_the_reputation() -> void:
	var s := Sim.new_game(2)
	check_eq(s.reputation_at_start, s.reputation, "new game")
	s.reputation = -9
	Sim.start_day(s)
	check_eq(s.reputation_at_start, -9, "next start")


func test_name_falls_back_when_documents_are_missing() -> void:
	var w := _worker(7, "aren", "ben", [])
	w["documents"].erase("application")
	check_eq(Sim.worker_name(w), "아렌 벤", "from the ID card, read from names.csv")
	w["documents"].erase("id_card")
	check_eq(Sim.worker_name(w), "#7", "no name anywhere")


func test_scenario_reputation_counts_as_the_start() -> void:
	var r := Snapshot.base_state({"seed": 1, "state": {"reputation": -6}})
	check_eq((r["state"] as GameState).reputation_at_start, -6, "only the reputation given")
	r = Snapshot.base_state({"seed": 1, "state": {"reputation": -6, "reputation_at_start": -3}})
	check_eq((r["state"] as GameState).reputation_at_start, -3, "given explicitly")
