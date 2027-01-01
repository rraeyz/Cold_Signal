extends "res://tools/audit_room_layout.gd"
## Follow the same collision grid as the layout audit with a real FPS body.
## Only the route and aim are automated. No clue grants or position warps.

var game: Case4BMain
var actor: FPSController
var gs: Node
var metres := 0.0
var footsteps: Array[Vector3] = []
var paths := [
	["door_entry_4b","door_study","clue_police_file","clue_radio_tape","drawer_commode","clue_receipt",
	"door_bathroom","clue_burnt_clipping","door_living","clue_stopped_clocks","door_bedroom","clue_stopped_clocks_alarm","clue_cursed_candle"],
	["door_entry_4b","door_bathroom","clue_burnt_clipping","clue_mirror_uv","door_study","clue_notebook","clue_radio_tape","drawer_commode","clue_receipt",
	"door_living","door_bedroom","clue_cursed_candle"]
]
var pairs := [
	[["clue_stopped_clocks","clue_radio_tape"],["clue_cursed_candle","clue_burnt_clipping"],["clue_police_file","clue_receipt"]],
	[["clue_radio_tape","clue_mirror_uv"],["clue_cursed_candle","clue_notebook"],["clue_receipt","clue_notebook"]]
]


func _walk_to(target: Interactable) -> bool:
	var col: CollisionShape3D = target.find_children("*","CollisionShape3D",true,false).front()
	var aim := col.global_position
	var origin := actor.global_position
	var cells := _reachable(origin)
	var destination: Variant
	for cell in cells:
		var eye := _center(cell)
		eye.y = origin.y + FPSController.STAND_EYE_H
		if eye.distance_to(aim) > 2.7:
			continue
		var query := PhysicsRayQueryParameters3D.create(eye,aim,3,[actor.get_rid()])
		query.hit_from_inside = true
		var hit := space.intersect_ray(query)
		if hit.get("collider") == target and eye.distance_to(hit.position) < target.contact_distance() - .01:
			destination = cell
			break
	if destination == null:
		print("No standing route from ",origin," to ",aim," cells ",cells.size())
		return false
	if not _follow(destination,origin):
		return false
	actor.camera.look_at(aim)
	actor.current_interactable = actor._pick_contact()
	if actor.current_interactable != target:
		print("Contact mismatch ",actor.current_interactable," locked=",actor.ui_locked)
		return false
	return true


func _follow(destination: Vector2i, origin: Vector3) -> bool:
	var route: Array[Vector2i] = [destination]
	while predecessors.has(route.back()):
		route.append(predecessors[route.back()])
	route.reverse()
	for cell in route:
		var next := _center(cell)
		next.y = origin.y
		var move := next - actor.global_position
		if move.length() > .16:
			return false
		if move.length() > .01:
			footsteps.append(actor.global_position)
		actor.move_and_collide(move)
		if actor.global_position.distance_to(next) > .003:
			print("Physical obstruction ",actor.global_position," to ",next)
			return false
		metres += move.length()
	return true


func _visit(key: String) -> bool:
	var target: Interactable = apt.interactables[key]
	if not _walk_to(target):
		return false
	if key == "clue_mirror_uv":
		actor.flashlight_on = true
		actor.uv_mode = true
		target.interact({"uv_active":true})
		if gs.case_state.is_clue_discovered(key):
			return false
		actor._update_uv_surfaces(1.)
		if not gs.case_state.get_clue_badges(key).has("uv"):
			print("No mirror UV evidence at ",actor.global_position)
			return false
	if key == EvidenceRules.BRASS:
		if not actor.try_interact().ok or game.inspect_overlay.is_open:
			return false
		for i in 120:
			await physics_frame
			if not target.covered():
				break
		if target.covered() or not _walk_to(target):
			print("Parcel blocked ",target.blocked," at ",target.travel)
			return false
		actor.active_tool = FPSController.TOOL_EMF
		actor._update_emf_meter(1.)
		if not gs.case_state.observations.has("brass_emf") or gs.case_state.is_clue_discovered(key):
			return false
	var result := actor.try_interact()
	if not result.ok:
		print(result)
		return false
	if target.kind in ["door","drawer"]:
		var retreats := 0
		for frame in 135:
			await physics_frame
			if target.blocked and retreats < 4 and not footsteps.is_empty():
				# Give the moving front clearance without disabling its player guard.
				var back := footsteps.pop_back() as Vector3
				var step := back - actor.global_position
				if step.length() > .16 or actor.move_and_collide(step) != null:
					return false
				retreats += 1
				metres += step.length()
			if target.travel >= 1.0:
				break
		if target.travel < 1.0:
			print("Blocked motion ",key," ",target.travel," at ",actor.position)
			return false
	elif EvidenceRules.DOCUMENTS.has(key):
		var doc: DocumentReaderOverlay = game.get_meta("document_reader")
		if doc.active_clue_id != key:
			return false
		if key=="clue_receipt":
			doc._light.button_pressed = true
			if not doc.click_hotspot("hs_ks78"):
				return false
		elif doc._list.visible or not gs.case_state.is_clue_discovered(key):
			return false
		doc.close_document()
	elif key == "clue_k2_ward_broadcast":
		if not game.review.visible or gs.case_state.is_clue_discovered(key):
			return false
		for frame in 480:
			await physics_frame
			if game.review._time > 5.5:
				break
		game.review.choose(1)
		if gs.case_state.is_clue_discovered(key):
			return false
		game.review.choose(0)
	elif key == "clue_k3_relay_tape":
		if not game.console.visible or game.radio_tuner.is_open:
			return false
		game.console.close_console()
	elif target.kind == "radio":
		if not game.radio_tuner.is_open:
			return false
		game.radio_tuner.tune_to(104.7)
		for frame in 65:
			await physics_frame
			if game.radio_tuner.is_locked:
				break
		game.radio_tuner._read_transcript()
		game.radio_tuner.close_tuner()
	elif game.inspect_overlay.is_open:
		if key == "clue_cursed_candle":
			game.inspect_overlay.align_base()
		game.inspect_overlay.close_overlay()
	actor.uv_mode = false
	await physics_frame
	print("Visited ", key, " at ", actor.position)
	return target.kind in ["door","drawer"] or key == "clue_stopped_clocks" or gs.case_state.is_clue_discovered(target.target_id)


