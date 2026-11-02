extends "res://tests/ui/_ui_suite.gd"
## The notebook of basic rules on screen: dragged out of its tray, opened with a click, paged
## through, closed, dragged back into the tray.

const DeskNotebook := preload("res://scenes/desk_notebook.gd")
const DESK_ORIGIN := Vector2(180, 24)


func _open_game() -> void:
	await click("NewGameButton")
	await expect_screen("gameplay")
	await frames(2)


func _notebook() -> Control:
	return node("Notebook") as Control


func _entry() -> Dictionary:
	for d in Game.state.desk:
		if d["doc"] == Sim.NOTEBOOK:
			return d
	return {}


## Drags the notebook out of its tray to (x, y) in desk pixels.
func _take_out(x: int, y: int) -> void:
	var n := _notebook()
	var from := n.get_global_rect().get_center()
	await drag([from.x, from.y], [DESK_ORIGIN.x + x, DESK_ORIGIN.y + y], 10)
	await frames(1)


func _is_shown(child: String) -> bool:
	return (_notebook().get_node(child) as CanvasItem).visible


func test_kept_in_its_tray() -> void:
	await _open_game()
	var n := _notebook()
	check(n != null and n.visible, "notebook shown")
	check_eq(n.form, "tray", "tray form")
	check_eq(n.size, DeskNotebook.TRAY_SIZE, "small")
	check(DeskNotebook.TRAY.encloses(Rect2(n.position, n.size)), "inside the tray: %s" % Rect2(n.position, n.size))
	check((node("NotebookTray") as Control).visible, "the tray is drawn")
	await click("Notebook")
	await frames(1)
	check_eq(Game.state.notebook["place"], "tray", "a click in the tray does nothing")


func test_drag_out_grows_to_the_cover() -> void:
	await _open_game()
	await _take_out(220, 150)
	var n := _notebook()
	check_eq(Game.state.notebook["place"], "desk", "on the desk")
	check_eq(n.form, "cover", "cover form")
	check_eq(n.size, Vector2(Sim.NOTEBOOK_SIZE), "full size")
	check_eq(n.center(), Vector2i(_entry()["x"], _entry()["y"]), "where the state says")
	check(Rect2(n.position, n.size).has_point(Vector2(220, 150)), "under where it was dropped: %s" % Rect2(n.position, n.size))


func test_drag_out_to_the_edge_keeps_the_cover_on_the_desk() -> void:
	await _open_game()
	await _take_out(455, 5)
	var n := _notebook()
	check(Rect2(Vector2.ZERO, Vector2(Sim.DESK_SIZE)).encloses(Rect2(n.position, n.size)), "whole cover on the desk: %s" % Rect2(n.position, n.size))


func test_once_out_it_can_be_pushed_off_the_edge() -> void:
	await _open_game()
	await _take_out(200, 150)
	var n := _notebook()
	var from := n.get_global_rect().get_center()
	await drag([from.x, from.y], [1000, 150], 10)
	await frames(1)
	var on_desk := Rect2(Vector2.ZERO, Vector2(Sim.DESK_SIZE)).intersection(Rect2(n.position, n.size))
	check_eq(on_desk.size.x, float(Sim.KEEP_ON_DESK), "only its left edge is left on the desk")
	check_eq(n.center(), Vector2i(_entry()["x"], _entry()["y"]), "the state agrees")
	check_eq(n.form, "cover", "still on the desk, not stored")


func test_click_opens_and_pages_turn() -> void:
	await _open_game()
	await _take_out(200, 150)
	await click("Notebook")
	await frames(1)
	var n := _notebook()
	check_eq(Game.state.notebook["open"], true, "open, with nobody at the counter")
	check_eq(n.form, "open", "open form")
	check_eq(n.size, Vector2(Sim.NOTEBOOK_SIZE), "page size")
	check(Rect2(Vector2.ZERO, Vector2(Sim.DESK_SIZE)).encloses(Rect2(n.position, n.size)), "page on the desk")
	check_eq([_is_shown("Page1"), _is_shown("Page2")], [true, false], "page 1")
	check_eq((n.get_node("PageNumber") as Label).text, "1 / %d" % GameData.notebook_pages().size(), "page number")
	check_eq((n.get_node("NotebookPrev") as Button).disabled, true, "no page before 1")
	var page1 := n.get_node("Page1")
	var lines := GameData.notebook_lines(GameData.rules())
	for line in lines:
		var l := page1.get_node_or_null("Rule%s" % str(line["id"]).to_pascal_case()) as Label
		check(l != null and l.text.replace("\n  ", " ") == "· " + str(line["text"]), "%s reads notebook_rules.csv" % line["id"])
	check_eq(page1.get_child_count(), lines.size() + 1, "the title and one label per line")
	await click("NotebookNext")
	await frames(1)
	check_eq(Game.state.notebook["page"], 1, "page 2 in the state")
	check_eq([_is_shown("Page1"), _is_shown("Page2")], [false, true], "page 2 shows")
	check_eq((n.get_node("NotebookNext") as Button).disabled, true, "no page after the last")
	var origins := GameData.origins()
	for o in origins:
		var listed: bool = n.get_node("Page2").get_children().any(func(c): return c is Label and c.text == "· " + str(origins[o]["name"]))
		check_eq(listed, origins[o]["permit"], "%s listed only if it gets a permit" % o)
	await click("NotebookPrev")
	await frames(1)
	check_eq(Game.state.notebook["page"], 0, "back to page 1")


