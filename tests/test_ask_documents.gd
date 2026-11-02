extends "res://tests/_suite.gd"
## Asking the worker for missing documents (서류 요청): a forgetful worker hands them over,
## one without them is sent away (a correct denial for missing documents), and asking when
## nothing is missing costs patience.


## Day 1 with the front worker called and, if `forgot`, holding back their permit; or, if
## `lacks`, simply without one.
func _called(forgot: bool, lacks: bool = false) -> GameState:
	var s := Sim.new_game(1)
	var w: Dictionary = s.queue[0]
	var full: Dictionary = w["held"].duplicate(true)
	full.merge(w["documents"].duplicate(true))
	w["documents"] = full
	w["held"] = {}
	w["answer"] = WorkerGen._answer_data(Inspection.evaluate(full, s.day))
	if forgot or lacks:
		var permit: Dictionary = w["documents"]["permit"]
		w["documents"].erase("permit")
		if forgot:
			w["held"] = {"permit": permit}
		else:
			w["answer"] = WorkerGen._answer_data(Inspection.evaluate(w["documents"], s.day))
	act(s, "call_next")
	return s


## Day 1 with a worker called who forgot their permit and otherwise breaks `rule` ("": nothing).
func _called_forgetful(rule: String) -> GameState:
	var s := Sim.new_game(1)
	var w: Dictionary = s.queue[0]
	var docs := WorkerGen.valid_documents(s)
	if rule != "":
		WorkerGen.break_rule(s, docs, rule)
	w["answer"] = WorkerGen._answer_data(Inspection.evaluate(docs, s.day))
	w["held"] = {"permit": docs["permit"]}
	docs.erase("permit")
	w["documents"] = docs
	act(s, "call_next")
	return s


func test_a_forgetful_worker_hands_it_over() -> void:
	var s := _called(true)
	var w: Dictionary = s.queue[0]
	var answer: Dictionary = w["answer"].duplicate(true)
	check("missing_documents" not in answer["reasons"], "forgetting is not missing documents")
	var r := act(s, "ask_documents")
	check_eq(r["reply"], "provided", "handed over")
	check_eq(s.reply, "provided", "the reply is kept for the screen")
	check(w["documents"].has("permit") and w["held"].is_empty(), "the permit is handed in")
	check(s.desk.any(func(d): return d["doc"] == "permit"), "and lands on the desk")
	check_eq(w["answer"], answer, "handing it in doesn't change the answer")
	act(s, "stamp", {"verdict": "approve" if w["answer"]["eligible"] else "deny"})
	if not w["answer"]["eligible"]:
		point_out_reason(s, w["answer"]["reasons"][0])
	check(act(s, "hand_over")["outcome"].begins_with("correct"), "judged right after asking")
	check(s.reply not in ["", "provided"], "the worker's reply gives way to the answer to the hand-over")


func test_approving_a_qualified_forgetful_worker_without_asking_is_right() -> void:
	var s := _called_forgetful("")
	var w: Dictionary = s.queue[0]
	act(s, "stamp", {"verdict": "approve"})
	check_eq(act(s, "hand_over")["outcome"], "correct_approval", "forgetting doesn't count against them")
	check(w in s.hired, "and they are hired")


func test_denying_a_qualified_forgetful_worker_without_asking_is_wrong() -> void:
	var s := _called_forgetful("")
	var reputation := s.reputation
	act(s, "stamp", {"verdict": "deny"})
	check_eq(act(s, "hand_over")["outcome"], "wrong_denial", "there is nothing to find against them")
	check(s.reputation < reputation, "a wrong denial costs reputation")


func test_a_forgetful_workers_other_problem_counts_without_asking() -> void:
	var s := _called_forgetful("same_name")
	act(s, "stamp", {"verdict": "approve"})
	var r := act(s, "hand_over")
	check_eq([r["outcome"], r["reasons"]], ["wrong_approval", ["name_mismatch"]], "the real problem, not missing documents")
	s = _called_forgetful("same_name")
	act(s, "stamp", {"verdict": "deny"})
	point_out_reason(s, "name_mismatch")
	check_eq(act(s, "hand_over")["outcome"], "correct_denial", "shown on what is on the desk")


func test_a_problem_on_the_forgotten_document_needs_asking_to_show() -> void:
	var permit_rule := {}
	for r in GameData.rules():
		if GameData.evidence(r).any(func(spot): return spot.begins_with("permit.")):
			permit_rule = r
			break
	check(not permit_rule.is_empty(), "some rule reads the permit")
	var s := _called_forgetful(permit_rule["id"])
	var spots := GameData.evidence(permit_rule)
	check_eq(act(s, "point_out", {"a": spots[0], "b": spots[1]})["ok"], false, "the permit isn't on the desk")
	act(s, "stamp", {"verdict": "approve"})
	check_eq(act(s, "hand_over")["outcome"], "wrong_approval", "and the problem still counts")


func test_approving_a_worker_without_it_is_wrong() -> void:
	var s := _called(false, true)
	act(s, "stamp", {"verdict": "approve"})
	var r := act(s, "hand_over")
	check_eq(r["outcome"], "wrong_approval", "they really don't have it")
	check("missing_documents" in r["reasons"], "the reason is missing documents")


