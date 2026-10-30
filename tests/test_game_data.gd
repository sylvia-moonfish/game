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


func test_reasons_come_from_their_table() -> void:
	GameData.load_files()
	var reasons := GameData.reasons()
	for rule in GameData.rules():
		check(rule["reason"] in reasons, "%s's reason %s is in reasons.csv" % [rule["id"], rule["reason"]])
	check(GameData.NO_REASON not in reasons, "사유 없음 is not a reason to pick")
	check_eq(GameData.reason_name(""), GameData.NO_REASON, "no reason reads as 사유 없음")
	check(GameData.reason_name("name_mismatch") != "name_mismatch", "a reason reads as its name")
	check(GameData.date_text(1).ends_with("일"), "date_text: %s" % GameData.date_text(1))


const DOCS := "document,document_name,field,field_name,type\napp,신청서,name,이름,name\napp,신청서,origin,출신지,origin\nid,신분증,name,이름,name\nid,신분증,expires,유효기간,date\n"


func test_bad_documents_are_reported() -> void:
	var cases := {
		"document,field\n": "missing column 'document_name'",
		DOCS + "id,신분증,photo,사진,image\n": "type must be one of",
		DOCS + "id,신분증,name,이름,name\n": "id.name appears twice",
		DOCS + "id,ID카드,age,나이,text\n": "id is called '신분증' on an earlier line",
		DOCS + "id,신분증,,나이,text\n": "can't be empty",
	}
	check_eq(GameData.parse_documents(DOCS)["errors"].size(), 0, "valid documents")
	for text in cases:
		var errors: PackedStringArray = GameData.parse_documents(text)["errors"]
		check(" ".join(errors).contains(cases[text]), "%s: expected '%s', got %s" % [JSON.stringify(text), cases[text], errors])


func test_bad_origins_are_reported() -> void:
	var cases := {
		"origin,permit\n가,yes\n": "missing column 'id'",
		"id,origin,permit\na,가,yes\na,나,no\n": "id 'a' appears twice",
		"id,origin,permit\na,가,maybe\n": "permit must be yes or no",
		"id,origin,permit\n,가,yes\n": "id and origin can't be empty",
		"id,origin,permit\n": "there are no origins",
	}
	for text in cases:
		var errors: PackedStringArray = GameData.parse_origins(text)["errors"]
		check(" ".join(errors).contains(cases[text]), "%s: expected '%s', got %s" % [JSON.stringify(text), cases[text], errors])


func test_bad_rules_are_reported() -> void:
	var docs: Array = GameData.parse_documents(DOCS)["documents"]
	var origins := {"ga": {"name": "가", "permit": true}}
	var reasons := {"x": "엑스"}
	var head := "rule,check,field_a,field_b,reason\n"
	var cases := {
		head + "r,same,app.name,id.nmae,x\n": "field_b 'id.nmae' is not a document.field",
		head + "r,same,app.name,id.expires,x\n": "field_a and field_b must have the same type",
		head + "r,not_expired,app.name,,x\n": "field_a must be a date field",
		head + "r,all_present,app.name,,x\n": "field_a must be empty",
		head + "r,sniff,app.name,,x\n": "check must be one of",
		head + "r,not_expired,id.expires,,\n": "reason '' is not an id in reasons.csv",
		head + "r,not_expired,id.expires,,이름 불일치\n": "reason '이름 불일치' is not an id in reasons.csv",
		head + "r,all_present,,,x\nr,all_present,,,x\n": "rule 'r' appears twice",
	}
	check_eq(GameData.parse_rules(head + "r,same,app.origin,id.name,x\n", docs, origins, reasons)["errors"].size(), 1, "origin vs name")
	check_eq(GameData.parse_rules(head + "r,permit_origin,app.origin,,x\n", docs, {"ga": {"name": "가", "permit": false}}, reasons)["errors"].size(), 1, "permit_origin without a permit origin")
	check_eq(GameData.parse_rules(head + "r,permit_origin,app.origin,,x\n", docs, origins, reasons)["errors"].size(), 0, "valid permit_origin")
	for text in cases:
		var errors: PackedStringArray = GameData.parse_rules(text, docs, origins, reasons)["errors"]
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


func test_bad_id_tables_are_reported() -> void:
	var cases := [
		[GameData.parse_reasons("id,reason\na,가\na,나\n"), "id 'a' appears twice"],
		[GameData.parse_reasons("id,reason\na,사유 없음\n"), "can't be '사유 없음'"],
		[GameData.parse_reasons("id,reason\n,가\n"), "id and reason can't be empty"],
		[GameData.parse_reasons("id,reason\n"), "there are no reasons"],
		[GameData.parse_species("species\n인간\n"), "missing column 'id'"],
		[GameData.parse_species("id,species\nh,인간\nh,엘프\n"), "id 'h' appears twice"],
		[GameData.parse_names("id,part,name\na,given,아렌\na,family,소\n"), "id 'a' appears twice"],
		[GameData.parse_names("id,part,name\na,middle,아렌\n"), "part must be given or family"],
		[GameData.parse_names("part,name\ngiven,아렌\n"), "missing column 'id'"],
	]
	for c in cases:
		check(" ".join(c[0]["errors"]).contains(c[1]), "expected '%s', got %s" % [c[1], c[0]["errors"]])
	var names := GameData.parse_names("id,part,name\naren,given,아렌\nsera,given,세라\nso,family,소\nben,family,벤\n")
	check_eq(names["errors"].size(), 0, "good names: %s" % [names["errors"]])
	check_eq(names["names"], {"given": ["aren", "sera"], "family": ["so", "ben"]}, "ids by part")
	check_eq(names["texts"]["aren"], "아렌", "text by id")


func test_shown_values_come_from_the_tables() -> void:
	GameData.load_files()
	var origin: String = GameData.origins().keys()[0]
	check_eq(GameData.field_text(origin, "origin"), GameData.origins()[origin]["name"], "origin")
	var species: String = GameData.species()[0]
	check(GameData.field_text(species, "species") != species, "species reads as its name")
	var given: String = GameData.names("given")[0]
	var family: String = GameData.names("family")[0]
	var name := {"given": given, "family": family}
	check(not GameData.name_text(name).contains(given), "a name reads as its parts: %s" % GameData.name_text(name))
	check_eq(GameData.field_text(name, "name"), GameData.name_text(name), "name field")
