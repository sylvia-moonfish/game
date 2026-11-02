extends "res://tests/_suite.gd"
## The day's queue of workers, made from data/*.csv.

const SEEDS := 60


func _init() -> void:
	GameData.load_files()


func test_same_seed_same_queue() -> void:
	check_eq(JSON.stringify(Sim.new_game(5).queue), JSON.stringify(Sim.new_game(5).queue), "queue")
	check(JSON.stringify(Sim.new_game(5).queue) != JSON.stringify(Sim.new_game(6).queue), "seeds 5 and 6 made the same queue")


func test_queue_size_and_unqualified_count() -> void:
	var row := GameData.day_row(1)
	for seed_value in SEEDS:
		var s := Sim.new_game(seed_value)
		check_eq(s.queue.size(), s.visitors, "seed %d queue size" % seed_value)
		var bad := s.queue.filter(func(w): return not w["answer"]["eligible"]).size()
		check(bad >= row["unqualified_min"] and bad <= row["unqualified_max"], "seed %d: %d unqualified" % [seed_value, bad])
		check(s.visitors <= row["visitors_max"], "seed %d: %d visitors" % [seed_value, s.visitors])
		check(s.visitors - bad >= s.slots, "seed %d: %d qualified for %d slots" % [seed_value, s.visitors - bad, s.slots])


func test_answers_match_the_rules() -> void:
	for seed_value in SEEDS:
		var s := Sim.new_game(seed_value)
		for w in s.queue:
			var all: Dictionary = w["documents"].duplicate()
			all.merge(w["held"])
			var again := Inspection.evaluate(all, s.day)
			check_eq(w["answer"]["broken"], again["broken"], "seed %d worker %d" % [seed_value, w["id"]])
			check_eq(w["answer"]["eligible"], again["eligible"], "seed %d worker %d eligible" % [seed_value, w["id"]])


func test_unqualified_order_varies() -> void:
	var patterns := {}
	for seed_value in SEEDS:
		var s := Sim.new_game(seed_value)
		patterns[str(s.queue.map(func(w): return w["answer"]["eligible"]))] = true
	check(patterns.size() > 5, "only %d different orders in %d seeds" % [patterns.size(), SEEDS])


func test_ids_are_unique() -> void:
	var s := Sim.new_game(3)
	var ids := s.queue.map(func(w): return w["id"])
	for i in ids.size():
		check(ids.count(ids[i]) == 1, "id %d repeats" % ids[i])
	check(s.next_id > ids.max(), "next_id is not past the queue")


func test_each_problem_breaks_its_rule() -> void:
	for p in GameData.problems():
		var hits := 0
		for seed_value in SEEDS:
			var s := GameState.create(seed_value)
			var docs := WorkerGen.valid_documents(s)
			check(Inspection.evaluate(docs, s.day)["eligible"], "seed %d: valid documents broke a rule" % seed_value)
			WorkerGen.break_rule(s, docs, p["rule"])
			if p["rule"] in Inspection.evaluate(docs, s.day)["broken"]:
				hits += 1
		check_eq(hits, SEEDS, "%s broken" % p["rule"])


func test_missing_documents_leave_at_least_one() -> void:
	for seed_value in SEEDS:
		var s := GameState.create(seed_value)
		var docs := WorkerGen.valid_documents(s)
		WorkerGen.break_rule(s, docs, "all_documents")
		check(docs.size() >= 1 and docs.size() < GameData.documents().size(), "seed %d left %d documents" % [seed_value, docs.size()])


func test_dates_stay_in_their_ranges() -> void:
	var lo := GameData.balance("expired_days_min")
	var hi := GameData.balance("expired_days_max")
	for seed_value in SEEDS:
		var s := GameState.create(seed_value)
		s.day = 40
		var valid := WorkerGen.valid_date(s)
		check(valid == s.day or (valid >= s.day + GameData.balance("valid_days_min") and valid <= s.day + GameData.balance("valid_days_max")), "valid date %d" % valid)
		var docs := WorkerGen.valid_documents(s)
		WorkerGen.break_rule(s, docs, "id_card_valid")
		var expired: int = docs["id_card"]["expires"]
		check(expired >= s.day - hi and expired <= s.day - lo, "expired date %d on day %d" % [expired, s.day])


func test_name_typo_changes_one_vowel() -> void:
	for seed_value in range(1, 200):
		var typo := GameData.name_typo("아렌 소", seed_value)
		check_eq(typo.length(), 4, "length of '%s'" % typo)
		var diff := 0
		for i in typo.length():
			if typo[i] != "아렌 소"[i]:
				diff += 1
		check_eq(diff, 1, "'%s' differs in one place" % typo)
		check_eq(GameData.name_typo("아렌 소", seed_value), typo, "seed %d gives the same typo every time" % seed_value)
	check_eq(GameData.name_typo("ナギ", 5), "ナギ?", "writing without a rule of its own still differs")


