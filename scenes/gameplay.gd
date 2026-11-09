extends Control
## The day screen, laid out as plan steps B1 and B2 (안 B): the booth (창구) down the left
## with the called worker and the bell, the icon row along the top, and the desk with the
## tear-off calendar (일력), the approval counter, the notebook of basic rules
## (scenes/desk_notebook.gd) with its tray, and the called worker's documents, which the player drags
## around (scenes/desk_document.gd). The NPC feedback line runs along the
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
const DeskNotebook := preload("res://scenes/desk_notebook.gd")
const DeskScroll := preload("res://scenes/desk_scroll.gd")
const DeskStamps := preload("res://scenes/desk_stamps.gd")
const DeskReport := preload("res://scenes/desk_report.gd")
const PauseMenu := preload("res://scenes/pause_menu.gd")

## The hand-over: the worker passes the documents down (small, in the booth), then they
## land on the desk from its top edge, growing to full size. Seconds.
const PASS_TIME := 0.25
const LAND_TIME := 0.3
const LAND_STAGGER := 0.06
## Size of the documents while the worker holds them, and where they start landing.
const HELD_SCALE := 0.3
const LANDING_SCALE := 0.45
## How long a pointed-out pair stays on screen, in seconds.
const FLASH_TIME := 1.2
## Each step of the quill's shake (a wrong pick, or a click on no spot), in seconds.
const SHAKE_STEP := 0.05
## A stamp in hand: how faint the mark it will leave, and how far above it the stamp is held.
const HELD_MARK_ALPHA := 0.5
const HELD_LIFT := 4.0
## The officer (담당자), who sits to the player's right and takes approved applications, reaches
## in diagonally from the desk's bottom right corner, palm up. In desk pixels: where holding an
## approved application brings the arm out; where the middle of the hand rests; the way the arm
## runs from the hand back to the corner; how far along that it slides out of sight; and how
## near the hand a held application's centre must come to snap onto it. Placeholder boxes until
## there is art.
const OFFICER_SLOT := Rect2(300, 90, 160, 222)
const OFFICER_HAND_AT := Vector2(352, 200)
const OFFICER_ARM_ANGLE := PI / 4
const OFFICER_REACH := 210.0
const OFFICER_SNAP := 60.0
const OFFICER_HAND := Vector2(44, 36)
const OFFICER_FOREARM := Vector2(110, 28)
const OFFICER_SLEEVE := Vector2(200, 36)
const OFFICER_SKIN := Color(0.85, 0.65, 0.5)
const OFFICER_CLOTH := Color(0.9, 0.87, 0.78)
const ARM_TIME := 0.15
## The frame around the booth while a denied application is carried.
const BOOTH_HINT_INK := Color(0.95, 0.85, 0.45)
## The mark by the worker's face that shows their patience (Sim.patience_stage): placeholder
## until there are faces. Where it sits in the booth, its look for each stage, and how the
## worker's face is tinted when angry.
const PATIENCE_MARK := Rect2(130, 28, 36, 22)
const PATIENCE_LOOK := {
	"nervous": {"text": "...", "color": Color(0.85, 0.66, 0.25)},
	"angry": {"text": "!!", "color": Color(0.75, 0.2, 0.18)},
}
const ANGRY_TINT := Color(1, 0.82, 0.8)
## The worker leaving the counter: how far down they go and for how long, in seconds.
const LEAVE_DROP := 40.0
const LEAVE_TIME := 0.3
## Where the ask-for-documents button sits in the booth (placeholder).
const ASK_AT := Vector2(46, 240)
## Where the button that ends the day sits, above that (placeholder; later a lever).
const DAY_BUTTON_AT := Vector2(46, 216)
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
var _notebook: DeskNotebook
var _scroll: DeskScroll
var _stamps: DeskStamps
## The stamp the player is holding: "", "approve" or "deny". Only on screen, like a drag;
## stamping the application is the action.
var _held_stamp := ""
var _held_face: Control
## "Ask for documents" (서류 요청), in the booth above the bell. Placeholder.
var _ask: Button
## Closes the booth (placeholder).
var _close_booth: Button
## The afternoon (오후 인력 배치), covering the screen: the village map and today's staff as cards.
## Whose cards show and where they are sent, to build them again only when that changes, and
## the large card shown under the cursor.
var _afternoon: Panel
var _staff_shown: Array = []
var _staff_zoom: Control
## While a worker's card is carried: their large card under the cursor, and the place on the map
## it would go to (-1: none). Only on screen; sending them is the assign action.
var _carried: Panel
var _drop_lot := -1
## While the bars fill at the end of the afternoon (only on screen; the end_afternoon action
## adds the progress when they are done).
var _work_tween: Tween
## The 하루 끝 알림, and the bare desk filling the screen that it lies on.
var _report_clip: Panel
var _report: Panel
## The denied application being carried to the booth, the frame that shows where it goes, and
## the small paper shown while the cursor is over the booth. Only on screen; giving it back is
## the hand_over action.
var _returning: DeskDocument
var _booth_hint: Panel
var _booth_paper: Panel
## ESC's menu.
var _pause: PauseMenu
## The patience mark and the worker whose face is showing (-1: nobody), to notice them leaving.
var _patience_mark: Panel
var _patience_style: StyleBoxFlat
var _patience_word: Label
var _at_counter := -1
var _leaving: TextureRect
## The officer's arm, its tween, and whether the held application has snapped onto the hand.
## Only on screen; being taken is the hand_over action.
var _arm: Control
var _arm_tween: Tween
var _arm_out := false
var _snapped := false
## The quill (점검 깃펜) is in hand: the player points at two spots to show a rule broken.
## Only on screen; a pair pointed at is the point_out action.
var _quill_held := false
var _quill_face: Control
## The first spot pointed at ("" for none), and its red frame.
var _quill_first := ""
var _quill_mark: Panel


