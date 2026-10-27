extends Control
## Main menu, the first screen. New Game starts a fresh run and Quit closes the game.
## Continue and Settings are shown disabled until saving and settings exist.

@onready var _new_game: Button = $Center/NewGameButton
@onready var _quit: Button = $Center/QuitButton


func _ready() -> void:
	_new_game.pressed.connect(_on_new_game)
	_quit.pressed.connect(App.quit_game)


func _on_new_game() -> void:
	App.start_new_game()
