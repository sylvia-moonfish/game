class_name Snapshot
extends RefCounted
## Snapshot, scenario and replay files all share one JSON format:
##   {
##     "format": 10,
##     "meta": {"name": "...", "description": "..."},
##     "seed": 5,           optional: the new-game seed to start from (default 1)
##     "state": {...},      optional: GameState fields that replace the fresh game's values
##     "actions": [         optional: applied in order after loading
##       {"type": "wait", "args": {"ticks": 30}}
##     ]
##   }
## A full save has every state field and no actions. A scenario can be just a seed plus a
## few overrides and actions. A replay is the state a run started from plus every action since.


static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return Sim.fail("No snapshot file at %s." % path)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return Sim.fail("%s is not a JSON object." % path)
	return Sim.ok({"snapshot": normalize(parsed)})


static func write(path: String, snap: Dictionary) -> Error:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(snap, "\t") + "\n")
	return OK


## The fresh game for the snapshot's seed with its "state" overrides applied ("actions" are
## not applied here; Game.load_snapshot() runs them so they are logged).
## Returns {"ok", "state": GameState, "warnings": PackedStringArray}.
static func base_state(snap: Dictionary) -> Dictionary:
	var format := int(snap.get("format", GameState.FORMAT))
	if format > GameState.FORMAT:
		return Sim.fail("Snapshot format %d is newer than this build (%d)." % [format, GameState.FORMAT])
	if format < 2:
		# Format 1 was the placeholder booth/office game; nothing in it carries over.
		return Sim.fail("Snapshot format %d is from the placeholder game and can't be loaded." % format)
	var s := Sim.new_game(int(snap.get("seed", 1)))
	var warnings := PackedStringArray()
	if snap.has("state"):
		if typeof(snap["state"]) != TYPE_DICTIONARY:
			return Sim.fail("\"state\" must be an object.")
		warnings = s.apply_dict(snap["state"])
		# Format 7 added reputation_at_start. Older saves, and scenarios that only set the
		# reputation, start the day with the reputation they give.
		if snap["state"].has("reputation") and not snap["state"].has("reputation_at_start"):
			s.reputation_at_start = s.reputation
		# Format 8 put the called worker's documents on the desk. Older saves with someone at
		# the counter get them stacked in a fixed order, so loading uses no random numbers.
		if format < 8 and s.called and not s.queue.is_empty() and s.desk.all(func(d): return d["doc"] == Sim.NOTEBOOK):
			Sim.pile_documents(s, false)
		# Format 9 kept the notebook on the desk at all times; format 10 gave it a tray. Older
		# saves start with it in the tray.
		if format < 10:
			s.desk = s.desk.filter(func(d): return d["doc"] != Sim.NOTEBOOK)
			s.notebook = {"place": "tray", "open": false, "page": 0}
	return Sim.ok({"state": s, "warnings": warnings})


## JSON has no integer type, so whole-number floats come back as int.
static func normalize(value: Variant) -> Variant:
	match typeof(value):
		TYPE_FLOAT:
			if value == floorf(value) and absf(value) < 9.0e15:
				return int(value)
		TYPE_ARRAY:
			var items := []
			for v in value:
				items.append(normalize(v))
			return items
		TYPE_DICTIONARY:
			var d := {}
			for k in value:
				d[k] = normalize(value[k])
			return d
	return value


## res:// and user:// paths and absolute paths are kept; anything else is relative to the
## project folder.
static func resolve_path(path: String) -> String:
	if path.begins_with("res://") or path.begins_with("user://") or path.is_absolute_path():
		return path
	return ProjectSettings.globalize_path("res://").path_join(path)


## A bare name like "day3_office" means res://scenarios/day3_office.json; anything that looks
## like a path is used as one.
static func resolve_scenario(name_or_path: String) -> String:
	if name_or_path.ends_with(".json") or "/" in name_or_path or "\\" in name_or_path:
		return resolve_path(name_or_path)
	return "res://scenarios/%s.json" % name_or_path
