extends Control
## The day screen. For now it shows only the morning intake's numbers as text (plan step A1).
## It only reads Game.state and calls Game.do_action(); it never changes state itself.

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
	_title.text = "%d일차 · %s" % [s.day, "오전 접수 심사" if s.phase == "intake" else "오전 심사 끝"]
	_slots.text = "인력 슬롯: %d" % s.slots
	_counter.text = "승인 확인 카운터: %d" % s.counter
	_visitors.text = "찾아온 일꾼: %d명" % s.visitors
	_reputation.text = "평판: %d" % s.reputation
