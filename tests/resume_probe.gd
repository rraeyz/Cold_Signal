extends SceneTree
## Run via tools/test_resume.sh, never against a player's save directory.

var errors := 0

func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		push_error(what)


func write_text(path: String, content: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(content)
	f.close()


func _run() -> void:
	if not OS.get_user_data_dir().begins_with("/tmp/cold-resume."):
		push_error("Use tools/test_resume.sh for an isolated profile")
		quit(2)
		return
	var gs := root.get_node("GameSession")
	var sm := root.get_node("SaveManager")
	var id := "case_01_4b"
	var path: String = sm.get_save_path_for_case(id)
	gs.start_case_by_id(id)
	var original: CaseState = gs.case_state
	check(not gs.continue_case_by_id(id), "Missing save started new case")
	check(gs.case_state == original, "Missing save replaced live session")
	original.player_pos = [0.0, 0.0, -2.85]
	original.player_yaw = 0.75
	original.player_pitch = -0.37
	original.player_crouched = true
	original.apply_action({"type":"add_note", "text":"KS-78"})
	var payload := original.serialize()
	for bad in ["{", "{}", JSON.stringify(merged(payload, {"version":999})),
			JSON.stringify(merged(payload, {"case_id":"case_03_relay"})),
			JSON.stringify(merged(payload, {"player_pos":[1,2]}))]:
		write_text(path, bad)
		check(not gs.continue_case_by_id(id), "Invalid save accepted")
		check(gs.case_state == original, "Invalid save replaced live session")
		check(FileAccess.get_file_as_string(path) == bad, "Load modified file")
	write_text(path + ".bak", "{")
	write_text(path, "{")
	var menu := load("res://scenes/ui/main_menu.tscn").instantiate() as MainMenu
	root.add_child(menu)
	menu._on_continue_case()
	check(menu._slots.is_open and menu._loading_screen == null, "Broken save should open picker")
	check(gs.load_error == "corrupt", "Two corrupt files")
	menu.free()
	write_text(path + ".bak", JSON.stringify(payload))
	write_text(path, "{")
	check(gs.continue_case_by_id(id), "Backup recovery")
	var scene := load("res://scenes/game/case_4b_main.tscn") as PackedScene
	var game := scene.instantiate()
	root.add_child(game)
	check(game.player.global_position.distance_to(Vector3(0, 0, -2.85)) < 0.01, "Spawn overrode saved position")
	check(absf(game.player.rotation.y - 0.75) < 0.001, "Saved yaw")
	check(absf(game.player.head.rotation.x + 0.37) < 0.001 and game.player.is_crouching, "Saved pitch and stance")
	game.player.global_position = Vector3(0.16, 0, -2.65)
	check(gs.save_current_case(), "Save after recovery")
	var copy: CaseState = sm.load_state(gs.case_data, path)
	check(absf(copy.player_pos[0] - 0.16) < 0.001, "Snapshot before next physics tick")
	check(FileAccess.get_file_as_string(path + ".bak") == JSON.stringify(payload), "Lost valid backup")
	var pause := game.pause_menu as PauseMenu
	pause.open_pause()
	pause._slots_btn.pressed.emit()
	check(pause._slots.is_open, "Pause menu exposes manual saves")
	pause._slots._save(2)
	pause.toggle_pause()
	check(pause.visible and not pause._slots.is_open, "Back to pause menu")
	game.free()
	check(gs.continue_case_by_id(id, 2), "Manual slot")
	check(gs.start_reason == gs.StartReason.MANUAL_SLOT, "Manual source")
	game = scene.instantiate()
	root.add_child(game)
	check(absf(game.player.global_position.x - 0.16) < 0.001, "Manual position")
	check(gs.case_state.board_notes.size() == 1, "Manual slot notes")
	await physics_frame
	await physics_frame
	check(game.player.recovery_info.is_empty(), "Unobstructed pose displaced")
	game.player.global_position = Vector3(4.55, 0, -5.03)
	check(gs.save_current_case(), "Obstructed fixture")
	game.free()
	check(gs.continue_case_by_id(id), "Load obstructed pose")
	game = scene.instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	check(game.player.recovery_info.get("reason") == "blocked", "Missing recovery diagnostic")
	check(game.player.room_id == "bedroom" and game.player.global_position.x < 4.4, "Same room marker")
	check(game.apartment.get_room_id_at(Vector3(-1.8, 0, -4)) == "study", "Study mislabeled")
	check(game.apartment.get_room_id_at(Vector3(10, 0, 10)) == "unknown", "Outside bounds")
	check(game.apartment.get_room_id_at(Vector3(0, 0, 2.19), "landing") == "landing", "Doorway jitter")
	var outside: Dictionary = game.apartment.recover_position(Vector3(20, 0, 20), 0.30, 1.72)
	check(outside.get("reason") == "outside" and outside.get("position") == game.apartment.get_spawn_position(), "Outside recovery")
	game.free()
	gs.start_case_by_id(id)
	game = scene.instantiate()
	root.add_child(game)
	check(game.player.global_position.is_equal_approx(game.apartment.get_spawn_position()), "New game spawn")
	var before: float = gs.case_state.tension
	game.player.flashlight_on = false
	gs.advance_investigation(5.0,game.player)
	check(gs.case_state.tension == maxf(0.,before-7.5) and gs.case_state.elapsed_seconds >= 5.0, "Landing safety and time")
	await verify_motion(game, gs, scene, path)
	game.free()
	await process_frame
	# Run the same scene activation as the loading screen, using only this profile.
	gs.start_case_by_id("case_00_tutorial")
	game = scene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	var auto_path: String = sm.get_save_path_for_case("case_00_tutorial")
	check(not sm.has_save(auto_path), "Arrival alone overwrote progress")
	gs.dispatch({"type":"discover_clue","clue_id":"clue_tut_brief"})
	await create_timer(1.2).timeout
	var auto: CaseState = sm.load_state(gs.case_data, auto_path)
	check(auto != null and auto.is_clue_discovered("clue_tut_brief"), "Missed automatic evidence checkpoint")
	gs.dispatch({"type":"add_note","text":"night shift"})
	game.free()
	check(gs.continue_case_by_id("case_00_tutorial") and gs.case_state.board_notes.size() == 1, "Lost pending note on scene exit")
	check(gs.continue_case_by_id(id,2) and gs.case_state.board_notes.size() == 1, "Automatic save changed manual slot")
	print("Resume probe: %d failures" % errors)
	quit(int(errors > 0))


func merged(data: Dictionary, overrides: Dictionary) -> Dictionary:
	return data.merged(overrides, true)


func verify_motion(game: Node, gs: Node, scene: PackedScene, path: String) -> void:
	var door: Interactable = game.apartment.interactables.door_entry_4b
	var drawer: Interactable = game.apartment.interactables.drawer_commode
	door.interact({"peek_mode":true})
	for frame in 65:
		await physics_frame
	drawer.interact()
	for frame in 13:
		await physics_frame
	var peek := door.travel
	var partial := drawer.travel
	var receipt: Interactable = game.apartment.interactables.clue_receipt
	var pos := receipt.global_position
	check(absf(peek * door.open_angle_deg + 20) < 0.01, "Signed peek fixture")
	check(partial > 0.0 and partial < 0.55, "Partial drawer fixture")
	check(gs.save_current_case(), "Store partial mechanisms")
	root.remove_child(game)
	check(gs.continue_case_by_id("case_01_4b"), "Reload mechanisms")
	var resumed := scene.instantiate()
	root.add_child(resumed)
	door = resumed.apartment.interactables.door_entry_4b
	drawer = resumed.apartment.interactables.drawer_commode
	receipt = resumed.apartment.interactables.clue_receipt
	check(absf(door.travel - peek) < 0.001, "Peek persisted")
	check(absf(drawer.travel - partial) < 0.001, "Drawer fraction persisted")
	check(receipt.global_position.distance_to(pos) < 0.001 and receipt.collision_layer == 0, "Receipt before threshold")
	door.interact()
	for frame in 85:
		await physics_frame
	check(door.travel == 1.0 and drawer.travel == 1.0, "Resume guarded travel to target")
	check(receipt.collision_layer == 2, "Receipt exposed after resume")
	resumed.free()
	var old: Dictionary = gs.case_state.serialize()
	old.version = 1
	old.erase("mechanisms")
	old.doors = {"door_entry_4b":true}
	old.drawers = {"drawer_commode":false}
	old.board_notes = [{"id":"old", "text":"1978"}]
	write_text(path, JSON.stringify(old))
	check(gs.continue_case_by_id("case_01_4b"), "Load version 1")
	var converted: Dictionary = gs.case_state.serialize()
	check(converted.version == 2 and converted.mechanisms.door_entry_4b.progress == 1.0, "Upgrade door v1")
	check(converted.version == 2 and converted.mechanisms.drawer_commode.progress == 0.0, "Upgrade drawer v1")
	check(converted.board_notes == old.board_notes, "Keep existing notes")
