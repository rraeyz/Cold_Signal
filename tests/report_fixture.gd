extends RefCounted


static func collect(state: CaseState, cid: String) -> void:
	if cid == "clue_k3_safe_manifest":
		state.apply_action({"type":"unlock_relay","code":"1709"})
		state.record_travel("drawer_relay",1.0)
	if cid == EvidenceRules.SALT:
		state.apply_action({"type":"trace_salt","clue_id":cid})
		return
	if cid == EvidenceRules.MIRROR:
		state.apply_action({"type":"scan_uv","source":"mirror_uv","clue_id":cid})
		return
	if cid == EvidenceRules.BRASS:
		state.apply_action({"type":"observe_source","source":"brass_seen","clue_id":cid})
		state.apply_action({"type":"inspect_stamp"})
		state.apply_action({"type":"measure_brass","source":"brass_emf","clue_id":cid})
		return
	var rule: Dictionary = state.case_data.get_clue(cid).get("verify", {})
	if rule.is_empty():
		state.apply_action({"type":"discover_clue", "clue_id":cid})
		return
	var reopen := cid == "clue_receipt" and not state.is_drawer_open("drawer_commode")
	if reopen:
		state.apply_action({"type":"set_drawer_open","drawer_id":"drawer_commode","open":true})
	for source in rule.get("all_of", []):
		state.apply_action({"type":"inspect_hotspot" if source.begins_with("hs_") else "observe_source", "clue_id":cid, "source":source})
	if EvidenceRules.DOCUMENTS.has(cid):
		state.apply_action({"type":"close_document"})
	if reopen:
		state.apply_action({"type":"set_drawer_open","drawer_id":"drawer_commode","open":false})
	if cid == "clue_radio_tape":
		state.apply_action({"type":"finish_tuning", "clue_id":cid, "source":"radio_played", "tenths":1047, "held_ms":800})
