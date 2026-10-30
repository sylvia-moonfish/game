extends "res://tests/_suite.gd"
## The game state holds ids into data/*.csv, never the names shown on screen, so a save
## reads the same in any language and survives renamed rows (docs/plans/02-다국어-지원.md).


## The first Hangul character in `text`, or "" if there is none.
func _hangul(text: String) -> String:
	for i in text.length():
		var c := text.unicode_at(i)
		if (c >= 0xAC00 and c <= 0xD7A3) or (c >= 0x1100 and c <= 0x11FF) or (c >= 0x3130 and c <= 0x318F):
			return text.substr(maxi(0, i - 30), 60)
	return ""


## Plays some of day 1 with every kind of judgement, then opens day 2.
func _played(seed_value: int) -> GameState:
	var s := Sim.new_game(seed_value)
	var reasons := GameData.reasons()
	var n := 0
	while s.phase == "intake":
		act(s, "call_next")
		fetch_application(s)
		match n % 4:
			0:
				act(s, "stamp", {"verdict": "approve"})
			1:
				act(s, "stamp", {"verdict": "deny"})
				act(s, "stick_reason", {"reason": reasons[n % reasons.size()]})
			2:
				act(s, "stamp", {"verdict": "deny"})
			3:
				act(s, "stamp", {"verdict": "deny"})
				act(s, "stick_reason", {"reason": reasons[0]})
				act(s, "wait", {"ticks": int(s.queue[0]["patience"])})
				n += 1
				continue
		act(s, "hand_over")
		n += 1
	if n > 0:
		check(s.verdicts.size() > 0 or s.day > 1, "some verdicts")
	return s


func test_no_shown_text_in_the_state() -> void:
	for seed_value in [1, 2, 3, 7, 11]:
		var s := _played(seed_value)
		check_eq(_hangul(state_json(s)), "", "seed %d, day 1 over" % seed_value)
		act(s, "next_day")
		act(s, "call_next")
		check_eq(_hangul(state_json(s)), "", "seed %d, day 2 with a worker called" % seed_value)


func test_a_save_pointing_at_a_deleted_row_is_refused() -> void:
	var s := Sim.new_game(1)
	var snap := {"seed": 1, "state": {"queue": s.queue.duplicate(true), "reason": "bad_mood"}}
	snap["state"]["queue"][0]["documents"]["id_card"]["origin"] = "belmore"
	snap["state"]["queue"][1]["documents"]["application"]["name"]["given"] = "nobody"
	var r := Snapshot.base_state(snap)
	check_eq(r["ok"], false, "refused")
	var error := str(r.get("error", ""))
	for expected in ["origins.csv 'belmore'", "names.csv 'nobody'", "reasons.csv 'bad_mood'"]:
		check(error.contains(expected), "names %s: %s" % [expected, error])


func test_a_fresh_save_points_only_at_rows_that_exist() -> void:
	for seed_value in [1, 2, 3]:
		check_eq(Snapshot.missing_ids(_played(seed_value)), PackedStringArray(), "seed %d" % seed_value)