func _ready() -> void:
	_bell.pressed.connect(_on_bell_pressed)
	_ask = Button.new()
	_ask.name = "AskButton"
	_ask.text = "booth.ask"
	_ask.focus_mode = Control.FOCUS_NONE
	_ask.position = ASK_AT
	_ask.pressed.connect(func(): Game.do_action("ask_documents"))
	_bell.get_parent().add_child(_ask)
	_close_booth = _day_button("CloseBoothButton", "booth.close", "close_booth")
	_build_patience_mark()
	_stamps = DeskStamps.new()
	_desk_docs.get_parent().add_child(_stamps)
	_stamps.stamp_picked.connect(_pick_stamp)
	_stamps.quill_picked.connect(_pick_quill)
	_build_officer()
	_build_booth_hint()
	_report_clip = Panel.new()
	_report_clip.name = "ReportClip"
	_report_clip.clip_contents = true
	_report_clip.add_theme_stylebox_override("panel", (_desk_docs.get_parent() as Control).get_theme_stylebox("panel"))
	_report_clip.size = AREAS["FeedbackBar"].end
	_report_clip.visible = false
	add_child(_report_clip)
	_build_afternoon()
	_pause = PauseMenu.new()
	_pause.size = AREAS["FeedbackBar"].end
	_pause.leave_requested.connect(func(): App.goto("menu"))
	add_child(_pause)
	_notebook = DeskNotebook.new()
	_notebook.setup_notebook()
	_desk_docs.add_child(_notebook)
	_notebook.dropped.connect(_on_notebook_dropped)
	_notebook.clicked.connect(_on_notebook_clicked)
	_notebook.turn_requested.connect(func(p: int): Game.do_action("turn_notebook_page", {"page": p}))
	_notebook.close_requested.connect(func(): Game.do_action("close_notebook"))
	_scroll = DeskScroll.new()
	_desk_docs.add_child(_scroll)
	_scroll.setup_scroll()
	_scroll.dropped.connect(_on_scroll_dropped)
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
	_bell.disabled = s.phase != "intake" or s.called or s.queue.is_empty()
	# Dimmed while it can't be rung.
	_bell.modulate = Color(1, 1, 1, 0.35) if _bell.disabled else Color.WHITE
	_bell_label.modulate = _bell.modulate
	_ask.disabled = not at_counter
	_close_booth.disabled = s.phase != "intake_over"
	_refresh_afternoon(s)
	_refresh_report(s)

	var d := GameData.date_parts(s.day)
	_year.text = Locale.text("calendar.year", {"year": d["year"]})
	_month.text = Locale.text("calendar.month", {"month": d["month"]})
	_day.text = str(d["day"])
	_feedback.text = _feedback_text(s)
	_refresh_desk(s)
	if _scroll.show_log(s.dialogue) and _scroll.newest_hidden():
		_scroll.nudge()
	# After the desk: rebuilding the papers ends any animation, the leaving face included.
	_refresh_worker(s, at_counter)
	_stamps.refresh(s)
	var application := _desk_node(GameData.STAMPED_DOCUMENT)
	if application:
		application.show_stamps(s.stamps)
		application.show_findings(s.findings)
	if not (s.phase == "intake" and s.called):
		_put_down_stamp()
		_put_down_quill()
		_hide_arm()
		_end_return()


func _day_button(button_name: String, key: String, action: String) -> Button:
	var b := Button.new()
	b.name = button_name
	b.text = key
	b.focus_mode = Control.FOCUS_NONE
	b.position = DAY_BUTTON_AT
	b.pressed.connect(func(): Game.do_action(action))
	_bell.get_parent().add_child(b)
	return b


## The afternoon screen: the village map (MapLots, the places where buildings will go), today's
## staff as small cards along the bottom left (StaffCards), and the button that ends it.
func _build_afternoon() -> void:
	_afternoon = Panel.new()
	_afternoon.name = "AfternoonScreen"
	var style := StyleBoxFlat.new()
	style.bg_color = AFTERNOON_GROUND
	_afternoon.add_theme_stylebox_override("panel", style)
	_afternoon.size = AREAS["FeedbackBar"].end
	_afternoon.visible = false
	add_child(_afternoon)
	var title := Label.new()
	title.name = "AfternoonTitle"
	title.text = "afternoon.title"
	title.add_theme_font_override("font", DeskDocument.BOLD)
	title.position = Vector2(AFTERNOON_MARGIN, 8)
	_afternoon.add_child(title)
	var lots := Control.new()
	lots.name = "MapLots"
	lots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_afternoon.add_child(lots)
	for i in MAP_LOTS.size():
		lots.add_child(_map_lot(i, MAP_LOTS[i]))
	var cards := Control.new()
	cards.name = "StaffCards"
	cards.position = STAFF_TRAY.position
	cards.size = STAFF_TRAY.size
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_afternoon.add_child(cards)
	var none := Label.new()
	none.name = "StaffNone"
	none.text = "afternoon.staff_none"
	none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	none.position = STAFF_TRAY.position
	none.size = STAFF_TRAY.size
	_afternoon.add_child(none)
	var end := Button.new()
	end.name = "EndAfternoonButton"
	end.text = "afternoon.end"
	end.focus_mode = Control.FOCUS_NONE
	end.pressed.connect(_play_work)
	_afternoon.add_child(end)
	# Kept in the bottom right corner, growing to the left, whatever the language.
	end.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	end.grow_vertical = Control.GROW_DIRECTION_BEGIN
	end.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, AFTERNOON_MARGIN)
	# The card under the cursor, shown large above everything else on the screen.
	_staff_zoom = Control.new()
	_staff_zoom.name = "StaffZoom"
	_staff_zoom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_staff_zoom.visible = false
	_afternoon.add_child(_staff_zoom)
	# Over everything while the bars fill, so nothing is touched until the afternoon ends.
	var cover := Control.new()
	cover.name = "WorkCover"
	cover.size = _afternoon.size
	cover.visible = false
	_afternoon.add_child(cover)


