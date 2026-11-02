extends "res://tests/_suite.gd"
## Moving on to the next day (하루 넘기기): morning intake -> 하루 끝 알림 -> next morning.


## Judges every worker in the queue through actions. "right" judges correctly (asking for
## missing documents first); "deny_all" denies everyone with no reason (all wrong denials).
func _play_day(s: GameState, how: String) -> void:
	while s.phase == "intake":
		var w: Dictionary = s.queue[0]
		act(s, "call_next")
		fetch_application(s)
		if how == "right" and w["documents"].size() < GameData.documents().size():
			if act(s, "ask_documents")["reply"] == "sent_away":
				continue
		if how == "deny_all" or not w["answer"]["eligible"]:
			act(s, "stamp", {"verdict": "deny"})
			if how == "right":
				point_out_reason(s, w["answer"]["reasons"][0])
		else:
			act(s, "stamp", {"verdict": "approve"})
		act(s, "hand_over")


func _copy(s: GameState) -> GameState:
	var c := GameState.new()
	c.apply_dict(s.to_dict())
	return c


func _qualified(s: GameState) -> int:
	return s.queue.filter(func(w): return w["answer"]["eligible"]).size()


func test_refused_during_the_intake() -> void:
	var s := Sim.new_game(1)
	var before := state_json(s)
	var r := act(s, "next_day")
	check_eq(r["ok"], false, "refused")
	check(r.has("error"), "has a message")
	check_eq(state_json(s), before, "state")


func test_opens_the_next_morning() -> void:
	var s := Sim.new_game(1)
	_play_day(s, "right")
	check_eq(s.phase, "intake_over", "day 1 over")
	var next_id := s.next_id
	var r := act(s, "next_day")
	check_eq([r["ok"], r.get("day")], [true, 2], "result")
	check_eq([s.day, s.phase], [2, "intake"], "day 2 morning")
	var row := GameData.day_row(2)
	check_eq([s.slots, s.counter], [row["slots"], row["counter"]], "slots and counter reset")
	check_eq([s.hired, s.verdicts, s.end_reasons, s.unseen], [[], [], [], 0], "day 1 records cleared")
	check_eq([s.called, s.stamp, s.findings], [false, "", []], "counter clear")
	check_eq(s.reputation_at_start, s.reputation, "reputation at start")
	check_eq(s.queue.size(), s.visitors, "queue")
	check_eq(s.queue[0]["id"], next_id, "worker ids carry on")
	check_eq(act(s, "next_day")["ok"], false, "can't skip day 2's intake")


func test_documents_are_dated_for_the_new_day() -> void:
	var s := Sim.new_game(4)
	for _day in 3:
		_play_day(s, "right")
		act(s, "next_day")
	check_eq(s.day, 4, "day 4")
	for w in s.queue:
		var all: Dictionary = w["documents"].duplicate()
		all.merge(w["held"])
		var again := Inspection.evaluate(all, s.day)
		check_eq(w["answer"]["eligible"], again["eligible"], "worker %d judged against day 4" % w["id"])


func test_low_reputation_takes_effect_the_next_day() -> void:
	var s := Sim.new_game(6)
	_play_day(s, "deny_all")
	check_eq(s.reputation, GameData.balance("reputation_min"), "a day of wrong denials hits the floor")
	var fine := _copy(s)
	fine.reputation = GameData.balance("reputation_start")
	act(s, "next_day")
	act(fine, "next_day")
	var lost := Sim.lost_visitors(GameData.balance("reputation_min"))
	check(lost > 0, "the floor costs workers")
	check_eq(_qualified(s), _qualified(fine) - lost, "fewer qualified workers")
	check_eq(s.visitors - _qualified(s), fine.visitors - _qualified(fine), "same unqualified")


func test_days_never_run_out() -> void:
	var s := Sim.new_game(2)
	for _day in 12:
		_play_day(s, "right")
		check_eq(act(s, "next_day")["ok"], true, "day %d -> %d" % [s.day - 1, s.day])
	check_eq(s.day, 13, "day 13")
	check_eq(s.phase, "intake", "phase")


func test_several_days_replay_exactly() -> void:
	var runs: Array = []
	for _run in 2:
		var s := Sim.new_game(9)
		_play_day(s, "deny_all")
		act(s, "next_day")
		_play_day(s, "right")
		act(s, "next_day")
		act(s, "call_next")
		act(s, "wait", {"ticks": 123})
		runs.append(state_json(s))
	check_eq(runs[0], runs[1], "state after 3 days")
