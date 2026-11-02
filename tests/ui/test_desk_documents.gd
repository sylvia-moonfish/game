extends "res://tests/ui/_ui_suite.gd"
## The called worker's documents on the desk: the hand-over, reading them, dragging them.

## New game, ring the bell, let the hand-over finish.
## A new game on a fixed seed, whose first worker hands in all three documents. (New Game
## from the menu picks a random seed, and a worker with one document, or a pile with the top
## paper hiding the rest, made these tests fail now and then.)
func _call() -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await frames(2)
	await click("CallBell")
	await frames(1)


func _settle() -> void:
	node("Gameplay").finish_animations()
	await frames(1)


## The worker's documents on screen (everything on the desk but the notebook and the scroll).
func _doc_nodes() -> Array:
	return node("DeskDocs").get_children().filter(func(n): return n.name not in ["Notebook", "Scroll"])


## Everything on the desk but the scroll, bottom first.
func _desk_nodes() -> Array:
	return node("DeskDocs").get_children().filter(func(n): return n.name != "Scroll")


func _node_for(doc: String) -> Control:
	return node("%sDoc" % doc.to_pascal_case()) as Control


## Centre of a document as the state counts it (DeskDocument.center()).
func _center(c: Control) -> Vector2i:
	return c.center()


## The lowest of the worker's documents that a player can still see a corner of (not the top one).
func _low_document() -> Control:
	var papers := _doc_nodes()
	for c in papers.slice(0, papers.size() - 1):
		if not _visible_point(c).is_empty():
			return c
	failures.append("every document below the top one is hidden")
	return papers[0]


## A point (game pixels) on `c` that no document above it covers, where a player would grab it.
func _grab_point(c: Control) -> Array:
	var p := _visible_point(c)
	if p.is_empty():
		failures.append("%s is completely covered" % c.name)
		return [0, 0]
	return p


func _visible_point(c: Control) -> Array:
	var above: Array = _desk_nodes().slice(_desk_nodes().find(c) + 1).map(func(n): return (n as Control).get_global_rect())
	var r := c.get_global_rect()
	for y in range(int(r.position.y) + 2, int(r.end.y) - 1, 3):
		for x in range(int(r.position.x) + 2, int(r.end.x) - 1, 3):
			if not above.any(func(a): return a.has_point(Vector2(x, y))):
				return [x, y]
	return []


func test_bell_hands_the_documents_over() -> void:
	await _call()
	check(node("HandOver").get_child_count() > 0, "the worker is passing documents down")
	await _settle()
	check_eq(node("HandOver").get_child_count(), 0, "hand-over done")
	var s := Game.state
	check_eq(_doc_nodes().size(), s.desk.filter(func(d): return d["doc"] != Sim.NOTEBOOK).size(), "one node per document")
	for i in s.desk.size():
		var entry: Dictionary = s.desk[i]
		if entry["doc"] == Sim.NOTEBOOK:
			continue
		var c := _node_for(entry["doc"])
		check(c != null and c.visible, "%s shown" % entry["doc"])
		if c:
			check_eq(_desk_nodes().find(c), i + 1, "%s stacked as in the state, above the notebook in its tray" % entry["doc"])
			check_eq(_center(c), Vector2i(entry["x"], entry["y"]), "%s where the state says" % entry["doc"])
			check_eq(c.scale, Vector2.ONE, "%s full size" % entry["doc"])


func test_documents_show_their_fields() -> void:
	await _call()
	await _settle()
	var w: Dictionary = Game.state.queue[0]
	for doc in GameData.documents():
		var c := _node_for(doc["id"])
		check_eq(c != null, w["documents"].has(doc["id"]), "%s on the desk only if handed in" % doc["id"])
		if c == null:
			continue
		check_eq((c.find_child("Title", true, false) as Label).text, doc["name"], "%s title" % doc["id"])
		for f in doc["fields"]:
			var value: Variant = w["documents"][doc["id"]][f["id"]]
			var line_name: String = f["id"].to_pascal_case() + ("Date" if f["type"] == "date" else "")
			var l := c.find_child(line_name, true, false) as Label
			var expected: String = "%s까지 유효" % GameData.date_text(int(value)) if f["type"] == "date" else "%s: %s" % [f["name"], GameData.field_text(value, f["type"])]
			check(l != null and l.text == expected, "%s.%s reads '%s'" % [doc["id"], f["id"], expected])
		var desk := Rect2(Vector2.ZERO, Vector2(Sim.DESK_SIZE))
		check(desk.encloses(Rect2(c.position, c.size)), "%s lands fully on the desk" % doc["id"])


