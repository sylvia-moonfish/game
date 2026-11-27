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


func test_the_afternoons_result() -> void:
	var s := _afternoon(4)
	var per := GameData.balance("work_per_worker")
	var a: Dictionary = s.missions[0]
	var b: Dictionary = s.missions[1]
	check_eq(Sim.afternoon_result(s), [], "nobody sent, no work")
	# Sent to the later mission first: the result follows the missions' order, not the sending.
	act(s, "assign", {"worker": _id(s, 0), "mission": b["id"]})
	act(s, "assign", {"worker": _id(s, 1), "mission": a["id"]})
	act(s, "assign", {"worker": _id(s, 2), "mission": a["id"]})
	check(2 * per < a["work"] and per < b["work"], "the data leaves both unfinished after a day (the test needs it)")
	check_eq(Sim.afternoon_result(s), [
		{"mission": a["id"], "added": 2 * per, "progress": 2 * per, "work": a["work"], "built": false},
		{"mission": b["id"], "added": per, "progress": per, "work": b["work"], "built": false},
	], "work_per_worker each, in the missions' order")
	check_eq([a["progress"], b["progress"], s.work_done], [0, 0, []], "asking adds nothing")


func test_the_result_adds_no_more_than_the_work_left() -> void:
	var s := _afternoon(2)
	var m: Dictionary = s.missions[0]
	act(s, "assign", {"worker": _id(s, 0), "mission": m["id"]})
	act(s, "assign", {"worker": _id(s, 1), "mission": m["id"]})
	m["progress"] = m["work"] - 1
	check_eq(Sim.afternoon_result(s), [{"mission": m["id"], "added": 1, "progress": m["work"], "work": m["work"], "built": true}], "one left, one added")


func test_built_only_on_the_day_the_work_finishes_it() -> void:
	var s := _afternoon(2)
	var per := GameData.balance("work_per_worker")
	var m: Dictionary = s.missions[0]
	act(s, "assign", {"worker": _id(s, 0), "mission": m["id"]})
	m["progress"] = m["work"] - per - 1
	check_eq(Sim.afternoon_result(s)[0]["built"], false, "a day short of it")
	m["progress"] = m["work"] - per
	check_eq(Sim.afternoon_result(s)[0]["built"], true, "the day it is finished")
	# A mission built on an earlier day takes nobody, so a crew on one can only be written in.
	m["progress"] = m["work"]
	check_eq(Sim.afternoon_result(s), [{"mission": m["id"], "added": 0, "progress": m["work"], "work": m["work"], "built": false}], "not built again")


func test_the_result_is_what_ending_the_afternoon_does() -> void:
	var s := _afternoon(4)
	var a: Dictionary = s.missions[0]
	var b: Dictionary = s.missions[1]
	act(s, "assign", {"worker": _id(s, 0), "mission": a["id"]})
	act(s, "assign", {"worker": _id(s, 1), "mission": a["id"]})
	act(s, "assign", {"worker": _id(s, 2), "mission": b["id"]})
	b["progress"] = b["work"] - 1
	var untouched: Array = s.missions.slice(2).duplicate(true)
	var result: Array = Sim.afternoon_result(s)
	check_eq(result.size(), 2, "two missions have a crew")
	act(s, "end_afternoon")
	check_eq(result.map(func(r): return Sim.find_mission(s, r["mission"])["progress"]), result.map(func(r): return r["progress"]), "the progress it gave")
	check_eq(s.work_done, result.map(func(r): return {"mission": r["mission"], "added": r["added"]}), "the amounts it gave, noted")
	check_eq(Sim.day_report(s)["work"], result, "and the report's lines are the same")
	check_eq(s.missions.slice(2), untouched, "no other mission moved")


func test_a_new_day_clears_it() -> void:
	var s := _afternoon(1)
	act(s, "assign", {"worker": _id(s, 0), "mission": s.missions[0]["id"]})
	check_eq(reload(s).dispatch, s.dispatch, "kept in a save")
	act(s, "end_afternoon")
	act(s, "next_day")
	check_eq(s.dispatch, [], "a new day, nobody sent")


