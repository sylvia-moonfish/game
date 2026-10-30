extends Panel
## The 하루 끝 알림: one long sheet of paper lying on the desk (plan step B10), as long as the
## day's report needs. The player picks it up and pulls it up and down to read it, or turns the
## mouse wheel. Where it lies is only on screen; a fresh one starts at its top.
## Text only, a temporary form (plan Q23). The button at its end goes on to the next day; later
## the player signs the report there.

## The button at the end of the report was pressed.
signal next_day_pressed

const DeskDocument := preload("res://scenes/desk_document.gd")
const WIDTH := 300.0
const PADDING := 8
## The paper's top when it rests, and the gap left under it when pulled all the way up.
const TOP := 8.0
const BOTTOM_GAP := 8.0
const WHEEL_STEP := 24.0

var _dragging := false
var _grab := 0.0


## Writes the report from `report` (Sim.day_report) for a day with `slots` slots.
func setup(report: Dictionary, slots: int) -> void:
	name = "DayReport"
	mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = DeskDocument.PAPER
	style.set_border_width_all(1)
	style.border_color = DeskDocument.EDGE
	add_theme_stylebox_override("panel", style)
	var lines := VBoxContainer.new()
	lines.name = "ReportLines"
	lines.position = Vector2(PADDING, PADDING - 2)
	lines.custom_minimum_size.x = WIDTH - PADDING * 2
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lines)
	_line(lines, Locale.text("report.title", {"date": GameData.date_text(report["day"])}), true)
	_line(lines, Locale.text("report.slots", {"hired": report["hired"], "slots": slots}))
	_line(lines, Locale.text("report.reputation", {"before": report["reputation_before"], "after": report["reputation_after"]}))
	_line(lines, "")
	var wrong: Array = report["wrong_denials"]
	_line(lines, Locale.text("report.wrong_heading" if not wrong.is_empty() else "report.wrong_none"), true)
	for w in wrong:
		_line(lines, "")
		_line(lines, w["name"], true)
		if w["kind"] == "left":
			_line(lines, Locale.text("report.left"))
		else:
			_line(lines, Locale.text("report.picked", {"reason": GameData.reason_name(w["reason"])}))
		if w["eligible"]:
			_line(lines, Locale.text("report.truth_eligible"))
		else:
			var reasons := PackedStringArray(w["reasons"].map(func(r): return GameData.reason_name(r)))
			_line(lines, Locale.text("report.truth_problems", {"reasons": ", ".join(reasons)}))
	_line(lines, "")
	var next := Button.new()
	next.name = "NextDayButton"
	next.text = "booth.next_day"
	next.focus_mode = Control.FOCUS_NONE
	next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next.pressed.connect(func(): next_day_pressed.emit())
	lines.add_child(next)
	size = Vector2(WIDTH, lines.get_combined_minimum_size().y + PADDING * 2)
	position = Vector2(((get_parent() as Control).size.x - WIDTH) / 2, TOP).round()


func _line(box: VBoxContainer, text: String, bold: bool = false) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", DeskDocument.INK)
	if bold:
		l.add_theme_font_override("font", DeskDocument.BOLD)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size.x = WIDTH - PADDING * 2
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button:
		if button.button_index == MOUSE_BUTTON_LEFT:
			_dragging = button.pressed
			_grab = button.position.y
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_move_to(position.y + WHEEL_STEP)
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_move_to(position.y - WHEEL_STEP)
		accept_event()
	var motion := event as InputEventMouseMotion
	if motion and _dragging:
		_move_to(position.y + motion.position.y - _grab)
		accept_event()


## Up and down only, and never so far that the top or the end leaves the place it reads from.
func _move_to(y: float) -> void:
	var highest := minf(TOP, (get_parent() as Control).size.y - size.y - BOTTOM_GAP)
	position.y = roundf(clampf(y, highest, TOP))
