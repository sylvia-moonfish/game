extends Panel
## One of the called worker's documents on the desk: a paper-coloured placeholder box with
## the document's name and fields as text. The player drags it around; on release it
## emits `dropped` with its new centre, and the desk turns that into a move_document action.
## Where it rests always comes from Game.state.desk; the drag itself is only on screen.

signal dropped(doc: String, center: Vector2i)
## Pressed and released without moving (less than CLICK_SLOP pixels).
signal clicked(doc: String)
## Held and moved; `cursor` is where the mouse is (global).
signal dragged(doc: String, cursor: Vector2)

const PAPER := Color(0.95, 0.92, 0.84)
const EDGE := Color(0.5, 0.42, 0.33)
const INK := Color(0.3, 0.26, 0.22)
const BOLD := preload("res://assets/fonts/galmuri/Galmuri11-Bold.ttf")
const BODY := preload("res://assets/fonts/galmuri/Galmuri11.ttf")
const FONT_SIZE := 12
const WIDTH := 156
const PADDING := 6
const CLICK_SLOP := 3.0
## Stamp ink and the size of a stamp's mark (placeholder boxes until there is art).
const STAMP_INK := {"approve": Color(0.18, 0.5, 0.25), "deny": Color(0.72, 0.18, 0.16)}
const STAMP_SIZE := Vector2(Sim.STAMP_MARK)
## Older stamp marks, under the latest: grey ink, fainter with each stamp after them
## (one stamp later, two, three); older than that they are not drawn.
const OLD_STAMP_INK := Color(0.45, 0.43, 0.4)
const OLD_STAMP_ALPHA := [0.6, 0.35, 0.15]
const STAMP_BOX_FILL := Color(0.9, 0.86, 0.76)
## Red ink for evidence found (증거 짚기).
const FINDING_INK := Color(0.75, 0.15, 0.12)

var doc_id := ""
## The stamp marks drawn on this document (Game.state.stamps), to redraw only on a change.
var _shown_stamps: Array = []
## The findings written on it (Game.state.findings), likewise.
var _shown_findings: Array = []
var _dragging := false
## Held and drawn above everything else (see _lifts_on_press).
var _lifted := false
var _grab := Vector2.ZERO
var _pressed_at := Vector2.ZERO
## Where the mouse let go (global), for whoever hears `dropped`.
var released_at := Vector2.ZERO


## Fills in the title and fields of `doc` (a GameData.documents() entry) from `values`.
func setup(doc: Dictionary, values: Dictionary) -> void:
	doc_id = doc["id"]
	name = "%sDoc" % doc_id.to_pascal_case()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_set_paper(PAPER)
	var lines := _make_lines()
	_add_line(lines, "Title", doc["name"], true)
	for f in doc["fields"]:
		var value: Variant = values.get(f["id"], "")
		if f["type"] == "date":
			_add_line(lines, f["id"].to_pascal_case(), Locale.text("doc.field_label", {"field": f["name"]}), false)
			_add_line(lines, f["id"].to_pascal_case() + "Date", Locale.text("doc.valid_until", {"date": GameData.date_text(int(value))}), false)
		else:
			_add_line(lines, f["id"].to_pascal_case(), Locale.text("doc.field", {"field": f["name"], "value": GameData.field_text(value, f["type"])}), false)
	if doc_id == GameData.STAMPED_DOCUMENT:
		_add_stamp_box()
	_fit()


## A stamp's face, for its mark on the application and for the stamp itself: an inked frame
## around "승인" or "반려" (the locale keys stamp.approve, stamp.deny).
static func stamp_face(verdict: String, ink: Color = Color.TRANSPARENT) -> Panel:
	if ink == Color.TRANSPARENT:
		ink = STAMP_INK[verdict]
	var face := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(ink, 0.1)
	style.set_border_width_all(2)
	style.border_color = ink
	face.add_theme_stylebox_override("panel", style)
	face.size = STAMP_SIZE
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var word := Label.new()
	word.name = "Word"
	word.text = "stamp." + verdict
	word.add_theme_font_override("font", BOLD)
	word.add_theme_color_override("font_color", ink)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	word.size = STAMP_SIZE
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(word)
	return face


## Draws `stamps` (Game.state.stamps) on this document, oldest first, each centred its x, y
## from the document's centre: the latest in colour, a few before it greyed out and fading.
## Marks are cut off at the paper's edge.
func show_stamps(stamps: Array) -> void:
	if stamps == _shown_stamps:
		return
	_shown_stamps = stamps.duplicate(true)
	clip_contents = true
	for child in get_children():
		if child.name.begins_with("StampMark"):
			remove_child(child)
			child.queue_free()
	for i in stamps.size():
		# Only the last stamp (the verdict) keeps its colour; older ones turn grey and fade a
		# step with each stamp after them, then are no longer drawn (the state keeps them).
		var age := stamps.size() - 1 - i
		if age > OLD_STAMP_ALPHA.size():
			continue
		var mark := stamp_face(stamps[i]["verdict"], Color.TRANSPARENT if age == 0 else OLD_STAMP_INK)
		mark.name = "StampMark%d" % i
		mark.set_meta("age", age)
		mark.modulate.a = 1.0 if age == 0 else OLD_STAMP_ALPHA[age - 1]
		mark.position = (_half() + Vector2(stamps[i]["x"], stamps[i]["y"]) - STAMP_SIZE / 2).round()
		add_child(mark)


