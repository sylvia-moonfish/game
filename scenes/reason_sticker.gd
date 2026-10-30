extends Panel
## One denial reason sticker (반려 사유 스티커): a small label with the reason's name. The
## sticker sheet (scenes/desk_stickers.gd) holds one of each; the application shows the one
## stuck on it (scenes/desk_document.gd). Pressing one emits `grabbed`, and the desk
## (scenes/gameplay.gd) carries it on the cursor until it is let go.
## Placeholder look until there is art.

signal grabbed(reason: String)

const FILL := Color(1.0, 0.95, 0.72)
const EDGE := Color(0.62, 0.5, 0.22)
const INK := Color(0.3, 0.26, 0.22)
const PADDING := Vector2(4, 1)

var reason := ""
## Where its centre goes, in its parent's pixels. Placed once its text can be measured.
var center := Vector2.ZERO


## A sticker for `reason_id`, centred at `at` in its parent once added.
static func make(reason_id: String, at: Vector2 = Vector2.ZERO) -> Panel:
	var s: Panel = load("res://scenes/reason_sticker.gd").new()
	s.reason = reason_id
	s.center = at
	s.name = "Sticker" + reason_id.to_pascal_case()
	var style := StyleBoxFlat.new()
	style.bg_color = FILL
	style.set_border_width_all(1)
	style.border_color = EDGE
	s.add_theme_stylebox_override("panel", style)
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	var word := Label.new()
	word.name = "Word"
	word.add_theme_color_override("font_color", INK)
	word.position = PADDING
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(word)
	s.relabel()
	return s


func _ready() -> void:
	relabel()


## Writes the reason's name in the current language and fits the label around it.
func relabel() -> void:
	var word := get_node("Word") as Label
	word.text = GameData.reason_name(reason)
	if not is_inside_tree():
		return
	word.reset_size()
	size = word.get_combined_minimum_size() + PADDING * 2
	position = (center - size / 2).round()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		grabbed.emit(reason)
		accept_event()
