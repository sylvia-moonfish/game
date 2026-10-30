extends Control
## The tools lying on the desk beside the notebook's tray, drawn over the papers: the approve
## and deny stamps (plan step B5) and the quill (점검 깃펜) in its ink pot, for pointing out
## evidence.
##
## Clicking a stamp or the quill picks it up: it leaves its place, where a mark shows it will
## come back to, and the desk (scenes/gameplay.gd) carries it on the cursor. A stamp stamps the
## application where the player clicks, the quill points at two spots.
## Placeholder boxes until there is art.

## The player picked up a stamp: "approve" or "deny".
signal stamp_picked(verdict: String)
## The player picked up the quill (점검 깃펜) to point out evidence.
signal quill_picked

const DeskDocument := preload("res://scenes/desk_document.gd")
## Where the tools lie, in desk pixels: to the right of the notebook's tray, along its bottom.
const RECT := Rect2(66, 264, 148, 44)
const GAP := 6
const WOOD := Color(0.62, 0.44, 0.28)
const FEATHER := Color(0.88, 0.86, 0.8)
const NIB := Color(0.15, 0.13, 0.12)
## A stamp: its handle stands on its face.
const HANDLE := Vector2(20, 24)
const BODY_SIZE := Vector2(DeskDocument.STAMP_SIZE.x, DeskDocument.STAMP_SIZE.y + HANDLE.y)
const POT := Vector2(28, 18)
const QUILL_SIZE := Vector2(24, 44)
const QUILL_LEAN := 0.5

var _held := ""


## A whole stamp as it stands on the desk: the handle over the inked face (BODY_SIZE).
static func stamp_body(verdict: String) -> Control:
	var body := Control.new()
	body.name = "Body"
	body.size = BODY_SIZE
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_box(Rect2((BODY_SIZE.x - HANDLE.x) / 2, 0, HANDLE.x, HANDLE.y), WOOD))
	var face := DeskDocument.stamp_face(verdict)
	face.name = "Face"
	face.position.y = HANDLE.y
	body.add_child(face)
	return body


## The quill, leaning, with its nib at the bottom-left corner of QUILL_SIZE.
static func quill_body() -> Control:
	var body := Control.new()
	body.name = "Body"
	body.size = QUILL_SIZE
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var feather := _box(Rect2(0, 0, 6, QUILL_SIZE.y), FEATHER)
	feather.pivot_offset = Vector2(0, QUILL_SIZE.y)
	feather.rotation = QUILL_LEAN
	feather.add_child(_box(Rect2(0, QUILL_SIZE.y - 8, 6, 8), NIB))
	body.add_child(feather)
	return body


static func _box(rect: Rect2, color: Color) -> Panel:
	var box := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color
	box.add_theme_stylebox_override("panel", style)
	box.position = rect.position
	box.size = rect.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box


func _ready() -> void:
	name = "StampTray"
	position = RECT.position
	size = RECT.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x := 0.0
	for verdict in ["approve", "deny"]:
		var b := _tool_button("Stamp" + verdict.capitalize(), x, BODY_SIZE.x)
		var spot := _box(Rect2(0, HANDLE.y, BODY_SIZE.x, DeskDocument.STAMP_SIZE.y), Color(0, 0, 0, 0.25))
		spot.name = "Spot"
		b.add_child(spot)
		b.add_child(stamp_body(verdict))
		b.pressed.connect(func(): stamp_picked.emit(verdict))
		x += BODY_SIZE.x + GAP
	var quill := _tool_button("QuillButton", x, RECT.size.x - x)
	var body := quill_body()
	body.position = Vector2(8, RECT.size.y - QUILL_SIZE.y - 2)
	quill.add_child(body)
	quill.add_child(_box(Rect2(2, RECT.size.y - POT.y, POT.x, POT.y), NIB))
	quill.pressed.connect(func(): quill_picked.emit())


func _tool_button(button_name: String, x: float, width: float) -> Button:
	var b := Button.new()
	b.name = button_name
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.position = Vector2(x, 0)
	b.size = Vector2(width, RECT.size.y)
	add_child(b)
	return b


## Shows what `s` says: the tools are usable while a worker is at the counter.
func refresh(s: GameState) -> void:
	var judging := s.phase == "intake" and s.called
	for n in ["StampApprove", "StampDeny", "QuillButton"]:
		(get_node(n) as Button).disabled = not judging


## What the desk is holding: "approve", "deny", "quill" or "" for nothing; that tool leaves its
## place on the desk.
func set_held(verdict: String) -> void:
	_held = verdict
	(get_node("StampApprove/Body") as Control).visible = verdict != "approve"
	(get_node("StampDeny/Body") as Control).visible = verdict != "deny"
	(get_node("QuillButton/Body") as Control).visible = verdict != "quill"


## Whether `point` (global) is on one of the tools, which then take the click.
func is_button_at(point: Vector2) -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Control).is_visible_in_tree() and (b as Control).get_global_rect().has_point(point):
			return true
	return false
