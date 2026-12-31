extends SceneTree

var errors := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		print("FAIL ",label)


func run() -> void:
	var gs := root.get_node("GameSession")
	for pair in [["case_00_tutorial",BureauTraining],["case_02_karasu",KarasuWard4],["case_03_relay",KarasuRelay],["case_complex_karasu",KarasuComplex]]:
		gs.start_case_by_id(pair[0])
		var world = pair[1].new()
		root.add_child(world)
		var actor := FPSController.new()
		world.add_child(actor)
		actor.set_physics_process(false)
		await physics_frame
		await physics_frame
		for id in Interactable.INSTRUMENTS:
			if world.interactables.has(id):
				var item: Interactable = world.interactables[id]
				check(item.hold_seconds()==0. and not item.instrument_hint().is_empty(),id+" missing direction")
				check(not item.interact().ok and not gs.case_state.is_clue_discovered(id),id+" bare hand bypass")
		if world is BureauTraining:
			actor.global_position = Vector3(1.5,0,-1.1)
			actor.flashlight_on = true
			actor.uv_mode = true
			actor._apply_flashlight_visuals()
			actor.flashlight.look_at(Vector3(1.5,1.25,-2.38))
			actor._update_uv_surfaces(1.)
			check(gs.case_state.get_clue_badges("clue_tut_uv").has("uv"),"UV calibration")
			actor.global_position = Vector3(1.5,0,-4.6)
			actor.select_tool(FPSController.TOOL_EMF)
			actor._update_emf_meter(1.)
			check(gs.case_state.get_clue_badges("clue_tut_emf").has("emf"),"EMF calibration")
			actor.global_position = Vector3(0,0,-4.3)
			actor.camera.look_at(Vector3(0,1.45,-6.12))
			actor.select_tool(FPSController.TOOL_CAMERA)
			actor.capture_photo()
			check(gs.case_state.get_clue_badges("clue_tut_camera").has("photo"),"Mirror exposure")
		else:
			var prop: Node3D
			var target: Interactable
			if world is KarasuWard4:
				target = world.interactables.clue_k2_evac_order
				prop = world._order
			elif world is KarasuRelay:
				target = world.interactables[CaseState.SLIP]
				prop = world.find_child("Counterfoil",true,false).get_node("PaperFeed")
			else:
				actor.global_position = Vector3(3.1,.012,-5.2)
				var hit := actor.move_and_collide(Vector3(0,0,-1.6))
				check(hit!=null and hit.get_collider()==world.interactables.door_isolation,"Locked isolation gate")
				world.interactables.drawer_duty.set_open_visual(true,true)
				check(gs.dispatch({"type":"take_duty_key"}).ok,"Retrieve key after opening")
				check(gs.dispatch({"type":"set_door_open","door_id":"door_isolation","open":true}).ok,"Use key")
				await create_timer(1.6).timeout
				actor.global_position = Vector3(3.1,.012,-5.2)
				check(actor.move_and_collide(Vector3(0,0,-1.6))==null,"Unlocked isolation entrance blocked")
				target = world.interactables.clue_cx_keycard_log
				prop = target.get_node("AccessRecord")
			var start := prop.transform
			actor.current_interactable = target
			actor._requested_contact = target
			actor._hold_time = target.hold_seconds()
			actor._advance_contact(.29,true)
			check(not prop.transform.is_equal_approx(start),target.target_id+" no travel")
			actor._advance_contact(.02,false)
			check(prop.transform.is_equal_approx(start) and not gs.case_state.is_clue_discovered(target.target_id),target.target_id+" cancellation")
		world.free()
		await process_frame
	await create_timer(.45).timeout
	print("Handling failures: ",errors)
	quit(int(errors > 0))
