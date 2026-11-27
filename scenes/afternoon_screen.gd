extends Panel
## The afternoon (오후 인력 배치), covering the screen: the village map (MapLots, the places where
## buildings will go) with each mission's progress, today's staff as a hand of cards along the
## bottom left (StaffCards), and the button that ends it. The player drags a card onto a mission
## to send that worker there.
##
## It draws the state it is given (refresh) and tells what the player did with its three
## signals; the day screen (scenes/gameplay.gd) runs the actions. Give it its size before it
## enters the tree. Placeholder boxes until there is art.

## The player let a worker's card go on a mission: send them there (the assign action's args).
signal assign_requested(worker: int, mission: String)
## The player brought a sent worker's mark back to the strip (the unassign action's arg).
signal unassign_requested(worker: int)
## The player ended the afternoon and the bars have filled (at once, with nobody sent).
signal end_requested

const DeskDocument := preload("res://scenes/desk_document.gd")
const Parts := preload("res://ui/parts.gd")
## The afternoon screen's ground and how far its button sits from the corner (placeholder).
const AFTERNOON_GROUND := Color(0.3, 0.36, 0.27)
const AFTERNOON_MARGIN := 16
## The village map on the afternoon screen: where each place for a building lies (in screen
## pixels; GameData.LOT_COUNT of them), and how each looks. Placeholder boxes until there is art.
const MAP_LOTS := [
	Rect2(64, 48, 88, 56), Rect2(200, 40, 88, 56), Rect2(368, 52, 88, 56),
	Rect2(504, 64, 88, 56), Rect2(120, 152, 88, 56), Rect2(296, 144, 88, 56),
	Rect2(456, 168, 88, 56),
]
## Each stage of a place (see _refresh_lots): its ground and its edge.
const LOT_LOOK := {
	"empty": [Color(0.55, 0.47, 0.34), Color(0.4, 0.33, 0.24)],
	"open": [Color(0.55, 0.47, 0.34), Color(0.95, 0.85, 0.45)],
	"building": [Color(0.5, 0.42, 0.3), Color(0.95, 0.85, 0.45)],
	"done": [Color(0.42, 0.5, 0.62), Color(0.27, 0.33, 0.42)],
}
## What a place says at each stage.
const LOT_WORD := {"empty": "map.lot_empty", "open": "map.lot_open", "building": "map.lot_building", "done": "map.lot_done"}
const LOT_INK := Color(0.95, 0.92, 0.84)
## The progress bar along the bottom of a place with a mission.
const LOT_BAR_HEIGHT := 6
const LOT_BAR_INSET := 6
const BAR_GROUND := Color(0.25, 0.2, 0.15)
const BAR_FILL := Color(0.95, 0.85, 0.45)
const BAR_EXPECT := Color(0.95, 0.85, 0.45, 0.45)
## A worker's mark under the place they are sent to; the frame round the place a carried card
## would go to; how faint a card is while it is carried.
const CREW_MARK := Vector2(16, 16)
const DROP_EDGE := Color(1, 1, 1)
const CARRIED_ALPHA := 0.4
## Ending the afternoon, each place someone was sent to fills its bar in turn: how long a bar
## takes to fill, and the pause before each one and before the report.
const WORK_FILL_TIME := 0.6
const WORK_PAUSE := 0.3
## Today's staff along the bottom left, held like a hand of cards: the strip they lie in (down to
## the screen's bottom edge), a card in the hand, and the larger card the cursor pulls up out of
## it (the same one a crew mark shows and a carried card is). In the hand only each card's top
## shows, its name: HAND_PEEK in the middle of the hand, HAND_ARC less at its ends, so the tops
## make an arc. Cards overlap at least HAND_OVERLAP, more when they don't fit.
const STAFF_TRAY := Rect2(16, 296, 400, 64)
const HAND_CARD := Vector2(100, 52)
const STAFF_CARD := Vector2(112, 56)
const HAND_PEEK := 22
const HAND_ARC := 4
const HAND_OVERLAP := 28
const STAFF_GAP := 4

