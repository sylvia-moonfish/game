class_name Locale
extends RefCounted
## Text shown on screen, in the player's language, read from the CSV files in res://locale/.
##
##   locale/ui.csv   key, ko, en, ..., note. One row per text; one column per language.
##
## Korean (SOURCE) is the original and must be filled in. An empty cell in another language
## shows the Korean text instead and is listed by load_files() as missing. A text may hold
## named placeholders like {date}; every language must use the same ones, in any order.
##
## Code and scenes name texts by key only:
##   - Scene nodes (Label, Button) hold the key as their text; Godot shows the translation.
##   - Code calls Locale.text("doc.valid_until", {"date": ...}).
## Translations go into Godot's TranslationServer. PSEUDO is a made-up language, built from
## the Korean, that is longer and bracketed, for finding text that overflows its box before
## anything is translated (--lang=pseudo).
## See docs/programmer/plans/02-다국어-지원.md.

const DIR := "res://locale/"
const SOURCE := "ko"
## The pseudo-language's locale code (the code Android uses for the same thing).
const PSEUDO := "en_XA"
## How much longer the pseudo-language is than Korean.
const PSEUDO_GROWTH := 0.6
const KEY_PATTERN := "^[a-z][a-z0-9_]*(\\.[a-z0-9_]+)+$"

static var _rows: Dictionary = {} ## key -> {language: text}
static var _languages: PackedStringArray = []
static var _installed: Array[Translation] = []
static var _language := SOURCE
static var _loaded := false
static var _unknown_reported := {}


## Reads every locale/*.csv. On any error the previous texts stay in use.
## Returns {"ok", "errors": PackedStringArray, "missing": ["key (en)", ...]}.
static func load_files() -> Dictionary:
	var rows := {}
	var languages := PackedStringArray([SOURCE])
	var errors := PackedStringArray()
	var missing := PackedStringArray()
	var files := Array(DirAccess.get_files_at(DIR)).filter(func(f): return f.ends_with(".csv"))
	files.sort()
	if files.is_empty():
		errors.append("no CSV files in %s." % DIR)
	for file in files:
		var parsed := parse(FileAccess.get_file_as_string(DIR + file))
		for e in parsed["errors"]:
			errors.append("%s: %s" % [file, e])
		for key in parsed["rows"]:
			if rows.has(key):
				errors.append("%s: key '%s' is also in another file." % [file, key])
			rows[key] = parsed["rows"][key]
		for language in parsed["languages"]:
			if language not in languages:
				languages.append(language)
		missing.append_array(parsed["missing"])
	if not errors.is_empty():
		for e in errors:
			push_error("[locale] " + e)
		return {"ok": false, "errors": errors, "missing": missing}
	_rows = rows
	_languages = languages
	_install()
	_loaded = true
	_unknown_reported = {}
	return {"ok": true, "errors": errors, "missing": missing}


## One translation file's text to {"rows": {key: {language: text}}, "languages",
## "errors", "missing"}. Only filled-in cells are kept in rows.
static func parse(text: String) -> Dictionary:
	var out := {"rows": {}, "languages": PackedStringArray(), "errors": PackedStringArray(), "missing": PackedStringArray()}
	var table := GameData.parse_csv(text)
	if table.is_empty():
		out["errors"].append("the file is empty.")
		return out
	var header: PackedStringArray = table[0]
	if header.is_empty() or header[0] != "key":
		out["errors"].append("the first column must be 'key'.")
		return out
	var columns := {}
	var code := RegEx.create_from_string("^[a-z]{2,3}(_[A-Z]{2})?$")
	for i in range(1, header.size()):
		var col := header[i]
		if col == "note":
			continue
		if code.search(col) == null:
			out["errors"].append("column '%s' is not a language code like ko, en or pt_BR (or note)." % col)
			continue
		columns[col] = i
		out["languages"].append(col)
	if not columns.has(SOURCE):
		out["errors"].append("missing column '%s'; Korean is the original text." % SOURCE)
		return out
	var key_pattern := RegEx.create_from_string(KEY_PATTERN)
	for r in range(1, table.size()):
		var line: PackedStringArray = table[r]
		var at := "line %d: " % (r + 1)
		var key := line[0].strip_edges() if line.size() > 0 else ""
		if key == "":
			out["errors"].append(at + "key can't be empty.")
			continue
		if key_pattern.search(key) == null:
			out["errors"].append(at + "key '%s' should look like area.name (lowercase, dots between parts)." % key)
			continue
		if out["rows"].has(key):
			out["errors"].append(at + "key '%s' appears twice." % key)
			continue
		var texts := {}
		for language in columns:
			var i: int = columns[language]
			var cell := line[i] if i < line.size() else ""
			if cell != "":
				texts[language] = cell
			elif language != SOURCE:
				out["missing"].append("%s (%s)" % [key, language])
		if not texts.has(SOURCE):
			out["errors"].append(at + "'%s' has no Korean text." % key)
			continue
		var wanted := placeholders(texts[SOURCE])
		for language in texts:
			var got := placeholders(texts[language])
			if got != wanted:
				out["errors"].append(at + "'%s' in %s has %s but the Korean has %s." % [key, language, _braces(got), _braces(wanted)])
		out["rows"][key] = texts
	return out


