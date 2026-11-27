extends "res://tests/_suite.gd"
## The scenarios the afternoon screen tests start from: each still gives the moment its name
## promises, so a change to the data or the rules that shifts one fails here, by name.


func _read(scenario: String) -> Dictionary:
	var read := Snapshot.read(Snapshot.resolve_scenario(scenario))
	check(read["ok"], "%s can be read: %s" % [scenario, read.get("error", "")])
	return read.get("snapshot", {})


## The state `scenario` gives: its start, then its actions.
func _load(scenario: String) -> GameState:
	var snap := _read(scenario)
	var built := Snapshot.base_state(snap)
	check(built["ok"], "%s loads: %s" % [scenario, built.get("error", "")])
	if not built["ok"]:
		return Sim.new_game(1)
	for a in snap.get("actions", []):
		var r := act(built["state"], a["type"], a.get("args", {}))
		check(r["ok"], "%s: action %s failed: %s" % [scenario, a, r.get("error")])
	return built["state"]


func _stages(s: GameState) -> Array:
	return s.missions.map(func(m): return Sim.mission_stage(m))


func test_three_staff() -> void:
	var s := _load("day1_afternoon_three_staff")
	check_eq(s.phase, "afternoon", "the afternoon")
	check_eq(s.hired.size(), 3, "three staff")
	check_eq(s.dispatch, [], "nobody sent yet")
	check(_stages(s).all(func(stage): return stage == "open"), "no mission started: %s" % [_stages(s)])


func test_one_built() -> void:
	var s := _load("day6_afternoon_one_built")
	check_eq(s.phase, "afternoon", "the afternoon")
	check_eq(s.hired.size(), 3, "three staff")
	check_eq(s.dispatch, [], "nobody sent yet")
	var stages := _stages(s)
	check("done" in stages, "one mission is built: %s" % [stages])
	var building := stages.find("building")
	check(building >= 0, "one is under way: %s" % [stages])
	if building < 0:
		return
	var m: Dictionary = s.missions[building]
	check_eq(m["work"] - m["progress"], GameData.balance("work_per_worker"), "one worker finishes it today")
	check("open" in stages.slice(building + 1), "an unbuilt mission comes after it, to fill second: %s" % [stages])


func test_reached_by_actions_alone() -> void:
	for scenario in ["day1_afternoon_three_staff", "day6_afternoon_one_built"]:
		check(not _read(scenario).has("state"), "%s writes no state by hand" % scenario)


## The one written by hand: a day has three slots, so actions cannot take on twelve.
func test_twelve_staff() -> void:
	var s := _load("day1_afternoon_twelve_staff")
	check_eq(s.phase, "afternoon", "the afternoon")
	check_eq(s.hired.size(), 12, "twelve staff")
	var ids := {}
	for w in s.hired:
		ids[w["id"]] = true
	check_eq(ids.size(), 12, "each their own")
	check(s.hired.size() > GameData.day_row(s.day)["slots"], "more than a day's slots, which is why its state is written by hand")
