extends "res://tests/_suite.gd"
## Game rules.


func test_new_game_opens_day_one_intake() -> void:
	var s := Sim.new_game(1)
	var row := GameData.day_row(1)
	check_eq(s.day, 1, "day")
	check_eq(s.phase, "intake", "phase")
	check_eq(s.slots, row["slots"], "slots")
	check_eq(s.counter, row["counter"], "counter")
	check_eq(s.visitors, row["visitors"], "visitors")
	check_eq(s.reputation, GameData.balance("reputation_start"), "reputation")


func test_wait_only_moves_ticks() -> void:
	var s := Sim.new_game(1)
	var before := s.to_dict()
	check_eq(act(s, "wait", {"ticks": 5})["ok"], true, "ok")
	check_eq(s.total_ticks, 5, "total_ticks")
	before["total_ticks"] = 5
	check_eq(state_json(s), JSON.stringify(before), "everything else")


func test_refused_actions_change_nothing() -> void:
	var s := Sim.new_game(4)
	var before := state_json(s)
	for step in [["teleport", {}], ["wait", {"ticks": 0}]]:
		var r := act(s, step[0], step[1])
		check_eq(r["ok"], false, "%s ok" % step[0])
		check(r.has("error"), "%s has an error message" % step[0])
	check_eq(state_json(s), before, "state")