func test_latin_typo_changes_one_vowel_keeping_its_case() -> void:
	var vowels := "aeiouAEIOU"
	for text in ["Aren", "Lowell", "Ibel", "So"]:
		for seed_value in range(1, 100):
			var typo := GameData.name_typo(text, seed_value)
			check_eq(typo.length(), text.length(), "length of '%s'" % typo)
			var diff := 0
			for i in typo.length():
				if typo[i] != text[i]:
					diff += 1
					check(vowels.contains(text[i]) and vowels.contains(typo[i]), "%s → %s changes a vowel" % [text, typo])
					check_eq(typo[i] == typo[i].to_upper(), text[i] == text[i].to_upper(), "%s → %s keeps the case" % [text, typo])
			check_eq(diff, 1, "'%s' → '%s' differs in one place" % [text, typo])


func test_every_name_part_can_be_misspelt() -> void:
	for language in Locale.languages():
		Locale.set_language(language)
		for part in ["given", "family"]:
			for id in GameData.names(part):
				for seed_value in [1, 2, 777, 999999]:
					var plain := {"given": GameData.names("given")[0], "family": GameData.names("family")[0]}
					plain[part] = id
					var typo := plain.duplicate()
					typo["typo"] = {"part": part, "seed": seed_value}
					check(GameData.name_text(typo) != GameData.name_text(plain), "%s in %s with seed %d: %s" % [id, language, seed_value, GameData.name_text(typo)])
	Locale.set_language("ko")


func test_misspelt_names_store_a_seed_not_text() -> void:
	var found := false
	for seed_value in SEEDS:
		var s := GameState.create(seed_value)
		var w := WorkerGen.make_worker(s, true)
		var a: Variant = w["documents"].get("application", {}).get("name")
		var b: Variant = w["documents"].get("id_card", {}).get("name")
		for n in [a, b]:
			if n is Dictionary and n.has("typo"):
				found = true
				check(n["typo"]["part"] in ["given", "family"] and n["typo"]["seed"] is int, "typo: %s" % [n])
	check(found, "some worker in %d seeds has a misspelt name" % SEEDS)


## How many unqualified workers come before the qualified worker who fills the last slot.
func _denials_on_a_perfect_morning(queue: Array, slots: int) -> int:
	var qualified := 0
	var denials := 0
	for w in queue:
		if w["answer"]["eligible"]:
			qualified += 1
			if qualified == slots:
				break
		else:
			denials += 1
	return denials


func test_some_come_before_the_slots_fill() -> void:
	var early: int = GameData.day_row(1)["early_unqualified"]
	check(early > 0, "days.csv asks for some")
	for seed_value in 200:
		var s := Sim.new_game(seed_value)
		var bad := s.queue.filter(func(w): return not w["answer"]["eligible"]).size()
		var seen := _denials_on_a_perfect_morning(s.queue, s.slots)
		check(seen >= mini(early, bad), "seed %d: only %d of %d before the slots fill" % [seed_value, seen, bad])


func test_the_order_stays_random() -> void:
	var first_qualified := 0
	var first_unqualified := 0
	var last_unqualified := 0
	for seed_value in 200:
		var q := WorkerGen.make_queue(GameState.create(seed_value), 9, 3, 3, 1)
		if q[0]["answer"]["eligible"]:
			first_qualified += 1
		else:
			first_unqualified += 1
		if not q[-1]["answer"]["eligible"]:
			last_unqualified += 1
	check(first_qualified > 20 and first_unqualified > 20, "either may come first: %d, %d" % [first_qualified, first_unqualified])
	check(last_unqualified > 0, "and some still wait at the back: %d" % last_unqualified)


func test_bringing_forward_keeps_the_numbers() -> void:
	for seed_value in 100:
		for early in [0, 1, 3]:
			var q := WorkerGen.make_queue(GameState.create(seed_value), 9, 3, 3, early)
			check_eq(q.size(), 9, "size")
			check_eq(q.filter(func(w): return not w["answer"]["eligible"]).size(), 3, "unqualified")
			check(_denials_on_a_perfect_morning(q, 3) >= early, "seed %d: %d early" % [seed_value, early])


func test_too_few_qualified_for_the_slots() -> void:
	var q := WorkerGen.make_queue(GameState.create(3), 4, 3, 3, 3)
	check_eq(q.size(), 4, "low reputation can leave too few to fill the slots; it still works")

