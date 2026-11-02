extends "res://tests/_suite.gd"
## Pointing out evidence with the quill (증거 짚기): a rule's two spots, broken by the worker
## at the counter, become a finding; a denial needs one.


## Day 1 with a hand-built worker at the counter who broke `rules` (ids), every paper handed in.
func _called(rules: Array) -> GameState:
	var s := Sim.new_game(1)
	var reasons := GameData.rules().filter(func(r): return r["id"] in rules).map(func(r): return r["reason"])
	s.queue[0] = {"id": 1, "documents": all_documents(), "planned": [], "patience": 600, "held": {},
		"answer": {"eligible": rules.is_empty(), "broken": rules.duplicate(), "reasons": reasons}}
	act(s, "call_next")
	return s


func _rule(id: String) -> Dictionary:
	for r in GameData.rules():
		if r["id"] == id:
			return r
	return {}


func test_each_rule_has_its_spots() -> void:
	check_eq(GameData.evidence(_rule("same_name")), ["application.name", "id_card.name"], "names on two papers")
	check_eq(GameData.evidence(_rule("id_card_valid")), ["id_card.expires", GameData.CALENDAR_SPOT], "a date and the calendar")
	check_eq(GameData.evidence(_rule("permit_origin")), ["id_card.origin", GameData.NOTEBOOK_SPOT], "an origin and the notebook")
	check_eq(GameData.evidence(_rule("all_documents")), [GameData.SCROLL_SPOT + Sim.LACKS_LINE, GameData.NOTEBOOK_LINE_SPOT + "documents"], "the worker saying so and the notebook's line")


func test_finding_a_broken_rule() -> void:
	var s := _called(["same_name"])
	var r := act(s, "point_out", {"a": "id_card.name", "b": "application.name"})
	check_eq([r["found"], r["rule"], r["reason"]], [true, "same_name", "name_mismatch"], "found, either order")
	check_eq(s.findings, ["same_name"], "kept")
	act(s, "point_out", {"a": "application.name", "b": "id_card.name"})
	check_eq(s.findings, ["same_name"], "found again, listed once")


func test_spots_that_match() -> void:
	var s := _called(["same_name"])
	var before := state_json(s)
	var r := act(s, "point_out", {"a": "application.origin", "b": "id_card.origin"})
	check_eq([r["ok"], r["found"], r["comparable"]], [true, false, true], "a real pair of spots, but nothing wrong there")
	r = act(s, "point_out", {"a": "application.name", "b": "application.origin"})
	check_eq([r["ok"], r["found"], r["comparable"]], [true, false, false], "spots that no rule compares")
	check_eq(state_json(s), before, "nothing changed")


func test_dates_against_the_calendar() -> void:
	var s := _called(["permit_valid"])
	check_eq(act(s, "point_out", {"a": "id_card.expires", "b": GameData.CALENDAR_SPOT})["found"], false, "the ID card is in date")
	check_eq(act(s, "point_out", {"a": GameData.CALENDAR_SPOT, "b": "permit.expires"})["found"], true, "the permit isn't")


func test_origins_against_the_open_notebook() -> void:
	var s := _called(["permit_origin"])
	check_eq(act(s, "point_out", {"a": "id_card.origin", "b": GameData.NOTEBOOK_SPOT})["ok"], false, "notebook in its tray")
	act(s, "move_document", {"doc": Sim.NOTEBOOK, "x": 300, "y": 160})
	check_eq(act(s, "point_out", {"a": "id_card.origin", "b": GameData.NOTEBOOK_SPOT})["ok"], false, "notebook closed")
	act(s, "open_notebook")
	act(s, "turn_notebook_page", {"page": 0})
	check_eq(act(s, "point_out", {"a": "id_card.origin", "b": GameData.NOTEBOOK_SPOT})["ok"], false, "open at the rules page")
	open_notebook_at_origins(s)
	check_eq(act(s, "point_out", {"a": "id_card.origin", "b": GameData.NOTEBOOK_SPOT})["found"], true, "open at the origins page")


func test_papers_must_be_on_the_desk() -> void:
	var s := _called(["permit_valid"])
	s.queue[0]["documents"].erase("permit")
	var r := act(s, "point_out", {"a": "permit.expires", "b": GameData.CALENDAR_SPOT})
	check_eq(r["ok"], false, "no permit to point at")
	check(str(r.get("error", "")).contains("isn't on the desk"), "says why: %s" % r.get("error", ""))


func test_denials_need_evidence() -> void:
	var s := _called(["same_name"])
	act(s, "stamp", {"verdict": "deny"})
	check_eq(act(s, "hand_over")["outcome"], "wrong_denial", "denied without evidence: 사유 없음")
	s = _called(["same_name"])
	act(s, "point_out", {"a": "application.name", "b": "id_card.name"})
	act(s, "stamp", {"verdict": "deny"})
	check_eq(act(s, "hand_over")["outcome"], "correct_denial", "with evidence")
	check_eq(s.verdicts[-1]["reason"], "name_mismatch", "recorded with the finding's reason")
	check_eq(s.findings, [], "findings go with the worker")


func test_approvals_ignore_findings() -> void:
	var s := _called(["same_name"])
	act(s, "point_out", {"a": "application.name", "b": "id_card.name"})
	act(s, "stamp", {"verdict": "approve"})
	check_eq(act(s, "hand_over")["outcome"], "wrong_approval", "approving a worker with a problem found is still wrong")
	check_eq(s.verdicts[-1]["reason"], "", "an approval records no reason")


func test_nobody_to_point_at() -> void:
	var s := Sim.new_game(1)
	check_eq(act(s, "point_out", {"a": "application.name", "b": "id_card.name"})["ok"], false, "nobody at the counter")
