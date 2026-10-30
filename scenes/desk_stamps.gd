extends Control
## The stamp tray at the desk's right edge (plan step B5): the approve and deny stamps and a
## temporary hand-over button below (B6 replaces it with handing the documents back). The
## denial reasons are stickers on their own sheet (scenes/desk_stickers.gd).
##
## Clicking a stamp picks it up (the desk, scenes/gameplay.gd, carries it on the cursor and
## stamps the application where the player clicks). Handing over is an action.
## Placeholder boxes until there is art.

## The player picked up a stamp: "approve" or "deny".
signal stamp_picked(verdict: String)

const DeskDocument := preload("res://scenes/desk_document.gd")
## The tray, in desk pixels.
const RECT := Rect2(404, 36, 52, 150)
const GAP := 4

var _held := ""


func _ready() -> void:
	name = "StampTray"
	position = RECT.position
	size = RECT.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tray := Panel.new()
	tray.name = "StampTrayBox"
	tray.size = Vector2(RECT.size.x, DeskDocument.STAMP_SIZE.y * 2 + GAP * 3 + 8)
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tray)
	var y := GAP + 4
	for verdict in ["approve", "deny"]:
		var b := Button.new()
		b.name = "Stamp" + verdict.capitalize()
		b.focus_mode = Control.FOCUS_NONE
		b.flat = true
		b.position = Vector2(2, y)
		b.size = DeskDocument.STAMP_SIZE
		var face := DeskDocument.stamp_face(verdict)
		face.name = "Face"
		b.add_child(face)
		b.pressed.connect(func(): stamp_picked.emit(verdict))
		add_child(b)
		y += int(DeskDocument.STAMP_SIZE.y) + GAP

	var hand_over := Button.new()
	hand_over.name = "HandOverButton"
	hand_over.text = "desk.hand_over"
	hand_over.focus_mode = Control.FOCUS_NONE
	hand_over.position = Vector2(0, tray.size.y + GAP)
	hand_over.pressed.connect(func(): Game.do_action("hand_over"))
	add_child(hand_over)


## Shows what `s` says: stamps usable while a worker is at the counter, handing over once
## there is a verdict.
func refresh(s: GameState) -> void:
	var judging := s.phase == "intake" and s.called
	for verdict in ["approve", "deny"]:
		var b := get_node("Stamp" + verdict.capitalize()) as Button
		b.disabled = not judging
		b.modulate = Color(1, 1, 1, 0.35 if not judging else (0.45 if _held == verdict else 1.0))
	(get_node("HandOverButton") as Button).disabled = not judging or s.stamp == ""


## Which stamp the desk is holding ("" for none); that stamp looks lifted out of the tray.
func set_held(verdict: String) -> void:
	_held = verdict
	refresh(Game.state)


## Whether `point` (global) is on one of the tray's buttons, which then take the click.
func is_button_at(point: Vector2) -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Control).is_visible_in_tree() and (b as Control).get_global_rect().has_point(point):
			return true
	return false

