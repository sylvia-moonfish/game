extends Control
## The day screen, laid out as plan step B1 (안 B): the booth (창구) down the left, a status
## bar and the desk on the right, and the NPC feedback line along the bottom. The areas are
## placeholder boxes for now. It only reads Game.state and calls Game.do_action(); it never
## changes state itself.

## Each area's rect in game pixels. The UI test checks the scene matches these.
const AREAS := {
	"BoothArea": Rect2(0, 0, 180, 336),
	"StatusBar": Rect2(180, 0, 460, 36),
	"DeskArea": Rect2(180, 36, 460, 300),
	"FeedbackBar": Rect2(0, 336, 640, 24),
}

@onready var _title: Label = %PhaseTitle
@onready var _slots: Label = %SlotsLabel
@onready var _counter: Label = %CounterLabel
@onready var _visitors: Label = %VisitorsLabel
@onready var _reputation: Label = %ReputationLabel


func _ready() -> void:
	Game.state_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var s := Game.state
	_title.text = "%d일차 · %s · %s" % [s.day, GameData.date_text(s.day), "오전 접수 심사" if s.phase == "intake" else "오전 심사 끝"]
	_slots.text = "인력 슬롯 %d/%d" % [s.hired.size(), s.slots]
	_counter.text = "카운터 %d" % s.counter
	_visitors.text = "찾아온 일꾼 %d명" % s.visitors
	_reputation.text = "평판 %d" % s.reputation
