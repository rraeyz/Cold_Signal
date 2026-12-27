extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.get_node("GameSession").start_case_by_id("case_01_4b")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hud.hide()
	var actor := game.player
	actor.set_physics_process(false)
	actor.camera.fov = 78
	actor.position = Vector3(-1.82,0,-1.65)
	await physics_frame
	await physics_frame
	var cabin := game.apartment.get_node("GeneratedApartment/Rooms/bathroom/FixedProps/Shower") as StaticBody3D
	var space := actor.get_world_3d().direct_space_state
	var failed := false
	for x in [-2.92, -2.46, -2.01]:
		var ray := PhysicsRayQueryParameters3D.create(Vector3(x,1.3,-.84),Vector3(x,1.3,.52),1)
		var hit := space.intersect_ray(ray)
		if hit.get("collider") != cabin or absf(hit.position.z+.20) > .01:
			push_error("Shower collision does not match the front of the tray")
			failed = true
	for panel in ["Left","Right","East","West"]:
		var pane := cabin.get_node(panel) as MeshInstance3D
		if not pane.get_active_material(0) is ShaderMaterial:
			push_error("Missing glass material on " + panel)
			failed = true
	var paper: Interactable = game.apartment.interactables["clue_burnt_clipping"]
	actor.position = Vector3(-2.52,0,-1.14)
	actor.camera.look_at(paper.global_position)
	if actor._pick_contact() != paper:
		push_error("Cannot target the clipping from the basin")
		failed = true
	actor.position = Vector3(-1.82,0,-1.65)
	for view in ["bath","shower","clipping"]:
		if DisplayServer.get_name() == "headless":
			break
		actor.camera.look_at(Vector3(-3.32,1.25,-.62) if view == "bath" else Vector3(-2.57,1.06,.05))
		if view == "clipping":
			actor.position = Vector3(-2.68,0,-1.14)
			actor.head.position.y = 1.6
			actor.camera.fov = 44
			actor.camera.look_at(paper.global_position)
		actor._sample_beam(1.)
		actor._write_beam()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://"+view+".png")
	game.free()
	await process_frame
	print("Shower probe passed: ", not failed)
	quit(int(failed))
