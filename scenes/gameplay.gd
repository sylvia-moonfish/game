extends Control
## The day screen, laid out as plan steps B1 and B2 (안 B): the booth (창구) down the left
## with the called worker and the bell, the icon row along the top, and the desk with the
## tear-off calendar (일력), the approval counter and the called worker's documents, which
## the player drags around (scenes/desk_document.gd). The NPC feedback line runs along the
## bottom. The areas themselves are still placeholder boxes. It only reads Game.state and
## calls Game.do_action(); it never changes state itself.

## Each area's rect in game pixels. The UI test checks the scene matches these.
const AREAS := {
	"BoothArea": Rect2(0, 0, 180, 336),
	"StatusBar": Rect2(180, 0, 460, 24),
	"DeskArea": Rect2(180, 24, 460, 312),
	"FeedbackBar": Rect2(0, 336, 640, 24),
}
## Icons drawn by tools/pixel_icons.py.
const WAITING_ICON := preload("res://assets/art/icons/worker_waiting.png")
const CALLED_ICON := preload("res://assets/art/icons/worker_called.png")
const SLOT_EMPTY_ICON := preload("res://assets/art/icons/slot_empty.png")
const SLOT_FILLED_ICON := preload("res://assets/art/icons/slot_filled.png")
const COUNTER_ICON := preload("res://assets/art/icons/counter.png")
const DeskDocument := preload("res://scenes/desk_document.gd")

## The hand-over: the worker passes the documents down (small, in the booth), then they
## land on the desk from its top edge, growing to full size. Seconds.
const PASS_TIME := 0.25
const LAND_TIME := 0.3
const LAND_STAGGER := 0.06
## Size of the documents while the worker holds them, and where they start landing.
const HELD_SCALE := 0.3
const LANDING_SCALE := 0.45

@onready var _queue_icons: HBoxContainer = %QueueIcons
@onready var _slot_icons: HBoxContainer = %SlotIcons
@onready var _counter_icons: HBoxContainer = %CounterIcons
@onready var _portrait: TextureRect = %WorkerPortrait
@onready var _bell: TextureButton = %CallBell
@onready var _bell_label: Label = %BellLabel
@onready var _year: Label = %CalendarYear
@onready var _month: Label = %CalendarMonth
@onready var _day: Label = %CalendarDay
@onready var _feedback: Label = %FeedbackLine
@onready var _desk_docs: Control = %DeskDocs
@onready var _hand_over: Control = %HandOver

## Whose documents are on the desk right now (-1: nobody's). Only for noticing a new
## worker, to play the hand-over; the documents themselves come from Game.state.desk.
var _shown_worker := -1
var _tween: Tween


func _ready() -> void:
	_bell.pressed.connect(_on_bell_pressed)
	Game.state_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var s := Game.state
	# Waiting workers fill the row from the left; the one at the counter is first, lit up.
	_sync_icons(_queue_icons, "QueueIcon", s.queue.size())
	for i in s.queue.size():
		_set_icon(_queue_icons.get_child(i), CALLED_ICON if i == 0 and s.called else WAITING_ICON, true)
	# Slots on the right: an empty frame until a worker is taken on.
	_sync_icons(_slot_icons, "SlotIcon", s.slots)
	for i in s.slots:
		var filled := i < s.hired.size()
		_set_icon(_slot_icons.get_child(i), SLOT_FILLED_ICON if filled else SLOT_EMPTY_ICON, filled)
	# Approvals left on the counter.
	_sync_icons(_counter_icons, "CounterIcon", maxi(0, s.counter))
	for i in maxi(0, s.counter):
		_set_icon(_counter_icons.get_child(i), COUNTER_ICON, true)

	var at_counter := s.phase == "intake" and s.called and not s.queue.is_empty()
	# One shared bust for every worker for now; species and patience faces come later (B8).
	_portrait.visible = at_counter
	_bell.disabled = s.phase != "intake" or s.called or s.queue.is_empty()
	# Dimmed while it can't be rung.
	_bell.modulate = Color(1, 1, 1, 0.35) if _bell.disabled else Color.WHITE
	_bell_label.modulate = _bell.modulate

	var d := GameData.date_parts(s.day)
	_year.text = "%d년" % d["year"]
	_month.text = "%d월" % d["month"]
	_day.text = str(d["day"])
	_feedback.text = "(임시) 오전 심사 끝" if s.phase != "intake" else "NPC 피드백 줄 (임시)"
	_refresh_desk(s)


