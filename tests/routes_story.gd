extends "res://tests/routes_4b.gd"
## Walk all chapters under one campaign id, including save reload at each transfer.
const WARD := ["clue_k2_evac_order","clue_k2_quarantine_line","door_hydro","clue_k2_ritual_altar",
	"door_office","clue_k2_doctor_notes","clue_k2_ward_broadcast","drawer_desk","clue_k2_inventory_ledger",
	"door_obs","clue_k2_melted_clock","clue_k2_obs_mirror","door_archive","clue_k2_fire_report","clue_k2_salvage_manifest"]
const TOWER := ["clue_k3_dispatch_order","clue_k3_generator_log","door_relay_ctrl","clue_k3_relay_tape",
	"drawer_relay","clue_k3_safe_manifest","door_transmitter","clue_k3_copper_coil","clue_k3_mirror_cctv",
	"door_archive_vault","clue_k3_projector_reel","door_stairwell"]
var rescue := OS.get_cmdline_user_args().has("--rescue")


func _chapter(route: Array, index: int) -> bool:
	game = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	apt = game.apartment
	actor = game.player
	actor.set_physics_process(false)
	capsule.shape = actor._capsule_shape
	space = actor.get_world_3d().direct_space_state
	await physics_frame
	await physics_frame
	game.get_meta("briefing_overlay").close_briefing()
	game._sync_input_lock()
	footsteps.clear()
	metres = 0
	for key in route:
		print("Seeking ",key)
		if not apt.interactables.has(key) or not await _stop_at(key):
			failures.append("Blocked at "+key)
			return false
	if index==1:
		for action in [{"type":"verify_ward_gap","minutes":56},{"type":"date_ward_event","event":"fire","year":"1978"},
			{"type":"date_ward_event","event":"shipment","year":"1984"},{"type":"date_warning","time":"03:13"}]:
			if not gs.dispatch(action).ok:
				failures.append(str(action))
				return false
	print(gs.active_case_id," walked ",metres," m")
	if index==0:
		return _submit(int(rescue))
	var board := game.evidence_board as EvidenceBoardUI
	board.open_board()
	for q in gs.case_data.final_questions:
		var widgets: Dictionary = board._question_widgets[q.id]
		var menu: OptionButton = widgets.option_btn
		for j in menu.item_count:
			if menu.get_item_metadata(j)==q.correct_option:
				menu.select(j)
		for key in q.supporting_clues:
			if not widgets.checks.has(key):
				return false
			widgets.checks[key].button_pressed = true
	board._on_submit_report()
	if index==2 and board._rescue_review.visible==rescue:
		return false
	if board._rescue_review.visible:
		board._on_submit_report(true)
	return gs.case_state.report_submitted and game.closure_screen.visible


func _stop_at(key: String) -> bool:
	if key=="dispatch_adjacent":
		var button: Interactable = apt.interactables[key]
		if not _walk_to(button) or not actor.try_interact().ok:
			return false
		if gs.case_state.rescue!="team_sent":
			return false
		var request: String = gs.case_state.dispatch_request_id
		await create_timer(.3).timeout
		if actor._pick_contact()!=button or not actor.try_interact().ok:
			return false
		await create_timer(3.4).timeout
		print("Rescue ",gs.case_state.rescue)
		return gs.case_state.rescue=="confirmed" and gs.case_state.dispatch_request_id==request
	if key=="clue_k3_burned_badge":
		var foot := Vector2i(-30,16)
		if not _reachable(actor.position).has(foot) or not _follow(foot,actor.position):
			return false
		Input.action_press("move_back")
		for frame in 300:
			await physics_frame
			var previous := actor.position
			actor._process_movement(1./60.)
			metres += previous.distance_to(actor.position)
			if actor.position.z>6.24:
				break
		Input.action_release("move_back")
		print("Landing ",actor.position)
		var badge: Interactable = apt.interactables[key]
		actor.camera.look_at(badge.global_position)
		actor.current_interactable = actor._pick_contact()
		if actor.current_interactable!=badge or not actor.try_interact().ok or not game.inspect_overlay.is_open:
			return false
		game.inspect_overlay.close_overlay()
		return gs.case_state.is_clue_discovered(key)
	if key=="drawer_relay":
		var hatch: Interactable = apt.interactables[key]
		if not _walk_to(hatch):
			return false
		actor.try_interact()
		var pad: KeypadOverlay = game.get_meta("keypad_overlay")
		if not pad.is_open or not pad.submit_code("1709"):
			return false
		for i in 90:
			await physics_frame
			if hatch.travel==1:
				return true
		return false
	var ok := await _visit(key)
	var doc: DocumentReaderOverlay = game.get_meta("document_reader")
	if key==CaseState.SLIP and (not doc.visible or not doc.click_hotspot("B-17")):
		return false
	if doc.visible:
		doc.close_document()
	return ok


func _run() -> void:
	gs = root.get_node("GameSession")
	capsule.collision_mask = 1
	var ids := StoryRun.CASES
	var tower := TOWER.duplicate()
	if rescue:
		tower.append_array([CaseState.SLIP,"dispatch_adjacent"])
	tower.append("clue_k3_burned_badge")
	var routes := [paths[int(rescue)],WARD,tower]
	var custody := "sampled" if rescue else "sealed"
	gs.start_case_by_id(ids[0])
	for i in 3:
		var ok := await _chapter(routes[i],i)
		var campaign: String = gs.case_state.story.get("campaign_id","")
		game.free()
		await create_timer(.35).timeout
		if not ok:
			failures.append(ids[i])
			break
		if i==2:
			if not gs.finalize_story("seal_file" if rescue else "go_public") or not gs.case_state.story.epilogue_seen:
				failures.append("Ending")
			break
		if not gs.advance_story(custody if i==0 else "") or not gs.save_current_case() or not gs.continue_case_by_id(ids[i+1]):
			failures.append("Transfer "+ids[i])
			break
		var history: Dictionary = gs.case_state.story
		if not StoryRun.valid(history) or history.campaign_id!=campaign or history.custody!=custody or (i==1 and not history.attendant_cleared):
			failures.append("History "+ids[i])
			break
	print("Story failures: ",failures)
	quit(int(not failures.is_empty()))
