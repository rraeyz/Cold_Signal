extends SceneTree

var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _initialize() -> void:
	call_deferred("_run")


func shot(key: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://supply_" + key + ".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var st: CaseState = gs.case_state
	var world: Apartment4B = load("res://scenes/world/apartment_4b.tscn").instantiate()
	root.add_child(world)
	for id in ["study.desk.police_file", "study.desk.notebook"]:
		var slot: AssetSlot = world.placements[id]
		if slot.loaded_real_asset:
			var box := slot.transform * AssetSlot.model_bounds(slot._content_root)
			print(id, " ", box)
			check(box.size.x < .31 and box.size.z < .36 and box.end.z < .4, "Unfiltered paper variants")
	var player := FPSController.new()
	root.add_child(player)
	player.set_physics_process(false)
	player.position = Vector3(.43, 0, -3.7)
	var target: Interactable = world.interactables.radio_plug
	var speaker: AudioStreamPlayer3D = world.occluded_players.sfx_radio_1047
	player.camera.look_at(target.global_position)
	await physics_frame
	await physics_frame
	check(player._pick_contact() == target, "Cannot reach plug from right side of desk")
	var switch := {"type":"set_power_on","on":true}
	gs.dispatch(switch)
	world.set_receiver_dial(1047)
	if world.placements["study.desk.radio"].loaded_real_asset:
		check(world._dial != null and not world._dial.basis.is_equal_approx(world._dial_home), "Dial not linked to imported mesh")
	await process_frame
	await shot("before")
	target.interact()
	if world._dial != null:
		check(world._dial.basis.is_equal_approx(world._dial_home), "Unpowered dial did not return")
	check(st.power_on and not st.radio_test.connected and st.radio_test.elapsed < 0, "Unreviewed unplug started test")
	gs.dispatch({"type":"observe_source","clue_id":"clue_radio_tape","source":"radio_carrier"})
	gs.dispatch({"type":"finish_tuning","clue_id":"clue_radio_tape","source":"radio_transcript","tenths":1047,"held_ms":800})
	world.play_radio_tape_audio()
	if speaker.stream != null:
		check(world._field_copy.playing and not speaker.playing, "Unplugged case played through desk speaker")
	target.interact()
	world.play_radio_tape_audio()
	if speaker.stream != null:
		check(speaker.playing and not world._field_copy.playing, "Mains did not restore local output")
	target.interact()
	check(not speaker.playing and st.radio_test.elapsed == 0, "Disconnect did not silence speaker")
	world.advance_experiment(10, "study", true)
	check(st.radio_test.elapsed == 0, "Time advanced during investigation")
	world.advance_experiment(3.0, "study", false)
	if world._knock.stream != null:
		check(world._knock.playing, "No first knock")
	var resumed := CaseState.new(gs.case_data)
	check(resumed.deserialize(JSON.parse_string(JSON.stringify(st.serialize()))), "Mid-experiment load failed")
	check(resumed.radio_test.advance(6.0,"study",false) == ["knock","knock","bathroom"], "Repeated knock or wrong return room")
	world.advance_experiment(6.0,"bathroom",false)
	check(st.radio_test.origin == "bedroom" and world._echo.global_position.x > 3 and not speaker.playing, "Source did not move away from player")
	if speaker.stream != null:
		check(world._echo.playing, "Missing spatial echo")
	await create_timer(.53).timeout
	await shot("after")
	target.interact()
	target.interact()
	check(st.radio_test.advance(20,"study",false).is_empty(), "Completed event replayed")
	var legacy := st.serialize()
	legacy.erase("radio_test")
	check(resumed.deserialize(legacy) and resumed.radio_test.connected and resumed.radio_test.elapsed < 0, "Old save migration")
	check(not resumed.radio_test.restore({"elapsed":9,"origin":""}), "Accepted inconsistent experiment state")
	player.free()
	world.free()
	# Allow the audio mixer to dispose of active Vorbis playback objects.
	await create_timer(.30).timeout
	print("Supply probe: ", failures, " failures")
	quit(int(failures > 0))