## The state last drawn (refresh), for the cards and the button to read when they are used.
var _state: GameState
## Whose cards show and where they are sent, to build them again only when that changes, and
## the large card shown under the cursor.
var _staff_shown: Array = []
var _staff_zoom: Control
## While a worker's card is carried: their large card under the cursor, and the place on the map
## it would go to (-1: none). Only on screen; the day screen sends them when it is let go.
var _carried: Panel
var _drop_lot := -1
## While the bars fill at the end of the afternoon (only on screen; the progress is added when
## they are done and the day screen ends the afternoon).
var _work_tween: Tween


func _init() -> void:
	name = "AfternoonScreen"
	add_theme_stylebox_override("panel", Parts.flat(AFTERNOON_GROUND))
	visible = false


func _ready() -> void:
	var title := Label.new()
	title.name = "AfternoonTitle"
	title.text = "afternoon.title"
	title.add_theme_font_override("font", Parts.BOLD)
	title.position = Vector2(AFTERNOON_MARGIN, 8)
	add_child(title)
	var lots := Control.new()
	lots.name = "MapLots"
	lots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lots)
	for i in MAP_LOTS.size():
		lots.add_child(_map_lot(i, MAP_LOTS[i]))
	var cards := Control.new()
	cards.name = "StaffCards"
	cards.position = STAFF_TRAY.position
	cards.size = STAFF_TRAY.size
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cards)
	var none := Label.new()
	none.name = "StaffNone"
	none.text = "afternoon.staff_none"
	none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	none.position = STAFF_TRAY.position
	none.size = STAFF_TRAY.size
	add_child(none)
	var end := Button.new()
	end.name = "EndAfternoonButton"
	end.text = "afternoon.end"
	end.focus_mode = Control.FOCUS_NONE
	end.pressed.connect(_play_work)
	add_child(end)
	# Kept in the bottom right corner, growing to the left, whatever the language.
	end.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	end.grow_vertical = Control.GROW_DIRECTION_BEGIN
	end.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, AFTERNOON_MARGIN)
	# The card under the cursor, shown large above everything else on the screen.
	_staff_zoom = Control.new()
	_staff_zoom.name = "StaffZoom"
	_staff_zoom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_staff_zoom.visible = false
	add_child(_staff_zoom)
	# Over everything while the bars fill, so nothing is touched until the afternoon ends.
	var cover := Control.new()
	cover.name = "WorkCover"
	cover.size = size
	cover.visible = false
	add_child(cover)


## A place on the map where a building will go: its mission's name, how it stands, a bar of the
## mission's progress, and under it the marks of the workers sent there. _refresh_lots() and
## refresh() fill them in from the state.
func _map_lot(i: int, rect: Rect2) -> Panel:
	var lot := Panel.new()
	lot.name = "MapLot%d" % i
	lot.position = rect.position
	lot.size = rect.size
	lot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.set_border_width_all(1)
	lot.add_theme_stylebox_override("panel", style)
	for line in [["Name", 6.0, true], ["State", 20.0, false]]:
		var l := Label.new()
		l.name = line[0]
		l.add_theme_color_override("font_color", LOT_INK)
		if line[2]:
			l.add_theme_font_override("font", Parts.BOLD)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		l.position = Vector2(2, line[1])
		l.size = Vector2(rect.size.x - 4, 14)
		lot.add_child(l)
	var bar_at := Vector2(LOT_BAR_INSET, rect.size.y - LOT_BAR_INSET - LOT_BAR_HEIGHT)
	var bar := Parts.box(Rect2(bar_at, Vector2(rect.size.x - LOT_BAR_INSET * 2, LOT_BAR_HEIGHT)), BAR_GROUND, "Bar")
	lot.add_child(bar)
	bar.add_child(Parts.box(Rect2(0, 0, 0, LOT_BAR_HEIGHT), BAR_FILL, "Fill"))
	bar.add_child(Parts.box(Rect2(0, 0, 0, LOT_BAR_HEIGHT), BAR_EXPECT, "Expect"))
	# The marks of the workers sent here, under the place.
	var crew := Control.new()
	crew.name = "Crew"
	crew.position = Vector2(0, rect.size.y + 2)
	crew.size = Vector2(rect.size.x, CREW_MARK.y)
	crew.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lot.add_child(crew)
	return lot


