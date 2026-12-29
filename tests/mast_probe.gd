extends SceneTree

var errors := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	call_deferred("_run")


func frame(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://relay_"+id+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	root.get_node("I18n").set_locale("tr")
	gs.start_case_by_id("case_03_relay")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hud.hide()
	var actor := game.player
	actor.set_physics_process(false)
	var world: KarasuRelay = game.apartment
	var storm: StormLightning = get_nodes_in_group("storm_controllers")[0]
	storm.automatic = false
	actor.position = Vector3(4.81,.015,-4.97)
	actor.camera.fov = 67
	await physics_frame
	await physics_frame
	await process_frame
	var window: Interactable = world.interactables.clue_k3_mirror_cctv
	actor.camera.look_at(window.global_position)
	check(actor._pick_contact()==window,"Window not selectable")
	check(storm.windows.size()==2 and storm.glass.size()==1,"Storm not coupled")
	var space := world.get_world_3d().direct_space_state
	for target in [Vector3(6.2,1.72,-4.97),Vector3(3.26,1.72,-6.95),Vector3(4.72,1.72,-6.95)]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(target+Vector3.LEFT if target.x>6 else target+Vector3.BACK,target,1))
		check(hit.has("collider") and hit.collider.get_parent().name.begins_with("RelaySash"),"Window blocked or missing barrier")
	await frame("mast")
	actor.photo_camera.global_transform = actor.camera.global_transform
	actor.photo_camera.fov = actor.camera.fov
	for anomaly in get_nodes_in_group("photo_anomalies"):
		if anomaly.clue_id == window.target_id:
			check(anomaly.frame_score(actor.camera)==0 and anomaly.frame_score(actor.photo_camera)>.5,"Anomaly visibility")
			actor.photo_camera.look_at_from_position(Vector3(4.5,1.63,-.63),anomaly.global_position)
			check(anomaly.frame_score(actor.photo_camera)==0,"Ghost through partition")
			actor.photo_camera.global_transform = actor.camera.global_transform
	if DisplayServer.get_name()!="headless":
		actor.photo_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		actor.photo_viewport.get_texture().get_image().save_png("user://relay_negative.png")
	actor.flashlight_on = true
	actor.uv_mode = true
	actor._update_uv_surfaces(.5)
	check("uv" in gs.case_state.get_clue_badges(window.target_id),"UV scan")
	await frame("glass")
	actor.flashlight_on = false
	actor._update_uv_surfaces(.5)
	actor.camera.look_at_from_position(Vector3(3,1.62,-2.29),Vector3(4.38,1,-4.74))
	await frame("north")
	if "--tools" in OS.get_cmdline_user_args():
		actor.position = Vector3(3.,0.,-2.29)
		actor.camera.look_at_from_position(Vector3(3,1.62,-2.29),Vector3(4.38,1,-4.74))
		game._process(.1)
		game.hud.show()
		for tool in [FPSController.TOOL_EMF,FPSController.TOOL_CAMERA]:
			actor.select_tool(tool)
			actor._update_emf_meter(.1)
			actor.instruments.advance(.42,actor)
			await process_frame
			await frame("tool_"+str(tool))
		actor.select_tool(FPSController.TOOL_INSPECT)
		actor.instruments.advance(.2,actor)
		game.hud.hide()
	storm._render(1.)
	await frame("lightning")
	game.queue_free()
	await process_frame
	print("Mast failures: ",errors)
	quit(int(errors>0))
