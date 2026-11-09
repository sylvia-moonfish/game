extends "res://tests/_suite.gd"
## Sending today's staff to the missions in the afternoon (배치): who goes where, moving them,
## taking them off, and the progress they are expected to add.


## Day 1's afternoon with `count` of its workers taken on (as if approved).
func _afternoon(count: int) -> GameState:
	var s := Sim.new_game(4)
	var workers: Array = s.queue.slice(0, count)
	while s.phase == "intake":
		act(s, "call_next")
		act(s, "wait", {"ticks": s.patience_left})
	s.hired = workers
	act(s, "close_booth")
	return s


func _id(s: GameState, i: int) -> int:
	return s.hired[i]["id"]


func test_sending_and_moving_a_worker() -> void:
	var s := _afternoon(2)
	var a: String = s.missions[0]["id"]
	var b: String = s.missions[1]["id"]
	check(act(s, "assign", {"worker": _id(s, 0), "mission": a})["ok"], "sent")
	check_eq(s.dispatch, [{"worker": _id(s, 0), "mission": a}], "recorded")
	act(s, "assign", {"worker": _id(s, 1), "mission": a})
	check_eq(Sim.crew(s, a), [_id(s, 0), _id(s, 1)], "both there, in the order sent")
	act(s, "assign", {"worker": _id(s, 0), "mission": b})
	check_eq([Sim.crew(s, a), Sim.crew(s, b)], [[_id(s, 1)], [_id(s, 0)]], "moved, not doubled")
	check(act(s, "unassign", {"worker": _id(s, 0)})["ok"], "taken off")
	check_eq(s.dispatch, [{"worker": _id(s, 1), "mission": a}], "waiting again")


func test_refusals_change_nothing() -> void:
	var s := _afternoon(1)
	var m: String = s.missions[0]["id"]
	var before := state_json(s)
	for step in [
		["assign", {"worker": 99999, "mission": m}, "isn't on today's staff"],
		["assign", {"worker": _id(s, 0), "mission": "no_such"}, "no mission"],
		["unassign", {"worker": _id(s, 0)}, "isn't sent"],
	]:
		var r := act(s, step[0], step[1])
		check(not r["ok"] and str(r["error"]).contains(step[2]), "%s refused: %s" % [step[0], r.get("error", "")])
	s.missions[0]["progress"] = s.missions[0]["work"]
	before = state_json(s)
	check(not act(s, "assign", {"worker": _id(s, 0), "mission": m})["ok"], "a built mission takes nobody")
	check_eq(state_json(s), before, "nothing changed")


func test_only_in_the_afternoon() -> void:
	var s := Sim.new_game(4)
	check(not act(s, "assign", {"worker": 1, "mission": s.missions[0]["id"]})["ok"], "not in the morning")
	s = _afternoon(1)
	act(s, "assign", {"worker": _id(s, 0), "mission": s.missions[0]["id"]})
	act(s, "end_afternoon")
	check(not act(s, "unassign", {"worker": _id(s, 0)})["ok"], "not after the afternoon")


func test_expected_progress() -> void:
	var s := _afternoon(3)
	var m: Dictionary = s.missions[0]
	var per := GameData.balance("work_per_worker")
	check_eq(Sim.expected_progress(s, m["id"]), 0, "nobody sent")
	act(s, "assign", {"worker": _id(s, 0), "mission": m["id"]})
	act(s, "assign", {"worker": _id(s, 1), "mission": m["id"]})
	check_eq(Sim.expected_progress(s, m["id"]), mini(2 * per, m["work"]), "work_per_worker each")
	m["progress"] = m["work"] - 1
	check_eq(Sim.expected_progress(s, m["id"]), 1, "no more than the work left")
	check_eq(m["progress"], m["work"] - 1, "sending adds nothing yet")


func test_a_new_day_clears_it() -> void:
	var s := _afternoon(1)
	act(s, "assign", {"worker": _id(s, 0), "mission": s.missions[0]["id"]})
	check_eq(reload(s).dispatch, s.dispatch, "kept in a save")
	act(s, "end_afternoon")
	act(s, "next_day")
	check_eq(s.dispatch, [], "a new day, nobody sent")
