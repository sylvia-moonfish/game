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
	w["answer_all"] = {}
	if forgot or lacks:
		var permit: Dictionary = w["documents"]["permit"]
		w["documents"].erase("permit")
		var all: Dictionary = w["answer"]
		w["answer"] = WorkerGen._answer_data(Inspection.evaluate(w["documents"], s.day))
		if forgot:
			w["held"] = {"permit": permit}
			w["answer_all"] = all
	act(s, "call_next")
	return s


func test_a_forgetful_worker_hands_it_over() -> void:
	var s := _called(true)
	var w: Dictionary = s.queue[0]
	check(not w["answer"]["eligible"] and "missing_documents" in w["answer"]["reasons"], "missing documents at first")
	var r := act(s, "ask_documents")
	check_eq(r["reply"], "provided", "handed over")
	check_eq(s.reply, "provided", "the reply is kept for the screen")
	check(w["documents"].has("permit") and w["held"].is_empty(), "the permit is handed in")
	check(s.desk.any(func(d): return d["doc"] == "permit"), "and lands on the desk")
	check_eq(w["answer"], w["answer_all"], "judged on everything from now on")
	act(s, "stamp", {"verdict": "approve" if w["answer"]["eligible"] else "deny"})
	if not w["answer"]["eligible"]:
		act(s, "stick_reason", {"reason": w["answer"]["reasons"][0]})
	check(act(s, "hand_over")["outcome"].begins_with("correct"), "judged right after asking")
	check_eq(s.reply, "", "the reply goes with the worker")


func test_approving_without_asking_is_wrong() -> void:
	var s := _called(true)
	act(s, "stamp", {"verdict": "approve"})
	check_eq(act(s, "hand_over")["outcome"], "wrong_approval", "the missing permit was missed")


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
	act(s, "stamp", {"verdict": "deny"})
	act(s, "stick_reason", {"reason": "name_mismatch"})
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


func test_missing_documents_is_not_a_sticker() -> void:
	check("missing_documents" not in GameData.pickable_reasons(), "not on the sheet")
	check("name_mismatch" in GameData.pickable_reasons(), "others are")
	check_eq(GameData.missing_documents_reason(), "missing_documents", "the reason for sending away")
	var s := _called(false, true)
	check_eq(act(s, "stick_reason", {"reason": "missing_documents"})["ok"], false, "refused as a sticker")


func test_nobody_to_ask() -> void:
	var s := Sim.new_game(1)
	check_eq(act(s, "ask_documents")["ok"], false, "nobody at the counter")


func test_forgetful_workers_are_made_with_both_answers() -> void:
	var forgetful := 0
	for seed_value in 300:
		var s := GameState.create(seed_value)
		var w := WorkerGen.make_worker(s, seed_value % 2 == 0)
		if w["held"].is_empty():
			check_eq(w["answer_all"], {}, "seed %d: no second answer" % seed_value)
			continue
		forgetful += 1
		check(GameData.STAMPED_DOCUMENT not in w["held"], "seed %d: never the application" % seed_value)
		var all: Dictionary = w["documents"].duplicate(true)
		all.merge(w["held"])
		check_eq(w["answer_all"], WorkerGen._answer_data(Inspection.evaluate(all, s.day)), "seed %d: answer with everything" % seed_value)
		check_eq(w["answer"], WorkerGen._answer_data(Inspection.evaluate(w["documents"], s.day)), "seed %d: answer with what was handed in" % seed_value)
		check_eq(WorkerGen.qualified(w), w["answer_all"]["eligible"], "seed %d: qualified means with everything" % seed_value)
	check(forgetful > 30 and forgetful < 150, "about forgot_percent of workers forget something: %d of 300" % forgetful)