## A place on the map where a building will go: its mission's name, how it stands, a bar of the
## mission's progress, and under it the marks of the workers sent there. _refresh_lots() and
## _refresh_afternoon() fill them in from the state.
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
			l.add_theme_font_override("font", DeskDocument.BOLD)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		l.position = Vector2(2, line[1])
		l.size = Vector2(rect.size.x - 4, 14)
		lot.add_child(l)
	var bar := Panel.new()
	bar.name = "Bar"
	var ground := StyleBoxFlat.new()
	ground.bg_color = BAR_GROUND
	bar.add_theme_stylebox_override("panel", ground)
	bar.position = Vector2(LOT_BAR_INSET, rect.size.y - LOT_BAR_INSET - LOT_BAR_HEIGHT)
	bar.size = Vector2(rect.size.x - LOT_BAR_INSET * 2, LOT_BAR_HEIGHT)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lot.add_child(bar)
	var fill := Panel.new()
	fill.name = "Fill"
	var ink := StyleBoxFlat.new()
	ink.bg_color = BAR_FILL
	fill.add_theme_stylebox_override("panel", ink)
	fill.size = Vector2(0, LOT_BAR_HEIGHT)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(fill)
	var expect := Panel.new()
	expect.name = "Expect"
	var pale := StyleBoxFlat.new()
	pale.bg_color = BAR_EXPECT
	expect.add_theme_stylebox_override("panel", pale)
	expect.size = Vector2(0, LOT_BAR_HEIGHT)
	expect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(expect)
	# The marks of the workers sent here, under the place.
	var crew := Control.new()
	crew.name = "Crew"
	crew.position = Vector2(0, rect.size.y + 2)
	crew.size = Vector2(rect.size.x, CREW_MARK.y)
	crew.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lot.add_child(crew)
	return lot


## Each place on the map shows the mission there (s.missions): an empty lot without one; with
## one its name, how it stands (Sim.mission_stage) and its progress, until it is built, with the
## progress the workers sent there will add (Sim.expected_progress) in a paler part of the bar.
## Its "stage" meta is "empty", "open", "building" or "done". While a card is carried, the place
## it would go to is framed.
func _refresh_lots(s: GameState) -> void:
	if _work_tween:
		return
	var lots := _afternoon.get_node("MapLots")
	for i in lots.get_child_count():
		var lot := lots.get_child(i) as Panel
		var mission := _mission_at(s, i)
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
			var done := roundf(bar.size.x * clampf(float(mission["progress"]) / mission["work"], 0.0, 1.0))
			var after := roundf(bar.size.x * clampf(float(mission["progress"] + Sim.expected_progress(s, mission["id"])) / mission["work"], 0.0, 1.0))
			(bar.get_node("Fill") as Control).size.x = done
			var expect := bar.get_node("Expect") as Control
			expect.position.x = done
			expect.size.x = after - done


## The afternoon's end: one after another, in the missions' order, each place someone was sent
## to fills its bar with the progress they add (the paler part turning solid), and one it
## finishes turns built; then the end_afternoon action adds the progress and the report comes.
## Nothing can be touched meanwhile. With nobody sent, the report comes at once.
func _play_work() -> void:
	if _work_tween:
		return
	var s := Game.state
	var lots := _afternoon.get_node("MapLots")
	var filling: Array = s.missions.filter(func(m): return not Sim.crew(s, m["id"]).is_empty())
	if filling.is_empty():
		Game.do_action("end_afternoon")
		return
	_end_carry()
	_hide_staff_zoom()
	(_afternoon.get_node("WorkCover") as Control).visible = true
	_work_tween = _afternoon.create_tween()
	for m in filling:
		var lot := lots.get_child(m["lot"]) as Panel
		var bar := lot.get_node("Bar") as Control
		var fill := bar.get_node("Fill") as Control
		var expect := bar.get_node("Expect") as Control
		var from := fill.size.x
		var to := expect.position.x + expect.size.x
		_work_tween.tween_interval(WORK_PAUSE)
		_work_tween.tween_method(_fill_bar.bind(fill, expect, to), from, to, WORK_FILL_TIME)
		if m["progress"] + Sim.expected_progress(s, m["id"]) >= m["work"]:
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


## The bars are full: the afternoon ends (end_afternoon) and the report comes.
func _end_work() -> void:
	if _work_tween:
		_work_tween.kill()
	_work_tween = null
	(_afternoon.get_node("WorkCover") as Control).visible = false
	Game.do_action("end_afternoon")


## The mission on place `i` of the map, or {}.
func _mission_at(s: GameState, i: int) -> Dictionary:
	for m in s.missions:
		if m["lot"] == i:
			return m
	return {}


## Today's staff (s.hired), in the order they came: those not sent anywhere as a hand of cards
## along the bottom left, fanned in an arc, each over the last (with nobody taken on, a note says
## so); those sent to a mission as small marks under its place
## (CrewMark0, ...), likewise. Rebuilt only when that changes (or the language does).
func _refresh_afternoon(s: GameState) -> void:
	_afternoon.visible = s.phase == "afternoon"
	_refresh_lots(s)
	var shown := [s.hired.map(func(w): return w["id"]), s.dispatch.duplicate(true)]
	if shown == _staff_shown:
		return
	_staff_shown = shown
	_hide_staff_zoom()
	var cards := _afternoon.get_node("StaffCards") as Control
	for card in cards.get_children():
		card.queue_free()
		cards.remove_child(card)
	var sent := {}
	for d in s.dispatch:
		sent[d["worker"]] = d["mission"]
	var waiting := s.hired.filter(func(w): return not sent.has(w["id"]))
	for i in waiting.size():
		var card := _staff_card(waiting[i], "StaffCard%d" % i, HAND_CARD)
		card.set_meta("rest", _hand_spot(i, waiting.size()))
		card.position = card.get_meta("rest")
		_hold_staff(card, waiting[i])
		cards.add_child(card)
	(_afternoon.get_node("StaffNone") as Control).visible = s.hired.is_empty()
	var lots := _afternoon.get_node("MapLots")
	for lot in lots.get_children():
		var crew := lot.get_node("Crew") as Control
		for mark in crew.get_children():
			crew.remove_child(mark)
			mark.queue_free()
		var mission := _mission_at(s, lot.get_index())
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
		var x := clampf(rest.x - (STAFF_CARD.x - HAND_CARD.x) / 2, -STAFF_TRAY.position.x, _afternoon.size.x - STAFF_TRAY.position.x - STAFF_CARD.x)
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
	var cards := _afternoon.get_node("StaffCards")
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
			_afternoon.add_child(_carried)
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
	var at := cursor - _afternoon.global_position - STAFF_CARD / 2
	_carried.position = at.clamp(Vector2.ZERO, _afternoon.size - STAFF_CARD).round()
	var lot := _lot_under(cursor)
	_drop_lot = lot if lot >= 0 and Sim.mission_stage(_mission_at(Game.state, lot)) != "done" else -1
	_refresh_lots(Game.state)


