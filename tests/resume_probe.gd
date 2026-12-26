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
	game.free()
	gs.start_case_by_id(id)
	game = scene.instantiate()
	root.add_child(game)
	check(game.player.global_position.is_equal_approx(game.apartment.get_spawn_position()), "New game spawn")
	game.free()
	await process_frame
	print("Resume probe: %d failures" % errors)
	quit(int(errors > 0))


func merged(data: Dictionary, overrides: Dictionary) -> Dictionary:
	return data.merged(overrides, true)
