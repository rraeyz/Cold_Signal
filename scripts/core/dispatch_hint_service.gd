class_name DispatchHintService
extends RefCounted

## Non-spoiler Streamer-Friendly Bureau Dispatch Hint Generator ([H] key).
## Inspects active CaseData, CaseState, and player position to offer a natural
## radio dispatch nudge without spoiling deductions.


var _progress := ""
var _tier := 0


func request(data: CaseData, state: CaseState, position := Vector3.ZERO) -> Dictionary:
	var snapshot := JSON.stringify([data.case_id,state.discovered_clues.keys(),state.observations.keys(),
		state.is_door_open("door_entry_4b"),state.is_drawer_open("drawer_commode"),state.stamp_seen])
	_tier = mini(3,_tier + 1) if snapshot == _progress else 1
	_progress = snapshot
	return get_next_hint(data,state,position,_tier)


static func _priority(data: CaseData, state: CaseState) -> String:
	for question in data.final_questions:
		var missing: Array[String] = []
		if DeductionEngine.supported(question,state.discovered_clues.keys(),DeductionEngine.extra_facts(state)):
			continue
		for clue in question.supporting_clues:
			if not state.is_clue_discovered(clue) and not missing.has(clue):
				missing.append(clue)
		# Finish work already underway before directing the player to a new room.
		for key in state.observations:
			var clue: String = EvidenceRules.SOURCES.get(key, "")
			if missing.has(clue):
				return clue
		if not missing.is_empty():
			return missing.front()
	return ""


static func get_next_hint(case_data: CaseData, state: CaseState, player_pos: Vector3 = Vector3.ZERO, tier := 1) -> Dictionary:
	if case_data == null or state == null:
		return {"key": "hint.ready_for_board", "params": {}}

	if DeductionEngine.is_ready_to_deduce(case_data, state):
		return {"key":"hint.ready_for_board","params":{}}
	if case_data.case_id == "case_01_4b" and Apartment4B.ROOMS.landing.contains(player_pos) and not state.is_door_open("door_entry_4b"):
		return {"key": "hint.cross_door_4b", "params": {}}

	if case_data.case_id == "case_01_4b":
		var target := _priority(case_data, state)
		var topic := target.trim_prefix("clue_")
		if topic == "stopped_clocks":
			if state.observations.has("living_dial"):
				topic = "bedside"
			elif state.observations.has("bedside_dial"):
				topic = "living"
		if topic == "receipt" and state.is_drawer_open("drawer_commode"):
			topic = "signature"
		if not topic.is_empty():
			return {"key":"dispatch.%s.%d" % [topic,clampi(tier,1,3)],"params":{"clue_id":target}}
	if state.case_id=="case_02_karasu" and state.can_time_seal():
		return {"key":"goal.interval","params":{}}
	if state.case_id in ["case_02_karasu","case_03_relay"]:
		var missing := _priority(case_data,state)
		if state.case_id=="case_02_karasu" and not state.ward_gap_verified:
			for key in ["clue_k2_evac_order","clue_k2_melted_clock"]:
				if not state.is_clue_discovered(key):
					missing = key
					break
		if not missing.is_empty():
			var clue := case_data.get_clue(missing)
			var room := case_data.get_room(clue.room)
			return {"key":"hint.search_room","params":{"room_key":room.name_key,"clue_id":missing}}
	if not state.power_on and state.get_discovered_clue_count() < 2:
		return {"key": "hint.flip_breaker", "params": {}}

	for c in case_data.clues:
		var cid := str(c.get("id", ""))
		if not cid.is_empty() and not state.discovered_clues.has(cid):
			var rid := str(c.get("room", "hallway"))
			var rdef := case_data.get_room(rid)
			var rkey := str(rdef.get("name_key", "room.hallway"))
			return {"key": "hint.search_room", "params": {"room_key": rkey, "clue_id": cid}}

	return {"key": "hint.ready_for_board", "params": {}}
