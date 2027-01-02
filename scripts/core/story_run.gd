class_name StoryRun
extends RefCounted
## Each save carries its own ordered history. Global ranks never supply missing chapters.
const CASES := ["case_01_4b","case_02_karasu","case_03_relay"]
const CHOICES := ["go_public","seal_file"]


static func begin() -> Dictionary:
	return {
		"campaign_id":Crypto.new().generate_random_bytes(16).hex_encode(),
		"solved_cases":[], "custody":"", "rescue":"unresolved","dispatch_request_id":"",
		"final_choice":"", "epilogue_seen":false, "canon_revision":1, "attendant_cleared":false
	}


static func valid(run: Variant) -> bool:
	if not run is Dictionary or not run.get("campaign_id") is String or run.campaign_id.length()!=32:
		return false
	if run.get("canon_revision")!=1 or not run.get("solved_cases") is Array:
		return false
	if run.solved_cases != CASES.slice(0,run.solved_cases.size()):
		return false
	if run.get("custody") not in ["","sealed","sampled"] or run.get("final_choice") not in ["","go_public","seal_file"]:
		return false
	if run.solved_cases.size()>1 and run.custody.is_empty():
		return false
	if run.get("rescue") not in ["unresolved","team_sent","confirmed"] or not run.get("dispatch_request_id") is String:
		return false
	if (run.rescue=="unresolved") != run.dispatch_request_id.is_empty():
		return false
	if not run.get("attendant_cleared") is bool or not run.get("epilogue_seen") is bool:
		return false
	if not run.get("double_exposed",false) is bool or run.get("observation","") not in ["","open","sealed"]:
		return false
	if run.solved_cases.is_empty() and run.get("double_exposed",false):
		return false
	if run.solved_cases.size()<2 and (run.attendant_cleared or run.get("observation","")!=""):
		return false
	if run.solved_cases.size()<3 and (not run.final_choice.is_empty() or run.rescue!="unresolved"):
		return false
	return not run.epilogue_seen or not run.final_choice.is_empty()


static func record(state: CaseState) -> void:
	if not state.report_submitted:
		return
	if state.case_id==CASES[0] and state.story.is_empty():
		state.story = begin()
	var run := state.story
	if not valid(run) or CASES.find(state.case_id) != run.solved_cases.size():
		return
	run.solved_cases.append(state.case_id)
	if state.case_id==CASES[0]:
		run.double_exposed = state.board_cards.has("note:night_steps")
	elif state.case_id==CASES[1]:
		for choice in ["open","sealed"]:
			if state.board_cards.has("note:night_"+choice):
				run.observation = choice
		run.attendant_cleared = state.attendant_cleared
	elif state.case_id==CASES[2]:
		run.rescue = state.rescue
		run.dispatch_request_id = state.dispatch_request_id


static func complete(run: Dictionary) -> bool:
	return valid(run) and run.solved_cases==CASES


static func epilogue(run: Dictionary, i18n: Node) -> String:
	if not complete(run) or run.final_choice.is_empty():
		return ""
	var cards := [i18n.t("relay."+run.rescue),i18n.t("story."+run.final_choice+(".found" if run.rescue=="confirmed" else ".open"))]
	if run.attendant_cleared:
		cards.append(i18n.t("shift.correct"))
	if run.get("observation","")!="":
		cards.append(i18n.t("night.last_"+str(run.observation)))
	return "\n\n".join(cards)


static func has_completed_campaign(profile: Dictionary) -> bool:
	if str(profile.get("ending_id", "")) in ["true_ending_public", "true_ending_sealed"]:
		return true
	var runs: Variant = profile.get("campaigns", {})
	if runs is Dictionary:
		for run in (runs as Dictionary).values():
			if complete(run) and not str(run.get("final_choice", "")).is_empty():
				return true
	return false


static func second_run_notes(profile: Dictionary, state: CaseState, i18n: Node) -> Array[String]:
	var notes: Array[String] = []
	if state == null or i18n == null or not has_completed_campaign(profile):
		return notes
	var cemil_key := "ngplus.cemil." + state.case_id
	if i18n.has_key(cemil_key):
		notes.append(i18n.t(cemil_key))
	if state.case_data != null and not state.case_data.statements.is_empty():
		var missed := 0
		for line_id in state.case_data.statements:
			var routes: Array = state.case_data.statements[line_id].get("routes", [])
			if not routes.is_empty() and not state.confirmed_statement(str(line_id)):
				missed += 1
		notes.append(i18n.t("ngplus.missed_testimony", {"n": missed}))
	return notes
