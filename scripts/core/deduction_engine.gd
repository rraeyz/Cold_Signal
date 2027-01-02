class_name DeductionEngine
extends RefCounted

## Pure deduction evaluator for Final Report validation and S/A/B rank grading.
## Zero Node3D dependencies; 100% headless-testable.


static func extra_facts(state: CaseState) -> Dictionary:
	var routes: Array = state.case_data.statements.get("k_s2",{}).get("routes",[])
	return {
		"call":state.observations.has("call_match"),
		"stamp":state.stamp_seen,
		"sale":routes.has(state.testimony.get("k_s2",[])),
		"heat":state.carbon.verified,
		"origin":not state.fire_origin_route.is_empty(),
		"dates":state.order_dated
	}


static func supported(q: Dictionary, evidence: Array, facts: Dictionary) -> bool:
	# Count registered sources once. Two photographs of one clue are one source.
	var matches := 0
	for cid in q.supporting_clues:
		if evidence.has(cid):
			matches += 1
	if matches < int(q.get("min_supporting",2)):
		return false
	if q.has("field_sources") and not q.field_sources.any(func(id): return evidence.has(id)):
		return false
	if not q.has("primary_clue") or evidence.has(q.primary_clue):
		return true
	return facts.get(q.get("alternative_fact",""),false)


static func evaluate(case_data: CaseData, state: CaseState) -> Dictionary:
	var errors: Array[Dictionary] = []
	var hints: Array[String] = []

	if case_data == null or not case_data.is_valid():
		return {
			"accepted": false,
			"rank": "",
			"score": 0,
			"errors": [{"question_id": "", "reason": "invalid_case_data"}],
			"hints": [],
		}

	for q in case_data.final_questions:
		var qid := str(q["id"])
		var min_sup := int(q.get("min_supporting", 2))
		var correct_opt := str(q.get("correct_option", ""))
		var hint_key := str(q.get("contradiction_hint_key", ""))

		var ans: Dictionary = state.report_answers.get(qid, {})
		var chosen_opt := str(ans.get("option", ""))
		var chosen_evidence: Array = ans.get("evidence", []) as Array

		if chosen_opt.is_empty():
			errors.append({"question_id": qid, "reason": "missing_option"})
			if not hint_key.is_empty() and not hints.has(hint_key):
				hints.append(hint_key)
			continue

		# Deduplicate and verify all attached evidence clues were actually discovered.
		var unique_discovered: Array[String] = []
		var undiscovered_count := 0
		for ev in chosen_evidence:
			var cid := str(ev)
			if not state.is_clue_discovered(cid):
				undiscovered_count += 1
				continue
			if not unique_discovered.has(cid):
				unique_discovered.append(cid)

		if undiscovered_count > 0:
			errors.append({"question_id": qid, "reason": "undiscovered_evidence"})
			if not hint_key.is_empty() and not hints.has(hint_key):
				hints.append(hint_key)
			continue

		if unique_discovered.size() < min_sup:
			errors.append({"question_id": qid, "reason": "insufficient_evidence"})
			if not hints.has("reason.second"):
				hints.append("reason.second")
			if not hint_key.is_empty() and not hints.has(hint_key):
				hints.append(hint_key)
			continue

		if q.has("relation") and ans.get("relation","") != q.relation:
			errors.append({"question_id":qid,"reason":"missing_relation"})
			if not hints.has("reason.mismatch"):
				hints.append("reason.mismatch")
			continue

		if chosen_opt != correct_opt:
			errors.append({"question_id": qid, "reason": "wrong_option"})
			if not hint_key.is_empty() and not hints.has(hint_key):
				hints.append(hint_key)
			continue

		if not supported(q,unique_discovered,extra_facts(state)):
			var fact: String = q.get("alternative_fact","")
			if not fact.is_empty() and q.primary_clue not in unique_discovered:
				hints.append("proof."+fact)
			errors.append({"question_id": qid, "reason": "weak_supporting_evidence"})
			if not hint_key.is_empty() and not hints.has(hint_key):
				hints.append(hint_key)

	if case_data.case_id == "case_02_karasu" and not state.report_submitted:
		if not state.ward_gap_verified:
			errors.append({"question_id":"timeline","reason":"missing_interval"})
			hints.append("goal.interval")
		if state.ward_dates.get("fire") != "1978" or state.ward_dates.get("shipment") != "1984":
			errors.append({"question_id":"timeline","reason":"check_dates"})
			hints.append("timeline.check")
	var pending := state.field_question()
	if not pending.is_empty():
		errors.append({"question_id":"field","reason":"missing_experiment"})
		hints.push_front(pending)
	if not errors.is_empty():
		return {
			"accepted": false,
			"rank": "",
			"score": 0,
			"errors": errors,
			"hints": hints,
		}

	var total_clues := case_data.clues.size()
	var clues_found := state.get_discovered_clue_count()
	var total_badges := case_data.get_total_bonus_badges()
	var badges_earned := state.get_total_badges_earned()
	var photos_taken := state.photos.size()

	# Keep the full archive counts, but grade only non-photographic observations.
	var tools := field_tools(case_data,state)
	var clue_pts := int(round(25.0 * (float(clues_found) / float(maxi(1, total_clues)))))
	var badge_pts := int(round(15.0 * (float(tools.x) / float(maxi(1,tools.y)))))
	var score := clampi(60 + clue_pts + badge_pts, 60, 100)

	var rank := "B"
	if clues_found >= total_clues and tools.x>=tools.y:
		rank = "S"
		score = 100
	elif clues_found >= maxi(1, total_clues - 2) and tools.x*2>=tools.y:
		rank = "A"

	return {
		"accepted": true,
		"rank": rank,
		"score": score,
		"clues_found": clues_found,
		"total_clues": total_clues,
		"badges_earned": badges_earned,
		"total_badges": total_badges,
		"photos_taken": photos_taken,
		"surges_survived": state.surges_survived,
		"errors": [],
		"hints": [],
	}


