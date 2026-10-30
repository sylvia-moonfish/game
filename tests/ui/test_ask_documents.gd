extends "res://tests/ui/_ui_suite.gd"
## The "ask for documents" button (서류 요청) in the booth, with the worker's reply on the
## feedback line. Placeholder lines until the NPC dialogue is designed.


## The first seed whose first worker is `kind`: "forgot" (holds a document back), "lacks"
## (doesn't have one) or "complete".
func _seed(kind: String) -> int:
	for seed_value in 500:
		var w: Dictionary = Sim.new_game(seed_value).queue[0]
		var complete: bool = w["documents"].size() == GameData.documents().size()
		var forgot: bool = not w["held"].is_empty()
		if (kind == "forgot" and forgot) or (kind == "lacks" and not complete and not forgot) or (kind == "complete" and complete):
			return seed_value
	failures.append("no seed with a %s first worker" % kind)
	return 0


func _call_worker(kind: String) -> void:
	await App.start_new_game(_seed(kind))
	await expect_screen("gameplay")
	await frames(2)
	await click("CallBell")
	node("Gameplay").finish_animations()
	await frames(1)


func _feedback() -> String:
	return (node("FeedbackLine") as Label).text


func test_waits_for_a_worker() -> void:
	await App.start_new_game(1)
	await expect_screen("gameplay")
	await frames(2)
	check((node("AskButton") as Button).disabled, "nobody to ask")


func test_a_forgetful_worker_hands_it_over() -> void:
	await _call_worker("forgot")
	var held: String = Game.state.queue[0]["held"].keys()[0]
	var doc_node := held.to_pascal_case() + "Doc"
	check(node(doc_node) == null, "not on the desk yet")
	await click("AskButton")
	check_eq(_feedback(), Locale.text("reply.provided"), "the worker says so")
	var arrived := node(doc_node) as Control
	check(arrived != null, "%s arrives" % held)
	node("Gameplay").finish_animations()
	await frames(1)
	check(arrived != null and arrived.is_visible_in_tree(), "and lies on the desk")


func test_a_worker_without_it_is_sent_away() -> void:
	await _call_worker("lacks")
	await click("AskButton")
	check_eq(_feedback(), Locale.text("reply.sent_away"), "the worker says so")
	check(not (node("WorkerPortrait") as Control).visible, "gone from the booth")
	check(node("ApplicationDoc") == null, "the papers go with them")
	check_eq(Game.state.verdicts[-1]["outcome"], "correct_denial", "a correct denial")
	await click("CallBell")
	check_eq(_feedback(), Locale.text("feedback.placeholder"), "the line clears for the next worker")


func test_asking_when_nothing_is_missing() -> void:
	await _call_worker("complete")
	var before := Game.state.patience_left
	await click("AskButton")
	check_eq(_feedback(), Locale.text("reply.all_there"), "the worker is put out")
	check(Game.state.patience_left < before, "and less patient")
