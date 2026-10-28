class_name GameData
extends RefCounted
## Tuning values the user edits by hand, read from CSV files in res://data/.
##
##   data/days.csv     one row per day: day, slots, counter, visitors. Days past the last row
##                     use the last row.
##   data/balance.csv  one value per row: key, value, note.
##
## Rules read these only when a day starts, and copy what they use into GameState. A saved
## state therefore keeps the values it was played with, even after the files change.
## Edit with Excel ("CSV UTF-8"), Google Sheets or a text editor; reload a running game with
## `gd.py cmd reload_data` or F5.

const DAYS_PATH := "res://data/days.csv"
const BALANCE_PATH := "res://data/balance.csv"
const DAY_COLUMNS := ["day", "slots", "counter", "visitors"]
## Every balance key the rules read, with the smallest value allowed.
const BALANCE_KEYS := {"reputation_start": -1000000}

static var _days: Array = [] ## Rows as {"day": int, "slots": int, ...}, sorted by day.
static var _balance: Dictionary = {}
static var _loaded := false


## Reads both files. On any error the previous values stay in use.
## Returns {"ok", "errors": PackedStringArray}.
static func load_files() -> Dictionary:
	var days := parse_days(_read(DAYS_PATH))
	var balance := parse_balance(_read(BALANCE_PATH))
	var errors := PackedStringArray()
	for e in days["errors"]:
		errors.append("days.csv: " + e)
	for e in balance["errors"]:
		errors.append("balance.csv: " + e)
	if not errors.is_empty():
		for e in errors:
			push_error("[data] " + e)
		return {"ok": false, "errors": errors}
	_days = days["rows"]
	_balance = balance["values"]
	_loaded = true
	return {"ok": true, "errors": errors}


## The values for `day`: {"day", "slots", "counter", "visitors"}. A day with no row of its
## own uses the closest earlier row.
static func day_row(day: int) -> Dictionary:
	_ensure_loaded()
	var row: Dictionary = _days[0]
	for r in _days:
		if r["day"] <= day:
			row = r
	return row.duplicate()


static func balance(key: String) -> int:
	_ensure_loaded()
	return int(_balance[key])


static func parse_days(text: String) -> Dictionary:
	var errors := PackedStringArray()
	var rows: Array = []
	var table := parse_csv(text)
	if table.is_empty():
		return {"rows": rows, "errors": PackedStringArray(["the file is empty."])}
	var header: PackedStringArray = table[0]
	for col in DAY_COLUMNS:
		if col not in header:
			errors.append("missing column '%s'." % col)
	if not errors.is_empty():
		return {"rows": rows, "errors": errors}
	for i in range(1, table.size()):
		var line: PackedStringArray = table[i]
		var row := {}
		for col in DAY_COLUMNS:
			var cell := line[header.find(col)] if header.find(col) < line.size() else ""
			if not cell.is_valid_int() or cell.to_int() < (1 if col == "day" else 0):
				errors.append("line %d: %s must be a whole number%s, got '%s'." % [i + 1, col, " of 1 or more" if col == "day" else " of 0 or more", cell])
			row[col] = cell.to_int()
		rows.append(row)
	rows.sort_custom(func(a, b): return a["day"] < b["day"])
	for i in range(1, rows.size()):
		if rows[i]["day"] == rows[i - 1]["day"]:
			errors.append("day %d appears twice." % rows[i]["day"])
	if rows.is_empty():
		errors.append("there are no day rows.")
	elif rows[0]["day"] != 1:
		errors.append("the first row must be day 1.")
	return {"rows": rows, "errors": errors}


static func parse_balance(text: String) -> Dictionary:
	var errors := PackedStringArray()
	var values := {}
	var table := parse_csv(text)
	var seen := {}
	for i in range(1, table.size()):
		var line: PackedStringArray = table[i]
		var key := line[0]
		var cell := line[1] if line.size() > 1 else ""
		seen[key] = true
		if key not in BALANCE_KEYS:
			errors.append("line %d: unknown key '%s'." % [i + 1, key])
		elif not cell.is_valid_int() or cell.to_int() < BALANCE_KEYS[key]:
			errors.append("line %d: %s must be a whole number, got '%s'." % [i + 1, key, cell])
		else:
			values[key] = cell.to_int()
	for key in BALANCE_KEYS:
		if key not in seen:
			errors.append("missing key '%s'." % key)
	return {"values": values, "errors": errors}


## Comma-separated text to rows of trimmed cells. Handles "quoted, cells" and "" escapes,
## a UTF-8 byte order mark (Excel adds one) and CRLF. Blank lines are skipped.
static func parse_csv(text: String) -> Array:
	var rows: Array = []
	for raw in text.trim_prefix(String.chr(0xFEFF)).replace("\r\n", "\n").replace("\r", "\n").split("\n"):
		if raw.strip_edges().is_empty():
			continue
		var cells := PackedStringArray()
		var cell := ""
		var quoted := false
		var i := 0
		while i < raw.length():
			var ch := raw[i]
			if quoted:
				if ch == "\"" and i + 1 < raw.length() and raw[i + 1] == "\"":
					cell += "\""
					i += 1
				elif ch == "\"":
					quoted = false
				else:
					cell += ch
			elif ch == "\"":
				quoted = true
			elif ch == ",":
				cells.append(cell.strip_edges())
				cell = ""
			else:
				cell += ch
			i += 1
		cells.append(cell.strip_edges())
		rows.append(cells)
	return rows


static func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


static func _ensure_loaded() -> void:
	if not _loaded:
		var r := load_files()
		assert(r["ok"], "Could not load game data: %s" % "; ".join(r["errors"]))