## Each place on the map shows the mission there (Sim.mission_at): an empty lot without one; with
## one its name, how it stands (Sim.mission_stage) and its progress, until it is built, with the
## progress the workers sent there will add (Sim.afternoon_result) in a paler part of the bar.
## Its "stage" meta is "empty", "open", "building" or "done". While a card is carried, the place
## it would go to is framed.
func _refresh_lots(s: GameState) -> void:
	if _work_tween:
		return
	var lots := get_node("MapLots")
	# Where each mission someone is sent to will stand after today's work.
	var progress_after := {}
	for r in Sim.afternoon_result(s):
		progress_after[r["mission"]] = r["progress"]
	for i in lots.get_child_count():
		var lot := lots.get_child(i) as Panel
		var mission := Sim.mission_at(s, i)
		var stage := "empty" if mission.is_empty() else Sim.mission_stage(mission)
		lot.set_meta("stage", stage)
		var style := lot.get_theme_stylebox("panel") as StyleBoxFlat
		style.bg_color = LOT_LOOK[stage][0]
		style.border_color = DROP_EDGE if i == _drop_lot else LOT_LOOK[stage][1]
		var name_line := lot.get_node("Name") as Label
		var state_line := lot.get_node("State") as Label
		name_line.text = "" if mission.is_empty() else GameData.text_of("mission", mission["id"])
		state_line.text = Locale.text(LOT_WORD[stage])
		# Without a mission the word sits in the middle of the lot.
		state_line.position.y = (lot.size.y - state_line.size.y) / 2 if mission.is_empty() else 20.0
		var bar := lot.get_node("Bar") as Control
		bar.visible = stage in ["open", "building"]
		if bar.visible:
			var done := _bar_length(bar, mission["progress"], mission["work"])
			var after := _bar_length(bar, progress_after.get(mission["id"], mission["progress"]), mission["work"])
			(bar.get_node("Fill") as Control).size.x = done
			var expect := bar.get_node("Expect") as Control
			expect.position.x = done
			expect.size.x = after - done


## How much of `bar` is filled at `progress` of `work`, in whole pixels.
func _bar_length(bar: Control, progress: int, work: int) -> float:
	return roundf(bar.size.x * clampf(float(progress) / work, 0.0, 1.0))


## The afternoon's end: one after another, in the order Sim.afternoon_result gives them, each
## place someone was sent to fills its bar with the progress they add (the paler part turning
## solid), and one it finishes turns built; then end_requested asks for the afternoon to end,
## which adds that same result and brings the report.
## Nothing can be touched meanwhile. With nobody sent, the report comes at once.
func _play_work() -> void:
	if _work_tween:
		return
	var s := _state
	var lots := get_node("MapLots")
	var result := Sim.afternoon_result(s)
	if result.is_empty():
		end_requested.emit()
		return
	_end_carry()
	_hide_staff_zoom()
	(get_node("WorkCover") as Control).visible = true
	_work_tween = create_tween()
	for r in result:
		var lot := lots.get_child(Sim.find_mission(s, r["mission"])["lot"]) as Panel
		var bar := lot.get_node("Bar") as Control
		var fill := bar.get_node("Fill") as Control
		var expect := bar.get_node("Expect") as Control
		var from := fill.size.x
		var to := _bar_length(bar, r["progress"], r["work"])
		_work_tween.tween_interval(WORK_PAUSE)
		_work_tween.tween_method(_fill_bar.bind(fill, expect, to), from, to, WORK_FILL_TIME)
		if r["built"]:
			_work_tween.tween_callback(_show_built.bind(lot))
	_work_tween.tween_interval(WORK_PAUSE)
	_work_tween.tween_callback(_end_work)


func _fill_bar(x: float, fill: Control, expect: Control, to: float) -> void:
	fill.size.x = roundf(x)
	expect.position.x = fill.size.x
	expect.size.x = to - fill.size.x


