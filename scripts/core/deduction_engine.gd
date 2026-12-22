class_name DeductionEngine
extends RefCounted

## Pure deduction evaluator for Final Report validation and S/A/B rank grading.
## Zero Node3D dependencies; 100% headless-testable.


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
		var valid_supporting: Array = q.get("supporting_clues", []) as Array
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
			if not hint_key.is_empty() and not hints.has(hint_key):
				hints.append(hint_key)
			continue

		if chosen_opt != correct_opt:
			errors.append({"question_id": qid, "reason": "wrong_option"})
			if not hint_key.is_empty() and not hints.has(hint_key):
				hints.append(hint_key)
			continue

		var matched_supporting := 0
		for cid in unique_discovered:
			if valid_supporting.has(cid):
				matched_supporting += 1

		if matched_supporting < min_sup:
			errors.append({"question_id": qid, "reason": "weak_supporting_evidence"})
			if not hint_key.is_empty() and not hints.has(hint_key):
				hints.append(hint_key)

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

	# Base 60 for valid report + up to 25 for clues + up to 15 for badges.
	var clue_pts := int(round(25.0 * (float(clues_found) / float(maxi(1, total_clues)))))
	var badge_pts := int(round(15.0 * (float(badges_earned) / float(maxi(1, total_badges)))))
	var score := clampi(60 + clue_pts + badge_pts, 60, 100)

	var rank := "B"
	if clues_found >= total_clues and badges_earned >= total_badges and photos_taken >= 1:
		rank = "S"
		score = 100
	elif clues_found >= maxi(1, total_clues - 2) and badges_earned >= int(ceil(float(total_badges) * 0.5)):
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
