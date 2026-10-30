class_name WorkerGen
extends RefCounted
## Makes the day's queue of workers (오전 접수 심사). Every random choice goes through the
## GameState's roll() and pick(), so the same seed always gives the same queue.
##
## A worker is JSON-friendly data:
##   {"id": 3,
##    "documents": {...},       what was handed in, in Inspection's format
##    "planned": ["same_name"], the rules the generator meant to break
##    "patience": 750,          ticks of patience once called (Sim.TICKS_PER_SECOND a second)
##    "answer": {"eligible": false, "broken": [...], "reasons": [...]},   from Inspection
##    "held": {"permit": {...}},  a document they have but forgot to hand in (forgot_percent)
##    "answer_all": {...}}        their answer with "held" handed in too
## "answer" is what the judgement is graded against; "planned" is only for debugging.
## A worker who forgot a document hands it over when asked (Sim.ask_documents); from then on
## "answer_all" is their answer. Both are worked out here, so nothing is judged twice.
## "held" and "answer_all" are {} for everyone else.

## Attempts at making a worker whose answer matches what was asked for.
const MAX_TRIES := 20
## The largest seed a name typo is drawn with (GameData.name_typo()).
const TYPO_SEEDS := 1000000


## `visitors` workers, `unqualified` of them with at least one broken rule, in random order,
## except that at least `early` of those come before the qualified worker who would fill the
## last of `slots`, so even a perfect morning has some to deny.
static func make_queue(s: GameState, visitors: int, unqualified: int, slots: int, early: int) -> Array:
	var flags: Array = []
	for i in visitors:
		flags.append(i < unqualified)
	for i in range(flags.size() - 1, 0, -1):
		var j := s.roll(0, i)
		var t: Variant = flags[i]
		flags[i] = flags[j]
		flags[j] = t
	_bring_forward(s, flags, slots, early)
	var queue: Array = []
	for bad in flags:
		queue.append(make_worker(s, bad))
	return queue


## Moves unqualified workers (true in `flags`) from behind the qualified worker who fills the
## last slot to a random place before them, until `early` are before them or none are left.
static func _bring_forward(s: GameState, flags: Array, slots: int, early: int) -> void:
	while true:
		var last_slot := _last_slot_index(flags, slots)
		var before := flags.slice(0, last_slot).count(true)
		var behind: Array = range(last_slot, flags.size()).filter(func(i): return flags[i])
		if before >= early or behind.is_empty():
			return
		flags.remove_at(s.pick(behind))
		flags.insert(s.roll(0, last_slot), true)


## The place in the queue of the qualified worker who fills the last slot; the queue's end if
## there are too few.
static func _last_slot_index(flags: Array, slots: int) -> int:
	var qualified := 0
	for i in flags.size():
		if not flags[i]:
			qualified += 1
			if qualified == slots:
				return i
	return flags.size()


static func make_worker(s: GameState, unqualified: bool) -> Dictionary:
	var docs := {}
	var planned: Array = []
	var answer := {}
	for _try in MAX_TRIES:
		docs = valid_documents(s)
		planned = []
		if unqualified:
			planned.append(pick_problem(s, []))
			if s.roll(1, 100) <= GameData.balance("multi_problem_percent"):
				var second := pick_problem(s, planned)
				if second != "":
					planned.append(second)
			for rule_id in planned:
				break_rule(s, docs, rule_id)
		answer = Inspection.evaluate(docs, s.day)
		if answer["eligible"] != unqualified:
			break
	if answer["eligible"] == unqualified:
		push_error("[workers] Could not make a%s worker in %d tries; check data/*.csv." % [("n unqualified" if unqualified else " qualified"), MAX_TRIES])
	# Someone with every document may still forget to hand one in at first, the application
	# too. Their answer then starts as missing documents.
	var held := {}
	var answer_all := {}
	if GameData.documents().all(func(d): return docs.has(d["id"])) and s.roll(1, 100) <= GameData.balance("forgot_percent"):
		answer_all = _answer_data(answer)
		var forgot: String = s.pick(docs.keys())
		held[forgot] = docs[forgot]
		docs.erase(forgot)
		answer = Inspection.evaluate(docs, s.day)
	var w := {
		"id": s.next_id,
		"documents": docs,
		"planned": planned,
		"patience": s.roll(GameData.balance("patience_min_seconds") * Sim.TICKS_PER_SECOND, GameData.balance("patience_max_seconds") * Sim.TICKS_PER_SECOND),
		"answer": _answer_data(answer),
		"held": held,
		"answer_all": answer_all,
	}
	s.next_id += 1
	return w


## Whether `w` qualifies with everything they have handed in, forgotten documents included:
## what the day's counts of qualified and unqualified workers mean.
static func qualified(w: Dictionary) -> bool:
	var all: Dictionary = w.get("answer_all", {})
	return all["eligible"] if not all.is_empty() else w["answer"]["eligible"]