func _submit(index: int) -> bool:
	var board := game.evidence_board as EvidenceBoardUI
	board.open_board()
	board._report_jump_btn.pressed.emit()
	for i in 3:
		board._sheet_index.get_child(i).pressed.emit()
		if not board._sheets[i].visible or board._sheets.filter(func(page: Control) -> bool: return page.visible).size()!=1:
			return false
		var question: Dictionary = gs.case_data.final_questions[i]
		var widgets: Dictionary = board._question_widgets[question.id]
		var menu: OptionButton = widgets.option_btn
		for j in menu.item_count:
			if menu.get_item_metadata(j) == question.correct_option:
				menu.select(j)
		widgets.reason.select(CaseState.RELATIONS.find(question.relation))
		for key in pairs[index][i]:
			if not widgets.checks.has(key):
				return false
			widgets.checks[key].button_pressed = true
	board._on_submit_report()
	return gs.case_state.report_submitted and game.closure_screen.visible


func _run() -> void:
	gs = root.get_node("GameSession")
	capsule.collision_mask = 1
	for index in paths.size():
		gs.start_case_by_id("case_01_4b")
		game = load("res://scenes/game/case_4b_main.tscn").instantiate()
		root.add_child(game)
		apt = game.apartment
		actor = game.player
		# The layout audit adds 3 cm clearance. Replay must use the live body.
		capsule.shape = actor._capsule_shape
		actor.set_physics_process(false)
		space = apt.get_world_3d().direct_space_state
		await physics_frame
		await physics_frame
		game.get_meta("briefing_overlay").close_briefing()
		game._sync_input_lock()
		footsteps.clear()
		metres = 0
		for key in paths[index]:
			if not await _visit(key):
				failures.append("Path %d failed at %s" % [index,key])
				break
		if index==1 and failures.is_empty():
			var notebook: FieldNotebookOverlay = game.get_meta("field_notebook")
			notebook.open_notebook()
			notebook._match_echo_btn.button_pressed = true
			notebook._echo_row.get_node("radio").pressed.emit()
			if gs.case_state.observations.has("archive_echo_matched"):
				failures.append("False echo accepted")
			notebook._echo_row.get_node("bed").pressed.emit()
			notebook.close_notebook()
			var interview := InterrogationOverlay.new()
			root.add_child(interview)
			interview.open_interrogation()
			interview._step_statement(1)
			interview.present_evidence("clue_notebook")
			interview.present_evidence("clue_cursed_candle")
			interview.close_interrogation()
			interview.free()
			var tracker := ObjectiveRules.new()
			tracker.load_rules(gs.case_state,root.get_node("I18n"))
			var status: Dictionary = tracker.evaluate(gs.case_state).status
			for id in ["A03","A04","A05"]:
				if status[id]!="resolved":
					failures.append("Optional investigation "+id)
		if not _submit(index):
			failures.append("Report %d" % index)
		print("Path ",index," walked ",metres," m, verified ",gs.case_state.discovered_clues.keys())
		game.free()
		await create_timer(.35).timeout
	print("Route failures: ", failures)
	quit(int(not failures.is_empty()))
