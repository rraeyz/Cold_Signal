extends SceneTree
## Run with the shipped GLBs, with or without optional Poly Haven packs.
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		print("FAIL ",message)
		failures += 1


func run() -> void:
	var session := root.get_node("GameSession")
	for pair in [["case_00_tutorial",BureauTraining,"uv"],["case_02_karasu",KarasuWard4,"b4"],
			["case_03_relay",KarasuRelay,"b17"],["case_complex_karasu",KarasuComplex,"ks78"]]:
		session.start_case_by_id(pair[0])
		var world: Node3D = pair[1].new()
		root.add_child(world)
		var actor := FPSController.new()
		world.add_child(actor)
		actor.set_physics_process(false)
		await physics_frame
		await physics_frame
		var rooms := world.find_child("OccupiedRooms",true,false)
		var code: String = pair[2]
		var switch = rooms.find_child("Supply_"+code,true,false)
		actor.global_position = switch.to_global(Vector3(0,-1.028,1.03))
		actor.camera.look_at(switch.global_position)
		actor.ui_locked = false
		actor.current_interactable = actor._pick_contact()
		check(actor.current_interactable==switch,code+" reach")
		check(not switch.plate.visible,code+" concealed")
		var count: int = session.case_state.board_notes.size()
		switch.handling.emit(.53)
		check(absf(switch.wheel.rotation.z)>1. and switch.lamp.light_energy>.6,code+" movement")
		switch.handling.emit(0.)
		check(absf(switch.wheel.rotation.z)<.01 and session.case_state.board_notes.size()==count,code+" cancel")
		actor.try_interact()
		check(switch.plate.visible and switch.lamp.light_energy>2.,code+" revealed")
		actor.try_interact()
		check(session.case_state.board_notes.size()==count+1,code+" one entry")
		var copy := CaseState.new(session.case_state.case_data)
		check(copy.deserialize(JSON.parse_string(JSON.stringify(session.case_state.serialize()))) and copy.board_cards.has("note:"+code),code+" save")
		actor.free()
		await physics_frame
		# Offline fallback boxes are generic guides, without measured bounds.
		if ResourceLoader.exists(AssetSlot.model_path("metal_toolbox")):
			check_clearance(rooms)
		world.free()
		await process_frame
	session.start_case_by_id("case_01_4b")
	var apt := preload("res://scenes/world/apartment_4b.tscn").instantiate()
	root.add_child(apt)
	var visitor := FPSController.new()
	apt.add_child(visitor)
	visitor.set_physics_process(false)
	await physics_frame
	await physics_frame
	var letter = apt.find_child("UnclaimedMail",true,false)
	visitor.global_position = Vector3(-1.04,.012,3.61)
	visitor.camera.look_at(letter.global_position)
	visitor.ui_locked = false
	visitor.current_interactable = visitor._pick_contact()
	check(visitor.current_interactable==letter,"4B mail focus")
	var folded: Transform3D = letter.envelope.transform
	letter.handling.emit(.7)
	check(not letter.envelope.transform.is_equal_approx(folded),"paper travel")
	letter.handling.emit(0.)
	check(letter.envelope.transform.is_equal_approx(folded),"paper return")
	visitor.try_interact()
	check(session.case_state.board_cards.has("note:unclaimed_4b"),"Mert's letter")
	apt.free()
	await process_frame
	# Let the audio mixer release the final switch sample before tree shutdown.
	await create_timer(.8).timeout
	print("Room fitting failures: ",failures)
	quit(failures)


func check_clearance(rooms: Node3D) -> void:
	var space := rooms.get_world_3d().direct_space_state
	for shape: CollisionShape3D in rooms.find_children("*","CollisionShape3D",true,false):
		var body := shape.get_parent() as StaticBody3D
		if not body or body.collision_layer & 1 == 0 or not shape.shape is BoxShape3D:
			continue
		var box := BoxShape3D.new()
		# Ignore feet on the floor and trim under 4 cm at the wall.
		box.size = (shape.shape.size-Vector3.ONE*.08).max(Vector3.ONE*.01)
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = box
		query.transform = shape.global_transform
		query.collision_mask = 1
		query.exclude = [body.get_rid()]
		for hit in space.intersect_shape(query):
			var other: Node = hit.collider
			check(false,"%s at %s intersects %s at %s"%[body.get_parent().name,shape.global_position,other.get_path(),other.global_position])
