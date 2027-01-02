extends "res://tests/routes_4b.gd"
## Fresh solo deployment. Use the actual contacts on the desk and the opened parcel.
func _run() -> void:
	gs = root.get_node("GameSession")
	gs.deploy_investigation("case_01_4b")
	game = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	apt = game.apartment
	actor = game.player
	capsule.collision_mask = 1
	capsule.shape = actor._capsule_shape
	actor.set_physics_process(false)
	space = apt.get_world_3d().direct_space_state
	await physics_frame
	await physics_frame
	game.get_meta("briefing_overlay").close_briefing()
	game._sync_input_lock()
	if game.opening: game.opening.finish()
	for key in paths[0]:
		if not await _visit(key):
			failures.append(key)
			break
		if key=="clue_radio_tape":
			if not _walk_to(apt.interactables.radio_plug) or not actor.try_interact().ok:
				failures.append("supply")
				break
			actor.select_tool(FPSController.TOOL_EMF)
			actor._update_emf_meter(.1)
			game.get_node("FieldIncident")._process(1.35)
			actor.select_tool(FPSController.TOOL_INSPECT)
			gs.case_state.radio_test.advance(9.,"study",false)
		if key==EvidenceRules.BRASS:
			actor.select_tool(FPSController.TOOL_EMF)
			actor._update_emf_meter(.1)
			game.get_node("FieldIncident")._process(1.35)
	if not gs.case_state.field_question().is_empty():
		failures.append(gs.case_state.field_question())
	if not _submit(0):
		failures.append("report")
	print("Induction walk ",metres," m, failures: ",failures)
	game.free()
	await create_timer(.6).timeout
	quit(int(not failures.is_empty()))
