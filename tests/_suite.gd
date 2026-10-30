extends RefCounted
## Base for test files: start them with  extends "res://tests/_suite.gd"
## and name test methods test_*. Checks collect failures instead of stopping the test.

var failures := PackedStringArray()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func check_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s: expected %s, got %s" % [message, var_to_str(expected), var_to_str(actual)])


func state_json(s: GameState) -> String:
	return JSON.stringify(s.to_dict())


func act(s: GameState, type: String, args: Dictionary = {}) -> Dictionary:
	return Actions.new().run(s, type, args)


## A full JSON round trip, as when a snapshot is written to disk and loaded again.
func reload(s: GameState) -> GameState:
	var parsed: Dictionary = Snapshot.normalize(JSON.parse_string(JSON.stringify(s.to_dict())))
	return Snapshot.base_state({"state": parsed})["state"]


## A worker who forgot the application has nothing to stamp until it is asked for; asks for it
## when the called worker is one of them, so day-long test loops can stamp everyone.
func fetch_application(s: GameState) -> void:
	if s.called and not s.queue.is_empty() and not s.queue[0]["documents"].has(GameData.STAMPED_DOCUMENT):
		act(s, "ask_documents")


## The first seed from `from` whose first worker handed every document in (nobody forgot one),
## for tests that stamp or stick on that worker's application straight away.
func complete_seed(from: int = 1) -> int:
	for seed_value in range(from, from + 500):
		var w: Dictionary = Sim.new_game(seed_value).queue[0]
		if w["held"].is_empty() and w["documents"].size() == GameData.documents().size():
			return seed_value
	return from
