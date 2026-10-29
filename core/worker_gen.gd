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
##    "answer": {"eligible": false, "broken": [...], "reasons": [...]}}   from Inspection
## "answer" is what the judgement is graded against; "planned" is only for debugging.

## Attempts at making a worker whose answer matches what was asked for.
const MAX_TRIES := 20
## Vowels a name typo may switch to (ㅏ ㅐ ㅓ ㅔ ㅗ ㅜ ㅡ ㅣ), as Hangul medial indices.
const TYPO_VOWELS := [0, 1, 4, 5, 8, 13, 18, 20]
const HANGUL_FIRST := 0xAC00
const HANGUL_LAST := 0xD7A3


## `visitors` workers, `unqualified` of them with at least one broken rule, in random order.
static func make_queue(s: GameState, visitors: int, unqualified: int) -> Array:
	var flags: Array = []
	for i in visitors:
		flags.append(i < unqualified)
	for i in range(flags.size() - 1, 0, -1):
		var j := s.roll(0, i)
		var t: Variant = flags[i]
		flags[i] = flags[j]
		flags[j] = t
	var queue: Array = []
	for bad in flags:
		queue.append(make_worker(s, bad))
	return queue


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
	var w := {
		"id": s.next_id,
		"documents": docs,
		"planned": planned,
		"patience": s.roll(GameData.balance("patience_min_seconds") * Sim.TICKS_PER_SECOND, GameData.balance("patience_max_seconds") * Sim.TICKS_PER_SECOND),
		"answer": {"eligible": answer["eligible"], "broken": answer["broken"], "reasons": Array(answer["reasons"])},
	}
	s.next_id += 1
	return w


## A full set of documents that passes every rule on day s.day.
static func valid_documents(s: GameState) -> Dictionary:
	var permit_origins: Array = []
	var origins := GameData.origins()
	for o in origins:
		if origins[o]["permit"]:
			permit_origins.append(o)
	var name := "%s %s" % [s.pick(GameData.names("given")), s.pick(GameData.names("family"))]
	var species: String = s.pick(GameData.species())
	var origin: String = s.pick(permit_origins if not permit_origins.is_empty() else origins.keys())
	var docs := {}
	for doc in GameData.documents():
		var d := {}
		for f in doc["fields"]:
			match f["type"]:
				"origin":
					d[f["id"]] = origin
				"date":
					d[f["id"]] = valid_date(s)
				_:
					d[f["id"]] = name if f["id"] == "name" else (species if f["id"] == "species" else "")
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
			var ids: Array = docs.keys()
			var n := 2 if s.roll(1, 100) <= GameData.balance("missing_two_percent") else 1
			for _i in mini(n, ids.size() - 1):
				var gone: String = s.pick(ids)
				ids.erase(gone)
				docs.erase(gone)
		"same":
			var ref: String = s.pick([rule["a"], rule["b"]])
			var doc_id := ref.get_slice(".", 0)
			var field := ref.get_slice(".", 1)
			if docs.has(doc_id):
				docs[doc_id][field] = different_value(s, docs[doc_id][field], _field_type(ref), field)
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
static func different_value(s: GameState, current: Variant, type: String, field: String) -> Variant:
	match type:
		"origin":
			var others: Array = GameData.origins().keys().filter(func(o): return o != current)
			return s.pick(others) if not others.is_empty() else current
		"date":
			return int(current) + s.roll(1, 30) * (1 if s.chance(0.5) else -1)
	if field == "name":
		return different_name(s, str(current))
	return str(current) + "?"


## A near miss (one vowel changed) or, name_typo_percent of the time otherwise, another name.
static func different_name(s: GameState, current: String) -> String:
	if s.roll(1, 100) <= GameData.balance("name_typo_percent"):
		var typo := name_typo(s, current)
		if typo != current:
			return typo
	for _i in 10:
		var other := "%s %s" % [s.pick(GameData.names("given")), s.pick(GameData.names("family"))]
		if other != current:
			return other
	return current + "?"


## `text` with the vowel of one Hangul syllable changed (아렌 → 아란). Unchanged if it has none.
static func name_typo(s: GameState, text: String) -> String:
	var spots: Array = []
	for i in text.length():
		var c := text.unicode_at(i)
		if c >= HANGUL_FIRST and c <= HANGUL_LAST:
			spots.append(i)
	if spots.is_empty():
		return text
	var i: int = s.pick(spots)
	var code := text.unicode_at(i) - HANGUL_FIRST
	@warning_ignore("integer_division")
	var lead := code / (21 * 28)
	@warning_ignore("integer_division")
	var vowel := (code / 28) % 21
	var tail := code % 28
	var vowels: Array = TYPO_VOWELS.filter(func(v): return v != vowel)
	var new_vowel: int = s.pick(vowels)
	var swapped := String.chr(HANGUL_FIRST + (lead * 21 + new_vowel) * 28 + tail)
	return text.substr(0, i) + swapped + text.substr(i + 1)


static func _field_type(ref: String) -> String:
	for doc in GameData.documents():
		for f in doc["fields"]:
			if "%s.%s" % [doc["id"], f["id"]] == ref:
				return f["type"]
	return "text"
