extends Node
## Startup. In debug builds it hands over to dev/dev_tools.gd, which reads command-line flags
## and starts the debug bridge. Release builds exclude dev/ and just start a new game.

const DEV_TOOLS := "res://dev/dev_tools.gd"


func _ready() -> void:
	# The system's language when there is a translation for it, else Korean. (A language
	# setting saved by the player comes later, with the settings screen.)
	Locale.set_language(Locale.system_language())
	if OS.is_debug_build() and ResourceLoader.exists(DEV_TOOLS) and not _is_script_run():
		var dev: Node = load(DEV_TOOLS).new()
		dev.name = "DevTools"
		add_child(dev)
	else:
		Game.new_game(randi())


## True when launched with --script (the test runner), where no dev tools should start.
func _is_script_run() -> bool:
	var a := OS.get_cmdline_args()
	return "--script" in a or "-s" in a