func test_dragging_moves_a_document_and_puts_it_on_top() -> void:
	await _call()
	await _settle()
	var c := _low_document()
	var bottom: String = c.doc_id
	var grab := _grab_point(c)
	var before := _center(c)
	await drag(grab, [grab[0] - 60, grab[1] + 40])
	await frames(1)
	var top: Dictionary = Game.state.desk[-1]
	check_eq(top["doc"], bottom, "on top in the state")
	check_eq(_desk_nodes().find(c), _desk_nodes().size() - 1, "on top on screen")
	check_eq(Vector2i(top["x"], top["y"]), before + Vector2i(-60, 40), "moved as far as it was dragged")
	check_eq(_center(c), Vector2i(top["x"], top["y"]), "screen matches the state")


func test_documents_hang_off_the_edge_but_stay_in_reach() -> void:
	await _call()
	await _settle()
	var desk := Rect2(Vector2.ZERO, Vector2(Sim.DESK_SIZE))
	var keep := Vector2.ONE * Sim.KEEP_ON_DESK
	for target in [[-300, -300], [1000, 800]]:
		var c := _low_document()
		await drag(_grab_point(c), target)
		await frames(1)
		check_eq(Game.state.desk[-1]["doc"], str(c.doc_id), "dragged the right document")
		var on_desk := desk.intersection(Rect2(c.position, c.size))
		check_eq(on_desk.size, keep, "pushed to %s: only a corner is left on the desk (%s)" % [target, Rect2(c.position, c.size)])
		check_eq(_center(c), Vector2i(Game.state.desk[-1]["x"], Game.state.desk[-1]["y"]), "state matches the screen")
		var corner := (node("DeskDocs") as Control).global_position + on_desk.get_center()
		await drag([corner.x, corner.y], [corner.x + (60 if target[0] < 0 else -60), corner.y + (60 if target[1] < 0 else -60)])
		await frames(1)
		check(desk.intersection(Rect2(c.position, c.size)).size.x > keep.x, "the corner left on the desk grabs it back")


func test_documents_leave_with_the_worker() -> void:
	await _call()
	await _settle()
	Game.do_action("stamp", {"verdict": "approve"})
	Game.do_action("hand_over")
	await frames(1)
	check_eq(_doc_nodes().size(), 0, "desk cleared")
	await click("CallBell")
	await _settle()
	check_eq(_doc_nodes().size(), Game.state.desk.size(), "the next worker's documents (the notebook is in its tray)")


func test_a_held_document_stays_on_top_while_time_passes() -> void:
	await _call()
	await _settle()
	var c := _low_document()
	var grab := Vector2(_grab_point(c)[0], _grab_point(c)[1])
	InputSim.mouse_move(tree, grab, 0)
	await frames(1)
	InputSim.mouse_button(tree, grab, MOUSE_BUTTON_LEFT, true)
	await frames(1)
	for step in 3:
		InputSim.mouse_move(tree, grab + Vector2(10, 6) * (step + 1), MOUSE_BUTTON_MASK_LEFT)
		Game.tick(1)
		await frames(1)
		check_eq(_desk_nodes().find(c), _desk_nodes().size() - 1, "on top while held, tick %d" % (step + 1))
	check(Game.state.desk[-1]["doc"] != str(c.doc_id), "the state only changes on release")
	InputSim.mouse_button(tree, grab + Vector2(30, 18), MOUSE_BUTTON_LEFT, false)
	await frames(1)
	check_eq(Game.state.desk[-1]["doc"], str(c.doc_id), "on top in the state after release")
	check_eq(_desk_nodes().find(c), _desk_nodes().size() - 1, "still on top on screen")
