class_name GameState
extends RefCounted
## All simulation state for one run, as plain data. No nodes, no scene references.
##
## Every variable here that does not start with "_" is saved in snapshots automatically,
## so adding a field only needs a default value. Keep values JSON-friendly:
## int, float, bool, String, and Arrays / Dictionaries of those.

## Bump when the saved shape changes, and migrate old files in Snapshot.base_state().
## 19 added `missions`; an older file starts with the new game's. 20 added `dispatch` (empty).
## 21 added `work_done` (empty).
const FORMAT := 21
const MAX_EVENTS := 50

var status: String = "playing" ## Only "playing" for now; the game has no ending yet.
var day: int = 1
var phase: String = "intake" ## Part of the day: "intake" (오전 접수 심사), "intake_over" (the work is done, the booth still open), "afternoon" (the booth closed, 오후 인력 배치) or "report" (하루 끝 알림 on the desk).
var slots: int = 0 ## 인력 슬롯: workers that can be taken on today.
var counter: int = 0 ## 승인 확인 카운터 left today.
var visitors: int = 0 ## 찾아오는 일꾼 today.
var reputation: int = 0 ## 평판.
var reputation_at_start: int = 0 ## 평판 when today began, for the 하루 끝 알림.
var queue: Array = [] ## Workers still to come today, front first. Shape in core/worker_gen.gd.
var called: bool = false ## The front worker was called to the counter; their puzzle has started.
var patience_left: int = 0 ## Ticks of patience the called worker has left.
var stamp: String = "" ## The verdict: the last stamp on the front worker's application, "", "approve" or "deny".
var stamps: Array = [] ## Every stamp mark on that application, oldest first: {"verdict", "x", "y"}, where x, y
## is the mark's centre in pixels from the application's centre. Only the last one counts.
var findings: Array = [] ## Rules the player has shown broken with the quill (증거 짚기) for the front worker,
## as rule ids, in the order found. A denial needs one; the first gives its reason.
var reply: String = "" ## The called worker's answer to a document request, for the screen until the next
## call: "", "provided" (handed over what they forgot), "lacks" (has none) or
## "all_there" (nothing was missing). After handing over: "approved_ok", "approved_wrong" (the
## officer's answers) or "denied" (the worker's). "left": they ran out of patience. It stays until the next call.
var reply_reasons: Array = [] ## With "approved_wrong": the worker's real problems, as reason ids.
var dialogue: Array = [] ## What was said at the counter with the called worker, oldest first, as locale
## keys: written in the scroll (두루마리), the player's questions too. A new worker starts a new one.
var desk: Array = [] ## What lies on the desk, bottom first: {"doc", "x", "y"}, where x, y is the
## centre in desk pixels (Sim.DESK_SIZE; it may be off the desk, see Sim.KEEP_ON_DESK). The called worker's documents, plus the notebook
## ("notebook", Sim.NOTEBOOK) while it is out of its tray; it stays when workers come and go.
## The scroll (Sim.SCROLL) is here while it is out of its place; x, y is then the middle of its
## head, and it goes back when the worker goes.
var notebook: Dictionary = {"place": "tray", "open": false, "page": 0} ## The notebook (수첩):
## "place" is "tray" (stored small at the desk's edge) or "desk" (in `desk`, full size),
## "open" whether it lies open on the desk, "page" the page showing (0 is page 1).
var hired: Array = [] ## Workers correctly approved today (인력). Each fills a slot.
var missions: Array = [] ## The afternoon's missions (임무), copied from missions.csv when the game starts:
## {"id", "lot" (its place on the village map), "work" (progress needed), "progress"}. Progress stays from day to day.
var dispatch: Array = [] ## Who today's staff are sent to in the afternoon (배치), in the order sent:
## {"worker": a worker id in `hired`, "mission": a mission id}. Each worker at most once; cleared when a day starts.
var work_done: Array = [] ## The progress added when the afternoon ended, in the missions' order: {"mission",
## "added"} for each mission someone was sent to. Cleared when a day starts.
var verdicts: Array = [] ## Today's judgements: {"worker", "stamp", "reason", "outcome"}. A worker who
## ran out of patience has outcome "left" and the stamp and reason they had when they left.
var end_reasons: Array = [] ## Why today's intake ended: "slots_full", "counter_empty", "no_workers".
var unseen: int = 0 ## Workers still in the queue when the intake ended. They went home.
var total_ticks: int = 0
var events: Array = [] ## Recent event lines, newest last.
var next_id: int = 1
var rng_seed: int = 0
var rng_state: String = "0" ## A String because JSON numbers cannot hold a full 64-bit value.

var _rng := RandomNumberGenerator.new()


static func create(seed_value: int) -> GameState:
	var s := GameState.new()
	s.rng_seed = seed_value
	s._rng.seed = seed_value
	s.rng_state = str(s._rng.state)
	return s


func to_dict() -> Dictionary:
	var d := {}
	for field in _fields():
		d[field] = get(field)
	return d.duplicate(true)


## Overwrites the fields present in `d`. Unknown fields and wrong types are skipped and
## reported in the returned warnings.
func apply_dict(d: Dictionary) -> PackedStringArray:
	var warnings := PackedStringArray()
	var fields := _fields()
	for key in d:
		var field := str(key)
		if field not in fields:
			warnings.append("Unknown state field '%s'." % field)
			continue
		var current: Variant = get(field)
		var value: Variant = d[key]
		if typeof(current) == TYPE_INT and typeof(value) == TYPE_FLOAT:
			value = int(value)
		elif typeof(current) == TYPE_FLOAT and typeof(value) == TYPE_INT:
			value = float(value)
		if typeof(value) != typeof(current):
			warnings.append("State field '%s' should be %s, got %s." % [field, type_string(typeof(current)), type_string(typeof(value))])
			continue
		if value is Array or value is Dictionary:
			value = value.duplicate(true)
		set(field, value)
	_rng.seed = rng_seed
	_rng.state = rng_state.to_int()
	return warnings


## All randomness goes through roll(), chance() and pick() so it is saved with the state.
func roll(from: int, to: int) -> int:
	var v := _rng.randi_range(from, to)
	rng_state = str(_rng.state)
	return v


func chance(p: float) -> bool:
	var hit := _rng.randf() < p
	rng_state = str(_rng.state)
	return hit


func pick(options: Array) -> Variant:
	return options[roll(0, options.size() - 1)]


func add_event(text: String) -> void:
	events.append("Day %d  %s" % [day, text])
	if events.size() > MAX_EVENTS:
		events = events.slice(events.size() - MAX_EVENTS)


func _fields() -> PackedStringArray:
	var out := PackedStringArray()
	for p in get_property_list():
		var field := str(p["name"])
		if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) and not field.begins_with("_"):
			out.append(field)
	return out
