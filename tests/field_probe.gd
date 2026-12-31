extends SceneTree
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, why: String) -> void:
	if not ok:
		errors += 1
		push_error(why)


func _run() -> void:
	var gs := root.get_node("GameSession")
	root.get_node("I18n").set_locale("tr")
	gs.start_case_by_id("case_00_tutorial")
	var player := FPSController.new()
	root.add_child(player)
	player.set_physics_process(false)
	var hud := InvestigationHUD.new()
	root.add_child(hud)
	hud.bind_player(player)
	var item := Interactable.new()
	item.kind = "clue"
	item.target_id = "clue_tut_brief"
	var hit := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE*.2
	hit.shape = box
	item.add_child(hit)
	root.add_child(item)
	var pos := player.camera.global_position - player.camera.global_basis.z
	item.position = pos
	await physics_frame
	await physics_frame
	player._update_interaction_hover()
	var press := InputEventKey.new()
	press.keycode = KEY_E
	press.physical_keycode = KEY_E
	press.pressed = true
	check(player.current_interactable == item and "basılı" in item.get_prompt_text(), "Missing hold prompt")
	for cancel in ["release","menu","look","complete"]:
		player._unhandled_input(press)
		player._advance_contact(.25,true)
		check(hud._progress > 0. and not gs.case_state.is_clue_discovered(item.target_id), "Early evidence")
		match cancel:
			"release":
				player._advance_contact(.1,false)
			"menu":
				player.set_ui_locked(true)
				player.set_ui_locked(false)
			"look":
				item.position.x += 3.
				await physics_frame
				player._update_interaction_hover()
				player._advance_contact(.1,true)
				item.position = pos
				await physics_frame
				player._update_interaction_hover()
			"complete":
				player._advance_contact(.32,true)
		check(hud._progress == 0., "Progress left behind after " + cancel)
		check(gs.case_state.is_clue_discovered(item.target_id) == (cancel=="complete"), "Bad result " + cancel)
	check(item.hold_seconds() == 0., "Already collected")
	hud.free()
	item.free()
	player.free()
	for pair in [["case_02_karasu",KarasuWard4],["case_00_tutorial",BureauTraining],["case_03_relay",KarasuRelay],["case_complex_karasu",KarasuComplex]]:
		gs.start_case_by_id(pair[0])
		var world: Node3D = pair[1].new()
		root.add_child(world)
		var stations := world.find_child("FieldStations",true,false) as FieldStations
		check(stations != null and not stations._plates.is_empty(), "No wayfinding")
		for slot: AssetSlot in world.asset_slots:
			if not slot.loaded_real_asset or not slot.asset_id.begins_with("steel_frame_shelves_"):
				continue
			var bounds := slot.transform * AssetSlot.model_bounds(slot._content_root)
			check(bounds.end.y < 2.5 and absf(bounds.position.y) < .01, "Steel shelf misses floor or cuts ceiling")
			if pair[0] == "case_02_karasu":
				check(bounds.position.x > 2.34 and bounds.end.x < 6.16 and bounds.position.z > -6.16, "Archive shelf crosses wall")
			elif pair[0] == "case_00_tutorial":
				check(bounds.position.x > -3.42 and bounds.end.x < 3.42 and bounds.position.z > -2.42, "Training shelf crosses wall")
		if pair[0] == "case_03_relay" and ResourceLoader.exists(AssetSlot.model_path("ceiling_fan")):
			check(stations._blades.size() == 1 and stations._spools.size() == 2,"Motor meshes not attached")
		world.free()
		await process_frame
	print("Field failures: ",errors)
	quit(int(errors > 0))