func test_every_page_fits() -> void:
	await _open_game()
	await _take_out(200, 150)
	await click("Notebook")
	await frames(1)
	var n := _notebook()
	var footer_top := (n.get_node("NotebookPrev") as Control).position.y
	for i in GameData.notebook_pages().size():
		var page := n.get_node("Page%d" % (i + 1)) as Control
		var content := page.get_combined_minimum_size()
		check(page.position.y + content.y <= footer_top, "page %d's text ends above the buttons (%s > %s)" % [i + 1, page.position.y + content.y, footer_top])
		for c in page.get_children():
			check((c as Label).get_minimum_size().x <= n.size.x - DeskNotebook.PADDING * 2 + 0.5, "%s on page %d fits the width" % [c.name, i + 1])


func test_close_then_store_in_the_tray() -> void:
	await _open_game()
	await _take_out(200, 150)
	await click("Notebook")
	await frames(1)
	await click("NotebookClose")
	await frames(1)
	var n := _notebook()
	check_eq([Game.state.notebook["place"], Game.state.notebook["open"]], ["desk", false], "closed on the desk")
	check_eq(n.form, "cover", "cover again")
	var from := n.get_global_rect().get_center()
	var tray := DeskNotebook.TRAY.get_center() + DESK_ORIGIN
	await drag([from.x, from.y], [tray.x, tray.y], 10)
	await frames(1)
	check_eq(Game.state.notebook["place"], "tray", "stored")
	check_eq(n.form, "tray", "small again")
	check(DeskNotebook.TRAY.encloses(Rect2(n.position, n.size)), "back in the tray")


func test_documents_and_notebook_stack_by_last_touched() -> void:
	await _open_game()
	await _take_out(200, 150)
	await click("CallBell")
	node("Gameplay").finish_animations()
	await frames(1)
	var n := _notebook()
	var desk := n.get_parent()
	check(n.get_index() < desk.get_child_count() - 1, "the handed-over pile lands on top of it")
	Game.do_action("open_notebook")
	await frames(1)
	check_eq(n.get_index(), desk.get_child_count() - 1, "opening brings it on top")
	# New Game's seed is random: a worker who forgot the application hands it over first.
	if not Game.state.queue[0]["documents"].has(GameData.STAMPED_DOCUMENT):
		Game.do_action("ask_documents")
	Game.do_action("stamp", {"verdict": "deny"})
	Game.do_action("hand_over")
	await frames(1)
	check_eq(desk.get_child_count(), 2, "only the notebook and the scroll are left")
	check_eq(Game.state.notebook["open"], true, "still open")


