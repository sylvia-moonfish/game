class_name GameData
extends RefCounted
## Tuning values and puzzle content the user edits by hand, read from CSV files in res://data/.
##
##   data/days.csv       one row per day: day, slots, counter, visitors_min, visitors_max,
##                       unqualified_min, unqualified_max, early_unqualified. Days past the last row use the
##                       last row.
##   data/balance.csv    one value per row: key, value, note. Also holds the calendar.
##   data/documents.csv  one row per document field: document, field, type (one of FIELD_TYPES).
##   data/reasons.csv    the denial reasons (반려 사유) the player picks from, in order: id.
##   data/rules.csv      the basic rules (기본 규칙): rule, check, field_a, field_b, requires,
##                       reason (an id in reasons.csv), notebook (an id in notebook_rules.csv, or empty when the
##                       notebook doesn't mention the rule). Fields are written
##                       document.field. Checks are listed in CHECKS. A rule is checked
##                       only when every document its fields name, and every document in
##                       `requires` (space-separated), was handed in.
##   data/origins.csv    the origins (출신지): id, permit (yes | no).
##   data/problems.csv   how often each rule is broken by an unqualified worker: rule, weight.
##   data/names.csv      name parts for generated workers: id, part (given | family).
##   data/species.csv    species for generated workers: id.
##   data/notebook.csv   the notebook's pages (수첩), in order: page, shows (what the page
##                       lists, one of NOTEBOOK_SHOWS).
##   data/notebook_rules.csv  the notebook's lines about the basic rules, in order: id.
##                       Rules point at a line by its id; several rules may share one, and
##                       the notebook shows each line some rule points at, once.
##   data/missions.csv   the missions (임무) of the afternoon: id, lot (the place on the
##                       village map, 0 to LOT_COUNT - 1, one mission each), work (the progress
##                       needed to finish it).
##
## The words shown on screen are not here: they are in locale/*.csv, one key per row, by
## language (TEXT_KEYS). Every id needs its key there, or loading fails.
##
## Every table is keyed like a database table: each row has an id that never changes, and
## other tables and the game state point at rows only by id. The names shown on screen (in
## locale/) can change or be translated without breaking saves (docs/programmer/plans/02-다국어-지원.md).
##
## Rules read these only when a day starts, and copy what they use into GameState. A saved
## state therefore keeps the values it was played with, even after the files change.
## Edit with Excel ("CSV UTF-8"), Google Sheets or a text editor; reload a running game with
## `gd.py cmd reload_data` or F5.