## A place whose mission the work just finished, shown built.
func _show_built(lot: Panel) -> void:
	lot.set_meta("stage", "done")
	var style := lot.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = LOT_LOOK["done"][0]
	style.border_color = LOT_LOOK["done"][1]
	(lot.get_node("State") as Label).text = Locale.text(LOT_WORD["done"])
	(lot.get_node("Bar") as Control).visible = false


## The bars are full: asks for the afternoon to end (end_requested).
func _end_work() -> void:
	if _work_tween:
		_work_tween.kill()
	_work_tween = null
	(get_node("WorkCover") as Control).visible = false
	end_requested.emit()


## Today's staff (s.hired), in the order they came: those not sent anywhere as a hand of cards
## along the bottom left, fanned in an arc, each over the last (with nobody taken on, a note says
## so); those sent to a mission as small marks under its place
## (CrewMark0, ...), likewise. Rebuilt only when that changes (or the language does).
func refresh(s: GameState) -> void:
	_state = s
	visible = s.phase == "afternoon"
	_refresh_lots(s)
	var shown := [s.hired.map(func(w): return w["id"]), s.dispatch.duplicate(true)]
	if shown == _staff_shown:
		return
	_staff_shown = shown
	_hide_staff_zoom()
	var cards := get_node("StaffCards") as Control
	for card in cards.get_children():
		card.queue_free()
		cards.remove_child(card)
	var waiting := s.hired.filter(func(w): return not Sim.is_sent(s, w["id"]))
	for i in waiting.size():
		var card := _staff_card(waiting[i], "StaffCard%d" % i, HAND_CARD)
		card.set_meta("rest", _hand_spot(i, waiting.size()))
		card.position = card.get_meta("rest")
		_hold_staff(card, waiting[i])
		cards.add_child(card)
	(get_node("StaffNone") as Control).visible = s.hired.is_empty()
	var lots := get_node("MapLots")
	for lot in lots.get_children():
		var crew := lot.get_node("Crew") as Control
		for mark in crew.get_children():
			mark.queue_free()
			crew.remove_child(mark)
		var mission := Sim.mission_at(s, lot.get_index())
		if mission.is_empty():
			continue
		var ids := Sim.crew(s, mission["id"])
		var mark_step := CREW_MARK.x + 2
		if ids.size() > 1:
			mark_step = minf(mark_step, (crew.size.x - CREW_MARK.x) / (ids.size() - 1))
		for i in ids.size():
			var w: Dictionary = s.hired.filter(func(h): return h["id"] == ids[i])[0]
			var mark := _crew_mark(w, i)
			mark.position = Vector2(roundf(i * mark_step), 0)
			crew.add_child(mark)


## Where card `i` of `count` rests in the hand (in the strip): the hand centred in the strip,
## the cards overlapping, the middle ones showing more of themselves than the ends.
func _hand_spot(i: int, count: int) -> Vector2:
	var step := HAND_CARD.x - HAND_OVERLAP
	if count > 1:
		step = minf(step, (STAFF_TRAY.size.x - HAND_CARD.x) / (count - 1))
	var width := HAND_CARD.x + step * (count - 1)
	var x := (STAFF_TRAY.size.x - width) / 2 + i * step
	# -1 at the left end, 0 in the middle, 1 at the right end.
	var from_middle := 0.0 if count < 2 else (i - (count - 1) / 2.0) / ((count - 1) / 2.0)
	var peek := HAND_PEEK - HAND_ARC * from_middle * from_middle
	return Vector2(roundf(x), roundf(STAFF_TRAY.size.y - peek))


## A mark under a mission's place for a worker sent there: the first letter of their name. It
## shows the large card and is dragged like a small card.
func _crew_mark(w: Dictionary, i: int) -> Panel:
	var mark := _card_panel("CrewMark%d" % i, CREW_MARK)
	var letter := _card_line(mark, "Name", Sim.worker_name(w).left(1), true)
	letter.size = CREW_MARK
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.set_meta("worker", w["id"])
	mark.mouse_entered.connect(_show_staff_zoom.bind(mark, w))
	mark.mouse_exited.connect(_hide_staff_zoom)
	mark.gui_input.connect(_on_staff_input.bind(mark, w))
	return mark


