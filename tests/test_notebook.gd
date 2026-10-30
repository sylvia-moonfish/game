extends "res://tests/_suite.gd"
## The notebook of basic rules (수첩): kept small in its tray, dragged onto the desk, opened,
## paged through, closed and stored again, at any time.


func _entry(s: GameState) -> Dictionary:
	for d in s.desk:
		if d["doc"] == Sim.NOTEBOOK:
			return d
	return {}


## A new game with the notebook dragged out to (x, y).
func _out(x: int = 200, y: int = 150) -> GameState:
	var s := Sim.new_game(1)
	act(s, "move_document", {"doc": Sim.NOTEBOOK, "x": x, "y": y})
	return s


func test_a_new_game_keeps_it_in_the_tray() -> void:
	var s := Sim.new_game(1)
	check_eq(s.notebook, {"place": "tray", "open": false, "page": 0}, "in the tray, closed, page 1")
	check_eq(_entry(s), {}, "not on the desk")


func test_dragging_it_out_puts_it_on_the_desk_closed() -> void:
	var s := _out(200, 150)
	check_eq(s.notebook["place"], "desk", "on the desk")
	check_eq(s.notebook["open"], false, "closed")
	check_eq(s.desk[-1], {"doc": Sim.NOTEBOOK, "x": 200, "y": 150}, "on top where it was dropped")


func test_open_turn_close_and_store_without_a_worker() -> void:
	var s := _out()
	check_eq(act(s, "open_notebook")["ok"], true, "open with nobody at the counter")
	check_eq(act(s, "turn_notebook_page", {"page": 1})["ok"], true, "page 2")
	check_eq(s.notebook["page"], 1, "page 2 showing")
	check_eq(act(s, "move_document", {"doc": Sim.NOTEBOOK, "x": 300, "y": 160})["ok"], true, "moved open")
	check_eq(act(s, "close_notebook")["ok"], true, "closed")
	check_eq([s.notebook["place"], s.notebook["open"]], ["desk", false], "closed on the desk")
	check_eq(act(s, "store_notebook")["ok"], true, "stored")
	check_eq(s.notebook, {"place": "tray", "open": false, "page": 1}, "in the tray, keeping its page")
	check_eq(_entry(s), {}, "off the desk")


func test_storing_an_open_notebook_closes_it() -> void:
	var s := _out()
	act(s, "open_notebook")
	act(s, "store_notebook")
	check_eq([s.notebook["place"], s.notebook["open"]], ["tray", false], "stored closed")


func test_opening_does_not_move_it() -> void:
	var s := _out(10, 300)
	var half := Sim.NOTEBOOK_SIZE / 2
	var lay := [half.x, Sim.DESK_SIZE.y - half.y]
	check_eq([_entry(s)["x"], _entry(s)["y"]], lay, "the whole cover lands on the desk")
	act(s, "open_notebook")
	check_eq([_entry(s)["x"], _entry(s)["y"]], lay, "open where the cover lay")


func test_refusals_change_nothing() -> void:
	var s := Sim.new_game(1)
	var before := state_json(s)
	for step in [["open_notebook", {}], ["close_notebook", {}], ["store_notebook", {}], ["turn_notebook_page", {"page": 1}],
			["move_document", {"doc": Sim.NOTEBOOK, "x": -Sim.NOTEBOOK_SIZE.x, "y": 10}]]:
		check_eq(act(s, step[0], step[1])["ok"], false, "%s with the notebook in its tray" % step[0])
	check_eq(state_json(s), before, "state")
	s = _out()
	act(s, "open_notebook")
	before = state_json(s)
	var pages := GameData.notebook_pages().size()
	for step in [["open_notebook", {}], ["turn_notebook_page", {"page": pages}], ["turn_notebook_page", {"page": -1}], ["turn_notebook_page", {}]]:
		check_eq(act(s, step[0], step[1])["ok"], false, "%s %s" % step)
	check_eq(state_json(s), before, "state")


func test_opening_puts_it_on_top_of_the_documents() -> void:
	var s := _out()
	act(s, "call_next")
	check_eq(s.desk[0]["doc"], Sim.NOTEBOOK, "the pile landed on top")
	act(s, "open_notebook")
	check_eq(s.desk[-1]["doc"], Sim.NOTEBOOK, "open on top")
	var doc: String = s.desk[0]["doc"]
	act(s, "move_document", {"doc": doc, "x": 100, "y": 100})
	check_eq(s.desk[-1]["doc"], doc, "a document dragged over it goes on top")


func test_the_notebook_stays_through_workers_and_days() -> void:
	var s := _out(90, 200)
	act(s, "open_notebook")
	while s.phase == "intake":
		act(s, "call_next")
		act(s, "stamp", {"verdict": "deny"})
		act(s, "hand_over")
	act(s, "next_day")
	check_eq(s.day, 2, "day 2")
	check_eq(s.notebook["open"], true, "still open")
	check_eq(s.desk.size(), 1, "only the notebook on the desk")
	check_eq(_entry(s)["doc"], Sim.NOTEBOOK, "still there")


