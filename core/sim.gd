class_name Sim
extends RefCounted
## Game rules, as static functions on a GameState. No nodes, no rendering and no real time:
## state changes only through these, driven by actions and ticks, so the same seed and the
## same actions always give the same result.
##
## Functions that can be refused return ok() or fail(). Validate before changing anything,
## so a failed call leaves the state untouched.
##
## Tuning values come from GameData (data/*.csv) and are copied into the state when a day
## starts, so a saved state never depends on the current files.


static func ok(extra: Dictionary = {}) -> Dictionary:
	var r := {"ok": true}
	r.merge(extra)
	return r


static func fail(message: String) -> Dictionary:
	return {"ok": false, "error": message}


static func new_game(seed_value: int) -> GameState:
	var s := GameState.create(seed_value)
	s.reputation = GameData.balance("reputation_start")
	start_day(s)
	return s


## Opens the morning intake of s.day with that day's values from data/days.csv and a new
## queue of workers.
static func start_day(s: GameState) -> void:
	var row := GameData.day_row(s.day)
	s.phase = "intake"
	s.slots = row["slots"]
	s.counter = row["counter"]
	s.visitors = row["visitors"]
	s.queue = WorkerGen.make_queue(s, row["visitors"], row["unqualified"])
	s.add_event("Intake opened: %d slots, counter %d, %d visitors." % [s.slots, s.counter, s.visitors])


static func advance(s: GameState, ticks: int) -> void:
	s.total_ticks += ticks