const DAYS_PATH := "res://data/days.csv"
const BALANCE_PATH := "res://data/balance.csv"
const DOCUMENTS_PATH := "res://data/documents.csv"
const RULES_PATH := "res://data/rules.csv"
const ORIGINS_PATH := "res://data/origins.csv"
const PROBLEMS_PATH := "res://data/problems.csv"
const NAMES_PATH := "res://data/names.csv"
const SPECIES_PATH := "res://data/species.csv"
const REASONS_PATH := "res://data/reasons.csv"
const NOTEBOOK_PATH := "res://data/notebook.csv"
const NOTEBOOK_RULES_PATH := "res://data/notebook_rules.csv"
const MISSIONS_PATH := "res://data/missions.csv"
## The places for buildings on the village map (the afternoon screen's MAP_LOTS has this many).
const LOT_COUNT := 7
## What a notebook page can list: the lines of notebook_rules.csv, or the origins a permit
## is issued to.
const NOTEBOOK_SHOWS := ["rules", "permit_origins"]
const DAY_COLUMNS := ["day", "slots", "counter", "visitors_min", "visitors_max", "unqualified_min", "unqualified_max", "early_unqualified"]
const BIG := 1000000
## Every balance key the rules read, with the smallest and largest value allowed.
const BALANCE_KEYS := {
	"reputation_start": [-BIG, BIG],
	"reputation_min": [-BIG, BIG],
	"reputation_max": [-BIG, BIG],
	"reputation_wrong_denial": [0, BIG],
	"reputation_daily_recovery": [0, BIG],
	"reputation_per_lost_visitor": [1, BIG],
	"calendar_start_year": [0, BIG],
	"calendar_start_month": [1, BIG],
	"calendar_start_day": [1, BIG],
	"months_per_year": [1, BIG],
	"days_per_month": [1, BIG],
	"valid_days_min": [1, BIG],
	"valid_days_max": [1, BIG],
	"expires_today_percent": [0, 100],
	"expired_days_min": [1, BIG],
	"expired_days_max": [1, BIG],
	"name_typo_percent": [0, 100],
	"missing_two_percent": [0, 100],
	"multi_problem_percent": [0, 100],
	"patience_min_seconds": [1, BIG],
	"patience_max_seconds": [1, BIG],
	"nervous_percent": [0, 100],
	"angry_percent": [0, 100],
	"pile_spread_x": [0, 200],
	"pile_spread_y": [0, 150],
	"forgot_percent": [0, 100],
	"ask_patience_seconds": [0, BIG],
	"stamp_min_overlap_percent": [1, 100],
	"work_per_worker": [1, BIG],
}
## Field types. A name field holds {"given", "family"} name-part ids (plus "typo" when it is
## misspelt, see name_text()); origin and species fields hold ids; a date is a game day.
const FIELD_TYPES := ["text", "name", "species", "origin", "date"]
## Rule checks the code knows, and the field type each needs in field_a and field_b.
## "" means the column stays empty; "any" takes any field; "same_as_a" must match field_a's type.
const CHECKS := {
	"all_present": ["", ""], ## Every document was handed in.
	"same": ["any", "same_as_a"], ## The two fields hold the same value.
	"not_expired": ["date", ""], ## The date is today or later.
	"permit_origin": ["origin", ""], ## The origin has permit = yes in origins.csv.
}
## Spots for the quill that are not document fields: the tear-off calendar (today), the
## notebook's page of origins a permit is issued to, a rule line in the notebook (this plus its
## id in notebook_rules.csv) and a line in the scroll (this plus its locale key).
const CALENDAR_SPOT := "calendar.today"
const NOTEBOOK_SPOT := "notebook.permit_origins"
const NOTEBOOK_LINE_SPOT := "notebook_rule."
const SCROLL_SPOT := "scroll."
## The document every worker has and always hands in, and the
## player stamps (구인 신청서). documents.csv
## must have it.
const STAMPED_DOCUMENT := "application"
## The locale key for each kind of row's text: the key is this plus the row's id, as in
## "origin.philonia". Notebook pages use their number.
const TEXT_KEYS := {
	"document": "document.",
	"field": "field.",
	"origin": "origin.",
	"species": "species.",
	"name": "name.",
	"reason": "reason.",
	"notebook_page": "notebook_page.",
	"notebook_rule": "notebook_rule.",
	"mission": "mission.",
}
## How a denial with no reason picked (사유 없음) reads. It is never a correct reason.
const NO_REASON_KEY := "reason.none"

static var _days: Array = [] ## Rows as {"day": int, "slots": int, ...}, sorted by day.
static var _balance: Dictionary = {}
static var _documents: Array = [] ## [{"id", "fields": [{"id", "type"}]}] in file order.
static var _rules: Array = [] ## [{"id", "check", "a", "b", "requires": [doc ids], "reason", "notebook"}] in file order.
static var _origins: Dictionary = {} ## id -> {"permit": bool}, in file order.
static var _problems: Array = [] ## [{"rule", "weight"}] with weight > 0.
static var _names: Dictionary = {} ## {"given": [ids], "family": [ids]}
static var _name_parts: Dictionary = {} ## name-part id -> true
static var _species: Array = [] ## ids, in file order.
static var _reasons: Array = [] ## ids, in file order.
static var _notebook: Array = [] ## [{"shows"}], page 1 first.
static var _notebook_rules: Array = [] ## [{"id"}] in file order.
static var _missions: Array = [] ## [{"id", "lot", "work"}] in file order.
static var _loaded := false


