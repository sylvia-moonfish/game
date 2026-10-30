extends "res://scenes/desk_document.gd"
## The notebook of basic rules (수첩). It has three forms, from Game.state.notebook:
##   "tray"   small, kept in its tray at the desk's edge (TRAY). Drag it onto the desk.
##   "cover"  closed on the desk, full size (Sim.NOTEBOOK_SIZE). Click to open, drag to move.
##   "open"   one page, the same size as the cover: the pages listed in data/notebook.csv, with
##            previous / next buttons and a close button. Drag it by the page.
## Dropping it in the tray stores it again. The desk (scenes/gameplay.gd) turns drops and
## clicks into actions; this node only shows what the state says.

signal turn_requested(page: int)
signal close_requested

## The tray at the desk's edge, in desk pixels (bottom left, under the calendar).
const TRAY := Rect2(4, 238, 56, 70)
const TRAY_SIZE := Vector2(40, 52)
const COVER := Color(0.42, 0.3, 0.24)
const COVER_INK := Color(0.95, 0.92, 0.84)
const BODY := preload("res://assets/fonts/galmuri/Galmuri11.ttf")
const FONT_SIZE := 12

var form := ""
var page := 0
## The form it takes on the desk while held outside the tray.
var _desk_form := "cover"


func setup_notebook() -> void:
	doc_id = Sim.NOTEBOOK
	name = "Notebook"
	mouse_filter = Control.MOUSE_FILTER_STOP
	var cover := Label.new()
	cover.name = "CoverTitle"
	cover.text = "notebook.cover"
	cover.add_theme_font_override("font", BOLD)
	cover.add_theme_color_override("font_color", COVER_INK)
	cover.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cover.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cover)
	_build_pages()
	_add_button("NotebookClose", "notebook.close", func(): close_requested.emit())
	_add_button("NotebookPrev", "notebook.prev", func(): turn_requested.emit(page - 1))
	_add_button("NotebookNext", "notebook.next", func(): turn_requested.emit(page + 1))
	var number := Label.new()
	number.name = "PageNumber"
	number.add_theme_color_override("font_color", INK)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(number)
	show_form("tray", 0)


## Writes the pages again in the current language (after the language changes).
func relabel() -> void:
	_build_pages()
	show_form(form, page)


## One VBoxContainer per page (Page1, Page2, ...), behind the buttons, from the data and
## locale/ in the current language. Old pages are replaced.
func _build_pages() -> void:
	for child in get_children():
		if child.name.begins_with("Page") and child is VBoxContainer:
			remove_child(child)
			child.queue_free()
	var pages := GameData.notebook_pages()
	for i in pages.size():
		var lines := VBoxContainer.new()
		lines.name = "Page%d" % (i + 1)
		lines.position = Vector2(PADDING, PADDING - 2)
		lines.add_theme_constant_override("separation", 0)
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(lines)
		move_child(lines, 1 + i)
		_add_line(lines, "Title", pages[i]["title"], true)
		match pages[i]["shows"]:
			"rules":
				for line in GameData.notebook_lines(GameData.rules()):
					_wrap(_add_line(lines, "Rule%s" % str(line["id"]).to_pascal_case(), "· " + str(line["text"]), false))
			"permit_origins":
				var origins := GameData.origins()
				for o in origins:
					if origins[o]["permit"]:
						_add_line(lines, "Origin%d" % lines.get_child_count(), "· " + str(origins[o]["name"]), false)


## Shows the notebook as "tray", "cover" or "open" at `page_index` (0 is page 1).
func show_form(new_form: String, page_index: int) -> void:
	form = new_form
	page = page_index
	var pages := GameData.notebook_pages().size()
	var open := form == "open"
	_set_paper(PAPER if open else COVER)
	var cover := get_node("CoverTitle") as Label
	cover.visible = not open
	for i in pages:
		get_node("Page%d" % (i + 1)).visible = open and i == page
	for n in ["NotebookClose", "NotebookPrev", "NotebookNext", "PageNumber"]:
		get_node(n).visible = open
	(get_node("NotebookPrev") as Button).disabled = page <= 0
	(get_node("NotebookNext") as Button).disabled = page >= pages - 1
	(get_node("PageNumber") as Label).text = Locale.text("notebook.page_number", {"page": page + 1, "pages": pages})
	_fit()


func _fit() -> void:
	size = TRAY_SIZE if form == "tray" else Vector2(Sim.NOTEBOOK_SIZE)
	var cover := get_node_or_null("CoverTitle") as Control
	if cover:
		cover.size = size
	if form == "open":
		var close := get_node("NotebookClose") as Control
		close.size = close.get_combined_minimum_size()
		close.position = Vector2(size.x - close.size.x - 2, 2)
		var prev := get_node("NotebookPrev") as Control
		var next := get_node("NotebookNext") as Control
		prev.size = prev.get_combined_minimum_size()
		next.size = next.get_combined_minimum_size()
		prev.position = Vector2(2, size.y - prev.size.y - 2)
		next.position = Vector2(size.x - next.size.x - 2, size.y - next.size.y - 2)
		var number := get_node("PageNumber") as Label
		number.size = Vector2(size.x, number.get_combined_minimum_size().y)
		number.position = Vector2(0, size.y - number.size.y - 4)
	pivot_offset = size / 2


func _add_button(button_name: String, text: String, on_press: Callable) -> void:
	var b := Button.new()
	b.name = button_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	add_child(b)


func _lifts_on_press() -> bool:
	return form != "tray"


## While held, the notebook takes its tray size as soon as the cursor is over the tray, and
## its desk size (the cover, or the open page it was) as soon as the cursor leaves it, so the
## player sees where it will go before letting go. It stays centred on the cursor.
func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		_desk_form = "cover" if form == "tray" else form
	var motion := event as InputEventMouseMotion
	var cursor := position + motion.position if motion else Vector2.ZERO
	super._gui_input(event)
	if motion and is_dragging():
		var wanted := "tray" if TRAY.has_point(cursor) else _desk_form
		if wanted != form:
			show_form(wanted, page)
			position = _keep_on_desk(cursor - size / 2)
			_grab = cursor - position


## Long rule lines wrap inside the page at spaces only. (Godot's own wrapping may split a
## Korean word between syllables.) Continued lines are indented under the bullet.
func _wrap(l: Label) -> void:
	var width := Sim.NOTEBOOK_SIZE.x - PADDING * 2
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