## The place on the map with a mission under `point` (global), or -1.
func _lot_under(point: Vector2) -> int:
	for lot in _afternoon.get_node("MapLots").get_children():
		if (lot as Control).get_global_rect().has_point(point) and not _mission_at(Game.state, lot.get_index()).is_empty():
			return lot.get_index()
	return -1


func _drop_staff(w: Dictionary, cursor: Vector2) -> void:
	var lot := _drop_lot
	_end_carry()
	var tray := Rect2(_afternoon.global_position + STAFF_TRAY.position, STAFF_TRAY.size)
	var sent := Game.state.dispatch.any(func(d): return d["worker"] == w["id"])
	# The cards are built again either way, so the carried one isn't left faint. (Deferred: the
	# card is still handling its input.)
	_staff_shown = []
	if lot >= 0:
		Game.do_action.call_deferred("assign", {"worker": w["id"], "mission": _mission_at(Game.state, lot)["id"]})
	elif sent and tray.has_point(cursor):
		Game.do_action.call_deferred("unassign", {"worker": w["id"]})
	else:
		_refresh.call_deferred()


func _end_carry() -> void:
	if _carried:
		_carried.queue_free()
		_carried = null
	_drop_lot = -1
	_refresh_lots(Game.state)


## The large card for `w` over its card or mark `small`, its bottom on the small one's top
## edge, kept on the screen. Not while a card is being carried.
func _show_staff_zoom(small: Control, w: Dictionary) -> void:
	_hide_staff_zoom()
	if _carried:
		return
	_staff_zoom.add_child(_staff_card(w, "StaffCardLarge", STAFF_CARD))
	var at := small.global_position - _afternoon.global_position + Vector2(0, -STAFF_CARD.y - STAFF_GAP)
	_staff_zoom.position = at.clamp(Vector2.ZERO, _afternoon.size - STAFF_CARD).round()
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
		_staff_zoom.remove_child(child)
		child.queue_free()
	_staff_zoom.visible = false


## A paper-coloured card box (placeholder until there is art).
func _card_panel(card_name: String, card_size: Vector2) -> Panel:
	var card := Panel.new()
	card.name = card_name
	card.size = card_size
	var style := StyleBoxFlat.new()
	style.bg_color = DeskDocument.PAPER
	style.set_border_width_all(1)
	style.border_color = DeskDocument.EDGE
	card.add_theme_stylebox_override("panel", style)
	return card


func _card_line(card: Control, line_name: String, text: String, bold: bool) -> Label:
	var l := Label.new()
	l.name = line_name
	l.text = text
	l.add_theme_color_override("font_color", DeskDocument.INK)
	if bold:
		l.add_theme_font_override("font", DeskDocument.BOLD)
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(l)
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


## With the booth closed, nothing shows but the desk and the report.
func _refresh_report(s: GameState) -> void:
	if s.phase != "report":
		_clear_report()
	elif _report == null:
		_report = DeskReport.new()
		_report_clip.add_child(_report)
		_report.setup(Sim.day_report(s), s.slots)
		_report.next_day_pressed.connect(func(): Game.do_action("next_day"))
	_report_clip.visible = s.phase == "report"


func _clear_report() -> void:
	if _report:
		_report_clip.remove_child(_report)
		_report.queue_free()
		_report = null


## Shows the worker's face and patience. When the worker goes, their face leaves the counter.
func _refresh_worker(s: GameState, at_counter: bool) -> void:
	var worker := int(s.queue[0]["id"]) if at_counter else -1
	if _at_counter != -1 and worker == -1:
		_play_leaving(s.reply == "left")
	_at_counter = worker
	_portrait.visible = at_counter
	var stage := Sim.patience_stage(s) if at_counter else ""
	_portrait.modulate = ANGRY_TINT if stage == "angry" else Color.WHITE
	_patience_mark.visible = PATIENCE_LOOK.has(stage)
	if _patience_mark.visible:
		_patience_style.bg_color = PATIENCE_LOOK[stage]["color"]
		_patience_word.text = PATIENCE_LOOK[stage]["text"]


func _build_patience_mark() -> void:
	_patience_style = StyleBoxFlat.new()
	_patience_mark = Panel.new()
	_patience_mark.name = "PatienceMark"
	_patience_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_patience_mark.add_theme_stylebox_override("panel", _patience_style)
	_patience_mark.position = PATIENCE_MARK.position
	_patience_mark.size = PATIENCE_MARK.size
	_patience_word = Label.new()
	_patience_word.name = "PatienceWord"
	_patience_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_patience_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_patience_word.size = PATIENCE_MARK.size
	_patience_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_patience_mark.add_child(_patience_word)
	_portrait.get_parent().add_child(_patience_mark)