func test_old_saves_start_with_it_in_the_tray() -> void:
	var r := Snapshot.base_state({"format": 9, "seed": 1, "state": {"desk": [{"doc": "notebook", "x": 340, "y": 160}]}})
	var s: GameState = r["state"]
	check_eq(_entry(s), {}, "off the desk")
	check_eq(s.notebook, {"place": "tray", "open": false, "page": 0}, "in the tray")


func test_pages_come_from_the_data() -> void:
	var pages := GameData.notebook_pages()
	check(pages.size() >= 2, "at least two pages")
	check_eq(pages.map(func(p): return p["shows"]), ["rules", "permit_origins"], "rules first, then permit origins")
	var lines := GameData.notebook_lines(GameData.rules())
	check_eq(lines.map(func(l): return l["id"]), ["documents", "in_date", "permit_origin"], "each line once, in notebook_rules.csv order")
	for rule in GameData.rules():
		check(rule["notebook"] == "" or lines.any(func(l): return l["id"] == rule["notebook"]), "%s's line is shown" % rule["id"])


func test_lines_come_from_the_rules_in_play() -> void:
	var rules := GameData.rules()
	var same := rules.filter(func(r): return r["notebook"] == "")
	check(not same.is_empty(), "some rules are left out of the notebook")
	check_eq(GameData.notebook_lines(same), [], "rules with no notebook id add no lines")
	var dated := rules.filter(func(r): return r["id"] in ["id_card_valid", "permit_valid"])
	check_eq(GameData.notebook_lines(dated).size(), 1, "two rules sharing a line show it once")
	check_eq(GameData.notebook_lines(rules.filter(func(r): return r["id"] != "permit_origin")).map(func(l): return l["id"]), ["documents", "in_date"], "a rule taken away takes its line with it")


func test_bad_notebook_data_is_reported() -> void:
	var cases := {
		"page,title\n1,a\n": "missing column 'shows'",
		"page,title,shows\n1,a,recipes\n": "shows must be one of",
		"page,title,shows\n1,a,rules\n3,b,rules\n": "page 2 is missing",
		"page,title,shows\n1,a,rules\n1,b,rules\n": "page 1 appears twice",
		"page,title,shows\n0,a,rules\n": "page must be a whole number",
		"page,title,shows\n1,,rules\n": "title can't be empty",
	}
	for text in cases:
		var errors: PackedStringArray = GameData.parse_notebook(text)["errors"]
		check(" ".join(errors).contains(cases[text]), "%s: expected '%s', got %s" % [JSON.stringify(text), cases[text], errors])


func test_bad_notebook_rules_are_reported() -> void:
	var cases := {
		"id\na\n": "missing column 'text'",
		"id,text\n,a\n": "line 2: id can't be empty",
		"id,text\na,x\na,y\n": "line 3: id 'a' appears twice",
		"id,text\na,\n": "line 2: text can't be empty",
	}
	for text in cases:
		var errors: PackedStringArray = GameData.parse_notebook_rules(text)["errors"]
		check(" ".join(errors).contains(cases[text]), "%s: expected '%s', got %s" % [JSON.stringify(text), cases[text], errors])
	var good := GameData.parse_notebook_rules("id,text\nin_date,모든 서류는 유효기간이 지나지 않아야 한다.\nunused,아직 아무 규칙도 가리키지 않는 문장\n")
	check_eq(good["errors"].size(), 0, "a good file, with a line no rule uses yet: %s" % [good["errors"]])
	check_eq(good["lines"], [{"id": "in_date", "text": "모든 서류는 유효기간이 지나지 않아야 한다."}, {"id": "unused", "text": "아직 아무 규칙도 가리키지 않는 문장"}], "lines in order")


func test_rules_point_at_real_lines() -> void:
	var lines := [{"id": "in_date", "text": "x"}]
	var head := "rule,check,field_a,field_b,requires,reason,notebook\n"
	var bad := GameData.parse_rules(head + "r,not_expired,id_card.expires,,,만료,indate\n", GameData.documents(), GameData.origins(), lines)
	check(" ".join(bad["errors"]).contains("line 2: notebook 'indate' is not an id in notebook_rules.csv"), "typo caught: %s" % [bad["errors"]])
	var good := GameData.parse_rules(head + "r,not_expired,id_card.expires,,,만료,in_date\ns,not_expired,permit.expires,,,만료2,\n", GameData.documents(), GameData.origins(), lines)
	check_eq(good["errors"].size(), 0, "a line id or empty: %s" % [good["errors"]])
	check_eq(good["rules"].map(func(r): return r["notebook"]), ["in_date", ""], "kept on each rule")
