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


## Every document, empty, for hand-built test workers (point_out needs papers to point at).
func all_documents() -> Dictionary:
	var docs := {}
	for d in GameData.documents():
		docs[d["id"]] = {}
	return docs


## The rule ids that give `reasons`, for a hand-built worker's "broken".
func broken_for(reasons: Array) -> Array:
	return GameData.rules().filter(func(r): return r["reason"] in reasons).map(func(r): return r["id"])


## Points the quill at the evidence for `reason` on the called worker (opening the notebook at
## the page needed, and for missing documents asking for them with the scroll out), as a player
## would. True if some was found.
func point_out_reason(s: GameState, reason: String) -> bool:
	for r in GameData.rules():
		var spots := GameData.evidence(r)
		if r["reason"] != reason or spots.is_empty():
			continue
		if GameData.NOTEBOOK_SPOT in spots:
			open_notebook_at_origins(s)
		if r["check"] == "all_present":
			if Sim.LACKS_LINE not in s.dialogue:
				act(s, "ask_documents")
			act(s, "move_document", {"doc": Sim.SCROLL, "x": 300, "y": 40})
			open_notebook_at(s, "rules")
		if act(s, "point_out", {"a": spots[0], "b": spots[1]}).get("found", false):
			return true
	return false


## Takes the notebook out (if in its tray), opens it and turns to the permit origins page.
func open_notebook_at_origins(s: GameState) -> void:
	open_notebook_at(s, "permit_origins")


## Takes the notebook out (if in its tray), opens it and turns to the page that shows `shows`.
func open_notebook_at(s: GameState, shows: String) -> void:
	if s.notebook["place"] == "tray":
		act(s, "move_document", {"doc": Sim.NOTEBOOK, "x": 300, "y": 160})
	if not s.notebook["open"]:
		act(s, "open_notebook")
	var pages := GameData.notebook_pages()
	for i in pages.size():
		if pages[i]["shows"] == shows:
			act(s, "turn_notebook_page", {"page": i})
