extends RefCounted
## The small pieces every screen is built from while the art is placeholder boxes: the shared
## colours and fonts, flat style boxes, plain coloured boxes, and lines of ink on paper.
## Preload it (`const Parts := preload("res://ui/parts.gd")`) and build with these before
## writing a new StyleBoxFlat or Label by hand. Listed in docs/programmer/code/ui-parts.md.

const PAPER := Color(0.95, 0.92, 0.84)
const EDGE := Color(0.5, 0.42, 0.33)
const INK := Color(0.3, 0.26, 0.22)
const WOOD := Color(0.62, 0.44, 0.28)
const BOLD := preload("res://assets/fonts/galmuri/Galmuri11-Bold.ttf")
const BODY := preload("res://assets/fonts/galmuri/Galmuri11.ttf")
const FONT_SIZE := 12


## A flat fill, with a border `edge_width` wide when `edge` is given.
static func flat(fill: Color, edge: Color = Color.TRANSPARENT, edge_width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	if edge != Color.TRANSPARENT:
		style.set_border_width_all(edge_width)
		style.border_color = edge
	return style


## A border with nothing inside.
static func outline(edge: Color, edge_width: int = 1) -> StyleBoxFlat:
	var style := flat(Color.TRANSPARENT, edge, edge_width)
	style.draw_center = false
	return style


## Makes `panel` look like paper: `fill` with the paper's edge.
static func paper(panel: Control, fill: Color = PAPER) -> void:
	panel.add_theme_stylebox_override("panel", flat(fill, EDGE))


## A plain coloured box the mouse passes through.
static func box(rect: Rect2, fill: Color, box_name: String = "") -> Panel:
	var b := Panel.new()
	if box_name != "":
		b.name = box_name
	b.add_theme_stylebox_override("panel", flat(fill))
	b.position = rect.position
	b.size = rect.size
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## A line of ink the mouse passes through, added to `parent`.
static func line(parent: Node, line_name: String, text: String, bold: bool = false) -> Label:
	var l := Label.new()
	if line_name != "":
		l.name = line_name
	l.text = text
	l.add_theme_color_override("font_color", INK)
	if bold:
		l.add_theme_font_override("font", BOLD)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l
