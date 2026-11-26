extends "res://tests/_suite.gd"
## locale/*.csv: the texts load and are checked, keys used in code exist, and the language
## can change. Every test leaves the language Korean.

const HEAD := "key,ko,en,note\n"


func _errors(text: String) -> String:
	return " ".join(Locale.parse(text)["errors"])


func test_shipped_files_load() -> void:
	var r := Locale.load_files()
	check(r["ok"], "errors: %s" % ", ".join(r["errors"]))
	check("ko" in Locale.languages() and "en" in Locale.languages(), "languages: %s" % Locale.languages())
	check_eq(Locale.languages()[0], "ko", "Korean first")


func test_bad_files_are_reported() -> void:
	var cases := {
		"": "the file is empty",
		"id,ko\na.b,가\n": "the first column must be 'key'",
		"key,en\na.b,x\n": "missing column 'ko'",
		"key,ko,english\na.b,가,x\n": "column 'english' is not a language code",
		HEAD + ",가,x,\n": "line 2: key can't be empty",
		HEAD + "Menu Title,가,x,\n": "should look like area.name",
		HEAD + "a.b,가,x,\na.b,나,y,\n": "line 3: key 'a.b' appears twice",
		HEAD + "a.b,,x,\n": "'a.b' has no Korean text",
		HEAD + "a.b,{date}까지,Until {day},\n": "'a.b' in en has {day} but the Korean has {date}",
		HEAD + "a.b,{x}와 {y},{x} only,\n": "in en has {x} but the Korean has {x}, {y}",
	}
	for text in cases:
		check(_errors(text).contains(cases[text]), "%s: expected '%s', got '%s'" % [JSON.stringify(text), cases[text], _errors(text)])
	var good := Locale.parse(HEAD + "a.b,{y}년 {m}월,{m}/{y},note\nc.d,다음,,\n")
	check_eq(good["errors"].size(), 0, "placeholders in another order are fine: %s" % [good["errors"]])
	check_eq(good["missing"], PackedStringArray(["c.d (en)"]), "an empty translation is listed, not an error")
	check_eq(good["rows"]["c.d"], {"ko": "다음"}, "and left out")


func test_text_follows_the_language() -> void:
	Locale.load_files()
	check_eq(Locale.text("menu.new_game"), "새 게임", "Korean")
	check_eq(Locale.text("doc.valid_until", {"date": "X"}), "X까지 유효", "placeholder filled")
	check(Locale.set_language("en"), "English exists")
	check_eq(Locale.text("menu.new_game"), "New Game", "English")
	check_eq(Locale.text("doc.valid_until", {"date": "X"}), "Valid until X", "English word order")
	check(Locale.set_language("pseudo"), "pseudo exists")
	check_eq(Locale.language(), "pseudo", "pseudo shown")
	var p := Locale.text("menu.new_game")
	check(p.begins_with("[새 게임") and p.ends_with("]") and p.length() > "새 게임".length() + 3, "pseudo is the Korean, longer and bracketed: %s" % p)
	check_eq(Locale.set_language("tlh"), false, "no Klingon")
	check_eq(Locale.language(), "pseudo", "an unknown language changes nothing")
	Locale.set_language("ko")
	check_eq(Locale.text("menu.new_game"), "새 게임", "back to Korean")


func test_dates_follow_the_language() -> void:
	Locale.load_files()
	var ko := GameData.date_text(1)
	Locale.set_language("en")
	var en := GameData.date_text(1)
	Locale.set_language("ko")
	check(ko.ends_with("일"), "Korean date: %s" % ko)
	check(en != ko and not en.contains("일"), "English date: %s" % en)


func test_unknown_key_shows_itself() -> void:
	check_eq(Locale.text("no.such_key"), "no.such_key", "the key")


## Every key a scene or script names is in locale/*.csv. A key is any string literal that
## starts with one of the areas the files use (menu., booth., doc., ...).
func test_every_key_in_code_exists() -> void:
	Locale.load_files()
	var areas := {}
	for key in Locale.keys():
		areas[str(key).get_slice(".", 0)] = true
	var literal := RegEx.create_from_string("\"((%s)\\.[a-z0-9_.]+)\"" % "|".join(PackedStringArray(areas.keys())))
	var used := 0
	for path in _sources():
		var code := Array(FileAccess.get_file_as_string(path).split("\n")).filter(func(l): return not l.strip_edges().begins_with("#"))
		for m in literal.search_all("\n".join(PackedStringArray(code))):
			if m.get_string(1).get_extension() in ["csv", "gd", "png", "tscn", "json"]:
				continue # a file name, like "notebook.csv"
			if m.get_string(1) in [GameData.CALENDAR_SPOT, GameData.NOTEBOOK_SPOT]:
				continue # a spot for the quill, not a text
			used += 1
			check(Locale.has(m.get_string(1)), "%s names '%s', which is not in locale/" % [path, m.get_string(1)])
	check(used > 10, "found the keys in code (%d)" % used)


## Scenes and scripts hold no Korean of their own: everything shown comes from locale/.
## Comments (whole lines, or after ##) don't count.
func test_no_korean_in_code() -> void:
	var hangul := RegEx.create_from_string("[가-힣]")
	for path in _sources():
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			if lines[i].strip_edges().begins_with("#"):
				continue
			check(hangul.search(lines[i].get_slice("##", 0)) == null, "%s:%d has Korean text: %s" % [path, i + 1, lines[i].strip_edges()])


## data/*.csv holds ids, numbers and rules; its words live in locale/. Notes may be Korean.
func test_no_korean_in_data_tables() -> void:
	var hangul := RegEx.create_from_string("[가-힣]")
	for file in DirAccess.get_files_at("res://data/"):
		if not file.ends_with(".csv"):
			continue
		var table := GameData.parse_csv(FileAccess.get_file_as_string("res://data/" + file))
		var header: PackedStringArray = table[0]
		for r in range(1, table.size()):
			for c in mini(header.size(), table[r].size()):
				if header[c] != "note":
					check(hangul.search(table[r][c]) == null, "data/%s line %d, %s: '%s' belongs in locale/" % [file, r + 1, header[c], table[r][c]])


func _sources() -> PackedStringArray:
	var out := PackedStringArray()
	for dir in ["res://scenes/", "res://core/", "res://autoload/", "res://ui/"]:
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd") or file.ends_with(".tscn"):
				out.append(dir + file)
	return out
