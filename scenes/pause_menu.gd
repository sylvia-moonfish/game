extends ColorRect
## The pause menu (plan step B9): opened with ESC from the day screen. It covers everything, so
## nothing on the desk can be read while the clock is stopped. Leaving for the main menu asks
## first, since there are no saves yet. Being open is only on screen, not in the state.

## The player chose to leave for the main menu.
signal leave_requested

const COVER := Color(0.08, 0.08, 0.1)
const ROW_GAP := 8

var _was_paused := false
var _menu: VBoxContainer
var _confirm: VBoxContainer


func _ready() -> void:
	name = "PauseMenu"
	color = COVER
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_menu = _rows("PauseRows", [
		_title("pause.title"),
		_button("PauseResume", "pause.resume", close),
		_button("PauseToMenu", "pause.to_menu", _ask_to_leave),
	])
	_confirm = _rows("PauseConfirm", [
		_title("pause.confirm"),
		_button("PauseLeave", "pause.leave", func(): leave_requested.emit()),
		_button("PauseStay", "pause.stay", _back_to_menu),
	])


func is_open() -> bool:
	return visible


## Opens the menu and stops the clock.
func open() -> void:
	_was_paused = Game.paused
	Game.paused = true
	move_to_front()
	_back_to_menu()
	visible = true


## Closes the menu, and the clock goes on as it was.
func close() -> void:
	if visible:
		visible = false
		Game.paused = _was_paused


## ESC: back one step, then closed.
func back() -> void:
	if _confirm.visible:
		_back_to_menu()
	else:
		close()


func _exit_tree() -> void:
	close()


func _ask_to_leave() -> void:
	_menu.visible = false
	_confirm.visible = true


func _back_to_menu() -> void:
	_menu.visible = true
	_confirm.visible = false


func _rows(rows_name: String, items: Array) -> VBoxContainer:
	var rows := VBoxContainer.new()
	rows.name = rows_name
	rows.add_theme_constant_override("separation", ROW_GAP)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.size = size
	for item in items:
		rows.add_child(item)
	add_child(rows)
	return rows


func _title(key: String) -> Label:
	var l := Label.new()
	l.text = key
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _button(button_name: String, key: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = button_name
	b.text = key
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(on_press)
	return b
