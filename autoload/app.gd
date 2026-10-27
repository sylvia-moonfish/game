extends Node
## Switches between the app's top-level screens (main menu, gameplay) and quits.
## Game state lives in Game; this only decides which scene is showing.

signal quit_requested

const SCREENS := {
	"menu": "res://scenes/main_menu.tscn",
	"gameplay": "res://scenes/gameplay.tscn",
}

## UI tests set this so pressing Quit is recorded (quit_requested) instead of closing the game.
var quit_suppressed := false


## Starts a fresh run and shows the gameplay screen. A negative seed means a random one.
func start_new_game(seed_value: int = -1) -> Dictionary:
	Game.new_game(seed_value if seed_value >= 0 else randi())
	return await goto("gameplay")


## Changes to a screen and returns once its scene is in the tree and ready.
func goto(screen: String) -> Dictionary:
	if screen not in SCREENS:
		return Sim.fail("Unknown screen '%s'. Screens: %s." % [screen, ", ".join(PackedStringArray(SCREENS.keys()))])
	var path: String = SCREENS[screen]
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		return Sim.fail("Could not open %s: %s" % [path, error_string(err)])
	for _i in 30:
		await get_tree().process_frame
		if current_screen() == screen:
			return Sim.ok({"screen": screen})
	return Sim.fail("Timed out waiting for the %s screen." % screen)


## The name of the screen showing now, or "" if none of SCREENS is current.
func current_screen() -> String:
	var scene := get_tree().current_scene
	if scene == null:
		return ""
	for screen in SCREENS:
		if SCREENS[screen] == scene.scene_file_path:
			return screen
	return ""


func quit_game() -> void:
	quit_requested.emit()
	if not quit_suppressed:
		get_tree().quit()
