class_name DispatchHintService
extends RefCounted

## Non-spoiler Streamer-Friendly Bureau Dispatch Hint Generator ([H] key).
## Inspects active CaseData, CaseState, and player position to offer a natural
## radio dispatch nudge without spoiling deductions.


static func get_next_hint(case_data: CaseData, state: CaseState, player_pos: Vector3 = Vector3.ZERO) -> Dictionary:
	if case_data == null or state == null:
		return {"key": "hint.ready_for_board", "params": {}}

	if case_data.case_id == "case_01_4b" and Apartment4B.ROOMS.landing.contains(player_pos) and not state.is_door_open("door_entry_4b"):
		return {"key": "hint.cross_door_4b", "params": {}}

	if not state.power_on and state.get_discovered_clue_count() < 2:
		return {"key": "hint.flip_breaker", "params": {}}

	if case_data.case_id == "case_01_4b" and not state.discovered_clues.has("clue_receipt") and not state.is_drawer_open("drawer_commode"):
		return {"key": "hint.check_drawer", "params": {}}

	for c in case_data.clues:
		var cid := str(c.get("id", ""))
		if not cid.is_empty() and not state.discovered_clues.has(cid):
			var rid := str(c.get("room", "hallway"))
			var rdef := case_data.get_room(rid)
			var rkey := str(rdef.get("name_key", "room.hallway"))
			return {"key": "hint.search_room", "params": {"room_key": rkey, "clue_id": cid}}

	return {"key": "hint.ready_for_board", "params": {}}
