extends SceneTree

var errors := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	call_deferred("_run")


func frame(id: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://end_"+id+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	root.get_node("I18n").set_locale("tr")
	gs.start_case_by_id("case_03_relay")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	var player := game.player
	player.flashlight_on = false
	player._write_beam()
	var pose := player.global_transform
	var storm: StormLightning = get_nodes_in_group("storm_controllers")[0]
	storm.automatic = false
	var closure := game.closure_screen as CaseClosureScreen
	closure.show()
	for variant in ["unresolved","team_sent","confirmed"]:
		if variant=="team_sent":
			gs.dispatch({"type":"discover_clue","clue_id":CaseState.SLIP})
			gs.dispatch({"type":"trace_call","origin":"B-17"})
			gs.dispatch({"type":"dispatch_team","entrance":"adjacent"})
		elif variant=="confirmed":
			gs.dispatch({"type":"operator_reply","request_id":gs.case_state.dispatch_request_id})
		check(gs.case_state.rescue==variant,"Dispatch setup")
		var decision := "go_public" if variant=="confirmed" else "seal_file"
		closure.ending_committed.emit({"rescue":variant,"final_choice":decision})
		var scene := closure.get_child(-1) as RelayFinale
		scene.set_process(false)
		check(root.get_camera_3d()==scene.camera and player.ui_locked,"Camera takeover")
		check(not scene._sound.playing,"Silence")
		scene.advance(2.)
		if variant=="confirmed":
			await frame("coil")
		scene.advance(3.)
		check(scene._still.texture != null and scene._still.texture == preload("res://scripts/ui/dossier_art.gd").texture(variant), "Wrong rescue image")
		check(scene._caption.text==root.get_node("I18n").t("finale."+variant),"Incorrect dispatch")
		if variant=="confirmed":
			await frame("team")
		scene.advance(3.55)
		check(scene._still.texture != null and scene._still.texture == preload("res://scripts/ui/dossier_art.gd").texture(decision), "Wrong decision image")
		if variant!="team_sent":
			await frame(decision)
		if variant=="team_sent":
			scene.set_process(true)
			var esc := InputEventKey.new()
			esc.keycode = KEY_ESCAPE
			esc.physical_keycode = KEY_ESCAPE
			esc.pressed = true
			root.push_input(esc)
		else:
			scene.advance(1.)
		check(root.get_camera_3d()==player.camera and closure.visible and closure.get_child(0).visible,"Restore summary")
		check(scene._beam.light_energy==scene._power and not scene._sound.playing,"Residual effects")
		await process_frame
	check(pose.origin.distance_to(player.global_position)<.05,"Moved player")
	game.free()
	await create_timer(.4).timeout
	print("Finale failures: ",errors)
	quit(int(errors>0))
