extends "res://tests/_suite.gd"
## Game rules.


func test_new_game_opens_day_one_intake() -> void:
	var s := Sim.new_game(1)
	var row := GameData.day_row(1)
	check_eq(s.day, 1, "day")
	check_eq(s.phase, "intake", "phase")
	check_eq(s.slots, row["slots"], "slots")
	check_eq(s.counter, row["counter"], "counter")
	check(s.visitors >= row["visitors_min"] and s.visitors <= row["visitors_max"], "visitors %d in range" % s.visitors)
	check_eq(s.queue.size(), s.visitors, "queue")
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


func test_rolled_visitors_stay_in_range_and_fill_the_slots() -> void:
	var row := {"slots": 6, "visitors_min": 6, "visitors_max": 14, "unqualified_min": 0, "unqualified_max": 5}
	var seen_visitors := {}
	var seen_unqualified := {}
	for seed_value in 300:
		var s := GameState.create(seed_value)
		var c := Sim.roll_visitors(s, row)
		var label := "seed %d: %s" % [seed_value, c]
		check(c["unqualified"] >= 0 and c["unqualified"] <= 5, label + " unqualified in range")
		check(c["visitors"] >= 6 and c["visitors"] <= 14, label + " visitors in range")
		check(c["visitors"] - c["unqualified"] >= 6, label + " enough qualified for the slots")
		seen_visitors[c["visitors"]] = true
		seen_unqualified[c["unqualified"]] = true
	check(seen_visitors.has(6) and seen_visitors.has(14), "both ends of visitors seen: %s" % [seen_visitors.keys()])
	check_eq(seen_unqualified.size(), 6, "every unqualified count seen")


func test_fixed_ranges_give_fixed_counts() -> void:
	var row := {"slots": 6, "visitors_min": 9, "visitors_max": 9, "unqualified_min": 3, "unqualified_max": 3}
	check_eq(Sim.roll_visitors(GameState.create(4), row), {"visitors": 9, "unqualified": 3}, "counts")
