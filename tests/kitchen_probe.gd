extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	var apartment := game.apartment as Apartment4B
	var player := game.player
	player.set_physics_process(false)
	game.set_process(false)
	game.hud.hide()
	await physics_frame
	await physics_frame
	var kitchen := apartment.placements["living_room.kitchen.kettle"].get_parent() as Node3D
	var light := kitchen.get_node("Strip/CounterLight_Living") as SpotLight3D
	var screen := apartment.placements["living_room.vintage_cabinet_01.tv"]
	var ok: bool = apartment.occluded_players.sfx_tv_static.get_parent() == screen
	var probe := PhysicsRayQueryParameters3D.create(Vector3(5.2,1.4,-1.73),Vector3(5.2,.65,-1.73),1)
	var hit := kitchen.get_world_3d().direct_space_state.intersect_ray(probe)
	ok = ok and hit.get("collider") == kitchen.get_node("Counter") and is_equal_approx(hit.position.y,.9)
	player.position = Vector3(4.67,0,-.15)
	player.rotation.y = -.28
	player.head.rotation.x = -.247
	player.camera.fov = 72
	for power in [false,true]:
		apartment._on_power_changed(power)
		apartment._circuit.advance(1,true)
		ok = ok and light.visible == power
		var diffuser := light.get_meta("diffuser",null) as StandardMaterial3D
		ok = ok and diffuser != null and (diffuser.emission_energy_multiplier > 0) == power
		if DisplayServer.get_name() != "headless":
			player.flashlight.visible = not power
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://counter_%s.png" % str(power))
	if screen.loaded_real_asset:
		ok = ok and apartment._tv_screen_mat != null
		if apartment._tv_screen_mat:
			player.position = Vector3(2.81,0,-.65)
			player.rotation.y = .16
			player.head.rotation.x = -.50
			player.camera.fov = 49
			player.flashlight.visible = false
			for active in [false,true]:
				if active:
					apartment._on_tension_event("tv_static_4s")
				apartment._process(.1)
				ok = ok and (apartment._tv_screen_mat.get_shader_parameter("static_power") > 0) == active
				if DisplayServer.get_name() != "headless":
					await process_frame
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("user://tv_%s.png" % str(active))
			apartment._process(5.)
			ok = ok and is_zero_approx(apartment._tv_screen_mat.get_shader_parameter("static_power"))
	game.free()
	await process_frame
	print("Kitchen fixture, power and TV audio: ",ok)
	quit(int(not ok))