## A card in the hand: the cursor over it pulls it up (_pull_card); it is dragged to send them out.
func _hold_staff(card: Control, w: Dictionary) -> void:
	card.mouse_entered.connect(_pull_card.bind(card, true))
	card.mouse_exited.connect(_pull_card.bind(card, false))
	card.gui_input.connect(_on_staff_input.bind(card, w))


## Pulled up, a card in the hand comes out in front of the others, grown to the large card's
## size, all of it showing, its bottom on the screen's; let go, it goes back to its place in the
## hand. Its rect always covers where it rests, so the cursor that pulled it stays on it. Not
## while a card is being carried.
func _pull_card(card: Control, up: bool) -> void:
	if (up and _carried) or card.is_queued_for_deletion():
		return
	var rest: Vector2 = card.get_meta("rest")
	var cards := card.get_parent()
	if up:
		cards.move_child(card, -1)
		_lay_staff_card(card, STAFF_CARD)
		var x := clampf(rest.x - (STAFF_CARD.x - HAND_CARD.x) / 2, -STAFF_TRAY.position.x, size.x - STAFF_TRAY.position.x - STAFF_CARD.x)
		card.position = Vector2(roundf(x), STAFF_TRAY.size.y - STAFF_CARD.y)
	else:
		# Put back in its place later: the screen may be leaving the tree, which forbids it now.
		_order_hand.call_deferred()
		_lay_staff_card(card, HAND_CARD)
		card.position = rest
	card.set_meta("pulled", up)


## Where a card goes in the hand's drawing order: by its number, a pulled-up one after all.
func _hand_rank(card: Node) -> int:
	return int(String(card.name).trim_prefix("StaffCard")) + (100000 if card.get_meta("pulled", false) else 0)


## The cards in the hand in their order again, each over the last, a pulled-up one in front.
func _order_hand() -> void:
	var cards := get_node("StaffCards")
	var order := cards.get_children()
	order.sort_custom(func(a: Node, b: Node) -> bool: return _hand_rank(a) < _hand_rank(b))
	for i in order.size():
		cards.move_child(order[i], i)


## Pressed, a worker's card (or mark) is carried as their large card under the cursor; the place
## it would go to is framed. Let go on a mission that isn't built, they are sent there
## (assign); let go on the strip of waiting staff, they are taken off their mission (unassign);
## anywhere else nothing changes.
func _on_staff_input(event: InputEvent, card: Control, w: Dictionary) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		card.accept_event()
		if button.pressed:
			_hide_staff_zoom()
			if card.has_meta("rest"):
				_pull_card(card, false)
			_carried = _staff_card(w, "StaffDragged", STAFF_CARD)
			add_child(_carried)
			card.modulate.a = CARRIED_ALPHA
			_carry_to(button.global_position)
		elif _carried:
			_drop_staff(w, button.global_position)
		return
	var motion := event as InputEventMouseMotion
	if motion and _carried:
		card.accept_event()
		_carry_to(motion.global_position)


func _carry_to(cursor: Vector2) -> void:
	var at := cursor - global_position - STAFF_CARD / 2
	_carried.position = at.clamp(Vector2.ZERO, size - STAFF_CARD).round()
	var lot := _lot_under(cursor)
	_drop_lot = lot if lot >= 0 and Sim.takes_workers(_state, Sim.mission_at(_state, lot)["id"]) else -1
	_refresh_lots(_state)


## The place on the map with a mission under `point` (global), or -1.
func _lot_under(point: Vector2) -> int:
	for lot in get_node("MapLots").get_children():
		if (lot as Control).get_global_rect().has_point(point) and not Sim.mission_at(_state, lot.get_index()).is_empty():
			return lot.get_index()
	return -1


