extends "res://tests/_suite.gd"
## The afternoon's missions (임무): read from data/missions.csv, copied into the state when the
## game starts, each on its own place on the village map, their progress kept from day to day.


func test_a_new_game_has_the_missions_with_no_progress() -> void:
	var s := Sim.new_game(1)
	var data := GameData.missions()
	check(not data.is_empty(), "missions.csv has missions")
	check_eq(s.missions.size(), data.size(), "every mission")
	for i in data.size():
		check_eq(s.missions[i], {"id": data[i]["id"], "lot": data[i]["lot"], "work": data[i]["work"], "progress": 0}, "%s copied, not started" % data[i]["id"])


func test_stages() -> void:
	var m := {"id": "well", "lot": 0, "work": 6, "progress": 0}
	check_eq(Sim.mission_stage(m), "open", "no progress yet")
	m["progress"] = 3
	check_eq(Sim.mission_stage(m), "building", "part way")
	m["progress"] = 6
	check_eq(Sim.mission_stage(m), "done", "all the work")
	m["progress"] = 9
	check_eq(Sim.mission_stage(m), "done", "more than enough")


func test_progress_stays_from_day_to_day() -> void:
	var s := Sim.new_game(4)
	s.missions[0]["progress"] = 2
	while s.phase == "intake":
		act(s, "call_next")
		act(s, "wait", {"ticks": s.patience_left})
	act(s, "close_booth")
	act(s, "end_afternoon")
	act(s, "next_day")
	check_eq(s.missions[0]["progress"], 2, "kept into the next day")
	check_eq(reload(s).missions, s.missions, "and in a save")


func test_an_older_save_starts_with_the_new_games_missions() -> void:
	var state := Sim.new_game(1).to_dict()
	state.erase("missions")
	var r := Snapshot.base_state({"format": 18, "state": state})
	check_eq(r["state"].missions, Sim.new_game(1).missions, "the missions of a new game")


func test_a_save_with_a_deleted_mission_is_refused() -> void:
	var s := Sim.new_game(1)
	s.missions.append({"id": "no_such_mission", "lot": 0, "work": 1, "progress": 0})
	check(Snapshot.missing_ids(s).has("missions.csv 'no_such_mission'"), "named: %s" % Snapshot.missing_ids(s))


func test_bad_missions_are_reported() -> void:
	var cases := {
		"id,lot,work\n,0,5\n": "id can't be empty",
		"id,lot,work\na,0,5\na,1,5\n": "appears twice",
		"id,lot,work\na,x,5\n": "lot must be",
		"id,lot,work\na,%d,5\n" % GameData.LOT_COUNT: "lot must be",
		"id,lot,work\na,-1,5\n": "lot must be",
		"id,lot,work\na,0,5\nb,0,5\n": "already has a mission",
		"id,lot,work\na,0,0\n": "work must be",
		"id,lot,work\na,0,x\n": "work must be",
		"id,lot\na,0\n": "missing column 'work'",
	}
	for text in cases:
		var errors: PackedStringArray = GameData.parse_missions(text)["errors"]
		check(errors.size() == 1 and errors[0].contains(cases[text]), "%s -> %s" % [text.c_escape(), errors])
	check_eq(GameData.parse_missions("id,lot,work\n")["missions"], [], "no missions is allowed")
	check_eq(GameData.parse_missions("id,lot,work,note\na,2,7,x\n")["missions"], [{"id": "a", "lot": 2, "work": 7}], "read")