## Makes the documents on the desk match s.desk: a new worker's documents are built and
## handed over; otherwise each is put where the state says, in the state's stacking order.
func _refresh_desk(s: GameState) -> void:
	var worker := int(s.queue[0]["id"]) if s.called and not s.queue.is_empty() else -1
	if worker != _shown_worker or _desk_docs.get_child_count() != s.desk.size():
		_build_documents(s)
		if worker != -1 and worker != _shown_worker:
			_play_hand_over()
		_shown_worker = worker
		return
	if _tween and _tween.is_running():
		return
	var held: DeskDocument = null
	for i in s.desk.size():
		var entry: Dictionary = s.desk[i]
		var node := _desk_docs.get_node_or_null("%sDoc" % str(entry["doc"]).to_pascal_case()) as DeskDocument
		if node == null:
			continue
		if node.is_dragging():
			held = node
		else:
			node.place(Vector2(entry["x"], entry["y"]))
		_desk_docs.move_child(node, i)
	# The document in the player's hand stays on top until it is dropped (then the state agrees).
	if held:
		held.move_to_front()


func _build_documents(s: GameState) -> void:
	finish_animations()
	for child in _desk_docs.get_children():
		_desk_docs.remove_child(child)
		child.queue_free()
	if s.desk.is_empty():
		return
	var defs := {}
	for doc in GameData.documents():
		defs[doc["id"]] = doc
	var handed: Dictionary = s.queue[0]["documents"]
	for entry in s.desk:
		var node := DeskDocument.new()
		node.setup(defs[entry["doc"]], handed.get(entry["doc"], {}))
		_desk_docs.add_child(node)
		node.place(Vector2(entry["x"], entry["y"]))
		node.dropped.connect(_on_document_dropped)


func _on_document_dropped(doc: String, center: Vector2i) -> void:
	Game.do_action("move_document", {"doc": doc, "x": center.x, "y": center.y})


## The worker passes the pile down in the booth, then it lands on the desk. Only for show:
## the documents already rest where Game.state.desk says, and finish_animations() snaps there.
func _play_hand_over() -> void:
	var docs := _desk_docs.get_children()
	_tween = create_tween().set_parallel(true)
	for i in docs.size():
		var doc := docs[i] as DeskDocument
		var held := Panel.new()
		held.add_theme_stylebox_override("panel", doc.get_theme_stylebox("panel"))
		held.size = (doc.size * HELD_SCALE).round()
		held.mouse_filter = Control.MOUSE_FILTER_IGNORE
		held.position = Vector2(90 - held.size.x / 2 + (i - 1) * 6, 196 + i * 3).round()
		_hand_over.add_child(held)
		_tween.tween_property(held, "position:y", _hand_over.size.y, PASS_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		var rest := doc.position
		doc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		doc.scale = Vector2.ONE * LANDING_SCALE
		doc.position = Vector2(rest.x, -doc.size.y * 0.5).round()
		var delay := PASS_TIME + i * LAND_STAGGER
		doc.visible = false
		_tween.tween_callback(doc.show).set_delay(delay)
		_tween.tween_property(doc, "position", rest, LAND_TIME).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		_tween.tween_property(doc, "scale", Vector2.ONE, LAND_TIME).set_delay(delay).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_callback(finish_animations)


## Ends any hand-over at once and leaves everything at rest, as Game.state has it.
func finish_animations() -> void:
	if _tween:
		_tween.kill()
		_tween = null
	for child in _hand_over.get_children():
		_hand_over.remove_child(child)
		child.queue_free()
	for doc in _desk_docs.get_children():
		doc.visible = true
		doc.scale = Vector2.ONE
		doc.mouse_filter = Control.MOUSE_FILTER_STOP
	var s := Game.state
	for entry in s.desk:
		var node := _desk_docs.get_node_or_null("%sDoc" % str(entry["doc"]).to_pascal_case()) as DeskDocument
		if node:
			node.place(Vector2(entry["x"], entry["y"]))


func _on_bell_pressed() -> void:
	Game.do_action("call_next")


## Keeps exactly `count` icons named prefix0, prefix1, ... in `box`.
func _sync_icons(box: HBoxContainer, prefix: String, count: int) -> void:
	while box.get_child_count() > count:
		var last := box.get_child(box.get_child_count() - 1)
		box.remove_child(last)
		last.queue_free()
	while box.get_child_count() < count:
		var icon := TextureRect.new()
		icon.name = "%s%d" % [prefix, box.get_child_count()]
		icon.stretch_mode = TextureRect.STRETCH_KEEP
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)


func _set_icon(icon: TextureRect, texture: Texture2D, filled: bool) -> void:
	icon.texture = texture
	icon.set_meta("filled", filled)