func test_the_afternoon_ends_with_the_work_done() -> void:
	var s := _afternoon(4)
	var per := GameData.balance("work_per_worker")
	var a: Dictionary = s.missions[0]
	var b: Dictionary = s.missions[1]
	var idle: Dictionary = s.missions[2]
	act(s, "assign", {"worker": _id(s, 0), "mission": a["id"]})
	act(s, "assign", {"worker": _id(s, 1), "mission": a["id"]})
	act(s, "assign", {"worker": _id(s, 2), "mission": b["id"]})
	b["progress"] = b["work"] - 1
	var r := act(s, "end_afternoon")
	check(r["ok"], "ended")
	check_eq(a["progress"], mini(2 * per, a["work"]), "work_per_worker each")
	check_eq(b["progress"], b["work"], "what goes past the work needed is lost")
	check_eq(idle["progress"], 0, "nobody sent, nothing added")
	check_eq(s.work_done, [{"mission": a["id"], "added": mini(2 * per, a["work"])}, {"mission": b["id"], "added": 1}], "noted in the missions' order")
	var work: Array = Sim.day_report(s)["work"]
	check_eq(work.size(), 2, "in the report")
	check_eq([work[0]["built"], work[1]["built"]], [a["progress"] >= a["work"], true], "the one finished today is built")
	check_eq(work[1]["progress"], b["work"], "with where it stands")
	check_eq(reload(s).work_done, s.work_done, "kept in a save")
	act(s, "next_day")
	check_eq(s.work_done, [], "a new day starts without it")
	check_eq(b["progress"], b["work"], "the progress stays")


func test_a_mission_built_before_is_not_built_again() -> void:
	var s := _afternoon(1)
	s.missions[0]["progress"] = s.missions[0]["work"]
	act(s, "end_afternoon")
	check_eq(Sim.day_report(s)["work"], [], "nobody sent anywhere, no work")


func test_the_mission_on_a_place() -> void:
	var s := _afternoon(0)
	for m in s.missions:
		check_eq(Sim.mission_at(s, m["lot"]), m, "%s on its place" % m["id"])
	var taken: Array = s.missions.map(func(m): return m["lot"])
	var bare: Array = range(GameData.LOT_COUNT).filter(func(i): return i not in taken)
	check(not bare.is_empty(), "the map has a place without a mission")
	for i in bare:
		check_eq(Sim.mission_at(s, i), {}, "nothing on place %d" % i)
	check_eq(Sim.mission_at(s, -1), {}, "no such place")


func test_whether_a_mission_takes_workers() -> void:
	var s := _afternoon(1)
	var m: Dictionary = s.missions[0]
	check(Sim.takes_workers(s, m["id"]), "one not started does")
	m["progress"] = m["work"] - 1
	check(Sim.takes_workers(s, m["id"]), "one under way does")
	m["progress"] = m["work"]
	check(not Sim.takes_workers(s, m["id"]), "one that is built does not")
	check(not Sim.takes_workers(s, "no_such"), "nor one that isn't there")
	for other in s.missions:
		check_eq(act(s, "assign", {"worker": _id(s, 0), "mission": other["id"]})["ok"], Sim.takes_workers(s, other["id"]), "assign agrees about %s" % other["id"])


func test_whether_a_worker_is_sent() -> void:
	var s := _afternoon(2)
	check(not Sim.is_sent(s, _id(s, 0)), "waiting at first")
	act(s, "assign", {"worker": _id(s, 0), "mission": s.missions[0]["id"]})
	check(Sim.is_sent(s, _id(s, 0)), "sent")
	check(not Sim.is_sent(s, _id(s, 1)), "the other still waits")
	act(s, "assign", {"worker": _id(s, 0), "mission": s.missions[1]["id"]})
	check(Sim.is_sent(s, _id(s, 0)), "still sent once moved")
	act(s, "unassign", {"worker": _id(s, 0)})
	check(not Sim.is_sent(s, _id(s, 0)), "waiting again once taken off")
	check(not Sim.is_sent(s, 99999), "nobody we know")
