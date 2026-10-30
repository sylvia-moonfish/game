class_name Inspection
extends RefCounted
## The basic rules (기본 규칙) applied to one worker's documents. Pure: no state is changed.
##
## Documents are JSON-friendly data, keyed by document id, holding only what was handed in:
##   {"application": {"name": {"given": "kael", "family": "ben"}, "origin": "philonia"},
##    "id_card": {"name": {...}, "species": "elf", "origin": "philonia", "expires": 12},
##    "permit": {"expires": 9}}
## Values are ids into the data tables, never the names shown on screen (see
## GameData.FIELD_TYPES). A date is a game day number (see GameData.date_text()). A document
## left out is missing. Reasons are reason ids from data/reasons.csv.


## Checks `docs` against the rules in data/rules.csv on game day `today`.
## Returns {"eligible": bool, "broken": [rule ids], "reasons": [correct denial reasons]}.
static func evaluate(docs: Dictionary, today: int) -> Dictionary:
	return evaluate_with(docs, today, GameData.rules(), GameData.documents(), GameData.origins())


## evaluate() with the data passed in, for tests.
static func evaluate_with(docs: Dictionary, today: int, rules: Array, documents: Array, origins: Dictionary) -> Dictionary:
	var broken: Array = []
	var reasons := PackedStringArray()
	for rule in rules:
		if not applies(rule, docs):
			continue
		if not passes(rule, docs, today, documents, origins):
			broken.append(rule["id"])
			if rule["reason"] not in reasons:
				reasons.append(rule["reason"])
	return {"eligible": broken.is_empty(), "broken": broken, "reasons": reasons}


## A rule is checked only when every document it reads was handed in.
static func applies(rule: Dictionary, docs: Dictionary) -> bool:
	for doc_id in rule["requires"]:
		if not docs.has(doc_id):
			return false
	for ref in [rule["a"], rule["b"]]:
		if ref != "" and not docs.has(ref.get_slice(".", 0)):
			return false
	return true


static func passes(rule: Dictionary, docs: Dictionary, today: int, documents: Array, origins: Dictionary) -> bool:
	match rule["check"]:
		"all_present":
			return documents.all(func(d): return docs.has(d["id"]))
		"same":
			return _same(value(docs, rule["a"]), value(docs, rule["b"]))
		"not_expired":
			return int(value(docs, rule["a"])) >= today
		"permit_origin":
			var origin := str(value(docs, rule["a"]))
			return origins.has(origin) and origins[origin]["permit"]
	push_error("Unknown rule check '%s'." % rule["check"])
	return false


## Whether two field values are the same. A name ({"given", "family", maybe "typo"}) matches
## only the same parts spelt the same way, whatever order its keys are in.
static func _same(a: Variant, b: Variant) -> bool:
	if a is Dictionary or b is Dictionary:
		return JSON.stringify(a, "", true) == JSON.stringify(b, "", true)
	return str(a) == str(b)


## The value of "document.field" in `docs`, or "" if it isn't there.
static func value(docs: Dictionary, ref: String) -> Variant:
	var doc: Dictionary = docs.get(ref.get_slice(".", 0), {})
	return doc.get(ref.get_slice(".", 1), "")