## A document lying half over the tray: clicking the notebook in the tray leaves it under the
## document; dragging it out brings it above everything and keeps it there, even as the clock
## ticks (each tick re-stacks the desk).
func test_notebook_under_a_document_in_the_tray() -> void:
	await _open_game()
	await click("CallBell")
	node("Gameplay").finish_animations()
	var tray := DeskNotebook.TRAY
	# Whichever document the worker handed in (New Game's seed is random).
	var doc := node("DeskDocs").get_children().filter(func(c): return c.name != "Notebook")[0] as Control
	Game.do_action("move_document", {"doc": doc.doc_id, "x": int(tray.get_center().x + 8 + doc.size.x / 2), "y": int(tray.get_center().y)})
	await frames(1)
	var n := _notebook()
	var desk := n.get_parent()
	check(n.get_index() < doc.get_index(), "the notebook starts under the document")
	var spot := DESK_ORIGIN + tray.get_center() + Vector2(-8, 0)
	InputSim.mouse_move(tree, spot, 0)
	await frames(1)
	InputSim.mouse_button(tree, spot, MOUSE_BUTTON_LEFT, true)
	await frames(1)
	check(n.get_index() < doc.get_index(), "pressing it in the tray doesn't lift it yet")
	Game.do_action("wait", {"ticks": 1})
	await frames(1)
	InputSim.mouse_button(tree, spot, MOUSE_BUTTON_LEFT, false)
	await frames(1)
	Game.do_action("wait", {"ticks": 1})
	await frames(1)
	check(n.get_index() < doc.get_index(), "a click leaves it under the document")
	check_eq(Game.state.notebook["place"], "tray", "still in the tray")

	InputSim.mouse_button(tree, spot, MOUSE_BUTTON_LEFT, true)
	await frames(1)
	await _hold_at(200, 120)
	check_eq(n.get_index(), desk.get_child_count() - 1, "on top once it moves")
	Game.do_action("wait", {"ticks": 1})
	await frames(1)
	check_eq(n.get_index(), desk.get_child_count() - 1, "still on top after a tick")
	await _hold_at(210, 130)
	Game.do_action("wait", {"ticks": 1})
	await frames(1)
	check_eq(n.get_index(), desk.get_child_count() - 1, "and while it keeps moving")
	InputSim.mouse_button(tree, DESK_ORIGIN + Vector2(210, 130), MOUSE_BUTTON_LEFT, false)
	await frames(1)
	check_eq(Game.state.desk[-1]["doc"], Sim.NOTEBOOK, "dropped on top")
	check_eq(n.get_index(), desk.get_child_count() - 1, "and drawn on top")


## Moves the held mouse to (x, y) in desk pixels.
func _hold_at(x: float, y: float) -> void:
	InputSim.mouse_move(tree, DESK_ORIGIN + Vector2(x, y), MOUSE_BUTTON_MASK_LEFT)
	await frames(1)


func test_held_notebook_changes_size_at_the_tray_edge() -> void:
	await _open_game()
	var n := _notebook()
	var start := n.get_global_rect().get_center()
	InputSim.mouse_move(tree, start, 0)
	await frames(1)
	InputSim.mouse_button(tree, start, MOUSE_BUTTON_LEFT, true)
	await frames(1)
	var tray := DeskNotebook.TRAY
	await _hold_at(tray.get_center().x + 4, tray.get_center().y - 6)
	check_eq(n.size, DeskNotebook.TRAY_SIZE, "small while still over the tray")
	await _hold_at(tray.end.x + 60, tray.position.y - 40)
	check_eq(n.size, Vector2(Sim.NOTEBOOK_SIZE), "cover size as soon as it leaves the tray, before letting go")
	check_eq(Game.state.notebook["place"], "tray", "the state waits for the drop")
	var cursor := DESK_ORIGIN + Vector2(tray.end.x + 60, tray.position.y - 40)
	check(n.get_global_rect().has_point(cursor), "still under the cursor")
	await _hold_at(tray.get_center().x, tray.get_center().y)
	check_eq(n.size, DeskNotebook.TRAY_SIZE, "small again back over the tray")
	await _hold_at(200, 120)
	InputSim.mouse_button(tree, DESK_ORIGIN + Vector2(200, 120), MOUSE_BUTTON_LEFT, false)
	await frames(1)
	check_eq(Game.state.notebook["place"], "desk", "dropped on the desk")
	check_eq(n.size, Vector2(Sim.NOTEBOOK_SIZE), "stays cover size")

	await click("Notebook")
	await frames(1)
	check_eq(n.size, Vector2(Sim.NOTEBOOK_SIZE), "opened")
	var grab := n.get_global_rect().position + Vector2(30, 40)
	InputSim.mouse_move(tree, grab, 0)
	await frames(1)
	InputSim.mouse_button(tree, grab, MOUSE_BUTTON_LEFT, true)
	await frames(1)
	await _hold_at(tray.get_center().x, tray.get_center().y)
	check_eq(n.size, DeskNotebook.TRAY_SIZE, "the open notebook shrinks over the tray while held")
	await _hold_at(250, 150)
	check_eq(n.size, Vector2(Sim.NOTEBOOK_SIZE), "and opens up again when it leaves")
	await _hold_at(tray.get_center().x, tray.get_center().y)
	InputSim.mouse_button(tree, DESK_ORIGIN + tray.get_center(), MOUSE_BUTTON_LEFT, false)
	await frames(1)
	check_eq(Game.state.notebook["place"], "tray", "stored")
	check_eq(n.size, DeskNotebook.TRAY_SIZE, "small in the tray")
