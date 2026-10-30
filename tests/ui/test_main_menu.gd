extends "res://tests/ui/_ui_suite.gd"
## Main menu.

const BUTTONS := ["NewGameButton", "ContinueButton", "SettingsButton", "QuitButton"]


func test_menu_is_the_first_screen() -> void:
	check_eq(ProjectSettings.get_setting("application/run/main_scene"), App.SCREENS["menu"], "main scene")
	check_eq(App.current_screen(), "menu", "screen")


func test_title_and_buttons() -> void:
	var title := node("Title") as Label
	check(title != null, "no Title label")
	# The scene holds locale keys; atr() is what the player sees (UI tests run in Korean).
	if title:
		check_eq(title.atr(title.text), "노에라 인력 사무소", "title")
	var labels := ["새 게임", "이어하기", "설정", "종료"]
	for i in BUTTONS.size():
		var b := node(BUTTONS[i]) as Button
		check(b != null and b.is_visible_in_tree(), "%s missing or hidden" % BUTTONS[i])
		if b:
			check_eq(b.atr(b.text), labels[i], "%s text" % BUTTONS[i])


func test_only_continue_and_settings_are_disabled() -> void:
	for name in BUTTONS:
		var b := node(name) as Button
		if b:
			check_eq(b.disabled, name in ["ContinueButton", "SettingsButton"], "%s disabled" % name)


func test_menu_fits_the_screen() -> void:
	var screen := Rect2(Vector2.ZERO, Vector2(640, 360))
	for name in ["Title"] + BUTTONS:
		var c := node(name) as Control
		if c:
			check(screen.encloses(c.get_global_rect()), "%s is outside the 640x360 screen: %s" % [name, c.get_global_rect()])


func test_new_game_starts_a_fresh_run() -> void:
	Game.do_action("wait", {"ticks": 7})
	Game.state.day = 3
	await click("NewGameButton")
	await expect_screen("gameplay")
	check_eq(Game.state.day, 1, "day")
	check_eq(Game.state.phase, "intake", "phase")
	check_eq(Game.state.total_ticks, 0, "ticks")
	check_eq(Game.action_log.size(), 0, "action log")


func test_disabled_buttons_do_nothing() -> void:
	var before := state_json(Game.state)
	for name in ["ContinueButton", "SettingsButton"]:
		await click(name)
	await frames(3)
	check_eq(App.current_screen(), "menu", "screen")
	check_eq(state_json(Game.state), before, "state")


func test_quit_asks_to_quit() -> void:
	var asked := [false]
	var on_quit := func(): asked[0] = true
	App.quit_requested.connect(on_quit)
	await click("QuitButton")
	App.quit_requested.disconnect(on_quit)
	check(asked[0], "Quit did not request quitting")
