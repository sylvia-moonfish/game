extends "res://tests/ui/_ui_suite.gd"
## Changing the language while the game runs: scene labels and the text built in code (the
## calendar, the documents, the notebook) all change, and the game state does not.


func _shown(name: String) -> String:
	var c := node(name) as Control
	return c.atr(c.get("text")) if c else "<no %s>" % name


func test_menu_changes_language() -> void:
	check_eq(_shown("NewGameButton"), "새 게임", "Korean to start")
	Locale.set_language("en")
	await frames(2)
	check_eq(_shown("NewGameButton"), "New Game", "English")
	check_eq(_shown("Title"), Locale.text("menu.title"), "title")
	Locale.set_language("ko")
	await frames(2)
	check_eq(_shown("NewGameButton"), "새 게임", "Korean again")


func test_intake_screen_changes_language() -> void:
	await App.start_new_game(complete_seed())
	await expect_screen("gameplay")
	await click("CallBell")
	node("Gameplay").finish_animations()
	Game.do_action("move_document", {"doc": Sim.NOTEBOOK, "x": 300, "y": 170})
	Game.do_action("open_notebook")
	await frames(2)
	var before := JSON.stringify(Game.state.to_dict())
	var expires := (node("IdCardDoc") as Control).find_child("ExpiresDate", true, false) as Label
	check(expires.text.ends_with("까지 유효"), "Korean date line: %s" % expires.text)

	Locale.set_language("en")
	await frames(3)
	check_eq(_shown("BellLabel"), "Next, please", "bell")
	check(_shown("CalendarYear").begins_with("Year "), "calendar: %s" % _shown("CalendarYear"))
	expires = (node("IdCardDoc") as Control).find_child("ExpiresDate", true, false) as Label
	check(expires.text.begins_with("Valid until "), "document rebuilt in English: %s" % expires.text)
	check_eq(_shown("NotebookClose"), "Close", "notebook button")
	var doc_title := (node("IdCardDoc") as Control).find_child("Title", true, false) as Label
	check_eq(doc_title.text, Locale.text("document.id_card"), "document title from locale/")
	var name_line := (node("IdCardDoc") as Control).find_child("Name", true, false) as Label
	check(name_line.text.begins_with("Name: "), "field name in English: %s" % name_line.text)
	check(not name_line.text.contains("벤") and not name_line.text.contains("카엘"), "the worker's name in English: %s" % name_line.text)
	var page_title := node("Notebook").get_node("Page1/Title") as Label
	check_eq(page_title.text, Locale.text("notebook_page.1"), "notebook page rewritten in English")
	var notebook := node("Notebook") as Control
	var close := node("NotebookClose") as Control
	check(Rect2(Vector2.ZERO, notebook.size).encloses(Rect2(close.position, close.size)), "the wider button is laid out again inside the page")
	check_eq(JSON.stringify(Game.state.to_dict()), before, "the state didn't change")

	Locale.set_language("ko")
	await frames(3)
	check_eq(_shown("BellLabel"), "다음 분", "Korean again")
	expires = (node("IdCardDoc") as Control).find_child("ExpiresDate", true, false) as Label
	check(expires.text.ends_with("까지 유효"), "Korean document again: %s" % expires.text)
