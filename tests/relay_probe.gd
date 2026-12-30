extends SceneTree

var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func shot(camera: Camera3D, eye: Vector3, focus: Vector3, name: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	camera.look_at_from_position(eye,focus)
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://relay_"+name+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_03_relay")
	var checkpoint: Dictionary = gs.case_state.serialize()
	check(checkpoint.player_pos == CaseState.RELAY_ENTRY,"Tower save before first frame")
	var restored := CaseState.new(gs.case_data)
	checkpoint.player_pos = [0.0,0.0,1.4]
	check(restored.deserialize(checkpoint) and restored.player_pos == CaseState.RELAY_ENTRY,"Legacy tower spawn")
	checkpoint.player_pos = [-3.0,1.87,6.31]
	check(restored.deserialize(checkpoint) and restored.player_pos == checkpoint.player_pos,"Saved landing changed")
	var world: KarasuRelay = load("res://scenes/world/karasu_relay.tscn").instantiate()
	root.add_child(world)
	var camera := Camera3D.new()
	camera.fov=78
	world.add_child(camera)
	await physics_frame
	await physics_frame
	for power in [false,true]:
		world._on_power_changed(power)
		await shot(camera,Vector3(0,1.63,2.42),Vector3(0,1.14,-1.9),"door"+str(int(power)))
		await shot(camera,Vector3(.35,1.55,-1.31),Vector3(-.41,1,1.9),"bay"+str(int(power)))
	for view in [
		["control",Vector3(3.05,1.59,-1.36),Vector3(4,1,1.54)],
		["transmitter",Vector3(3,1.62,-2.29),Vector3(4.38,1,-4.74)],
		["phone",Vector3(-2,1.6,1.45),Vector3(-3.86,1.35,.1)],
		["archive",Vector3(0,1.64,-2.3),Vector3(-.1,1,-5.36)]
	]:
		await shot(camera,view[1],view[2],view[0])
	var space := world.get_world_3d().direct_space_state
	for item in world.asset_slots:
		if item.asset_id in ["steel_frame_shelves_01","hanging_industrial_lamp","ceiling_fan"]:
			check(AssetSlot.model_bounds(item).end.y<=3.201,"Through ceiling "+item.asset_id)
		if item.asset_id in ["filmstrip_projector_8mm","mantel_clock_01","vintage_video_camera","vintage_microscope","medical_tape","office_notepads","clipboard","vintage_oil_lamp","cassette_player","classic_laptop","vintage_radio_transceiver"]:
			var box := AssetSlot.model_bounds(item)
			var foot := Vector3(box.get_center().x,box.position.y+.015,box.get_center().z)
			var support := space.intersect_ray(PhysicsRayQueryParameters3D.create(foot,foot-Vector3.UP*.035,1))
			check(not support.is_empty(),"Unsupported "+item.asset_id)
	var views := {
		"clue_k3_projector_reel":Vector3(-.12,1.58,-3.45),
		"clue_k3_false_transfer":Vector3(-.62,1.58,-3.45),
		"clue_k3_copper_coil":Vector3(3.5,1.58,-3.85),
		"clue_k3_payphone_slip":Vector3(-3.24,1.58,.41),
		"clue_k3_burned_badge":Vector3(-2.96,3.46,6.29),
		"clue_k3_relay_tape":Vector3(4.1,1.58,.43)
	}
	for target in views:
		var body: Interactable = world.interactables[target]
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(views[target],body.global_position,3))
		check(hit.get("collider")==body,"Blocked evidence "+target)
	for point in [Vector3(-3,0,2.52),Vector3(-4,0,-1.6),Vector3(0,0,-2),Vector3(3.8,0,-2)]:
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*.1,point-Vector3.UP*.2,1))
		check(not floor_hit.is_empty() and absf(floor_hit.position.y)<.002,"Floor gap at "+str(point))
	var capsule := CapsuleShape3D.new()
	capsule.radius = .30
	capsule.height = FPSController.STAND_CAPSULE_H
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1
	query.transform.origin = world.get_spawn_position()+Vector3.UP*.86
	check(space.intersect_shape(query).is_empty(),"Spawn intersects furniture")
	var centers := {"door_relay_ctrl":Vector3(1.65,1,0),"door_stairwell":Vector3(-1.65,1,0),"door_archive_vault":Vector3(0,1,-1.9),"door_transmitter":Vector3(3.8,1,-1.9)}
	for opened in [false,true,false]:
		for id in centers:
			world.interactables[id].set_open_visual(opened)
		if opened:
			for frame in 8:
				await physics_frame
			for id in centers:
				var wheels: Array = world.interactables[id].handles
				check(wheels.size()==1 and absf(wheels[0].rotation.z)>.15,"Handwheel disconnected "+id)
		for tick in 110:
			if centers.keys().all(func(id: String) -> bool: return world.interactables[id].travel == float(opened)):
				break
			await physics_frame
		await physics_frame
		for id in centers:
			var door: Interactable = world.interactables[id]
			if door.blocked:
				for obstruction in space.intersect_shape(door._probe):
					print(id," collision ",obstruction.collider.get_path())
			check(door.travel==float(opened),"Blocked "+id+" at "+str(door.travel))
			var normal := Vector3.RIGHT if centers[id].z==0 else Vector3.BACK
			if opened:
				for step in range(-4,5):
					query.transform.origin = centers[id]+normal*(.12*step)-Vector3.UP*.12
					check(space.intersect_shape(query).is_empty(),"Capsule obstructed "+id+" "+str(step))
			for offset in [-.28,0,.28]:
				var point: Vector3 = centers[id]+normal.cross(Vector3.UP)*offset
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point-normal*.38,point+normal*.38,1))
				check(hit.is_empty() if opened else hit.get("collider")==door,"Passage "+id+" "+str(opened))
	world.queue_free()
	await process_frame
	print("Relay failures: ",errors)
	quit(int(errors>0))
