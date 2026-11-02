extends "res://scenes/desk_document.gd"
## The scroll (두루마리) with everything said at the counter (Game.state.dialogue). In its place
## at the desk's bottom edge, beside the quill, only its head shows ("tray"). Dragged out it
## shows all its lines ("open") and may run off the bottom of the desk, cut off there, to be
## pulled up and read; each line can be pointed at with the quill. Its head brought back to its
## place stores it again. Where it rests is the middle of its head, as it grows downward.
## Placeholder boxes until there is art.

## The middle of the head in its place, and where the head counts as back in its place, in
## desk pixels.
const TRAY_CENTER := Vector2(308, 303)
const TRAY := Rect2(220, 258, 176, 54)
const SCROLL_WIDTH := 176
const HEAD_HEIGHT := 18
const ROLLER := Color(0.62, 0.44, 0.28)
const ROLLER_INK := Color(0.95, 0.92, 0.84)
## How far the head wiggles, and each step's time, when a line is added out of sight.
const NUDGE := [-2.0, 2.0, -1.0, 1.0, 0.0]
const NUDGE_STEP := 0.05

var form := "tray"
var _said: Array = []
var _nudge: Tween


func setup_scroll() -> void:
	doc_id = Sim.SCROLL
	name = "Scroll"
	mouse_filter = Control.MOUSE_FILTER_STOP
	_set_paper(PAPER)
	var head := Panel.new()
	head.name = "ScrollHead"
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = ROLLER
	style.set_border_width_all(1)
	style.border_color = EDGE
	head.add_theme_stylebox_override("panel", style)
	head.size = Vector2(SCROLL_WIDTH, HEAD_HEIGHT)
	add_child(head)
	var title := Label.new()
	title.name = "ScrollTitle"
	title.text = "scroll.title"
	title.add_theme_color_override("font_color", ROLLER_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size = head.size
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title)
	var lines := _make_lines()
	lines.position = Vector2(PADDING, HEAD_HEIGHT + 2)
	show_form("tray")


func show_form(new_form: String) -> void:
	form = new_form
	(get_node("Lines") as Control).visible = form != "tray"
	_fit()


## Writes `dialogue` (locale keys) as the scroll's lines, if they changed. True if there are
## more than before.
func show_log(dialogue: Array) -> bool:
	if dialogue == _said:
		return false
	var more := dialogue.size() > _said.size()
	_said = dialogue.duplicate()
	_write_lines()
	return more


## Writes the lines again in the current language.
func relabel() -> void:
	_write_lines()


func _write_lines() -> void:
	var lines := get_node("Lines") as VBoxContainer
	for child in lines.get_children():
		lines.remove_child(child)
		child.queue_free()
	for i in _said.size():
		var l := _add_line(lines, "ScrollLine%d" % i, Locale.text(_said[i]), false)
		l.set_meta("line", _said[i])
		_wrap(l, SCROLL_WIDTH - PADDING * 2)
	_fit()


## The line under `point` (global), or "": its locale key.
func line_at(point: Vector2) -> String:
	if form == "tray":
		return ""
	for l in (get_node("Lines") as Control).get_children():
		if (l as Control).get_global_rect().has_point(point):
			return l.get_meta("line")
	return ""


## Where the last line saying `key` is on screen (global).
func line_rect(key: String) -> Rect2:
	var rect := Rect2()
	for l in (get_node("Lines") as Control).get_children():
		if l.get_meta("line") == key:
			rect = (l as Control).get_global_rect()
	return rect


## Whether the newest line can't be seen: the scroll is in its place, or it ends off the desk.
func newest_hidden() -> bool:
	if form == "tray":
		return true
	var desk := (get_parent() as Control).get_global_rect()
	var lines := get_node("Lines") as Control
	if lines.get_child_count() == 0:
		return false
	var newest := (lines.get_child(-1) as Control)
	return position.y + newest.position.y + lines.position.y + newest.get_combined_minimum_size().y > desk.size.y or position.y + lines.position.y + newest.position.y < 0


## The head wiggles, to say a line was added out of sight. Counts in its "nudges" meta.
func nudge() -> void:
	var head := get_node("ScrollHead") as Control
	head.set_meta("nudges", int(head.get_meta("nudges", 0)) + 1)
	if _nudge:
		_nudge.kill()
	_nudge = create_tween()
	for x in NUDGE:
		_nudge.tween_property(head, "position:x", x, NUDGE_STEP)


func _fit() -> void:
	var height := float(HEAD_HEIGHT)
	if form != "tray":
		var body := 0.0
		for l in (get_node("Lines") as Control).get_children():
			body += (l as Control).get_combined_minimum_size().y
		height += maxf(body, FONT_SIZE) + PADDING * 2
	size = Vector2(SCROLL_WIDTH, height)
	pivot_offset = size / 2


## Its place on the desk is the middle of its head, whatever its length.
func _half() -> Vector2:
	return Vector2(floorf(size.x / 2), floorf(HEAD_HEIGHT / 2.0))


func _lifts_on_press() -> bool:
	return form != "tray"


## While held, it shows only its head as soon as the head is over its place, and all of it as
## soon as the head leaves. By the head, not the cursor: a long scroll is often held low down.
func _gui_input(event: InputEvent) -> void:
	super._gui_input(event)
	if event is InputEventMouseMotion and is_dragging():
		var wanted := "tray" if TRAY.has_point(Vector2(center())) else "open"
		if wanted != form:
			show_form(wanted)
