class_name CaseData
extends RefCounted

## Pure data loader and schema validator for Cold Signal case definitions.
## Zero Node3D dependencies; 100% headless-testable.

const DEFAULT_CASE_PATH := "res://data/cases/case_01_4b.json"

var rules_version := 1
var schema_version: int = 0
var case_id: String = ""
var title_key: String = ""
var subtitle_key: String = ""
var summary_key: String = ""
var incident_time: String = ""
var incident_date: String = ""
var missing_person: String = ""

var rooms: Array = []
var suspects: Array = []
var interviews: Array = []
var chronology: Array = []
var statements := {}
var clues: Array = []
var final_questions: Array = []
var tension_config: Dictionary = {}

var _clues_by_id: Dictionary = {}
var _rooms_by_id: Dictionary = {}
var _suspects_by_id: Dictionary = {}
var _questions_by_id: Dictionary = {}
var validation_errors: Array[String] = []


static func load_from_file(path: String = DEFAULT_CASE_PATH) -> CaseData:
	var instance := CaseData.new()
	if not FileAccess.file_exists(path):
		instance.validation_errors.append("Case file not found: %s" % path)
		return instance

	var raw := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		instance.validation_errors.append("Invalid JSON root in %s" % path)
		return instance

	instance.load_from_dict(parsed as Dictionary)
	return instance


func load_from_dict(data: Dictionary) -> bool:
	validation_errors.clear()
	_clues_by_id.clear()
	_rooms_by_id.clear()
	_suspects_by_id.clear()
	_questions_by_id.clear()

	rules_version = int(data.get("rules_version", 1))
	if rules_version not in [1, 2]:
		validation_errors.append("Unsupported rules_version")
	schema_version = int(data.get("schema_version", 0))
	case_id = str(data.get("case_id", ""))
	title_key = str(data.get("title_key", ""))
	subtitle_key = str(data.get("subtitle_key", ""))
	summary_key = str(data.get("summary_key", ""))
	incident_time = str(data.get("incident_time", ""))
	incident_date = str(data.get("incident_date", ""))
	missing_person = str(data.get("missing_person", ""))

	rooms = data.get("rooms", []) as Array
	suspects = data.get("suspects", []) as Array
	clues = data.get("clues", []) as Array
	final_questions = data.get("final_questions", []) as Array
	tension_config = data.get("tension_config", {}) as Dictionary

	if case_id.is_empty():
		validation_errors.append("Missing case_id")
	if rooms.is_empty():
		validation_errors.append("Missing rooms array")
	if clues.is_empty():
		validation_errors.append("Missing clues array")
	if final_questions.is_empty():
		validation_errors.append("Missing final_questions array")

	for r in rooms:
		if typeof(r) != TYPE_DICTIONARY or not r.has("id"):
			validation_errors.append("Invalid room entry")
			continue
		var rid := str(r["id"])
		_rooms_by_id[rid] = r

	for s in suspects:
		if typeof(s) != TYPE_DICTIONARY or not s.has("id"):
			validation_errors.append("Invalid suspect entry")
			continue
		_suspects_by_id[str(s["id"])] = s

	for c in clues:
		if typeof(c) != TYPE_DICTIONARY or not c.has("id"):
			validation_errors.append("Invalid clue entry")
			continue
		var cid := str(c["id"])
		if rules_version == 2 and cid in EvidenceRules.SOURCES.values() and not c.has("verify"):
			validation_errors.append("Missing verification rule for " + cid)
		if c.has("verify") and (rules_version != 2 or not EvidenceRules.valid_rule(cid, c.verify)):
			validation_errors.append("Invalid evidence rule for " + cid)
		if _clues_by_id.has(cid):
			validation_errors.append("Duplicate clue id: %s" % cid)
		var room_id := str(c.get("room", ""))
		if not _rooms_by_id.has(room_id):
			validation_errors.append("Clue %s references unknown room %s" % [cid, room_id])
		for req_key in ["title_key", "summary_key", "detail_key", "method"]:
			if str(c.get(req_key, "")).is_empty():
				validation_errors.append("Clue %s missing %s" % [cid, req_key])
		_clues_by_id[cid] = c

	interviews = []
	chronology = []
	statements.clear()
	if case_id in ["case_01_4b","case_03_relay"] and validation_errors.is_empty():
		var records: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/interrogations.json"))
		if records is Dictionary:
			var record: Dictionary = records.get("cases", {}).get(case_id, {})
			interviews = record.get("suspects", [])
			chronology = record.get("timeline", [])
			var unique := {}
			for event in chronology:
				if not _clues_by_id.has(event.clue_id) or unique.has(event.id) or int(event.order) != unique.size() + 1:
					validation_errors.append("Invalid event sequence")
				unique[event.id] = true
		if interviews.is_empty():
			validation_errors.append("Missing interview data")
		for person in interviews:
			if not _suspects_by_id.has(person.id):
				validation_errors.append("Unknown interview subject")
			for line in person.statements:
				if statements.has(line.id):
					validation_errors.append("Duplicate interview statement")
				statements[line.id] = line
				for route in line.get("routes", []):
					if route.is_empty() or route.size() > 2 or (route.size() == 2 and route[0] == route[1]):
						validation_errors.append("Invalid evidence combination")
					for clue in route:
						if not _clues_by_id.has(clue):
							validation_errors.append("Unknown interview evidence")
	for q in final_questions:
		if typeof(q) != TYPE_DICTIONARY or not q.has("id"):
			validation_errors.append("Invalid final_question entry")
			continue
		var qid := str(q["id"])
		if rules_version == 2 and q.get("relation","") not in ["signal","mark","statement"]:
			validation_errors.append("Unsupported reasoning relation " + qid)
		var opts: Array = q.get("options", []) as Array
		var correct := str(q.get("correct_option", ""))
		var found_correct := false
		for opt in opts:
			if typeof(opt) == TYPE_DICTIONARY and str(opt.get("id", "")) == correct:
				found_correct = true
		if not found_correct:
			validation_errors.append("Question %s correct_option %s not in options" % [qid, correct])
		var supporting: Array = q.get("supporting_clues", []) as Array
		var min_sup := int(q.get("min_supporting", 2))
		if q.has("field_sources"):
			if not q.field_sources is Array or q.field_sources.is_empty() or not q.field_sources.all(func(id): return supporting.has(id)):
				validation_errors.append("Invalid field evidence for "+qid)
		if q.has("primary_clue"):
			if q.primary_clue not in supporting or q.get("alternative_fact") not in ["","call","stamp","sale","heat","origin","dates"]:
				validation_errors.append("Invalid proof rule for "+qid)
			if supporting.size()!=3 or supporting[0]==supporting[1] or supporting[0]==supporting[2] or supporting[1]==supporting[2]:
				validation_errors.append("Expected three independent sources for "+qid)
		if supporting.size() < min_sup:
			validation_errors.append("Question %s has fewer supporting_clues than min_supporting" % qid)
		for sc in supporting:
			if not _clues_by_id.has(str(sc)):
				validation_errors.append("Question %s references unknown clue %s" % [qid, str(sc)])
		_questions_by_id[qid] = q

	return validation_errors.is_empty()