static func evaluate_partial(case_data: CaseData, state: CaseState) -> Dictionary:
	var locked: Array[String] = []
	var total := 0
	if case_data != null and case_data.is_valid() and state != null:
		total = case_data.final_questions.size()
		var rejected := {}
		for issue in evaluate(case_data,state).get("errors",[]):
			rejected[issue.question_id] = true
		for q in case_data.final_questions:
			if not rejected.has(q.id):
				locked.append(q.id)
	return {
		"locked_questions": locked,
		"locked_count": locked.size(),
		"total_questions": total,
		"ready_to_deduce": is_ready_to_deduce(case_data, state),
	}


static func is_ready_to_deduce(case_data: CaseData, state: CaseState) -> bool:
	## Returns true once the player has discovered enough valid supporting clues
	## to solve EVERY final question (Obra Dinn 'Ready to Deduce' signal).
	if case_data == null or not case_data.is_valid() or state == null:
		return false
	if case_data.case_id == "case_02_karasu" and not state.report_submitted:
		if not state.ward_gap_verified or not state.is_clue_discovered("clue_k2_salvage_manifest"):
			return false
	if not state.field_question().is_empty():
		return false
	var facts := extra_facts(state)
	for q in case_data.final_questions:
		if not supported(q,state.discovered_clues.keys(),facts):
			return false
	return true


static func profile_suspect(case_data: CaseData, state: CaseState, suspect_id: String) -> Dictionary:
	## Quick Suspect Profiling & Red-Pen Alibi Contradiction Matcher.
	var contradictions: Array[String] = []
	var prime_suspect := false
	if case_data != null and state != null:
		for q in case_data.final_questions:
			var correct_opt := str(q.get("correct_option", ""))
			if suspect_id in correct_opt or correct_opt in suspect_id:
				for cid_v in q.get("supporting_clues", []):
					var cid := str(cid_v)
					if state.is_clue_discovered(cid):
						contradictions.append(cid)
				prime_suspect = contradictions.size() >= 2
	return {
		"suspect_id": suspect_id,
		"contradiction_clues": contradictions,
		"contradiction_found": contradictions.size() >= 1,
		"prime_suspect_ready": prime_suspect,
	}


static func verify_timeline_order(submitted_order: Array, expected_order: Array) -> Dictionary:
	## Chronological Timeline Reconstructor check (returns exact match count & solved flag).
	var correct := 0
	var total := expected_order.size()
	for i in range(mini(submitted_order.size(), total)):
		if str(submitted_order[i]) == str(expected_order[i]):
			correct += 1
	return {
		"correct": correct,
		"total": total,
		"solved": total > 0 and correct == total,
	}


static func field_tools(data: CaseData, state: CaseState) -> Vector2i:
	var tally := Vector2i.ZERO
	for clue in data.clues:
		for badge in clue.get("bonus_badges",[]):
			if badge!="photo":
				tally.y += 1
				if badge in state.get_clue_badges(clue.id):
					tally.x += 1
	return tally
