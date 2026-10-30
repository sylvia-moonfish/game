extends "res://tests/_suite.gd"
## The basic rules applied to a worker's documents. Uses its own copy of the rules, so the
## tests keep meaning the same thing when data/*.csv is edited.

const DOCUMENTS := """document,document_name,field,field_name,type
application,구인 신청서,name,이름,name
application,구인 신청서,origin,출신지,origin
id_card,신분증,name,이름,name
id_card,신분증,species,종족,species
id_card,신분증,origin,출신지,origin
id_card,신분증,expires,유효기간,date
permit,허가증,expires,유효기간,date
"""
const RULES := """rule,check,field_a,field_b,requires,reason
all_documents,all_present,,,,missing_documents
same_name,same,application.name,id_card.name,,name_mismatch
same_origin,same,application.origin,id_card.origin,,origin_mismatch
id_card_valid,not_expired,id_card.expires,,,id_card_expired
permit_valid,not_expired,permit.expires,,,permit_expired
permit_origin,permit_origin,id_card.origin,,permit,origin_not_permitted
"""
const ORIGINS := "id,origin,permit\nbelmore,벨모어,yes\nkairen,카이렌,no\n"
const REASONS := "id,reason\nmissing_documents,서류 미비\nname_mismatch,이름 불일치\norigin_mismatch,출신지 불일치\nid_card_expired,신분증 만료\npermit_expired,허가증 만료\norigin_not_permitted,허가 대상 국적 아님\n"
const TODAY := 10

var _documents: Array
var _origins: Dictionary
var _reasons: Dictionary
var _rules: Array


func _init() -> void:
	_documents = GameData.parse_documents(DOCUMENTS)["documents"]
	_origins = GameData.parse_origins(ORIGINS)["origins"]
	_reasons = GameData.parse_reasons(REASONS)["reasons"]
	var parsed := GameData.parse_rules(RULES, _documents, _origins, _reasons)
	check(parsed["errors"].is_empty(), "test rules: %s" % parsed["errors"])
	_rules = parsed["rules"]


## A worker who passes every rule.
func _good() -> Dictionary:
	return {
		"application": {"name": {"given": "aren", "family": "so"}, "origin": "belmore"},
		"id_card": {"name": {"given": "aren", "family": "so"}, "species": "human", "origin": "belmore", "expires": 30},
		"permit": {"expires": 20},
	}


func _eval(docs: Dictionary, today: int = TODAY) -> Dictionary:
	return Inspection.evaluate_with(docs, today, _rules, _documents, _origins)


func _expect(docs: Dictionary, broken: Array, label: String, today: int = TODAY) -> void:
	var r := _eval(docs, today)
	check_eq(r["broken"], broken, label + " broken")
	check_eq(r["eligible"], broken.is_empty(), label + " eligible")


func test_good_worker_is_eligible() -> void:
	var r := _eval(_good())
	check_eq(r["eligible"], true, "eligible")
	check_eq(r["reasons"], PackedStringArray(), "reasons")


func test_each_rule_alone() -> void:
	var d := _good()
	d["id_card"]["name"] = {"given": "aren", "family": "so", "typo": {"part": "family", "seed": 3}}
	_expect(d, ["same_name"], "misspelt name")

	d = _good()
	d["id_card"]["name"] = {"given": "aren", "family": "ben"}
	_expect(d, ["same_name"], "another name")

	d = _good()
	d["id_card"]["name"] = {"family": "so", "given": "aren"}
	_expect(d, [], "the same name, keys in another order")

	d = _good()
	d["application"]["origin"] = "kairen"
	_expect(d, ["same_origin"], "origin")

	d = _good()
	d["id_card"]["expires"] = TODAY - 1
	_expect(d, ["id_card_valid"], "id expired")

	d = _good()
	d["permit"]["expires"] = TODAY - 1
	_expect(d, ["permit_valid"], "permit expired")

	d = _good()
	d["application"]["origin"] = "kairen"
	d["id_card"]["origin"] = "kairen"
	_expect(d, ["permit_origin"], "origin without permits")


func test_expiring_today_is_valid() -> void:
	var d := _good()
	d["id_card"]["expires"] = TODAY
	d["permit"]["expires"] = TODAY
	_expect(d, [], "expires today")
	_expect(d, ["id_card_valid", "permit_valid"], "the day after", TODAY + 1)


func test_missing_permit_is_only_missing() -> void:
	var d := _good()
	d.erase("permit")
	_expect(d, ["all_documents"], "no permit")
	d["id_card"]["origin"] = "kairen"
	d["application"]["origin"] = "kairen"
	_expect(d, ["all_documents"], "no permit, origin without permits")


func test_missing_id_card_skips_its_rules() -> void:
	var d := _good()
	d.erase("id_card")
	d["application"]["name"] = {"given": "mira", "family": "ben"}
	d["permit"]["expires"] = TODAY - 5
	_expect(d, ["all_documents", "permit_valid"], "no ID card")


func test_missing_application() -> void:
	var d := _good()
	d.erase("application")
	_expect(d, ["all_documents"], "no application")


func test_nothing_handed_in() -> void:
	_expect({}, ["all_documents"], "nothing")


func test_several_problems_give_several_reasons() -> void:
	var d := _good()
	d["id_card"]["name"] = {"given": "sera", "family": "kas"}
	d["id_card"]["expires"] = TODAY - 3
	d["permit"]["expires"] = TODAY - 3
	var r := _eval(d)
	check_eq(r["broken"], ["same_name", "id_card_valid", "permit_valid"], "broken")
	check_eq(r["reasons"], PackedStringArray(["name_mismatch", "id_card_expired", "permit_expired"]), "reasons")


func test_unknown_origin_gets_no_permit() -> void:
	var d := _good()
	d["application"]["origin"] = "nowhere"
	d["id_card"]["origin"] = "nowhere"
	_expect(d, ["permit_origin"], "origin not in origins.csv")


func test_shared_reason_is_listed_once() -> void:
	var rules := _rules.duplicate(true)
	rules[4]["reason"] = "id_card_expired"
	var d := _good()
	d["id_card"]["expires"] = 0
	d["permit"]["expires"] = 0
	var r := Inspection.evaluate_with(d, TODAY, rules, _documents, _origins)
	check_eq(r["reasons"], PackedStringArray(["id_card_expired"]), "reasons")


func test_shipped_rules_accept_a_good_worker() -> void:
	GameData.load_files()
	var origins := GameData.origins()
	var permit_origin := ""
	for o in origins:
		if origins[o]["permit"]:
			permit_origin = o
			break
	var d := _good()
	d["application"]["origin"] = permit_origin
	d["id_card"]["origin"] = permit_origin
	var r := Inspection.evaluate(d, TODAY)
	check_eq(r["eligible"], true, "eligible with data/*.csv (broken: %s)" % [r["broken"]])


func test_requires_must_name_a_document() -> void:
	var errors: PackedStringArray = GameData.parse_rules("rule,check,field_a,field_b,requires,reason\nr,permit_origin,id_card.origin,,permi,name_mismatch\n", _documents, _origins, _reasons)["errors"]
	check(" ".join(errors).contains("requires 'permi' is not a document"), "errors: %s" % errors)
