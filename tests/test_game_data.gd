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
	var r := GameData.parse_days("day,slots,counter,visitors_min,visitors_max,unqualified_min,unqualified_max,note\n3,5,6,7,9,2,2,later\n1,6,8,9,12,3,4,first\n")
	check_eq(r["errors"].size(), 0, "errors %s" % r["errors"])
	check_eq(r["rows"].map(func(row): return row["day"]), [1, 3], "sorted by day")


func test_day_row_uses_closest_earlier_day() -> void:
	GameData.load_files()
	check_eq(GameData.day_row(1)["day"], 1, "day 1 row")
	check_eq(GameData.day_row(999), GameData.day_row(998), "days past the table repeat the last row")


func test_bad_days_are_reported() -> void:
	var cases := {
		"": "empty",
		"day,slots,counter\n1,6,8\n": "missing column 'visitors_min'",
		"day,slots,counter,visitors,unqualified\n1,6,8,9,3\n": "missing column 'unqualified_max'",
		"day,slots,counter,visitors_min,visitors_max,unqualified_min,unqualified_max\n1,6,여덟,9,12,3,4\n": "counter must be a whole number",
		"day,slots,counter,visitors_min,visitors_max,unqualified_min,unqualified_max\n1,-1,8,9,12,3,4\n": "slots must be a whole number",
		"day,slots,counter,visitors_min,visitors_max,unqualified_min,unqualified_max\n2,6,8,9,12,3,4\n": "first row must be day 1",
		"day,slots,counter,visitors_min,visitors_max,unqualified_min,unqualified_max\n1,6,8,9,12,3,4\n1,6,8,9,12,3,4\n": "appears twice",
		"day,slots,counter,visitors_min,visitors_max,unqualified_min,unqualified_max\n": "no day rows",
		"day,slots,counter,visitors_min,visitors_max,unqualified_min,unqualified_max\n1,6,8,13,12,3,4\n": "visitors_min is more than visitors_max",
		"day,slots,counter,visitors_min,visitors_max,unqualified_min,unqualified_max\n1,6,8,9,12,4,3\n": "unqualified_min is more than unqualified_max",
		"day,slots,counter,visitors_min,visitors_max,unqualified_min,unqualified_max\n1,6,8,9,11,3,6\n": "visitors_max must be at least slots + unqualified_max (12)",
	}
	for text in cases:
		var errors: PackedStringArray = GameData.parse_days(text)["errors"]
		check(" ".join(errors).contains(cases[text]), "%s: expected '%s', got %s" % [JSON.stringify(text), cases[text], errors])


func test_bad_balance_is_reported() -> void:
	var cases := {
		"key,value,note\n": "missing key 'reputation_start'",
		"key,value,note\nreputation_start,abc,x\n": "reputation_start must be a whole number",
		"key,value,note\nreputation_start,0,x\nreputaton,1,x\n": "unknown key 'reputaton'",
		"key,value\nmonths_per_year,12\ncalendar_start_month,13\n": "calendar_start_month is past months_per_year",
		"key,value\ndays_per_month,0\n": "days_per_month must be a whole number from 1",
		"key,value\nreputation_start,0\nreputation_min,1\n": "reputation_min is more than reputation_start",
		"key,value\nreputation_start,0\nreputation_max,-1\n": "reputation_start is more than reputation_max",
		"key,value\nreputation_per_lost_visitor,0\n": "reputation_per_lost_visitor must be a whole number from 1",
	}
	for text in cases:
		var errors: PackedStringArray = GameData.parse_balance(text)["errors"]
		check(" ".join(errors).contains(cases[text]), "%s: expected '%s', got %s" % [JSON.stringify(text), cases[text], errors])


func test_reasons_come_from_rules() -> void:
	GameData.load_files()
	var reasons := GameData.reasons()
	check_eq(reasons.size(), GameData.rules().size(), "one reason per rule (%s)" % reasons)
	check(GameData.NO_REASON not in reasons, "사유 없음 is not a reason to pick")
	check(GameData.date_text(1).ends_with("일"), "date_text: %s" % GameData.date_text(1))