## Writes the evidence found (Game.state.findings, rule ids) in red above the stamp box:
## the reasons, in the order found. Empty: nothing written.
func show_findings(findings: Array) -> void:
	if findings == _shown_findings and has_node("Findings"):
		return
	_shown_findings = findings.duplicate()
	var memo := get_node_or_null("Findings") as Label
	if memo == null:
		memo = Label.new()
		memo.name = "Findings"
		memo.add_theme_color_override("font_color", FINDING_INK)
		memo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		memo.clip_text = true
		memo.position = Vector2(PADDING, Sim.APPLICATION_SIZE.y / 2 + Sim.STAMP_BOX.position.y - 18)
		memo.size = Vector2(Sim.APPLICATION_SIZE.x - PADDING * 2, 16)
		add_child(memo)
	var reasons := PackedStringArray()
	for id in findings:
		for r in GameData.rules():
			if r["id"] == id and GameData.reason_name(r["reason"]) not in reasons:
				reasons.append(GameData.reason_name(r["reason"]))
	memo.text = "" if reasons.is_empty() else Locale.text("doc.findings", {"reasons": ", ".join(reasons)})


## The box fits its text; text is measured only once the document is in the tree.
func _ready() -> void:
	_fit()


func _fit() -> void:
	if doc_id == GameData.STAMPED_DOCUMENT:
		# A fixed size, so the stamp box sits where the rules (Sim.STAMP_BOX) say.
		size = Vector2(Sim.APPLICATION_SIZE)
	else:
		var lines := get_node("Lines") as Control
		var text := lines.get_combined_minimum_size()
		size = Vector2(maxf(WIDTH, text.x + PADDING * 2), text.y + PADDING * 2 - 2)
	pivot_offset = size / 2


## The box near the application's bottom where stamps go (Sim.STAMP_BOX).
func _add_stamp_box() -> void:
	var box := Panel.new()
	box.name = "StampBox"
	var style := StyleBoxFlat.new()
	style.bg_color = STAMP_BOX_FILL
	style.set_border_width_all(1)
	style.border_color = EDGE
	box.add_theme_stylebox_override("panel", style)
	box.position = Vector2(Sim.APPLICATION_SIZE / 2 + Sim.STAMP_BOX.position)
	box.size = Vector2(Sim.STAMP_BOX.size)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)


## Places the document so its centre is `center` (desk pixels).
func place(center: Vector2) -> void:
	position = center.round() - _half()


func is_dragging() -> bool:
	return _dragging


## Held, and drawn above everything else while it is.
func is_lifted() -> bool:
	return _dragging and _lifted


## A document comes to the top as soon as it is pressed. (The notebook in its tray waits
## until it actually moves, so a click there leaves it where it lies.)
func _lifts_on_press() -> bool:
	return true


func center() -> Vector2i:
	return Vector2i(position.round() + _half())


## Half the size, in whole pixels, so place() and center() round-trip exactly.
func _half() -> Vector2:
	return (size / 2).floor()


func _set_paper(color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_border_width_all(1)
	style.border_color = EDGE
	add_theme_stylebox_override("panel", style)


func _make_lines() -> VBoxContainer:
	var lines := VBoxContainer.new()
	lines.name = "Lines"
	lines.position = Vector2(PADDING, PADDING - 2)
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lines)
	return lines


func _add_line(box: VBoxContainer, line_name: String, text: String, bold: bool) -> Label:
	var l := Label.new()
	l.name = line_name
	l.text = text
	l.add_theme_color_override("font_color", INK)
	if bold:
		l.add_theme_font_override("font", BOLD)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	return l


## Long lines wrap inside `width` at spaces only. (Godot's own wrapping may split a Korean word
## between syllables.) Continued lines are indented.
func _wrap(l: Label, width: float) -> void:
	var lines: PackedStringArray = []
	var line := ""
	for word in l.text.split(" ", false):
		var tried := word if line == "" else line + " " + word
		if line != "" and BODY.get_string_size(tried, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x > width:
			lines.append(line)
			line = "  " + word
		else:
			line = tried
	lines.append(line)
	l.text = "\n".join(lines)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_dragging = true
			_grab = button.position
			_pressed_at = button.global_position
			_lifted = _lifts_on_press()
			if _lifted:
				move_to_front()
		elif _dragging:
			_dragging = false
			released_at = button.global_position
			dropped.emit(doc_id, center())
			if button.global_position.distance_to(_pressed_at) < CLICK_SLOP:
				clicked.emit(doc_id)
		accept_event()
	var motion := event as InputEventMouseMotion
	if motion and _dragging:
		if not _lifted:
			_lifted = true
			move_to_front()
		position = _keep_on_desk(position + motion.position - _grab)
		accept_event()
		dragged.emit(doc_id, motion.global_position)


## `top_left` moved just enough to leave Sim.KEEP_ON_DESK pixels of the document on the
## desk, across and down. The rest may hang off the edge.
func _keep_on_desk(top_left: Vector2) -> Vector2:
	var desk := (get_parent() as Control).size
	var keep := Vector2.ONE * Sim.KEEP_ON_DESK
	return top_left.clamp(keep - size, desk - keep).round()
