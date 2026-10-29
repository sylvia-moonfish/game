extends Panel
## One of the called worker's documents on the desk: a paper-coloured placeholder box with
## the document's name and fields as text. The player drags it around; on release it
## emits `dropped` with its new centre, and the desk turns that into a move_document action.
## Where it rests always comes from Game.state.desk; the drag itself is only on screen.

signal dropped(doc: String, center: Vector2i)

const PAPER := Color(0.95, 0.92, 0.84)
const EDGE := Color(0.5, 0.42, 0.33)
const INK := Color(0.3, 0.26, 0.22)
const WIDTH := 156
const PADDING := 6

var doc_id := ""
var _dragging := false
var _grab := Vector2.ZERO


## Fills in the title and fields of `doc` (a GameData.documents() entry) from `values`.
func setup(doc: Dictionary, values: Dictionary) -> void:
	doc_id = doc["id"]
	name = "%sDoc" % doc_id.to_pascal_case()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.set_border_width_all(1)
	style.border_color = EDGE
	add_theme_stylebox_override("panel", style)
	var lines := VBoxContainer.new()
	lines.name = "Lines"
	lines.position = Vector2(PADDING, PADDING - 2)
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lines)
	_add_line(lines, "Title", doc["name"], true)
	for f in doc["fields"]:
		var value: Variant = values.get(f["id"], "")
		if f["type"] == "date":
			_add_line(lines, f["id"].to_pascal_case(), "%s:" % f["name"], false)
			_add_line(lines, f["id"].to_pascal_case() + "Date", "%s까지 유효" % GameData.date_text(int(value)), false)
		else:
			_add_line(lines, f["id"].to_pascal_case(), "%s: %s" % [f["name"], value], false)
	_fit()


## The box fits its text; text is measured only once the document is in the tree.
func _ready() -> void:
	_fit()


func _fit() -> void:
	var lines := get_node("Lines") as Control
	var text := lines.get_combined_minimum_size()
	size = Vector2(maxf(WIDTH, text.x + PADDING * 2), text.y + PADDING * 2 - 2)
	pivot_offset = size / 2


## Places the document so its centre is `center` (desk pixels).
func place(center: Vector2) -> void:
	position = center.round() - _half()


func is_dragging() -> bool:
	return _dragging


func center() -> Vector2i:
	return Vector2i(position.round() + _half())


## Half the size, in whole pixels, so place() and center() round-trip exactly.
func _half() -> Vector2:
	return (size / 2).floor()


func _add_line(box: VBoxContainer, line_name: String, text: String, bold: bool) -> void:
	var l := Label.new()
	l.name = line_name
	l.text = text
	l.add_theme_color_override("font_color", INK)
	if bold:
		l.add_theme_font_override("font", preload("res://assets/fonts/galmuri/Galmuri11-Bold.ttf"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_dragging = true
			_grab = button.position
			move_to_front()
		elif _dragging:
			_dragging = false
			dropped.emit(doc_id, center())
		accept_event()
	var motion := event as InputEventMouseMotion
	if motion and _dragging:
		var desk := (get_parent() as Control).size
		var top_left := position + motion.position - _grab
		position = top_left.clamp(Vector2.ZERO, desk - size).round()
		accept_event()
