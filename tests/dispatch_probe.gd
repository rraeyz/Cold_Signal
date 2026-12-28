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
	var reader: DocumentReaderOverlay = game.get_meta("document_reader")
	var items: Dictionary = game.apartment.interactables
	var st: CaseState = gs.case_state
	await physics_frame
	await physics_frame
	var a: Interactable = items.dispatch_tank
	var b: Interactable = items.dispatch_adjacent
	actor.camera.fov = 64
	actor.position = Vector3(4.65,0,-.29)
	actor.camera.look_at(b.global_position)
	check(actor._pick_contact()==b and not b.interact().ok,"Dispatch without a trace")
	check(st.discovered_clues.is_empty(),"Map gave away the slip")
	actor.position = Vector3(-3.31,0,.71)
	actor.camera.look_at(Vector3(-4.15,1.46,.65))
	await frame("printer")
	var slip: Interactable = items[CaseState.SLIP]
	actor.camera.look_at(slip.global_position)
	actor.current_interactable = slip
	check(actor.try_interact().ok and reader.visible,"Slip unreachable")
	reader.close_document()
	actor.position = Vector3(4.65,0,-.29)
	actor.camera.look_at(b.global_position)
	actor.current_interactable = b
	check(actor.try_interact().ok and reader.visible and reader.click_hotspot("B-17"),"Resume slip at wall")
	reader.close_document()
	actor.camera.look_at(a.global_position)
	actor.current_interactable = a
	check(not actor.try_interact().ok and st.rescue=="unresolved","Wrong stair accepted")
	actor.camera.look_at(b.global_position)
	actor.current_interactable = b
	check(actor.try_interact().ok and st.rescue=="team_sent","Physical call failed")
	var request := st.dispatch_request_id
	actor.camera.look_at(Vector3(5.9,1.50,-.29))
	game.hud.hide()
	await frame("routes")
	check(b.get("lamp").emission_energy_multiplier>0 and a.get("lamp").emission_energy_multiplier==0,"Route lamps")
	check(gs.dispatch({"type":"dispatch_team","entrance":"adjacent"}).request_id==request,"Duplicate dispatch")
	b.interact()
	await create_timer(3.4).timeout
	check(st.rescue=="confirmed" and st.dispatch_request_id==request,"Lost reply")
	game.queue_free()
	await process_frame
	print("Dispatch failures: ",errors)
	quit(int(errors>0))
