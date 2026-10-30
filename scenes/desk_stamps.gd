extends Control
## The stamp tray at the desk's right edge (plan step B5): the approve and deny stamps, the
## denial reasons beside it while the verdict is "deny", and a temporary hand-over button
## below (B6 replaces it with handing the documents back).
##
## Clicking a stamp picks it up (the desk, scenes/gameplay.gd, carries it on the cursor and
## stamps the application where the player clicks). Reasons and handing over are actions.
## Placeholder boxes until there is art.

## The player picked up a stamp: "approve" or "deny".
signal stamp_picked(verdict: String)

const DeskDocument := preload("res://scenes/desk_document.gd")
## The tray, in desk pixels.
const RECT := Rect2(404, 36, 52, 150)
const GAP := 4
## The picked reason's text.
const PICKED := Color(1.0, 0.82, 0.35)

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

	var list := VBoxContainer.new()
	list.name = "ReasonList"
	list.add_theme_constant_override("separation", 1)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(list)
	for id in GameData.reasons():
		var r := Button.new()
		r.name = "Reason" + str(id).to_pascal_case()
		r.toggle_mode = true
		r.focus_mode = Control.FOCUS_NONE
		r.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for state in ["font_pressed_color", "font_hover_pressed_color"]:
			r.add_theme_color_override(state, PICKED)
		r.set_meta("reason", str(id))
		r.pressed.connect(_on_reason.bind(str(id), r))
		list.add_child(r)


## Shows what `s` says: stamps usable while a worker is at the counter, the reasons while the
## verdict is "deny" (the picked one pressed), handing over once there is a verdict.
func refresh(s: GameState) -> void:
	var judging := s.phase == "intake" and s.called
	for verdict in ["approve", "deny"]:
		var b := get_node("Stamp" + verdict.capitalize()) as Button
		b.disabled = not judging
		b.modulate = Color(1, 1, 1, 0.35 if not judging else (0.45 if _held == verdict else 1.0))
	(get_node("HandOverButton") as Button).disabled = not judging or s.stamp == ""
	var list := get_node("ReasonList") as VBoxContainer
	list.visible = judging and s.stamp == "deny"
	for r in list.get_children():
		var id := str(r.get_meta("reason"))
		(r as Button).text = GameData.reason_name(id)
		(r as Button).set_pressed_no_signal(s.reason == id)
	list.reset_size()
	list.position = Vector2(-list.get_combined_minimum_size().x - GAP, 0)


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


## The picked reason again clears it (사유 없음); another one replaces it.
func _on_reason(id: String, button: Button) -> void:
	Game.do_action("set_reason", {"reason": "" if Game.state.reason == id else id})
	button.set_pressed_no_signal(Game.state.reason == id)
