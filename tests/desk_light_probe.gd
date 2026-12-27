extends SceneTree

var errors := 0


func check(condition: bool, label: String) -> void:
	if not condition:
		errors += 1
		push_error(label)


func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	seed(3141978)
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hud.hide()
	var actor := game.player
	actor.set_physics_process(false)
	actor.position = Vector3(-.84,0,-3.59)
	actor.head.position.y = 1.66
	actor.camera.fov = 60
	actor.camera.look_at(Vector3(-.49,.89,-4.49))
	await physics_frame
	await physics_frame
	var world: Apartment4B = game.apartment
	var lamp := world.find_child("DeskLamp_Study",true,false) as Light3D
	var slot: AssetSlot = world.placements["study.desk.lamp"]
	var target := world.interactables.clue_police_file as Interactable
	var center := target.global_position
	var forward := -lamp.global_basis.z
	var hit: Vector3 = lamp.global_position + forward*((center.y-lamp.global_position.y)/forward.y)
	check(hit.distance_to(center) < .085, "Shade axis misses file")
	check(not lamp.visible, "Lamp lit before power")
	var diffuser := lamp.get_meta("diffuser",null) as StandardMaterial3D if lamp.has_meta("diffuser") else null
	if slot.loaded_real_asset:
		check(diffuser != null and is_zero_approx(diffuser.emission_energy_multiplier), "Bulb did not go dark")
		var body := slot.find_child("desk_lamp_arm_01",true,false) as MeshInstance3D
		check(body.get_active_material(1) != body.mesh.surface_get_material(1), "Shared material overwritten")
	gs.dispatch({"type":"set_power_on","on":true})
	world._circuit.advance(1.,true)
	check(lamp.visible and lamp is SpotLight3D, "Missing powered spot")
	if diffuser:
		check(diffuser.emission_energy_multiplier > 0., "Unlit filament")
	for mode in ["desk","both","flash","off"]:
		lamp.visible = mode in ["desk","both"]
		actor.flashlight_on = mode in ["flash","both"]
		actor._apply_flashlight_visuals()
		actor._sample_beam(1.)
		actor._write_beam()
		for manager in get_nodes_in_group("dynamic_shadow_manager"):
			manager.update_shadows_now()
			manager.update_shadows_now(.51)
		check(world.get_shadow_casting_world_light_count() <= 3, "World shadow budget exceeded")
		if DisplayServer.get_name() != "headless":
			await process_frame
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image()
			shot.save_png("user://casefile_"+mode+".png")
			if mode == "both" and shot.get_size() == Vector2i(800,450) and slot.loaded_real_asset:
				# Fixed 50 x 49 sample inside the cover at the reference pose.
				var white := 0
				for y in range(258,307):
					for x in range(355,405):
						var c := shot.get_pixel(x,y)
						if mini(c.r8,mini(c.g8,c.b8)) >= 240:
							white += 1
				print("Near-white file pixels: ",white," / 2450")
				check(white < 245, "Washed-out case folder")
	gs.dispatch({"type":"set_power_on","on":false})
	check(not lamp.visible and is_zero_approx(lamp.light_energy), "Did not shut down")
	if diffuser:
		check(is_zero_approx(diffuser.emission_energy_multiplier), "Filament still lit after cutoff")
	game.free()
	await process_frame
	print("Desk light failures: ",errors)
	quit(int(errors>0))
