extends "res://tests/_suite.gd"
## Base for UI test files: start them with  extends "res://tests/ui/_ui_suite.gd"
## Each test starts on the main menu with Game paused, and Quit only emits App.quit_requested.

const InputSim := preload("res://dev/input_sim.gd")

var tree: SceneTree


func node(path: String) -> Node:
	return InputSim.find_node(tree, path)


## Clicks a node by name/path, or [x, y]. Records a failure if the click could not happen.
func click(target: Variant) -> void:
	var r: Dictionary = await InputSim.click(tree, target)
	if not r["ok"]:
		failures.append("click %s: %s" % [target, r["error"]])


## Drags with the left button from one node or [x, y] to another. Records a failure if it can't.
func drag(from: Variant, to: Variant, steps: int = 8) -> void:
	var r: Dictionary = await InputSim.drag(tree, from, to, steps)
	if not r["ok"]:
		failures.append("drag %s -> %s: %s" % [from, to, r["error"]])


func frames(n: int = 1) -> void:
	for _i in n:
		await tree.process_frame


## Waits up to `max_frames` for the screen to become `screen`; records a failure if it doesn't.
func expect_screen(screen: String, max_frames: int = 30) -> void:
	for _i in max_frames:
		if App.current_screen() == screen:
			return
		await tree.process_frame
	failures.append("expected the %s screen, got '%s'" % [screen, App.current_screen()])


## The first seed from `from` whose first worker handed every document in (nobody forgot one),
## for tests that stamp or stick on that worker's application straight away.
func complete_seed(from: int = 1) -> int:
	for seed_value in range(from, from + 500):
		var w: Dictionary = Sim.new_game(seed_value).queue[0]
		if w["held"].is_empty() and w["documents"].size() == GameData.documents().size():
			return seed_value
	return from