func _drop_staff(w: Dictionary, cursor: Vector2) -> void:
	var lot := _drop_lot
	_end_carry()
	var tray := Rect2(global_position + STAFF_TRAY.position, STAFF_TRAY.size)
	# The cards are built again either way, so the carried one isn't left faint. (Deferred: the
	# card is still handling its input.)
	_staff_shown = []
	if lot >= 0:
		assign_requested.emit.call_deferred(w["id"], Sim.mission_at(_state, lot)["id"])
	elif Sim.is_sent(_state, w["id"]) and tray.has_point(cursor):
		unassign_requested.emit.call_deferred(w["id"])
	else:
		_redraw.call_deferred()


## Draws the state again as it is by then.
func _redraw() -> void:
	refresh(_state)


func _end_carry() -> void:
	if _carried:
		_carried.queue_free()
		_carried = null
	_drop_lot = -1
	_refresh_lots(_state)


## The large card for `w` over its card or mark `small`, its bottom on the small one's top
## edge, kept on the screen. Not while a card is being carried.
func _show_staff_zoom(small: Control, w: Dictionary) -> void:
	_hide_staff_zoom()
	if _carried:
		return
	_staff_zoom.add_child(_staff_card(w, "StaffCardLarge", STAFF_CARD))
	var at := small.global_position - global_position + Vector2(0, -STAFF_CARD.y - STAFF_GAP)
	_staff_zoom.position = at.clamp(Vector2.ZERO, size - STAFF_CARD).round()
	_staff_zoom.visible = true


## A worker's card, `card_size` (HAND_CARD in the hand, STAFF_CARD otherwise): the name, then
## the species and origin as their papers give them. Only a card in the hand takes the mouse.
func _staff_card(w: Dictionary, card_name: String, card_size: Vector2) -> Panel:
	var card := _card_panel(card_name, card_size)
	if card_size != HAND_CARD:
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for line in [["Name", Sim.worker_name(w), true], ["Species", _worker_field(w, "species"), false], ["Origin", _worker_field(w, "origin"), false]]:
		_card_line(card, line[0], line[1], line[2])
	_lay_staff_card(card, card_size)
	return card


## Sizes a worker's card and sets its lines from the top, with a margin that grows with it.
func _lay_staff_card(card: Control, card_size: Vector2) -> void:
	card.size = card_size
	var inset := Vector2(DeskDocument.PADDING, DeskDocument.PADDING) + (card_size - HAND_CARD) / 2
	# The name stands apart, so the hand can show it without the line under it.
	var y := inset.y - 2
	for line in [["Name", 20], ["Species", 14], ["Origin", 14]]:
		var l := card.get_node(line[0]) as Control
		l.position = Vector2(inset.x, y)
		l.size = Vector2(card_size.x - inset.x * 2, 14)
		y += line[1]


func _hide_staff_zoom() -> void:
	if _staff_zoom == null:
		return
	for child in _staff_zoom.get_children():
		child.queue_free()
		_staff_zoom.remove_child(child)
	_staff_zoom.visible = false


## A paper-coloured card box (placeholder until there is art).
func _card_panel(card_name: String, card_size: Vector2) -> Panel:
	var card := Panel.new()
	card.name = card_name
	card.size = card_size
	Parts.paper(card)
	return card


func _card_line(card: Control, line_name: String, text: String, bold: bool) -> Label:
	var l := Parts.line(card, line_name, text, bold)
	l.clip_text = true
	return l


## "Field: value" for the first field of `type` on the worker's papers, handed in or still held;
## "" if none has one.
func _worker_field(w: Dictionary, type: String) -> String:
	for doc in GameData.documents():
		var values: Dictionary = w["documents"].get(doc["id"], w.get("held", {}).get(doc["id"], {}))
		for f in doc["fields"]:
			if f["type"] == type and values.has(f["id"]):
				return Locale.text("doc.field", {"field": f["name"], "value": GameData.field_text(values[f["id"]], type)})
	return ""


## The language changed: the cards are built again at the next refresh.
func relabel() -> void:
	_staff_shown = [null]


## Ends the filling of the bars at once, and with it the afternoon.
func finish_animations() -> void:
	if _work_tween:
		_end_work()