const DOCS := "document,document_name,field,field_name,type\napp,신청서,name,이름,text\napp,신청서,origin,출신지,origin\nid,신분증,name,이름,text\nid,신분증,expires,유효기간,date\n"


func test_bad_documents_are_reported() -> void:
	var cases := {
		"document,field\n": "missing column 'document_name'",
		DOCS + "id,신분증,photo,사진,image\n": "type must be one of",
		DOCS + "id,신분증,name,이름,text\n": "id.name appears twice",
		DOCS + "id,ID카드,age,나이,text\n": "id is called '신분증' on an earlier line",
		DOCS + "id,신분증,,나이,text\n": "can't be empty",
	}
	check_eq(GameData.parse_documents(DOCS)["errors"].size(), 0, "valid documents")
	for text in cases:
		var errors: PackedStringArray = GameData.parse_documents(text)["errors"]
		check(" ".join(errors).contains(cases[text]), "%s: expected '%s', got %s" % [JSON.stringify(text), cases[text], errors])


func test_bad_origins_are_reported() -> void:
	var cases := {
		"origin,permit\n가,yes\n가,no\n": "'가' appears twice",
		"origin,permit\n가,maybe\n": "permit must be yes or no",
		"origin,permit\n": "there are no origins",
	}
	for text in cases:
		var errors: PackedStringArray = GameData.parse_origins(text)["errors"]
		check(" ".join(errors).contains(cases[text]), "%s: expected '%s', got %s" % [JSON.stringify(text), cases[text], errors])


func test_bad_rules_are_reported() -> void:
	var docs: Array = GameData.parse_documents(DOCS)["documents"]
	var origins := {"가": {"permit": true}}
	var head := "rule,check,field_a,field_b,reason\n"
	var cases := {
		head + "r,same,app.name,id.nmae,이름 불일치\n": "field_b 'id.nmae' is not a document.field",
		head + "r,same,app.name,id.expires,이상함\n": "field_a and field_b must have the same type",
		head + "r,not_expired,app.name,,만료\n": "field_a must be a date field",
		head + "r,all_present,app.name,,미비\n": "field_a must be empty",
		head + "r,sniff,app.name,,냄새\n": "check must be one of",
		head + "r,not_expired,id.expires,,\n": "reason can't be empty",
		head + "r,not_expired,id.expires,,사유 없음\n": "reason can't be empty or '사유 없음'",
		head + "r,all_present,,,미비\nr,all_present,,,미비\n": "rule 'r' appears twice",
	}
	check_eq(GameData.parse_rules(head + "r,same,app.origin,id.name,x\n", docs, origins)["errors"].size(), 1, "origin vs text")
	check_eq(GameData.parse_rules(head + "r,permit_origin,app.origin,,x\n", docs, {"가": {"permit": false}})["errors"].size(), 1, "permit_origin without a permit origin")
	check_eq(GameData.parse_rules(head + "r,permit_origin,app.origin,,x\n", docs, origins)["errors"].size(), 0, "valid permit_origin")
	for text in cases:
		var errors: PackedStringArray = GameData.parse_rules(text, docs, origins)["errors"]
		check(" ".join(errors).contains(cases[text]), "%s: expected '%s', got %s" % [JSON.stringify(text), cases[text], errors])


func test_calendar_dates() -> void:
	var cal := {"calendar_start_year": 312, "calendar_start_month": 4, "calendar_start_day": 10, "months_per_year": 12, "days_per_month": 30}
	var cases := [
		[1, 312, 4, 10],
		[0, 312, 4, 9],
		[21, 312, 4, 30],
		[22, 312, 5, 1],
		[1 + 30 * 8 + 21, 313, 1, 1],
		[-8 - 30 * 3 - 1, 311, 12, 30],
	]
	for c in cases:
		var d := GameData.calendar_date(c[0], cal)
		check_eq([d["year"], d["month"], d["day"]], [c[1], c[2], c[3]], "game day %d" % c[0])
