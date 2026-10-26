extends "res://tests/_suite.gd"
## Snapshots, determinism and replays: the guarantees the dev tooling relies on.

const STEPS := [
	{"type": "approve"},
	{"type": "deny"},
	{"type": "hire", "args": {"role": "clerk"}},
	{"type": "wait", "args": {"ticks": 45}},
	{"type": "approve"},
	{"type": "end_day"},
	{"type": "deny"},
]


func _play(s: GameState) -> GameState:
	for step in STEPS:
		act(s, step["type"], step.get("args", {}))
	return s


func test_json_round_trip_keeps_state() -> void:
	var s := _play(Sim.new_game(42))
	check_eq(state_json(reload(s)), state_json(s), "state after round trip")


func test_rng_continues_after_load() -> void:
	var s := _play(Sim.new_game(9))
	var loaded := reload(s)
	check_eq(loaded.roll(0, 1_000_000), s.roll(0, 1_000_000), "next roll")
	check(state_json(Sim.new_game(0)) == state_json(Sim.new_game(0)), "seed 0 is not repeatable")


func test_same_seed_and_actions_give_same_state() -> void:
	check_eq(state_json(_play(Sim.new_game(7))), state_json(_play(Sim.new_game(7))), "state")


func test_different_seeds_differ() -> void:
	check(state_json(Sim.new_game(1)) != state_json(Sim.new_game(2)), "seeds 1 and 2 made the same game")


func test_replay_from_mid_run_snapshot() -> void:
	var s := Sim.new_game(3)
	act(s, "approve")
	var base := reload(s)
	_play(s)
	_play(base)
	check_eq(state_json(base), state_json(s), "replayed state")


func test_unknown_and_mistyped_fields_warn() -> void:
	var built := Snapshot.base_state({"state": {"monye": 5, "day": "three", "money": 99}})
	check_eq(built["warnings"].size(), 2, "warnings")
	check_eq((built["state"] as GameState).money, 99, "valid field still applied")


func test_newer_format_is_refused() -> void:
	check_eq(Snapshot.base_state({"format": GameState.FORMAT + 1})["ok"], false, "ok")


func test_every_scenario_loads() -> void:
	var files := DirAccess.get_files_at("res://scenarios")
	check(not files.is_empty(), "no scenarios found")
	for file in files:
		if not file.ends_with(".json"):
			continue
		var read := Snapshot.read("res://scenarios/" + file)
		if not read["ok"]:
			failures.append("%s: %s" % [file, read["error"]])
			continue
		var built := Snapshot.base_state(read["snapshot"])
		check(built["ok"] and built["warnings"].is_empty(), "%s: %s" % [file, built.get("error", built.get("warnings"))])
		if not built["ok"]:
			continue
		for a in read["snapshot"].get("actions", []):
			var r := act(built["state"], a["type"], a.get("args", {}))
			check(r["ok"], "%s: action %s failed: %s" % [file, a, r.get("error")])
