extends Control
## The day screen, laid out as plan steps B1 and B2 (안 B): the booth (창구) down the left
## with the called worker and the bell, the icon row along the top, and the desk with the
## tear-off calendar (일력) and the approval counter. The NPC feedback line runs along the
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
