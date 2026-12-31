extends SceneTree

var errors := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		print("FAIL ",message)


func run() -> void:
	var session := root.get_node("GameSession")
	for pair in [["case_00_tutorial",BureauTraining,[0]],["case_02_karasu",KarasuWard4,[1,0]],
			["case_03_relay",KarasuRelay,[1]],["case_complex_karasu",KarasuComplex,[0,1]]]:
		session.start_case_by_id(pair[0])
		var world: Node3D = pair[1].new()
		root.add_child(world)
		var bay = world.find_child("FieldAnnex",true,false)
		var actor := FPSController.new()
		world.add_child(actor)
		actor.set_physics_process(false)
		await physics_frame
		await physics_frame
		var start: Vector3 = bay.to_global(Vector3(0,.012,.85))
		var end: Vector3 = bay.to_global(Vector3(0,.012,1.16-bay.depth))
		actor.global_position = start
		var hit := actor.move_and_collide(end-start)
		check(hit == null,pair[0]+" entry "+str(hit.get_collider().get_path() if hit else ""))
		for i in 101:
			var p := start.lerp(end,i/100.)
			var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*.25,p-Vector3.UP*.1,1)
			check(not world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),pair[0]+" floor "+str(p))
		actor.global_position = end
		var count: int = session.case_state.board_notes.size()
		for index in [1-pair[2][0]]+pair[2]:
			var card: Node3D = bay.prints[index]
			actor.camera.look_at(card.global_position)
			actor.ui_locked = false
			actor.current_interactable = actor._pick_contact()
			check(actor.current_interactable != null and actor.current_interactable.get_parent()==card,pair[0]+" focus "+str(index))
			if actor.current_interactable == null:
				continue
			if bay.site == "training":
				actor.uv_mode = index == 0
				actor.flashlight_on = true
			actor.try_interact()
			if index == 1-pair[2][0] and not bay.solved:
				check(session.case_state.board_notes.size()==count,pair[0]+" premature note")
			await create_timer(.62).timeout
		check(bay.solved and session.case_state.board_notes.size()==count+1,pair[0]+" note")
		actor.try_interact()
		check(session.case_state.board_notes.size()==count+1,pair[0]+" duplicate note")
		var copy := CaseState.new(session.case_state.case_data)
		check(copy.deserialize(JSON.parse_string(JSON.stringify(session.case_state.serialize()))) and copy.board_cards.has("note:annex_"+bay.site),pair[0]+" saved lead")
		if bay.site == "ward":
			check(bay.witness != null and bay.witness.visible,"Witness waits behind player")
			actor.camera.make_current()
			actor.camera.look_at(bay.witness.global_position)
			await create_timer(1.25).timeout
			check(not bay.witness.visible,"Witness clears exit")
		hit = actor.move_and_collide(start-end)
		check(hit==null,pair[0]+" return")
		world.free()
		await process_frame
	print("Annex failures: ",errors)
	quit(int(errors > 0))
