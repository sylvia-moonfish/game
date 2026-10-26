class_name GameState
extends RefCounted
## All simulation state for one run, as plain data. No nodes, no scene references.
##
## Every variable here that does not start with "_" is saved in snapshots automatically,
## so adding a field only needs a default value. Keep values JSON-friendly:
## int, float, bool, String, and Arrays / Dictionaries of those.

## Bump when the saved shape changes, and migrate old files in Snapshot.base_state().
const FORMAT := 1
const MAX_EVENTS := 50
const SHIFT_START_MINUTE := 8 * 60

var status: String = "playing" ## "playing" or "bankrupt".
var screen: String = "booth" ## Which screen is showing. Kept in state so snapshots reproduce the view.
var day: int = 1
var minute: int = 0 ## Minutes since the shift opened. One tick is one minute.
var shift_minutes: int = 480
var total_ticks: int = 0
var money: int = 50
var reputation: int = 0
var allowed_nations: Array = ["Korvia", "Ulmark"]
var queue: Array = [] ## Entrants waiting. queue[0] is at the booth.
var processed: Array = [] ## Verdicts given today.
var staff: Array = []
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


func clock_text() -> String:
	var m := SHIFT_START_MINUTE + minute
	@warning_ignore("integer_division")
	return "%02d:%02d" % [m / 60, m % 60]


func add_event(text: String) -> void:
	events.append("Day %d %s  %s" % [day, clock_text(), text])
	if events.size() > MAX_EVENTS:
		events = events.slice(events.size() - MAX_EVENTS)


func _fields() -> PackedStringArray:
	var out := PackedStringArray()
	for p in get_property_list():
		var field := str(p["name"])
		if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) and not field.begins_with("_"):
			out.append(field)
	return out
