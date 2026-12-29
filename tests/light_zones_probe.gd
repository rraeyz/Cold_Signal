extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(valid: bool, reason: String) -> void:
	if not valid:
		failures += 1
		push_error(reason)


func sample(tag: String) -> float:
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	frame.save_png("user://light_"+tag+".png")
	var value := 0.
	for y in 20:
		for x in 20:
			value += frame.get_pixel(int(frame.get_width()*(.4+x*.01)),int(frame.get_height()*(.4+y*.01))).get_luminance()
	return value/400.


func _run() -> void:
	var gs := root.get_node("GameSession")
	for relay in [true,false]:
		gs.start_case_by_id("case_03_relay" if relay else "case_02_karasu")
		var world: Node3D = load(gs.get_active_world_scene_path()).instantiate()
		root.add_child(world)
		var camera := Camera3D.new()
		world.add_child(camera)
		camera.current = true
		await physics_frame
		await physics_frame
		var manager := world.find_child("DynamicShadowManager",true,false) as DynamicShadowManager
		var source: String = "relay_control" if relay else "observation_ward"
		var floor_name := "Floor_Generator" if relay else "Floor_Intake"
		var near_floor: MeshInstance3D = world.find_child(floor_name,true,false).get_child(0)
		var far_floor: MeshInstance3D = world.find_child("Floor_RelayControl" if relay else "Floor_Obs",true,false).get_child(0)
		var other: Light3D
		world._on_power_changed(true)
		for lamp: Light3D in world._powered_lights:
			if lamp.get_meta("source_room")==source:
				other=lamp
		var door: Interactable = world.interactables["door_relay_ctrl" if relay else "door_obs"]
		var eye := Vector3(.86,1.54,-1.01)
		camera.look_at_from_position(eye,Vector3(1,0,-.62))
		check(manager.priority_at.call(eye,other)==2,"Closed partition")
		door.set_open_visual(true,true)
		check(manager.priority_at.call(eye,other)==1,"Open portal")
		door.set_open_visual(false,true)
		for limit in [1,3,1]:
			manager.set_budget(limit)
			manager.update_shadows_now(.6)
			check(manager.get_active_shadow_count()<=limit,"Exceeded shadow budget")
			for lamp: Light3D in manager._candidates:
				var key := "original_receivers" if lamp.shadow_enabled else "local_receivers"
				check(lamp.light_cull_mask==lamp.get_meta(key),"Stale mask "+lamp.name)
		manager.set_process(false)
		manager._set_shadow(other,false)
		check(not (other.light_cull_mask & near_floor.layers) and (other.light_cull_mask & far_floor.layers)!=0,"Floor spill "+source)
		check((other.light_cull_mask & 1)==0 and (near_floor.layers & 1)==1,"Camera mask")
		if not relay:
			check(world.get_room_id_at(Vector3(-1.95,1,-4.2))=="physician_office","West office misclassified")
		if DisplayServer.get_name()!="headless":
			world.set_process(false)
			for lamp: Light3D in world.find_children("*","Light3D",true,false):
				lamp.visible = false
			other.light_energy = 12
			other.omni_range = 8
			other.position = Vector3(2.18,1.55,-.82)
			var baseline := await sample(source+"_dark")
			other.visible = true
			var local := await sample(source+"_local")
			other.light_cull_mask = other.get_meta("original_receivers")
			var leak := await sample(source+"_leak")
			print(source," base ",baseline," isolated ",local," unmasked ",leak)
			check(absf(local-baseline)<.02 and leak-local>.04,"Unmasked reference or isolation failed")
		world.queue_free()
		await process_frame
	print("Lighting failures: ",failures)
	quit(int(failures>0))
