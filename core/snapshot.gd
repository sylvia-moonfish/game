class_name Snapshot
extends RefCounted
## Snapshot, scenario and replay files all share one JSON format:
##   {
##     "format": 12,
##     "meta": {"name": "...", "description": "..."},
##     "seed": 5,           optional: the new-game seed to start from (default 1)
##     "state": {...},      optional: GameState fields that replace the fresh game's values
##     "actions": [         optional: applied in order after loading
##       {"type": "wait", "args": {"ticks": 30}}
##     ]
##   }
## A full save has every state field and no actions. A scenario can be just a seed plus a
## few overrides and actions. A replay is the state a run started from plus every action since.
## The state holds ids into data/*.csv, never names shown on screen, so a save reads the same
## in any language and survives renamed rows.

## The oldest format this build loads. Format 11 changed names, origins, species and reasons
## from text to ids; the game was unreleased, so older files are not migrated.
const OLDEST_FORMAT := 11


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
	if format < OLDEST_FORMAT:
		return Sim.fail("Snapshot format %d is too old to load (this build reads %d to %d). Format 11 stored ids instead of the names shown on screen." % [format, OLDEST_FORMAT, GameState.FORMAT])
	var s := Sim.new_game(int(snap.get("seed", 1)))
	var warnings := PackedStringArray()
	if snap.has("state"):
		if typeof(snap["state"]) != TYPE_DICTIONARY:
			return Sim.fail("\"state\" must be an object.")
		if format < 17:
			_use_full_answers(snap["state"])
		# Workers without a document used to be sent away, with that reply; now they stay.
		if format < 18 and snap["state"].get("reply", "") == "sent_away":
			snap["state"]["reply"] = ""
		warnings = s.apply_dict(snap["state"])
		# Scenarios that only set the reputation start the day with the reputation they give.
		if snap["state"].has("reputation") and not snap["state"].has("reputation_at_start"):
			s.reputation_at_start = s.reputation
	var missing := missing_ids(s)
	if not missing.is_empty():
		return Sim.fail("This save points at rows no longer in data/*.csv: %s." % ", ".join(missing))
	return Sim.ok({"state": s, "warnings": warnings})


## Before format 17 a waiting worker who forgot a document kept a second answer, "answer_all",
## for after handing it in. Now it is their only answer.
static func _use_full_answers(state: Dictionary) -> void:
	for w in state.get("queue", []):
		if not w.get("answer_all", {}).is_empty():
			w["answer"] = w["answer_all"]
		w.erase("answer_all")


## The data rows `s` points at that the data files no longer have, as "origins.csv 'belmore'".
## Rows can be renamed freely, since saves hold only ids; a deleted row breaks the saves that
## used it, and this says which.
static func missing_ids(s: GameState) -> PackedStringArray:
	var missing := PackedStringArray()
	var note := func(table: String, id: String) -> void:
		var entry := "%s '%s'" % [table, id]
		if entry not in missing:
			missing.append(entry)
	var origins := GameData.origins()
	var species := GameData.species()
	var reasons := GameData.reasons()
	var workers: Array = s.queue + s.hired + s.verdicts.map(func(v): return v["worker"])
	for w in workers:
		for doc in GameData.documents():
			var values: Dictionary = w["documents"].get(doc["id"], w.get("held", {}).get(doc["id"], {}))
			for f in doc["fields"]:
				var v: Variant = values.get(f["id"])
				match f["type"]:
					"origin":
						if v != null and not origins.has(str(v)):
							note.call("origins.csv", str(v))
					"species":
						if v != null and str(v) not in species:
							note.call("species.csv", str(v))
					"name":
						if v is Dictionary:
							for part in ["given", "family"]:
								if not GameData.has_name_part(str(v.get(part, ""))):
									note.call("names.csv", str(v.get(part, "")))
		for r in w["answer"]["reasons"]:
			if r not in reasons:
				note.call("reasons.csv", r)
	for id in s.findings:
		if not GameData.rules().any(func(r): return r["id"] == id):
			note.call("rules.csv", id)
	var mission_ids := GameData.missions().map(func(m): return m["id"])
	for m in s.missions + (s.dispatch + s.work_done).map(func(d): return {"id": d["mission"]}):
		if m["id"] not in mission_ids:
			note.call("missions.csv", m["id"])
	for line in s.dialogue:
		if not Locale.has(line):
			note.call("locale", line)
	for r in s.reply_reasons + s.verdicts.map(func(v): return v["reason"]):
		if r != "" and r not in reasons:
			note.call("reasons.csv", r)
	return missing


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
