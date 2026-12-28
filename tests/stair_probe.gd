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
	actor.position = Vector3(-3,.02,1.65)
	actor.camera.fov = 72
	await physics_frame
	await physics_frame
	actor.camera.look_at(Vector3(-3,2.53,6.6))
	await frame("flight")
	if DisplayServer.get_name()=="headless":
		await climb(actor,true)
		check(actor.position.z>6.15 and absf(actor.position.y-1.87)<.02,"Landing missed "+str(actor.position))
	else:
		actor.position = Vector3(-3,1.87,6.31)
	var item: Interactable = game.apartment.interactables.clue_k3_burned_badge
	actor.camera.look_at(item.global_position)
	check(actor._pick_contact()==item,"Badge blocked")
	await frame("pass")
	actor.current_interactable = item
	check(actor.try_interact().ok and game.inspect_overlay.is_open,"Could not inspect pass")
	await frame("pass_detail")
	game.inspect_overlay.close_overlay()
	game.inspect_overlay.open_for_clue("clue_k3_copper_coil")
	await frame("resonator")
	game.inspect_overlay.close_overlay()
	actor.camera.look_at(Vector3(-3,0,1.34))
	game.hud.hide()
	await frame("descent")
	if DisplayServer.get_name()=="headless":
		await climb(actor,false)
		check(actor.position.z<2.4 and absf(actor.position.y)<.02,"Return blocked "+str(actor.position))
	game.queue_free()
	await process_frame
	print("Stair failures: ",errors)
	quit(int(errors>0))


func climb(actor: FPSController, up: bool) -> void:
	var action := "move_back" if up else "move_forward"
	Input.action_press(action)
	var air := 0
	for i in 300:
		await physics_frame
		actor._process_movement(1./60.)
		if i==100:
			check(actor.detect_floor_surface()=="metal","Stair footfall material")
		if not actor.is_on_floor():
			air += 1
		if (up and actor.position.z>6.24) or (not up and actor.position.z<2.13):
			break
	Input.action_release(action)
	print("Stair ",up," ",actor.position," air frames ",air)
	check(air<=5,"Lost contact on ramp")
