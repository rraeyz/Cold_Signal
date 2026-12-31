class_name ObjectiveRules
extends RefCounted
## Ordered by presentation priority only. A rule can read durable case facts,
## never another objective, so resolution cannot depend on traversal order.

const CASES := ["case_01_4b","case_02_karasu","case_03_relay","case_complex_karasu","case_00_tutorial"]
var loaded_case := ""
var rules: Array = []


func load_rules(state: CaseState, i18n: Node) -> bool:
	rules.clear()
	loaded_case = ""
	if not state.case_id in CASES:
		return false
	var path := "res://data/story/%s.json" % state.case_id
	var entries: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not validate(entries,state,i18n):
		push_error("Invalid investigation objectives: "+path)
		return false
	loaded_case = state.case_id
	rules = entries
	return true


static func facts(state: CaseState) -> Dictionary:
	var result := {
		"case.started": true,
		"report.ready": DeductionEngine.is_ready_to_deduce(state.case_data,state),
		"report.accepted": state.report_submitted,
		"story.custody_chosen": str(state.story.get("custody", "")) in ["sealed", "sampled"],
	}
	for clue in state.case_data.get_all_clue_ids():
		result["verified."+clue] = state.is_clue_discovered(clue)
	if state.case_id=="case_complex_karasu":
		result["isolation.key"] = state.duty_key
		result["isolation.search"] = state.searching_duty_key
		result["isolation.exposed"] = state.mechanisms.get("drawer_duty",{}).get("progress",0.)>=.75
		result["isolation.opened"] = state.mechanisms.has("door_isolation")
		result["isolation.compared"] = state.board_cards.has("note:double_bed")
		return result
	if state.case_id=="case_00_tutorial":
		return result
	if state.case_id == "case_03_relay":
		for sheet in CaseState.TOWER_PAIRS:
			result[CaseState.TOWER_PAIRS[sheet].fact] = state.tower_matches.has(sheet)
		result["relay.dated"] = state.order_dated
		result["relay.admission"] = state.confirmed_statement("n_return")
		result["relay.isolated"] = state.relay_test.isolated
		result["relay.live"] = state.relay_test.verified
		result["relay.origin"] = state.traced_call
		result["relay.dispatched"] = state.rescue != "unresolved"
		result["relay.confirmed"] = state.rescue == "confirmed"
		return result
	if state.case_id == "case_02_karasu":
		result["ward.ash"] = state.ash_verified
		result["ward.track"] = state.ash_views.has_all(CaseState.ASH_VIEWS)
		result["ward.both"] = state.ash_views.has_all(["west","east"])
		result["ward.carbon"] = state.carbon.verified
		result["ward.backup"] = state.is_clue_discovered("clue_k2_melted_clock") and state.is_clue_discovered("clue_k2_ward_broadcast")
		result["ward.shipment"] = not state.shipment_proof.is_empty()
		result["ward.matchable"] = state.can_match_shipment()
		result["ward.warning"] = state.can_date_warning()
		result["ward.cleared"] = state.attendant_cleared
		result["ward.gap"] = state.ward_gap_verified
		result["ward.proven"] = not state.fire_origin_route.is_empty()
		result["ward.crosscheck"] = not CaseState.fire_route(state.discovered_clues).is_empty()
		result["ward.glass_missing"] = not state.is_clue_discovered("clue_k2_obs_mirror")
		return result
	result.merge({
		"entry.used": state.mechanisms.has("door_entry_4b"),
		"evidence.found": not state.discovered_clues.is_empty(),
		"brass.pending": not state.is_clue_discovered(EvidenceRules.BRASS),
		"radio.pending": not state.is_clue_discovered("clue_radio_tape"),
		"call.available": state.can_compare_call(),
		"supply.connected": state.radio_test.connected,
		"experiment.running": state.radio_test.elapsed >= 0. and state.radio_test.origin.is_empty(),
		"echo.located": not state.radio_test.origin.is_empty(),
		"matched.archive_echo": state.observations.has("archive_echo_matched"),
	})
	for source in EvidenceRules.SOURCES:
		result["seen."+source] = state.observations.has(source)
	for line in state.case_data.statements:
		var routes: Array = state.case_data.statements[line].get("routes",[])
		result["testimony."+line] = routes.has(state.testimony.get(line,[]))
	return result


static func _valid_condition(condition: Variant, known: Dictionary) -> bool:
	if not condition is Dictionary or condition.is_empty():
		return false
	var seen := {}
	for op in condition:
		if op not in ["all","any"] or not condition[op] is Array or condition[op].is_empty():
			return false
		for fact in condition[op]:
			if not fact is String or not known.has(fact) or seen.has(fact):
				return false
			seen[fact] = true
	return true


static func _localized(key: Variant, i18n: Node) -> bool:
	return key is String and i18n.has_key(key,"en") and i18n.has_key(key,"tr")


static func validate(entries: Variant, state: CaseState, i18n: Node) -> bool:
	if not entries is Array or entries.is_empty():
		return false
	var known := facts(state)
	var ids := {}
	for entry in entries:
		if not entry is Dictionary or not entry.get("id") is String or entry.id.is_empty() or ids.has(entry.id):
			return false
		ids[entry.id] = true
		if not entry.get("optional") is bool or not _localized(entry.get("title_key"),i18n):
			return false
		for field in ["resolve_if","show_if"]:
			if not _valid_condition(entry.get(field),known):
				return false
		if not entry.get("hints",[]) is Array:
			return false
		for hint in entry.get("hints",[]):
			if not hint is Dictionary or not _localized(hint.get("key"),i18n) or not _valid_condition(hint.get("when"),known):
				return false
		if entry.has("on_first_resolve"):
			var insights: Variant = entry.get("on_first_resolve")
			if not insights is Array or insights.is_empty():
				return false
			for key in insights:
				if not _localized(key, i18n):
					return false
	return true


static func _matches(condition: Dictionary, values: Dictionary) -> bool:
	for fact in condition.get("all",[]):
		if not values.get(fact,false):
			return false
	for fact in condition.get("any",[]):
		if values.get(fact,false):
			return true
	return not condition.has("any")


func evaluate(state: CaseState) -> Dictionary:
	var values := facts(state)
	var status := {}
	var leads := []
	for entry in rules:
		var id: String = entry.id
		if _matches(entry.resolve_if,values):
			status[id] = "resolved"
		elif entry.optional and state.report_submitted:
			status[id] = "superseded"
		elif _matches(entry.show_if,values):
			status[id] = "active" if leads.is_empty() else "available"
			if leads.size() < 3:
				var key: String = entry.title_key
				for hint in entry.get("hints",[]):
					if _matches(hint.when,values):
						key = hint.key
						break
				leads.append(key)
		else:
			status[id] = "hidden"
	return {"status":status,"leads":leads}


func sync_insights(state: CaseState, eval_result: Dictionary = {}) -> Array[String]:
	var newly_unlocked: Array[String] = []
	if state == null or rules.is_empty():
		return newly_unlocked
	var res: Dictionary = eval_result if not eval_result.is_empty() else evaluate(state)
	var status: Dictionary = res.get("status", {})
	for entry in rules:
		var id: String = str(entry.get("id", ""))
		if status.get(id, "") != "resolved":
			continue
		for raw_key in entry.get("on_first_resolve", []):
			var key := str(raw_key)
			if not key.is_empty() and not state.resolved_insights.has(key):
				state.resolved_insights.append(key)
				newly_unlocked.append(key)
	return newly_unlocked