func is_valid() -> bool:
	return validation_errors.is_empty() and not case_id.is_empty()


func get_clue(clue_id: String) -> Dictionary:
	return _clues_by_id.get(clue_id, {})


func has_clue(clue_id: String) -> bool:
	return _clues_by_id.has(clue_id)


func get_all_clue_ids() -> Array[String]:
	var ids: Array[String] = []
	for c in clues:
		ids.append(str(c["id"]))
	return ids


func get_room(room_id: String) -> Dictionary:
	return _rooms_by_id.get(room_id, {})


func get_suspect(suspect_id: String) -> Dictionary:
	return _suspects_by_id.get(suspect_id, {})


func get_question(question_id: String) -> Dictionary:
	return _questions_by_id.get(question_id, {})


func get_total_bonus_badges() -> int:
	var total := 0
	for c in clues:
		var badges: Array = c.get("bonus_badges", []) as Array
		total += badges.size()
	return total


static func display_name(suspect: Dictionary, i18n: Node) -> String:
	var key := str(suspect.get("name_key", ""))
	if i18n != null and not key.is_empty() and i18n.has_key(key):
		return str(i18n.t(key))
	var literal := str(suspect.get("name", "")).strip_edges()
	if not literal.is_empty():
		return literal
	return str(i18n.t("board.unknown_person")) if i18n != null else "?"
