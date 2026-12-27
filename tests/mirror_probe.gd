extends SceneTree

var failed := false


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hud.hide()
	var actor := game.player
	actor.set_physics_process(false)
	var mirror: Interactable = game.apartment.interactables[EvidenceRules.MIRROR]
	var state: CaseState = gs.case_state
	var test := CaseState.new(gs.case_data)
	test.apply_action({"type":"record_photo","clue_id":EvidenceRules.MIRROR,"framing_quality":"CLEAR"})
	check(not test.is_clue_discovered(EvidenceRules.MIRROR),"Empty glass counted as a silhouette")
	for quality in ["", "DISTANT","PARTIAL","CLEAR"]:
		var shot := test.apply_action({"type":"record_photo","clue_id":EvidenceRules.MIRROR,"has_silhouette":true,"framing_quality":quality})
		check(shot.ok and (shot.photo.clue_id == EvidenceRules.MIRROR) == (quality == "CLEAR"),"Photo archive assignment "+quality)
		check(test.is_clue_discovered(EvidenceRules.MIRROR) == (quality == "CLEAR"),"Photo quality "+quality)
	check(test.get_clue_badges(EvidenceRules.MIRROR).has("photo"),"Missing photo badge")
	check(not state.apply_action({"type":"discover_clue","clue_id":EvidenceRules.MIRROR,"badge":"uv"}).ok,"Direct discovery")
	await physics_frame
	await physics_frame
	mirror.interact({"uv_active":true})
	actor.flashlight_on = true
	actor.uv_mode = true
	actor.position = Vector3(-.67,0,-.83)
	actor.camera.look_at(mirror.global_position)
	actor._update_uv_surfaces(1.)
	check(not state.is_clue_discovered(EvidenceRules.MIRROR),"Closed door let UV pass")
	actor.position = Vector3(-2.41,0,-.75)
	actor.camera.look_at(Vector3(-2.43,1.3,.32))
	actor._update_uv_surfaces(1.)
	check(not state.is_clue_discovered(EvidenceRules.MIRROR),"Missed cone registered")
	actor.camera.look_at(mirror.global_position)
	actor.camera.fov = 54
	for mode in ["white","uv"]:
		actor.uv_mode = mode == "uv"
		actor._apply_flashlight_visuals()
		actor._sample_beam(1.)
		actor._write_beam()
		actor._update_uv_surfaces(1.)
		check(state.get_clue_badges(EvidenceRules.MIRROR).has("uv") == actor.uv_mode,"Beam mismatch "+mode)
		if DisplayServer.get_name() != "headless":
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://mirror_"+mode+".png")
	game.free()
	await process_frame
	print("Mirror probe passed: ", not failed)
	quit(int(failed))