## Only for show: a copy of the face sinks below the counter and fades. An angry worker shakes
## first. finish_animations() ends it.
func _play_leaving(angry: bool) -> void:
	_clear_leaving()
	_leaving = _portrait.duplicate() as TextureRect
	_leaving.name = "WorkerLeaving"
	_leaving.unique_name_in_owner = false
	_leaving.visible = true
	_leaving.modulate = ANGRY_TINT if angry else Color.WHITE
	_portrait.get_parent().add_child(_leaving)
	_portrait.get_parent().move_child(_leaving, _portrait.get_index() + 1)
	var face := _leaving
	# The tween belongs to the face, so it stops if the face is cleared away first.
	var tween := _shake(face, face.size / 2) if angry else face.create_tween()
	tween.tween_property(face, "position:y", face.position.y + LEAVE_DROP, LEAVE_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(face, "modulate:a", 0.0, LEAVE_TIME)
	tween.tween_callback(face.queue_free)


func _clear_leaving() -> void:
	if is_instance_valid(_leaving):
		_leaving.get_parent().remove_child(_leaving)
		_leaving.queue_free()
	_leaving = null


## The language changed: scene labels translate themselves, but text built here, on the
## documents and in the notebook, is built again. Deferred so the buttons have their new
## text (and size) first.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_relabel.call_deferred()


func _relabel() -> void:
	_build_documents(Game.state)
	_notebook.relabel()
	_scroll.relabel()
	_staff_shown = [null]
	_clear_report()
	_refresh()


## Makes the desk match s.desk: a new worker's documents are built and handed over; otherwise
## everything is put where the state says, in the state's stacking order. The notebook shows
## the form s.notebook says: in its tray, closed on the desk, or open at a page.
func _refresh_desk(s: GameState) -> void:
	var form := "tray" if s.notebook["place"] == "tray" else ("open" if s.notebook["open"] else "cover")
	if (form != _notebook.form or s.notebook["page"] != _notebook.page) and not _notebook.is_dragging():
		_notebook.show_form(form, s.notebook["page"])
	var scroll_form := "open" if s.desk.any(func(d): return d["doc"] == Sim.SCROLL) else "tray"
	if scroll_form != _scroll.form and not _scroll.is_dragging():
		_scroll.show_form(scroll_form)
	var worker := int(s.queue[0]["id"]) if s.called and not s.queue.is_empty() else -1
	var papers := s.desk.filter(func(d): return d["doc"] not in [Sim.NOTEBOOK, Sim.SCROLL]).size()
	if worker != _shown_worker or _papers().size() != papers:
		var before := _papers().map(func(n): return n.doc_id)
		_build_documents(s)
		if worker != -1 and worker != _shown_worker:
			_play_hand_over()
		elif worker != -1:
			# Documents handed over later (asked for) arrive the same way.
			_play_hand_over(_papers().filter(func(n): return n.doc_id not in before))
		_shown_worker = worker
	if _tween and _tween.is_running():
		return
	_place_all(s)


## Puts everything on the desk where s.desk says, stacked in its order. A document the player
## is holding stays in their hand, on top, until it is dropped (then the state agrees).
func _place_all(s: GameState) -> void:
	var held: DeskDocument = null
	var stacked := 0
	if s.notebook["place"] == "tray":
		if not _notebook.is_dragging():
			_notebook.place(DeskNotebook.TRAY.get_center())
		if _notebook.is_lifted():
			held = _notebook
		_desk_docs.move_child(_notebook, 0)
		stacked = 1
	if not s.desk.any(func(d): return d["doc"] == Sim.SCROLL):
		if not _scroll.is_dragging():
			_scroll.place(DeskScroll.TRAY_CENTER)
		if _scroll.is_lifted():
			held = _scroll
		_desk_docs.move_child(_scroll, stacked)
		stacked += 1
	for entry in s.desk:
		var node := _desk_node(entry["doc"])
		if node == null:
			continue
		if node.is_lifted():
			held = node
		if not node.is_dragging():
			node.place(Vector2(entry["x"], entry["y"]))
		_desk_docs.move_child(node, stacked)
		stacked += 1
	if held:
		held.move_to_front()


func _desk_node(doc: String) -> DeskDocument:
	if doc == Sim.NOTEBOOK:
		return _notebook
	if doc == Sim.SCROLL:
		return _scroll
	return _desk_docs.get_node_or_null("%sDoc" % doc.to_pascal_case()) as DeskDocument


## The worker's documents on the desk (everything but the notebook and the scroll).
func _papers() -> Array:
	return _desk_docs.get_children().filter(func(n): return n != _notebook and n != _scroll)


func _build_documents(s: GameState) -> void:
	finish_animations()
	for child in _papers():
		_desk_docs.remove_child(child)
		child.queue_free()
	if not s.called or s.queue.is_empty():
		return
	var defs := {}
	for doc in GameData.documents():
		defs[doc["id"]] = doc
	var handed: Dictionary = s.queue[0]["documents"]
	for entry in s.desk:
		if entry["doc"] in [Sim.NOTEBOOK, Sim.SCROLL]:
			continue
		var node := DeskDocument.new()
		node.setup(defs[entry["doc"]], handed.get(entry["doc"], {}))
		_desk_docs.add_child(node)
		node.dropped.connect(_on_document_dropped)
		node.dragged.connect(_on_document_dragged)
	_place_all(s)


## Dropped in its tray (it has already shrunk to its tray form while held there), the
## notebook is stored; anywhere else on the desk it is moved (or taken out of the tray).
## Dropping it back where it was changes nothing.
func _on_notebook_dropped(_doc: String, center: Vector2i) -> void:
	var s := Game.state
	if _notebook.form == "tray":
		if s.notebook["place"] == "desk":
			Game.do_action("store_notebook")
		else:
			_place_all(s)
		return
	for d in s.desk:
		if d["doc"] == Sim.NOTEBOOK and Vector2i(d["x"], d["y"]) == center and d == s.desk[-1]:
			return
	Game.do_action("move_document", {"doc": Sim.NOTEBOOK, "x": center.x, "y": center.y})


## Dropped with its head over its place (it already shows only its head), the scroll is stored;
## anywhere else on the desk it is moved, or taken out. With no worker at the counter it can't
## come out, and goes back.
func _on_scroll_dropped(_doc: String, center: Vector2i) -> void:
	if _scroll.form == "tray":
		if Game.state.desk.any(func(d): return d["doc"] == Sim.SCROLL):
			Game.do_action("store_scroll")
		else:
			_place_all(Game.state)
		return
	if not Game.do_action("move_document", {"doc": Sim.SCROLL, "x": center.x, "y": center.y})["ok"]:
		_refresh()


## A click on the closed notebook on the desk opens it.
func _on_notebook_clicked(_doc: String) -> void:
	if _notebook.form == "cover":
		Game.do_action("open_notebook")


## Let go: an approved application on the officer's hand is taken; a denied one over the booth
## goes back to the worker. (Deferred: the papers are rebuilt, and this one is still handling
## its input.) An application with any other stamp over the booth shakes and stays on the desk.
func _on_document_dropped(doc: String, center: Vector2i) -> void:
	var node := _desk_node(doc)
	_end_return()
	if doc == GameData.STAMPED_DOCUMENT:
		if _snapped:
			_snapped = false
			_take_application.call_deferred()
			return
		_hide_arm()
		if _booth().get_global_rect().has_point(node.released_at):
			if Game.state.stamp == "deny":
				Game.do_action.call_deferred("hand_over", {"to": "worker"})
				return
			_shake(node, node.size / 2)
	Game.do_action("move_document", {"doc": doc, "x": center.x, "y": center.y})


func _booth() -> Control:
	return _bell.get_parent() as Control


## While an application stamped approve is held in the officer's corner, the arm is out, and
## near the hand the paper snaps onto it. A denied one shows that the booth takes it, and over
## the booth it takes the size of what the worker holds, as the notebook does over its tray.
func _on_document_dragged(doc: String, cursor: Vector2) -> void:
	if doc != GameData.STAMPED_DOCUMENT:
		return
	if Game.state.stamp == "deny":
		_carry_denied(_desk_node(doc), cursor)
		return
	if Game.state.stamp != "approve":
		return
	var desk_origin := _desk_docs.get_global_rect().position
	if not OFFICER_SLOT.has_point(cursor - desk_origin):
		_snapped = false
		_hide_arm()
		return
	_show_arm()
	var paper := _desk_node(doc)
	_snapped = Vector2(paper.center()).distance_to(OFFICER_HAND_AT) <= OFFICER_SNAP
	if _snapped:
		paper.place(OFFICER_HAND_AT)


## The real paper stays on the desk, held and clipped there; over the booth it is unseen, and
## a small copy follows the cursor.
func _carry_denied(paper: DeskDocument, cursor: Vector2) -> void:
	_returning = paper
	_booth_hint.visible = true
	var over := _booth().get_global_rect().has_point(cursor)
	paper.modulate.a = 0.0 if over else 1.0
	_booth_paper.visible = over
	if over:
		_booth_paper.size = (paper.size * HELD_SCALE).round()
		_booth_paper.position = (cursor - _booth().global_position - _booth_paper.size / 2).round()
		_booth_paper.get_node("Mark").position = (_booth_paper.size * Vector2(0.25, 0.6)).round()


func _end_return() -> void:
	if is_instance_valid(_returning):
		_returning.modulate.a = 1.0
	_returning = null
	_booth_hint.visible = false
	_booth_paper.visible = false


func _build_booth_hint() -> void:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.set_border_width_all(2)
	style.border_color = BOOTH_HINT_INK
	_booth_hint = Panel.new()
	_booth_hint.name = "BoothHint"
	_booth_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_booth_hint.add_theme_stylebox_override("panel", style)
	_booth_hint.size = AREAS["BoothArea"].size
	_booth_hint.visible = false
	_booth().add_child(_booth_hint)
	_booth_paper = Panel.new()
	_booth_paper.name = "BoothPaper"
	_booth_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := StyleBoxFlat.new()
	paper.bg_color = DeskDocument.PAPER
	paper.set_border_width_all(1)
	paper.border_color = DeskDocument.EDGE
	_booth_paper.add_theme_stylebox_override("panel", paper)
	_booth_paper.visible = false
	_booth().add_child(_booth_paper)
	var mark := Panel.new()
	mark.name = "Mark"
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink := StyleBoxFlat.new()
	ink.bg_color = DeskDocument.STAMP_INK["deny"]
	mark.add_theme_stylebox_override("panel", ink)
	mark.size = (DeskDocument.STAMP_SIZE * HELD_SCALE).round()
	_booth_paper.add_child(mark)


## Where the arm's hand is when it is out of sight.
func _arm_away(extra: float = 0.0) -> Vector2:
	return OFFICER_HAND_AT + Vector2.from_angle(OFFICER_ARM_ANGLE) * (OFFICER_REACH + extra)


func _build_officer() -> void:
	var slot := Control.new()
	slot.name = "OfficerSlot"
	slot.clip_contents = true
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.size = Vector2(Sim.DESK_SIZE)
	_desk_docs.get_parent().add_child(slot)
	_desk_docs.get_parent().move_child(slot, _desk_docs.get_index())
	# The arm's origin is the middle of the hand, and it runs along its own +x.
	_arm = Control.new()
	_arm.name = "OfficerArm"
	_arm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arm.rotation = OFFICER_ARM_ANGLE
	_arm.position = _arm_away()
	_arm.visible = false
	slot.add_child(_arm)
	var x := OFFICER_HAND.x / 2
	_arm.add_child(_arm_part("OfficerForearm", x, OFFICER_FOREARM, OFFICER_SKIN))
	_arm.add_child(_arm_part("OfficerSleeve", x + OFFICER_FOREARM.x, OFFICER_SLEEVE, OFFICER_CLOTH))
	_arm.add_child(_arm_part("OfficerHand", -x, OFFICER_HAND, OFFICER_SKIN))


## A box of the arm, starting `x` along it, centred on the arm's line.
func _arm_part(part_name: String, x: float, part_size: Vector2, color: Color) -> Panel:
	var part := Panel.new()
	part.name = part_name
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	part.add_theme_stylebox_override("panel", style)
	part.position = Vector2(x, -part_size.y / 2)
	part.size = part_size
	return part


func _slide_arm(to: Vector2) -> Tween:
	if _arm_tween:
		_arm_tween.kill()
	_arm_tween = create_tween()
	_arm_tween.tween_property(_arm, "position", to, ARM_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	return _arm_tween


func _show_arm() -> void:
	if _arm_out:
		return
	_arm_out = true
	_arm.visible = true
	_slide_arm(OFFICER_HAND_AT)


func _hide_arm() -> void:
	if not _arm_out:
		return
	_arm_out = false
	_snapped = false
	_slide_arm(_arm_away()).tween_callback(_arm.hide)


## The officer takes the application: a paper lying flat in the hand leaves with the arm, as
## the verdict is handed over.
func _take_application() -> void:
	var paper := Panel.new()
	paper.name = "OfficerPaper"
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_theme_stylebox_override("panel", _desk_node(GameData.STAMPED_DOCUMENT).get_theme_stylebox("panel"))
	paper.size = Vector2(Sim.APPLICATION_SIZE)
	paper.pivot_offset = paper.size / 2
	paper.position = -paper.size / 2
	paper.rotation = -OFFICER_ARM_ANGLE
	_arm.add_child(paper)
	Game.do_action("hand_over", {"to": "officer"})
	_arm_out = false
	_slide_arm(_arm_away(paper.size.length() / 2)).tween_callback(func():
		_arm.hide()
		_arm.position = _arm_away()
		paper.queue_free())


## The bottom line: the latest reply (placeholder lines), and that the morning is over.
func _feedback_text(s: GameState) -> String:
	var lines := PackedStringArray()
	if s.reply != "":
		var reasons := PackedStringArray(s.reply_reasons.map(func(r): return GameData.reason_name(r)))
		lines.append(Locale.text("reply." + s.reply, {"reasons": ", ".join(reasons)}))
	var stage := Sim.patience_stage(s)
	if PATIENCE_LOOK.has(stage):
		lines.append(Locale.text("patience." + stage))
	if s.phase != "intake":
		lines.append(Locale.text("feedback.intake_over"))
	return "  ".join(lines) if not lines.is_empty() else Locale.text("feedback.placeholder")


## The worker passes the pile down in the booth, then it lands on the desk. Only for show:
## the documents already rest where Game.state.desk says, and finish_animations() snaps there.
func _play_hand_over(only: Array = []) -> void:
	var docs := only if not only.is_empty() else _papers()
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
	_clear_leaving()
	if _work_tween:
		_end_work()
	if _tween:
		_tween.kill()
		_tween = null
	for child in _hand_over.get_children():
		_hand_over.remove_child(child)
		child.queue_free()
	for doc in _papers():
		doc.visible = true
		doc.scale = Vector2.ONE
		doc.mouse_filter = Control.MOUSE_FILTER_STOP
	if _notebook:
		_place_all(Game.state)


func _on_bell_pressed() -> void:
	_clear_leaving()
	Game.do_action("call_next")


## Picks up a stamp from the tray (picking up the one already held puts it back).
func _pick_stamp(verdict: String) -> void:
	if _held_stamp == verdict:
		_put_down_stamp()
		return
	_put_down_stamp()
	_put_down_quill()
	_held_stamp = verdict
	_held_face = _held_stamp_face(verdict)
	add_child(_held_face)
	_held_face.position = (get_global_mouse_position() - DeskDocument.STAMP_SIZE / 2).round()
	_stamps.set_held(verdict)


## A stamp in hand: the stamp itself lifted up, and under it, where the cursor is, the faint
## mark it will leave. The mark is the node's rect, so stamping lines up with what is shown.
func _held_stamp_face(verdict: String) -> Control:
	var held := Control.new()
	held.name = "HeldStamp"
	held.top_level = true
	held.size = DeskDocument.STAMP_SIZE
	held.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mark := DeskDocument.stamp_face(verdict)
	mark.name = "Mark"
	mark.modulate.a = HELD_MARK_ALPHA
	held.add_child(mark)
	var body := DeskStamps.stamp_body(verdict)
	body.position.y = -body.size.y - HELD_LIFT
	held.add_child(body)
	return held


func _put_down_stamp() -> void:
	_held_stamp = ""
	if _held_face:
		remove_child(_held_face)
		_held_face.queue_free()
		_held_face = null
	_stamps.set_held("")


## While a stamp is held it follows the cursor. A click on the application (where nothing
## lies over it) stamps it there and the stamp goes back to the tray; a click there that
## isn't far enough into the stamp box (Sim.stamp_hits_box) only shakes the stamp, which
## stays in hand. A click anywhere else, or a right click, puts the stamp back. The tray's
## own buttons still work.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _pause.is_open():
			_pause.back()
		else:
			_put_down_stamp()
			_put_down_quill()
			_pause.open()
		return
	if _pause.is_open():
		return
	if _quill_held:
		_quill_input(event)
		return
	if _held_stamp == "":
		return
	var motion := event as InputEventMouseMotion
	if motion:
		_held_face.position = (motion.position - DeskDocument.STAMP_SIZE / 2).round()
		return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_LEFT and _stamps.is_button_at(button.position):
		return
	get_viewport().set_input_as_handled()
	if button.button_index == MOUSE_BUTTON_LEFT:
		var application := _desk_node(GameData.STAMPED_DOCUMENT)
		if application and _top_at(button.position) == application:
			var at := (button.position - application.get_global_rect().get_center()).round()
			if not Sim.stamp_hits_box(int(at.x), int(at.y)):
				_shake(_held_face, DeskDocument.STAMP_SIZE / 2)
				return
			Game.do_action("stamp", {"verdict": _held_stamp, "x": int(at.x), "y": int(at.y)})
	_put_down_stamp()


## Picks up the quill from the tray (picking it up again puts it back).
func _pick_quill() -> void:
	if _quill_held:
		_put_down_quill()
		return
	_put_down_stamp()
	_quill_held = true
	_quill_face = DeskStamps.quill_body()
	_quill_face.name = "HeldQuill"
	_quill_face.top_level = true
	add_child(_quill_face)
	_quill_face.position = _quill_face_at(get_global_mouse_position())
	_stamps.set_held("quill")


func _put_down_quill() -> void:
	if not _quill_held:
		return
	_quill_held = false
	_clear_first_spot()
	if _quill_face:
		remove_child(_quill_face)
		_quill_face.queue_free()
		_quill_face = null
	_stamps.set_held("")


## While the quill is held it follows the cursor. A click on a spot (a line on a paper or in the
## scroll, the calendar, the notebook open at the permit origins or a rule line) frames it; a click on a second spot
## frames that too and points out the pair (point_out). Either way the quill then goes back
## to the tray: evidence found flashes a red line between the two; anything else (a pair
## that matches, or one nothing compares) shakes the quill first, and the frames go with it.
## A click on something that is no spot (a paper's margin, the desk) only shakes the quill,
## which stays in hand with its first spot. The same spot again lets it go; a right click
## puts the quill back. The tray's own buttons still work.
func _quill_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion:
		_quill_face.position = _quill_face_at(motion.position)
		return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_LEFT and _stamps.is_button_at(button.position):
		return
	get_viewport().set_input_as_handled()
	if button.button_index != MOUSE_BUTTON_LEFT:
		_put_down_quill()
		return
	var spot := _spot_at(button.position)
	if spot == "":
		_shake(_quill_face)
		return
	if _quill_first == "":
		_quill_first = spot
		_quill_mark = _red_frame(_spot_rect(spot))
		_quill_mark.name = "QuillMark"
		add_child(_quill_mark)
		return
	var first := _quill_first
	if spot == first:
		_clear_first_spot()
		return
	var r := Game.do_action("point_out", {"a": first, "b": spot})
	if r["ok"] and r.get("found", false):
		_flash_evidence(first, spot)
		_put_down_quill()
		return
	_reject_pair(spot)


## A pair that shows nothing: the second spot is framed too, the quill shakes, and then the
## quill and both frames go. (The state already has the quill back in the tray.)
func _reject_pair(second: String) -> void:
	var leaving: Array[Node] = []
	var mark := _red_frame(_spot_rect(second))
	mark.name = "QuillMark2"
	add_child(mark)
	leaving.append(mark)
	if _quill_mark:
		_quill_mark.name = "QuillMark1"
		leaving.append(_quill_mark)
		_quill_mark = null
	var face := _quill_face
	_quill_face = null
	_put_down_quill()
	if face == null:
		return
	face.name = "QuillShake"
	leaving.append(face)
	_shake(face).tween_callback(func():
		for n in leaving:
			if is_instance_valid(n):
				n.queue_free())


## Wiggles a held tool's face about `pivot` (by default the quill's tip, its bottom-left
## corner at the cursor; a stamp turns about its middle), so it can keep following the
## cursor while it shakes. Counts the shakes in its "shakes" meta.
func _shake(face: Control, pivot: Vector2 = Vector2(-1, -1)) -> Tween:
	face.set_meta("shakes", int(face.get_meta("shakes", 0)) + 1)
	face.pivot_offset = pivot if pivot.x >= 0 else Vector2(0, face.size.y)
	# The tween belongs to the face, so it stops if the face is freed while it shakes.
	var tween := face.create_tween()
	for angle in [-0.3, 0.3, -0.2, 0.2, 0.0]:
		tween.tween_property(face, "rotation", angle, SHAKE_STEP)
	return tween


func _clear_first_spot() -> void:
	_quill_first = ""
	if _quill_mark:
		remove_child(_quill_mark)
		_quill_mark.queue_free()
		_quill_mark = null


## The quill's nib, its bottom-left corner, is at the cursor.
func _quill_face_at(point: Vector2) -> Vector2:
	return (point - Vector2(0, _quill_face.size.y)).round()


## The spot under `point` (global): "document.field", GameData.CALENDAR_SPOT,
## GameData.NOTEBOOK_SPOT, a notebook rule line (GameData.NOTEBOOK_LINE_SPOT), a line in the
## scroll (GameData.SCROLL_SPOT), or "" for none. Only what lies on top counts.
func _spot_at(point: Vector2) -> String:
	var top := _top_at(point)
	if top == _notebook:
		var pages := GameData.notebook_pages()
		if _notebook.form != "open" or _notebook.page >= pages.size():
			return ""
		if pages[_notebook.page]["shows"] == "permit_origins":
			return GameData.NOTEBOOK_SPOT
		var rule := _notebook.rule_line_at(point)
		return GameData.NOTEBOOK_LINE_SPOT + rule if rule != "" else ""
	if top == _scroll:
		var line := _scroll.line_at(point)
		return GameData.SCROLL_SPOT + line if line != "" else ""
	if top is DeskDocument:
		var doc := top as DeskDocument
		for d in GameData.documents():
			if d["id"] != doc.doc_id:
				continue
			for f in d["fields"]:
				if _field_rect(doc, f["id"]).has_point(point):
					return "%s.%s" % [doc.doc_id, f["id"]]
		return ""
	if top == null and _calendar().get_global_rect().has_point(point):
		return GameData.CALENDAR_SPOT
	return ""


## Where `spot` is on screen (global).
func _spot_rect(spot: String) -> Rect2:
	if spot == GameData.CALENDAR_SPOT:
		return _calendar().get_global_rect()
	if spot == GameData.NOTEBOOK_SPOT:
		return _notebook.get_global_rect()
	if spot.begins_with(GameData.NOTEBOOK_LINE_SPOT):
		return _notebook.rule_line_rect(spot.trim_prefix(GameData.NOTEBOOK_LINE_SPOT))
	if spot.begins_with(GameData.SCROLL_SPOT):
		return _scroll.line_rect(spot.trim_prefix(GameData.SCROLL_SPOT))
	var doc := _desk_node(spot.get_slice(".", 0))
	return _field_rect(doc, spot.get_slice(".", 1)) if doc else Rect2()


## A field's lines on a document (a date has two: its name and "...까지 유효").
func _field_rect(doc: DeskDocument, field: String) -> Rect2:
	var rect := Rect2()
	for line_name in [field.to_pascal_case(), field.to_pascal_case() + "Date"]:
		var line := doc.find_child(line_name, true, false) as Control
		if line:
			rect = line.get_global_rect() if rect.size == Vector2.ZERO else rect.merge(line.get_global_rect())
	return rect


func _calendar() -> Control:
	return _year.get_parent() as Control


## A red frame around `rect` (global), drawn over everything.
func _red_frame(rect: Rect2) -> Panel:
	var frame := Panel.new()
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.set_border_width_all(1)
	style.border_color = DeskDocument.FINDING_INK
	frame.add_theme_stylebox_override("panel", style)
	frame.top_level = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = rect.position.round() - Vector2.ONE
	frame.size = rect.size.round() + Vector2.ONE * 2
	return frame


## Evidence found: both spots framed and joined by a red line for a moment. (The finding
## itself is in the state and written on the application.)
func _flash_evidence(a: String, b: String) -> void:
	var flash := Control.new()
	flash.name = "EvidenceFlash"
	flash.top_level = true
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	var ra := _spot_rect(a)
	var rb := _spot_rect(b)
	flash.add_child(_red_frame(ra))
	flash.add_child(_red_frame(rb))
	var line := Line2D.new()
	line.width = 1
	line.default_color = DeskDocument.FINDING_INK
	line.points = PackedVector2Array([ra.get_center().round(), rb.get_center().round()])
	flash.add_child(line)
	_fade_out(flash, FLASH_TIME)


func _fade_out(node: CanvasItem, seconds: float) -> void:
	var fade := create_tween()
	fade.tween_interval(seconds * 0.6)
	fade.tween_property(node, "modulate:a", 0.0, seconds * 0.4)
	fade.tween_callback(node.queue_free)


## The topmost thing on the desk under `point` (global), or null.
func _top_at(point: Vector2) -> Control:
	if not _desk_docs.get_global_rect().has_point(point):
		return null
	for i in range(_desk_docs.get_child_count() - 1, -1, -1):
		var c := _desk_docs.get_child(i) as Control
		if c.visible and c.get_global_rect().has_point(point):
			return c
	return null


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