## An Inspection answer as saved data.
static func _answer_data(answer: Dictionary) -> Dictionary:
	return {"eligible": answer["eligible"], "broken": Array(answer["broken"]), "reasons": Array(answer["reasons"])}


## A full set of documents that passes every rule on day s.day.
static func valid_documents(s: GameState) -> Dictionary:
	var permit_origins: Array = []
	var origins := GameData.origins()
	for o in origins:
		if origins[o]["permit"]:
			permit_origins.append(o)
	var name := {"given": s.pick(GameData.names("given")), "family": s.pick(GameData.names("family"))}
	var species: String = s.pick(GameData.species())
	var origin: String = s.pick(permit_origins if not permit_origins.is_empty() else origins.keys())
	var docs := {}
	for doc in GameData.documents():
		var d := {}
		for f in doc["fields"]:
			match f["type"]:
				"name":
					d[f["id"]] = name.duplicate()
				"species":
					d[f["id"]] = species
				"origin":
					d[f["id"]] = origin
				"date":
					d[f["id"]] = valid_date(s)
				_:
					d[f["id"]] = ""
		docs[doc["id"]] = d
	return docs


static func valid_date(s: GameState) -> int:
	if s.roll(1, 100) <= GameData.balance("expires_today_percent"):
		return s.day
	return s.day + s.roll(GameData.balance("valid_days_min"), GameData.balance("valid_days_max"))


## A rule id from data/problems.csv, by weight, skipping `exclude`. "" if none is left.
static func pick_problem(s: GameState, exclude: Array) -> String:
	var options := GameData.problems().filter(func(p): return p["rule"] not in exclude)
	var total := 0
	for p in options:
		total += p["weight"]
	if total == 0:
		return ""
	var n := s.roll(1, total)
	for p in options:
		n -= p["weight"]
		if n <= 0:
			return p["rule"]
	return options[-1]["rule"]


## Changes `docs` so that rule `rule_id` fails. Does nothing if the documents it needs are gone.
static func break_rule(s: GameState, docs: Dictionary, rule_id: String) -> void:
	var rule: Dictionary = {}
	for r in GameData.rules():
		if r["id"] == rule_id:
			rule = r
	match rule.get("check", ""):
		"all_present":
			# Every worker has the application (the player stamps it); others go missing.
			var ids: Array = docs.keys().filter(func(id): return id != GameData.STAMPED_DOCUMENT)
			var n := 2 if s.roll(1, 100) <= GameData.balance("missing_two_percent") else 1
			for _i in mini(n, ids.size()):
				var gone: String = s.pick(ids)
				ids.erase(gone)
				docs.erase(gone)
		"same":
			var ref: String = s.pick([rule["a"], rule["b"]])
			var doc_id := ref.get_slice(".", 0)
			var field := ref.get_slice(".", 1)
			if docs.has(doc_id):
				docs[doc_id][field] = different_value(s, docs[doc_id][field], _field_type(ref))
		"not_expired":
			var doc_id: String = rule["a"].get_slice(".", 0)
			if docs.has(doc_id):
				docs[doc_id][rule["a"].get_slice(".", 1)] = s.day - s.roll(GameData.balance("expired_days_min"), GameData.balance("expired_days_max"))
		"permit_origin":
			var origins := GameData.origins()
			var others: Array = origins.keys().filter(func(o): return not origins[o]["permit"])
			if others.is_empty():
				return
			var origin: String = s.pick(others)
			for doc in GameData.documents():
				for f in doc["fields"]:
					if f["type"] == "origin" and docs.has(doc["id"]):
						docs[doc["id"]][f["id"]] = origin


## A value that differs from `current`, of the given field type.
static func different_value(s: GameState, current: Variant, type: String) -> Variant:
	match type:
		"origin":
			var others: Array = GameData.origins().keys().filter(func(o): return o != current)
			return s.pick(others) if not others.is_empty() else current
		"species":
			var others: Array = GameData.species().filter(func(o): return o != current)
			return s.pick(others) if not others.is_empty() else current
		"date":
			return int(current) + s.roll(1, 30) * (1 if s.chance(0.5) else -1)
		"name":
			return different_name(s, current)
	return str(current) + "?"


## A near miss (name_typo_percent of the time: one part misspelt, see GameData.name_text())
## or another name.
static func different_name(s: GameState, current: Dictionary) -> Dictionary:
	if s.roll(1, 100) <= GameData.balance("name_typo_percent") and not current.has("typo"):
		var typo := current.duplicate()
		typo["typo"] = {"part": s.pick(["given", "family"]), "seed": s.roll(1, TYPO_SEEDS)}
		return typo
	for _i in 10:
		var other := {"given": s.pick(GameData.names("given")), "family": s.pick(GameData.names("family"))}
		if other != current:
			return other
	var marked := current.duplicate()
	marked["typo"] = {"part": "family", "seed": 1}
	return marked


static func _field_type(ref: String) -> String:
	for doc in GameData.documents():
		for f in doc["fields"]:
			if "%s.%s" % [doc["id"], f["id"]] == ref:
				return f["type"]
	return "text"