## The {name} placeholders in `text`, sorted, each once.
static func placeholders(text: String) -> PackedStringArray:
	var found := PackedStringArray()
	for m in RegEx.create_from_string("\\{([a-z_][a-z0-9_]*)\\}").search_all(text):
		var name := m.get_string(1)
		if name not in found:
			found.append(name)
	found.sort()
	return found


## The languages the files have, Korean first. PSEUDO is not one of them.
static func languages() -> PackedStringArray:
	_ensure_loaded()
	return _languages.duplicate()


## The language being shown: a code from languages(), or "pseudo".
static func language() -> String:
	return "pseudo" if _language == PSEUDO else _language


## Shows `code` (one of languages(), or "pseudo"). Returns false for an unknown code.
static func set_language(code: String) -> bool:
	_ensure_loaded()
	var wanted := PSEUDO if code == "pseudo" else code
	if wanted != PSEUDO and wanted not in _languages:
		return false
	_language = wanted
	TranslationServer.set_locale(wanted)
	return true


## The language to start in: the system's, when the files have it, else Korean.
static func system_language() -> String:
	_ensure_loaded()
	var os := OS.get_locale()
	if os in _languages:
		return os
	return OS.get_locale_language() if OS.get_locale_language() in _languages else SOURCE


## The text for `key` in the current language, with {placeholders} filled from `args`.
## An unknown key is reported once and shown as the key itself.
static func text(key: String, args: Dictionary = {}) -> String:
	_ensure_loaded()
	if not _rows.has(key):
		if not _unknown_reported.has(key):
			_unknown_reported[key] = true
			push_error("[locale] Unknown text key '%s'; add it to a file in %s." % [key, DIR])
		return key
	var s := String(TranslationServer.translate(key))
	return s.format(args) if not args.is_empty() else s


## Whether `key` is in the files.
static func has(key: String) -> bool:
	_ensure_loaded()
	return _rows.has(key)


## Every key, for tests.
static func keys() -> Array:
	_ensure_loaded()
	return _rows.keys()


## The pseudo-language version of a Korean text: bracketed and PSEUDO_GROWTH longer.
static func pseudo(source: String) -> String:
	return "[%s%s]" % [source, "~".repeat(ceili(source.length() * PSEUDO_GROWTH))]


## Replaces this class's translations in the TranslationServer with the loaded ones, then
## shows the current language again so the screen picks them up.
static func _install() -> void:
	for t in _installed:
		TranslationServer.remove_translation(t)
	_installed.clear()
	for language in Array(_languages) + [PSEUDO]:
		var t := Translation.new()
		t.locale = language
		for key in _rows:
			var texts: Dictionary = _rows[key]
			var shown: String = pseudo(texts[SOURCE]) if language == PSEUDO else texts.get(language, texts[SOURCE])
			t.add_message(key, shown)
		TranslationServer.add_translation(t)
		_installed.append(t)
	if _language != PSEUDO and _language not in _languages:
		_language = SOURCE
	TranslationServer.set_locale(_language)
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root:
		tree.root.propagate_notification(Node.NOTIFICATION_TRANSLATION_CHANGED)


static func _braces(names: PackedStringArray) -> String:
	return "nothing" if names.is_empty() else ", ".join(Array(names).map(func(n): return "{%s}" % n))


static func _ensure_loaded() -> void:
	if not _loaded:
		var r := load_files()
		assert(r["ok"], "Could not load locale files: %s" % "; ".join(r["errors"]))