## Reads every file. On any error the previous values stay in use.
## Returns {"ok", "errors": PackedStringArray}.
static func load_files() -> Dictionary:
	var days := parse_days(_read(DAYS_PATH))
	var balance := parse_balance(_read(BALANCE_PATH))
	var documents := parse_documents(_read(DOCUMENTS_PATH))
	var origins := parse_origins(_read(ORIGINS_PATH))
	var reasons := parse_reasons(_read(REASONS_PATH))
	var notebook_rules := parse_notebook_rules(_read(NOTEBOOK_RULES_PATH))
	var rules := parse_rules(_read(RULES_PATH), documents["documents"], origins["origins"], reasons["reasons"], notebook_rules["lines"])
	var problems := parse_problems(_read(PROBLEMS_PATH), rules["rules"])
	var names := parse_names(_read(NAMES_PATH))
	var species := parse_species(_read(SPECIES_PATH))
	var notebook := parse_notebook(_read(NOTEBOOK_PATH))
	var missions := parse_missions(_read(MISSIONS_PATH))
	var errors := PackedStringArray()
	for part in [["days.csv", days], ["balance.csv", balance], ["documents.csv", documents], ["origins.csv", origins], ["reasons.csv", reasons], ["rules.csv", rules], ["problems.csv", problems], ["names.csv", names], ["species.csv", species], ["notebook.csv", notebook], ["notebook_rules.csv", notebook_rules], ["missions.csv", missions]]:
		for e in part[1]["errors"]:
			errors.append("%s: %s" % [part[0], e])
	if errors.is_empty() and not documents["documents"].any(func(d): return d["id"] == STAMPED_DOCUMENT):
		errors.append("documents.csv: there is no '%s'; every worker has it and the player stamps it." % STAMPED_DOCUMENT)
	for r in rules["rules"] if errors.is_empty() else []:
		if r["check"] == "all_present" and r["notebook"] == "":
			errors.append("rules.csv: '%s' needs a notebook line: it is the evidence for missing documents." % r["id"])
	if errors.is_empty():
		var texts := {
			"documents.csv": [["document", documents["documents"].map(func(d): return d["id"])],
				["field", documents["documents"].reduce(func(acc, d): return acc + d["fields"].map(func(f): return f["id"]), [])]],
			"origins.csv": [["origin", origins["origins"].keys()]],
			"species.csv": [["species", species["species"]]],
			"names.csv": [["name", names["texts"].keys()]],
			"reasons.csv": [["reason", reasons["reasons"]]],
			"notebook.csv": [["notebook_page", range(1, notebook["pages"].size() + 1)]],
			"notebook_rules.csv": [["notebook_rule", notebook_rules["lines"].map(func(l): return l["id"])]],
			"missions.csv": [["mission", missions["missions"].map(func(m): return m["id"])]],
		}
		errors.append_array(missing_texts(texts))
		if not Locale.has(NO_REASON_KEY):
			errors.append("locale: add the key %s (how no reason reads)." % NO_REASON_KEY)
	if not errors.is_empty():
		for e in errors:
			push_error("[data] " + e)
		return {"ok": false, "errors": errors}
	_days = days["rows"]
	_balance = balance["values"]
	_documents = documents["documents"]
	_origins = origins["origins"]
	_rules = rules["rules"]
	_problems = problems["problems"]
	_names = names["names"]
	_name_parts = names["texts"]
	_species = species["species"]
	_reasons = reasons["reasons"]
	_notebook = notebook["pages"]
	_notebook_rules = notebook_rules["lines"]
	_missions = missions["missions"]
	_loaded = true
	return {"ok": true, "errors": errors}


