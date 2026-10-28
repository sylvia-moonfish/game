extends "res://tests/_suite.gd"
## data/*.csv: the shipped files load, and bad edits are caught with a clear message.


func test_shipped_files_load() -> void:
	var r := GameData.load_files()
	check(r["ok"], "errors: %s" % ", ".join(r["errors"]))


func test_csv_handles_excel_output() -> void:
	var rows := GameData.parse_csv(String.chr(0xFEFF) + "a,b,c\r\n1, 2 ,\"x, \"\"y\"\"\"\r\n\r\n")
	check_eq(rows.size(), 2, "rows")
	check_eq(rows[0], PackedStringArray(["a", "b", "c"]), "header without BOM")
	check_eq(rows[1], PackedStringArray(["1", "2", "x, \"y\""]), "trimmed and quoted cells")


func test_days_are_sorted() -> void:
	var r := GameData.parse_days("day,slots,counter,visitors,note\n3,5,6,7,later\n1,6,8,9,first\n")
	check_eq(r["errors"].size(), 0, "errors %s" % r["errors"])
	check_eq(r["rows"].map(func(row): return row["day"]), [1, 3], "sorted by day")


func test_day_row_uses_closest_earlier_day() -> void:
	GameData.load_files()
	check_eq(GameData.day_row(1)["day"], 1, "day 1 row")
	check_eq(GameData.day_row(999), GameData.day_row(998), "days past the table repeat the last row")


func test_bad_days_are_reported() -> void:
	var cases := {
		"": "empty",
		"day,slots,counter\n1,6,8\n": "missing column 'visitors'",
		"day,slots,counter,visitors\n1,6,여덟,9\n": "counter must be a whole number",
		"day,slots,counter,visitors\n1,-1,8,9\n": "slots must be a whole number",
		"day,slots,counter,visitors\n2,6,8,9\n": "first row must be day 1",
		"day,slots,counter,visitors\n1,6,8,9\n1,6,8,9\n": "appears twice",
		"day,slots,counter,visitors\n": "no day rows",
	}
	for text in cases:
		var errors: PackedStringArray = GameData.parse_days(text)["errors"]
		check(" ".join(errors).contains(cases[text]), "%s: expected '%s', got %s" % [JSON.stringify(text), cases[text], errors])


func test_bad_balance_is_reported() -> void:
	var cases := {
		"key,value,note\n": "missing key 'reputation_start'",
		"key,value,note\nreputation_start,abc,x\n": "reputation_start must be a whole number",
		"key,value,note\nreputation_start,0,x\nreputaton,1,x\n": "unknown key 'reputaton'",
	}
	for text in cases:
		var errors: PackedStringArray = GameData.parse_balance(text)["errors"]
		check(" ".join(errors).contains(cases[text]), "%s: expected '%s', got %s" % [JSON.stringify(text), cases[text], errors])
