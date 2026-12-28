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
	root.get_texture().get_image().save_png("user://ward_"+id+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_02_karasu")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hud.hide()
	var actor := game.player
	actor.set_physics_process(false)
	var world: KarasuWard4 = game.apartment
	actor.camera.fov = 70
	actor.flashlight_on = true
	await physics_frame
	var clock := world.find_child("WardClock",true,false) as AssetSlot
	if clock.loaded_real_asset:
		var dial := preload("res://scripts/world/stopped_dials.gd")
		for i in 2:
			var hand := clock.find_child(dial.CLOCKS["bedroom.nightstand.alarm"][i],true,false)
			check(absf(rad_to_deg(dial.direction(clock,hand))-dial.READING[i])<.1,"Ward clock reading")
	var drawer: Interactable = world.interactables.drawer_desk
	var ledger: Interactable = world.interactables.clue_k2_inventory_ledger
	var panel := drawer.get_child(0) as CollisionShape3D
	actor.position = Vector3(.825,0,-4.13)
	actor.camera.look_at(panel.global_position)
	actor._sample_beam(1.)
	actor._write_beam()
	await physics_frame
	print("Drawer front ",panel.global_position," ledger ",ledger.global_position," camera ",actor.camera.global_position)
	check(actor._pick_contact()==drawer,"Drawer handle not accessible")
	await frame("closed")
	check(ledger.collision_layer==0,"Ledger exposed early")
	drawer.interact()
	for step in 90:
		if drawer.travel==1.:
			break
		await physics_frame
	check(drawer.travel==1.,"Rail blocked")
	actor.camera.look_at(ledger.global_position)
	actor._sample_beam(1.)
	actor._write_beam()
	await physics_frame
	print("Open ",drawer.travel," ledger ",ledger.global_position," pick ",actor._pick_contact())
	await frame("open")
	check(actor._pick_contact()==ledger,"Ledger not selectable")
	if actor._pick_contact()==ledger:
		actor.current_interactable = ledger
		actor.try_interact()
		var reader := game.get_meta("document_reader") as DocumentReaderOverlay
		check(reader.visible and reader.active_clue_id==reader.LEDGER,"No ledger")
		reader.close_document()
	drawer.interact()
	for step in 90:
		if drawer.travel==0.:
			break
		await physics_frame
	check(ledger.collision_layer==0 and drawer.travel==0.,"Ledger remained exposed")
	for player in world.ambient_players:
		player.stop()
	await create_timer(.15).timeout
	game.free()
	await process_frame
	print("Cabinet failures: ", errors)
	quit(int(errors>0))