func test_a_worker_without_it_is_sent_away() -> void:
	var s := _called(false, true)
	var w: Dictionary = s.queue[0]
	var reputation := s.reputation
	var counter := s.counter
	var r := act(s, "ask_documents")
	check_eq([r["reply"], r["outcome"]], ["sent_away", "correct_denial"], "sent away, correctly")
	check_eq(s.verdicts[-1], {"worker": w, "stamp": "deny", "reason": "missing_documents", "outcome": "correct_denial", "sent_away": true}, "recorded as a denial for missing documents")
	check_eq([s.called, s.reputation, s.counter, s.reply], [false, reputation, counter, "sent_away"], "nobody at the counter, nothing else changed, the reply shown")
	check(s.queue.is_empty() or s.queue[0]["id"] != w["id"], "the next worker is up")
	act(s, "call_next")
	check_eq(s.reply, "", "the reply clears when the next worker is called")


func test_denying_without_asking_needs_another_real_reason() -> void:
	var s := _called(false, true)
	act(s, "stamp", {"verdict": "deny"})
	check_eq(act(s, "hand_over")["outcome"], "wrong_denial", "no reason: wrong")
	s = _called(false, true)
	var w: Dictionary = s.queue[0]
	w["answer"]["reasons"].append("name_mismatch")
	w["answer"]["broken"].append("same_name")
	act(s, "stamp", {"verdict": "deny"})
	point_out_reason(s, "name_mismatch")
	check_eq(act(s, "hand_over")["outcome"], "correct_denial", "another real problem, picked: right")


func test_asking_when_nothing_is_missing_costs_patience() -> void:
	var s := _called(false)
	var before := s.patience_left
	var r := act(s, "ask_documents")
	check_eq(r["reply"], "all_there", "nothing missing")
	check_eq(s.patience_left, before - GameData.balance("ask_patience_seconds") * Sim.TICKS_PER_SECOND, "patience lost")
	check(s.called, "still at the counter")
	s.patience_left = 3
	act(s, "ask_documents")
	check_eq(s.patience_left, 1, "never below 1 from asking; the clock decides when they leave")


func test_missing_documents_has_no_evidence_to_point_at() -> void:
	for r in GameData.rules():
		check_eq(GameData.evidence(r).is_empty(), r["check"] == "all_present", "%s: evidence %s" % [r["id"], GameData.evidence(r)])
	check_eq(GameData.missing_documents_reason(), "missing_documents", "the reason for sending away")


func test_nobody_to_ask() -> void:
	var s := Sim.new_game(1)
	check_eq(act(s, "ask_documents")["ok"], false, "nobody at the counter")


func test_forgetful_workers_are_judged_on_everything() -> void:
	var forgetful := 0
	for seed_value in 300:
		var s := GameState.create(seed_value)
		var w := WorkerGen.make_worker(s, seed_value % 2 == 0)
		if w["held"].is_empty():
			continue
		forgetful += 1
		var all: Dictionary = w["documents"].duplicate(true)
		all.merge(w["held"])
		check_eq(w["answer"], WorkerGen._answer_data(Inspection.evaluate(all, s.day)), "seed %d: answer with everything" % seed_value)
	check(forgetful > 30 and forgetful < 150, "about forgot_percent of workers forget something: %d of 300" % forgetful)


func test_an_older_save_uses_the_full_answer() -> void:
	var full := {"eligible": true, "broken": [], "reasons": []}
	var s := Sim.new_game(1)
	var state := s.to_dict()
	state["queue"][0]["answer"] = {"eligible": false, "broken": ["all_present"], "reasons": ["missing_documents"]}
	state["queue"][0]["answer_all"] = full
	var r := Snapshot.base_state({"format": 16, "state": state})
	check_eq(r["state"].queue[0]["answer"], full, "the answer with everything")
	check(not r["state"].queue[0].has("answer_all"), "and no second answer")


func test_the_application_is_never_forgotten() -> void:
	var forgot := {}
	for seed_value in 300:
		var w := WorkerGen.make_worker(GameState.create(seed_value), false)
		for doc_id in w["held"]:
			forgot[doc_id] = true
	check(not forgot.is_empty(), "some worker forgets something")
	check(not forgot.has(GameData.STAMPED_DOCUMENT), "but not the application: %s" % [forgot.keys()])


## A save from before could still hold the application back: nothing to stamp or point at on
## it until it is asked for.
func test_no_stamp_or_evidence_without_the_application() -> void:
	var s := Sim.new_game(1)
	var w: Dictionary = s.queue[0]
	var all: Dictionary = w["documents"].duplicate(true)
	all.merge(w["held"])
	w["held"] = {GameData.STAMPED_DOCUMENT: all[GameData.STAMPED_DOCUMENT]}
	all.erase(GameData.STAMPED_DOCUMENT)
	w["documents"] = all
	act(s, "call_next")
	var before := state_json(s)
	for step in [["stamp", {"verdict": "deny"}, "ask for it"], ["point_out", {"a": "application.name", "b": "id_card.name"}, "isn't on the desk"]]:
		var r := act(s, step[0], step[1])
		check_eq(r["ok"], false, "%s refused" % step[0])
		check(str(r.get("error", "")).contains(step[2]), "says why: %s" % r.get("error", ""))
	check_eq(state_json(s), before, "nothing changed")
	check_eq(act(s, "ask_documents")["reply"], "provided", "asked for")
	check_eq(act(s, "stamp", {"verdict": "deny"})["ok"], true, "now it can be stamped")