## The ids in data/ whose text is missing from locale/, as error lines. `tables` maps a file
## name to [[kind (a TEXT_KEYS key), ids], ...].
static func missing_texts(tables: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for file in tables:
		for pair in tables[file]:
			for id in pair[1]:
				var key: String = TEXT_KEYS[pair[0]] + str(id)
				if not Locale.has(key):
					out.append("%s: '%s' has no text; add the key %s to a file in locale/." % [file, id, key])
	return out


## The text for row `id` of kind `kind` (a TEXT_KEYS key) in the current language.
static func text_of(kind: String, id: Variant) -> String:
	return Locale.text(TEXT_KEYS[kind] + str(id))


## The values for `day`, keyed by DAY_COLUMNS. A day with no row of its own uses the closest
## earlier row.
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


## [{"id", "name", "fields": [{"id", "name", "type"}]}] in file order, the names in the
## current language.
static func documents() -> Array:
	_ensure_loaded()
	var docs := _documents.duplicate(true)
	for d in docs:
		d["name"] = text_of("document", d["id"])
		for f in d["fields"]:
			f["name"] = text_of("field", f["id"])
	return docs


static func rules() -> Array:
	_ensure_loaded()
	return _rules.duplicate(true)


## id -> {"name", "permit": bool}, in file order, the names in the current language.
static func origins() -> Dictionary:
	_ensure_loaded()
	var out := _origins.duplicate(true)
	for id in out:
		out[id]["name"] = text_of("origin", id)
	return out


static func origin_name(id: String) -> String:
	_ensure_loaded()
	return text_of("origin", id) if _origins.has(id) else id


static func problems() -> Array:
	_ensure_loaded()
	return _problems.duplicate(true)


## The name-part ids for `part`, "given" or "family".
static func names(part: String) -> Array:
	_ensure_loaded()
	return _names[part].duplicate()


## Whether `id` is a name part in names.csv.
static func has_name_part(id: String) -> bool:
	_ensure_loaded()
	return _name_parts.has(id)


## The species ids, in file order.
static func species() -> Array:
	_ensure_loaded()
	return _species.duplicate()


static func species_name(id: String) -> String:
	_ensure_loaded()
	return text_of("species", id) if id in _species else id


## How a name field (see FIELD_TYPES) reads: "given family", with the misspelt part changed
## by name_typo() when the name has a "typo" ({"part", "seed"}). The typo is made from its
## seed every time, never stored as text, so it follows the names in the data.
static func name_text(name: Dictionary) -> String:
	_ensure_loaded()
	var parts := PackedStringArray()
	for part in ["given", "family"]:
		var id := str(name.get(part, ""))
		var text := text_of("name", id) if _name_parts.has(id) else "?"
		var typo: Dictionary = name.get("typo", {})
		if typo.get("part", "") == part:
			text = name_typo(text, int(typo.get("seed", 0)))
		parts.append(text)
	return " ".join(parts)


## Vowels a Korean name typo may switch to (ㅏ ㅐ ㅓ ㅔ ㅗ ㅜ ㅡ ㅣ), as Hangul medial indices.
const TYPO_VOWELS := [0, 1, 4, 5, 8, 13, 18, 20]
const HANGUL_FIRST := 0xAC00
const HANGUL_LAST := 0xD7A3
## Vowels a name typo in Latin letters may switch to.
const LATIN_VOWELS := "aeiou"


## `text` with one letter changed, chosen by `seed` alone, and always different from `text`.
## The change suits the writing: in Korean the vowel of one syllable changes (아렌 → 아란);
## in Latin letters one vowel does (Aren → Arin), keeping its case. Other writing gets a
## mark at the end until it has a rule of its own. It uses its own random numbers, so
## drawing a name never touches the game's, and the same seed gives each language its own
## typo of the same name part.
static func name_typo(text: String, seed_value: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var spots: Array = []
	for i in text.length():
		var c := text.unicode_at(i)
		if c >= HANGUL_FIRST and c <= HANGUL_LAST:
			spots.append(i)
	if spots.is_empty():
		return _latin_typo(text, rng)
	var i: int = spots[rng.randi_range(0, spots.size() - 1)]
	var code := text.unicode_at(i) - HANGUL_FIRST
	@warning_ignore("integer_division")
	var lead := code / (21 * 28)
	@warning_ignore("integer_division")
	var vowel := (code / 28) % 21
	var tail := code % 28
	var vowels: Array = TYPO_VOWELS.filter(func(v): return v != vowel)
	var new_vowel: int = vowels[rng.randi_range(0, vowels.size() - 1)]
	var swapped := String.chr(HANGUL_FIRST + (lead * 21 + new_vowel) * 28 + tail)
	return text.substr(0, i) + swapped + text.substr(i + 1)


static func _latin_typo(text: String, rng: RandomNumberGenerator) -> String:
	var spots: Array = []
	for i in text.length():
		if LATIN_VOWELS.contains(text[i].to_lower()):
			spots.append(i)
	if spots.is_empty():
		return text + "?"
	var i: int = spots[rng.randi_range(0, spots.size() - 1)]
	var old := text[i].to_lower()
	var others := Array(LATIN_VOWELS.split("")).filter(func(v): return v != old)
	var new_vowel: String = others[rng.randi_range(0, others.size() - 1)]
	if text[i] != text[i].to_lower():
		new_vowel = new_vowel.to_upper()
	return text.substr(0, i) + new_vowel + text.substr(i + 1)


## A field's value as it reads on a document. Dates are shown by the caller (date_text()).
static func field_text(value: Variant, type: String) -> String:
	match type:
		"name":
			return name_text(value) if value is Dictionary else str(value)
		"origin":
			return origin_name(str(value))
		"species":
			return species_name(str(value))
		"date":
			return date_text(int(value))
	return str(value)


## The notebook's pages, page 1 first: [{"title", "shows"}], the titles in the current
## language.
static func notebook_pages() -> Array:
	_ensure_loaded()
	var pages := _notebook.duplicate(true)
	for i in pages.size():
		pages[i]["title"] = text_of("notebook_page", i + 1)
	return pages


## The notebook's lines for `rules` (a rules() list): each line some rule points at, once,
## in notebook_rules.csv order, as [{"id", "text"}] in the current language. Rules with an
## empty notebook column add nothing.
static func notebook_lines(rules: Array) -> Array:
	_ensure_loaded()
	var used := {}
	for r in rules:
		used[r["notebook"]] = true
	return _notebook_rules.filter(func(l): return used.has(l["id"])).map(func(l): return {"id": l["id"], "text": text_of("notebook_rule", l["id"])})


## The denial reason ids the player picks from, in reasons.csv order. Leaving the reason
## empty means no reason (NO_REASON_KEY); it is not in this list.
static func reasons() -> PackedStringArray:
	_ensure_loaded()
	return PackedStringArray(_reasons)


## Where to point the quill to show `rule` broken (증거 짚기): its two spots, in any order,
## or [] for a rule shown another way (missing documents are asked for). A spot is a
## document field ("application.name") or CALENDAR_SPOT or NOTEBOOK_SPOT.
static func evidence(rule: Dictionary) -> Array:
	match rule["check"]:
		"same":
			return [rule["a"], rule["b"]]
		"not_expired":
			return [rule["a"], CALENDAR_SPOT]
		"permit_origin":
			return [rule["a"], NOTEBOOK_SPOT]
		"all_present":
			return [SCROLL_SPOT + Sim.LACKS_LINE, NOTEBOOK_LINE_SPOT + rule["notebook"]]
	return []


## How a reason id reads in the current language; "" is no reason (사유 없음).
static func reason_name(id: String) -> String:
	_ensure_loaded()
	if id == "":
		return Locale.text(NO_REASON_KEY)
	return text_of("reason", id) if id in _reasons else id


## Game days are numbered from 1; a date field holds a game day number too (0 is the day
## before day 1, and so on). This turns one into "312년 4월 10일" with the calendar in
## balance.csv, worded by the current language (locale key date.full).
static func date_text(game_day: int) -> String:
	_ensure_loaded()
	var d := date_parts(game_day)
	return Locale.text("date.full", {"year": d["year"], "month": d["month"], "day": d["day"]})


## {"year", "month", "day"} for a game day, with the calendar in balance.csv.
static func date_parts(game_day: int) -> Dictionary:
	_ensure_loaded()
	return calendar_date(game_day, _balance)


## {"year", "month", "day"} for a game day, with every month `days_per_month` long.
static func calendar_date(game_day: int, cal: Dictionary) -> Dictionary:
	var per_month: int = cal["days_per_month"]
	var per_year: int = per_month * int(cal["months_per_year"])
	var start: int = int(cal["calendar_start_year"]) * per_year + (int(cal["calendar_start_month"]) - 1) * per_month + int(cal["calendar_start_day"]) - 1
	var n := start + game_day - 1
	var in_year := posmod(n, per_year)
	@warning_ignore("integer_division")
	return {"year": _floor_div(n, per_year), "month": in_year / per_month + 1, "day": in_year % per_month + 1}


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
		for pair in [["visitors_min", "visitors_max"], ["unqualified_min", "unqualified_max"]]:
			if row[pair[0]] > row[pair[1]]:
				errors.append("line %d: %s is more than %s." % [i + 1, pair[0], pair[1]])
		if row["visitors_max"] < row["slots"] + row["unqualified_max"]:
			errors.append("line %d: visitors_max must be at least slots + unqualified_max (%d), so qualified workers never fall short of the slots." % [i + 1, row["slots"] + row["unqualified_max"]])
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
		elif not cell.is_valid_int() or cell.to_int() < BALANCE_KEYS[key][0] or cell.to_int() > BALANCE_KEYS[key][1]:
			errors.append("line %d: %s must be a whole number from %d to %d, got '%s'." % [i + 1, key, BALANCE_KEYS[key][0], BALANCE_KEYS[key][1], cell])
		else:
			values[key] = cell.to_int()
	for key in BALANCE_KEYS:
		if key not in seen:
			errors.append("missing key '%s'." % key)
	if values.has("calendar_start_month") and values.has("months_per_year") and values["calendar_start_month"] > values["months_per_year"]:
		errors.append("calendar_start_month is past months_per_year.")
	if values.has("calendar_start_day") and values.has("days_per_month") and values["calendar_start_day"] > values["days_per_month"]:
		errors.append("calendar_start_day is past days_per_month.")
	for pair in [["valid_days_min", "valid_days_max"], ["expired_days_min", "expired_days_max"], ["patience_min_seconds", "patience_max_seconds"], ["angry_percent", "nervous_percent"], ["reputation_min", "reputation_start"], ["reputation_start", "reputation_max"]]:
		if values.has(pair[0]) and values.has(pair[1]) and values[pair[0]] > values[pair[1]]:
			errors.append("%s is more than %s." % pair)
	return {"values": values, "errors": errors}


static func parse_documents(text: String) -> Dictionary:
	var t := parse_table(text, ["document", "field", "type"])
	var errors: PackedStringArray = t["errors"]
	var documents: Array = []
	var by_id := {}
	for row in t["rows"]:
		var at := "line %d: " % row["_line"]
		if row["document"] == "" or row["field"] == "":
			errors.append(at + "document and field can't be empty.")
			continue
		if row["type"] not in FIELD_TYPES:
			errors.append(at + "type must be one of %s, got '%s'." % [", ".join(FIELD_TYPES), row["type"]])
			continue
		if not by_id.has(row["document"]):
			by_id[row["document"]] = {"id": row["document"], "fields": []}
			documents.append(by_id[row["document"]])
		var doc: Dictionary = by_id[row["document"]]
		if doc["fields"].any(func(f): return f["id"] == row["field"]):
			errors.append(at + "%s.%s appears twice." % [doc["id"], row["field"]])
			continue
		doc["fields"].append({"id": row["field"], "type": row["type"]})
	if documents.is_empty() and t["errors"].is_empty():
		errors.append("there are no documents.")
	return {"documents": documents, "errors": errors}


static func parse_origins(text: String) -> Dictionary:
	var t := parse_table(text, ["id", "permit"])
	var errors: PackedStringArray = t["errors"]
	var origins := {}
	for row in t["rows"]:
		var at := "line %d: " % row["_line"]
		if row["id"] == "":
			errors.append(at + "id can't be empty.")
		elif origins.has(row["id"]):
			errors.append(at + "id '%s' appears twice." % row["id"])
		elif row["permit"] not in ["yes", "no"]:
			errors.append(at + "permit must be yes or no, got '%s'." % row["permit"])
		else:
			origins[row["id"]] = {"permit": row["permit"] == "yes"}
	if origins.is_empty() and errors.is_empty():
		errors.append("there are no origins.")
	return {"origins": origins, "errors": errors}


## `documents`, `origins` and `reasons` are what parse_documents(), parse_origins() and
## parse_reasons() returned, so field references, the permit check and the reason column can
## be validated; `notebook_lines` is what parse_notebook_rules() returned, for the notebook
## column.
static func parse_rules(text: String, documents: Array, origins: Dictionary, reasons: Array, notebook_lines: Array = []) -> Dictionary:
	var t := parse_table(text, ["rule", "check", "field_a", "field_b", "reason"])
	var errors: PackedStringArray = t["errors"]
	var rules: Array = []
	var field_types := {}
	for doc in documents:
		for f in doc["fields"]:
			field_types["%s.%s" % [doc["id"], f["id"]]] = f["type"]
	for row in t["rows"]:
		var at := "line %d: " % row["_line"]
		var problems := PackedStringArray()
		if row["rule"] == "":
			problems.append("rule can't be empty.")
		elif rules.any(func(r): return r["id"] == row["rule"]):
			problems.append("rule '%s' appears twice." % row["rule"])
		if row["reason"] not in reasons:
			problems.append("reason '%s' is not an id in reasons.csv." % row["reason"])
		if row["check"] not in CHECKS:
			problems.append("check must be one of %s, got '%s'." % [", ".join(PackedStringArray(CHECKS.keys())), row["check"]])
		else:
			var needs: Array = CHECKS[row["check"]]
			for i in 2:
				var column: String = ["field_a", "field_b"][i]
				var ref: String = row[column]
				var need: String = needs[i]
				if need == "":
					if ref != "":
						problems.append("%s must be empty for %s." % [column, row["check"]])
				elif not field_types.has(ref):
					problems.append("%s '%s' is not a document.field in documents.csv." % [column, ref])
				elif need == "same_as_a" and field_types.get(row["field_a"]) != field_types[ref]:
					problems.append("field_a and field_b must have the same type.")
				elif need not in ["any", "same_as_a"] and field_types[ref] != need:
					problems.append("%s must be a %s field, '%s' is %s." % [column, need, ref, field_types[ref]])
		if row["check"] == "permit_origin" and not origins.values().any(func(o): return o["permit"]):
			problems.append("permit_origin needs at least one origin with permit = yes.")
		var requires := Array(str(row.get("requires", "")).split(" ", false))
		for doc_id in requires:
			if not documents.any(func(d): return d["id"] == doc_id):
				problems.append("requires '%s' is not a document in documents.csv." % doc_id)
		var notebook := str(row.get("notebook", ""))
		if notebook != "" and not notebook_lines.any(func(l): return l["id"] == notebook):
			problems.append("notebook '%s' is not an id in notebook_rules.csv." % notebook)
		for p in problems:
			errors.append(at + p)
		if problems.is_empty():
			rules.append({"id": row["rule"], "check": row["check"], "a": row["field_a"], "b": row["field_b"], "requires": requires, "reason": row["reason"], "notebook": notebook})
	if rules.is_empty() and errors.is_empty():
		errors.append("there are no rules.")
	return {"rules": rules, "errors": errors}


## `rules` is what parse_rules() returned. Rows with weight 0 are dropped.
static func parse_problems(text: String, rules: Array) -> Dictionary:
	var t := parse_table(text, ["rule", "weight"])
	var errors: PackedStringArray = t["errors"]
	var problems: Array = []
	var seen := {}
	for row in t["rows"]:
		var at := "line %d: " % row["_line"]
		if not rules.any(func(r): return r["id"] == row["rule"]):
			errors.append(at + "rule '%s' is not in rules.csv." % row["rule"])
		elif seen.has(row["rule"]):
			errors.append(at + "rule '%s' appears twice." % row["rule"])
		elif not row["weight"].is_valid_int() or row["weight"].to_int() < 0:
			errors.append(at + "weight must be a whole number of 0 or more, got '%s'." % row["weight"])
		elif row["weight"].to_int() > 0:
			problems.append({"rule": row["rule"], "weight": row["weight"].to_int()})
		seen[row["rule"]] = true
	if problems.is_empty() and errors.is_empty():
		errors.append("every weight is 0; at least one problem must be possible.")
	return {"problems": problems, "errors": errors}


static func parse_names(text: String) -> Dictionary:
	var t := parse_table(text, ["id", "part"])
	var errors: PackedStringArray = t["errors"]
	var names := {"given": [], "family": []}
	var texts := {}
	for row in t["rows"]:
		var at := "line %d: " % row["_line"]
		if row["id"] == "":
			errors.append(at + "id can't be empty.")
		elif texts.has(row["id"]):
			errors.append(at + "id '%s' appears twice." % row["id"])
		elif row["part"] not in names:
			errors.append(at + "part must be given or family, got '%s'." % row["part"])
		else:
			names[row["part"]].append(row["id"])
			texts[row["id"]] = true
	for part in names:
		if names[part].size() < 2 and t["errors"].is_empty():
			errors.append("needs at least two %s names." % part)
	return {"names": names, "texts": texts, "errors": errors}


## A line no rule points at is allowed (it may be for a rule added later); it just isn't shown.
static func parse_notebook_rules(text: String) -> Dictionary:
	var t := _parse_ids(text)
	return {"lines": t["ids"].map(func(id): return {"id": id}), "errors": t["errors"]}


## Pages must be numbered 1, 2, 3, ... (in any row order).
static func parse_notebook(text: String) -> Dictionary:
	var t := parse_table(text, ["page", "shows"])
	var errors: PackedStringArray = t["errors"]
	var by_page := {}
	for row in t["rows"]:
		var at := "line %d: " % row["_line"]
		if not str(row["page"]).is_valid_int() or int(row["page"]) < 1:
			errors.append(at + "page must be a whole number of 1 or more, got '%s'." % row["page"])
		elif by_page.has(int(row["page"])):
			errors.append(at + "page %s appears twice." % row["page"])
		elif row["shows"] not in NOTEBOOK_SHOWS:
			errors.append(at + "shows must be one of %s, got '%s'." % [", ".join(PackedStringArray(NOTEBOOK_SHOWS)), row["shows"]])
		else:
			by_page[int(row["page"])] = {"shows": row["shows"]}
	var pages: Array = []
	for n in range(1, by_page.size() + 1):
		if not by_page.has(n):
			errors.append("page %d is missing; pages go 1, 2, 3, ..." % n)
			break
		pages.append(by_page[n])
	if pages.is_empty() and errors.is_empty():
		errors.append("there are no pages.")
	return {"pages": pages, "errors": errors}


static func parse_species(text: String) -> Dictionary:
	var t := _parse_ids(text)
	if t["ids"].is_empty() and t["errors"].is_empty():
		t["errors"].append("there are no species.")
	return {"species": t["ids"], "errors": t["errors"]}


static func parse_reasons(text: String) -> Dictionary:
	var t := _parse_ids(text)
	if t["ids"].is_empty() and t["errors"].is_empty():
		t["errors"].append("there are no reasons.")
	return {"reasons": t["ids"], "errors": t["errors"]}


## The missions: id, lot (a place on the village map, 0 to LOT_COUNT - 1, each used once) and
## work (the progress needed, at least 1). There may be none.
static func parse_missions(text: String) -> Dictionary:
	var t := parse_table(text, ["id", "lot", "work"])
	var errors: PackedStringArray = t["errors"]
	var missions: Array = []
	for row in t["rows"]:
		var at := "line %d: " % row["_line"]
		if row["id"] == "":
			errors.append(at + "id can't be empty.")
		elif missions.any(func(m): return m["id"] == row["id"]):
			errors.append(at + "id '%s' appears twice." % row["id"])
		elif not row["lot"].is_valid_int() or int(row["lot"]) < 0 or int(row["lot"]) >= LOT_COUNT:
			errors.append(at + "lot must be a place on the map, 0 to %d, got '%s'." % [LOT_COUNT - 1, row["lot"]])
		elif missions.any(func(m): return m["lot"] == int(row["lot"])):
			errors.append(at + "lot %s already has a mission." % row["lot"])
		elif not row["work"].is_valid_int() or int(row["work"]) < 1:
			errors.append(at + "work must be a whole number, at least 1, got '%s'." % row["work"])
		else:
			missions.append({"id": row["id"], "lot": int(row["lot"]), "work": int(row["work"])})
	return {"missions": missions, "errors": errors}


## The missions in missions.csv order: [{"id", "lot", "work"}].
static func missions() -> Array:
	_ensure_loaded()
	return _missions.duplicate(true)


## A table keyed by an `id` column to {"ids": [ids in file order], "errors"}.
static func _parse_ids(text: String) -> Dictionary:
	var t := parse_table(text, ["id"])
	var errors: PackedStringArray = t["errors"]
	var ids: Array = []
	for row in t["rows"]:
		var at := "line %d: " % row["_line"]
		if row["id"] == "":
			errors.append(at + "id can't be empty.")
		elif row["id"] in ids:
			errors.append(at + "id '%s' appears twice." % row["id"])
		else:
			ids.append(row["id"])
	return {"ids": ids, "errors": errors}


## A CSV with a header row to {"rows": [{column: cell, "_line": n}], "errors"}. Columns not
## in `required` (like note) are kept but optional.
static func parse_table(text: String, required: Array) -> Dictionary:
	var table := parse_csv(text)
	if table.is_empty():
		return {"rows": [], "errors": PackedStringArray(["the file is empty."])}
	var header: PackedStringArray = table[0]
	var errors := PackedStringArray()
	for col in required:
		if col not in header:
			errors.append("missing column '%s'." % col)
	if not errors.is_empty():
		return {"rows": [], "errors": errors}
	var rows: Array = []
	for i in range(1, table.size()):
		var line: PackedStringArray = table[i]
		var row := {"_line": i + 1}
		for c in header.size():
			row[header[c]] = line[c] if c < line.size() else ""
		rows.append(row)
	return {"rows": rows, "errors": errors}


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


static func _floor_div(a: int, b: int) -> int:
	@warning_ignore("integer_division")
	return (a - posmod(a, b)) / b


static func _ensure_loaded() -> void:
	if not _loaded:
		var r := load_files()
		assert(r["ok"], "Could not load game data: %s" % "; ".join(r["errors"]))
