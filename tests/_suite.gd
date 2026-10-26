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
