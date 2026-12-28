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
	gs.start_case_by_id("case_03_relay")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hud.hide()
	var actor := game.player
	actor.set_physics_process(false)
	actor.position = Vector3(5.03,0,-.29)
	var world: KarasuRelay = game.apartment
	var hatch: Interactable = world.interactables.drawer_relay
	var sheet: Interactable = world.interactables.clue_k3_safe_manifest
	var pad: KeypadOverlay = game.get_meta("keypad_overlay")
	actor.camera.fov = 64
	await physics_frame
	await physics_frame
	actor.camera.look_at(sheet.global_position)
	await frame("safe")
	check(actor._pick_contact()==hatch and sheet.collision_layer==0,"Closed contact")
	check(not gs.dispatch({"type":"set_drawer_open","drawer_id":"drawer_relay","open":true}).ok,"Cannot bypass keypad")
	check(not gs.dispatch({"type":"unlock_relay","code":"0314"}).ok,"Wrong code")
	actor.current_interactable = hatch
	actor.try_interact()
	check(pad.is_open and not pad.submit_code("0314") and hatch.is_locked,"Wrong code remains locked")
	await frame("keypad")
	for digit in "1709":
		pad.press_digit(digit)
	check(not pad.is_open and not hatch.is_locked and sheet.collision_layer==0,"Wait for travel")
	check(not gs.dispatch({"type":"discover_clue","clue_id":sheet.target_id}).ok,"Cannot grab through shutter")
	check(gs.case_state.discovered_clues.is_empty(),"Early code gave evidence")
	for i in 55:
		await physics_frame
	check(hatch.travel==1 and actor._pick_contact()==sheet,"Manifest blocked")
	game.hud.hide()
	await frame("manifest")
	actor.current_interactable = sheet
	check(actor.try_interact().ok and gs.case_state.is_clue_discovered(sheet.target_id),"Take manifest")
	hatch.interact()
	for i in 55:
		await physics_frame
	var restored := CaseState.new(gs.case_data)
	check(restored.deserialize(JSON.parse_string(JSON.stringify(gs.case_state.serialize()))) and restored.relay_unlocked() and not restored.is_drawer_open("drawer_relay"),"Save closed unlocked hatch")
	check(hatch.travel==0 and sheet.collision_layer==0,"Hidden when closed")
	game.queue_free()
	await process_frame
	print("Safe failures: ",errors)
	quit(int(errors>0))
