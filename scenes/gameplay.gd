extends Control
## The day screen, laid out as plan steps B1 and B2 (안 B): the booth (창구) down the left
## with the called worker and the bell, the icon row along the top, and the desk with the
## tear-off calendar (일력) and the approval counter. The NPC feedback line runs along the
## bottom. Apart from the worker's bust, the calendar and the bell, everything is a
## placeholder box for now. It only reads Game.state and calls Game.do_action(); it never
## changes state itself.

## Each area's rect in game pixels. The UI test checks the scene matches these.
const AREAS := {
	"BoothArea": Rect2(0, 0, 180, 336),
	"StatusBar": Rect2(180, 0, 460, 24),
	"DeskArea": Rect2(180, 24, 460, 312),
	"FeedbackBar": Rect2(0, 336, 640, 24),
}
const ICON_SIZE := Vector2(14, 16)
const COUNTER_ICON_SIZE := Vector2(12, 16)

const QUEUE_COLOR := Color(0.62, 0.72, 0.86)
const CALLED_COLOR := Color(1.0, 0.92, 0.62)
const SLOT_COLOR := Color(0.62, 0.86, 0.66)
const COUNTER_COLOR := Color(0.95, 0.85, 0.55)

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
	_sync_icons(_queue_icons, "QueueIcon", s.queue.size(), ICON_SIZE)
	for i in s.queue.size():
		_set_icon(_queue_icons.get_child(i), CALLED_COLOR if i == 0 and s.called else QUEUE_COLOR, true)
	# Slots on the right: an outline while empty, filled once a worker is taken on.
	_sync_icons(_slot_icons, "SlotIcon", s.slots, ICON_SIZE)
	for i in s.slots:
		_set_icon(_slot_icons.get_child(i), SLOT_COLOR, i < s.hired.size())
	# Approvals left on the counter.
	_sync_icons(_counter_icons, "CounterIcon", maxi(0, s.counter), COUNTER_ICON_SIZE)
	for i in maxi(0, s.counter):
		_set_icon(_counter_icons.get_child(i), COUNTER_COLOR, true)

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
func _sync_icons(box: HBoxContainer, prefix: String, count: int, icon_size: Vector2) -> void:
	while box.get_child_count() > count:
		var last := box.get_child(box.get_child_count() - 1)
		box.remove_child(last)
		last.queue_free()
	while box.get_child_count() < count:
		var icon := Panel.new()
		icon.name = "%s%d" % [prefix, box.get_child_count()]
		icon.custom_minimum_size = icon_size
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon)


func _set_icon(icon: Panel, color: Color, filled: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color if filled else Color(color, 0.0)
	style.set_border_width_all(1)
	style.border_color = color
	icon.add_theme_stylebox_override("panel", style)
	icon.set_meta("filled", filled)
