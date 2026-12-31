extends SceneTree
const Art := preload("res://scripts/ui/dossier_art.gd")
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, reason: String) -> void:
	if not ok:
		push_error(reason)
		errors += 1


func shot(tag: String) -> void:
	if DisplayServer.get_name() != "headless":
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://dossier_" + tag + ".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.settings.first_run_complete = true
	root.get_node("I18n").set_locale("tr")
	for id in Art.PEOPLE + Art.OUTCOMES + ObjectiveRules.CASES:
		check(Art.texture(id) != null, "Missing print " + id)
	check(Art.texture("director_nermin") == Art.texture("suspect_nermin_arslan"), "Director alias")
	check(Art.texture("complex_orhan_kaya") != Art.texture("orhan_alkan"), "Doctors confused")
	var menu := MainMenu.new()
	root.add_child(menu)
	menu._cases_drawer.show()
	menu.select_case("case_01_4b")
	menu._case_02_btn.focus_entered.emit()
	check(menu._location.texture == Art.texture("case_02_karasu") and gs.active_case_id == "case_01_4b", "Preview changed selection")
	menu._case_02_btn.pressed.emit()
	check(gs.active_case_id == "case_02_karasu", "Wrong case selected")
	await shot("menu")
	menu.free()
	for cid in ObjectiveRules.CASES:
		gs.start_case_by_id(cid)
		var board := EvidenceBoardUI.new()
		root.add_child(board)
		board.open_board()
		board._tab_container.current_tab = 1
		await process_frame
		var box := board._suspects_box
		check((box.find_child("Print_mert", true, false) != null) == (cid == "case_01_4b"), "Missing person in wrong file")
		for person in gs.case_data.suspects:
			var pic := box.find_child("Print_" + person.id, true, false) as TextureRect
			if person.id == "suspect_training_dummy":
				check(pic == null or not pic.visible, "Training dummy used a real portrait")
				continue
			check(pic != null and pic.visible and pic.texture == Art.texture(person.id), "Police file " + person.id)
		await shot("board_" + cid)
		board.free()
		if cid == "case_01_4b":
			preload("res://tests/report_fixture.gd").collect(gs.case_state, "clue_police_file")
			var reader := DocumentReaderOverlay.new()
			root.add_child(reader)
			check(reader.open_document("clue_police_file"), "Police record locked")
			await shot("police")
			reader.free()
		var panel := InterrogationOverlay.new()
		root.add_child(panel)
		panel.open_interrogation()
		var tabs := panel._suspect_tabs_box
		for i in panel._suspect_list.size():
			var id := str(panel._suspect_list[i].id)
			tabs.get_child(i + 1).pressed.emit()
			var portrait := tabs.get_child(0) as TextureRect
			check(portrait.visible and portrait.texture == Art.texture(id), "Interview " + id)
			await shot("interview_" + id)
		panel.free()
		await process_frame
	var meta := MetaBoardOverlay.new()
	meta.profile_path = "user://dossier_probe_profile.json"
	root.add_child(meta)
	var run := StoryRun.begin()
	run.custody = "sealed"
	run.solved_cases = StoryRun.CASES.duplicate()
	var save := root.get_node("SaveManager")
	check(save.store_story(run, meta.profile_path), "Save fixture")
	meta.open_meta()
	check(not meta._prints.visible, "Ending leaked before decision")
	meta._decide("seal_file")
	check(meta._prints.get_child_count() == 2, "Missing epilogue")
	var previous: String = run.campaign_id
	run.campaign_id = StoryRun.begin().campaign_id
	run.rescue = "confirmed"
	run.dispatch_request_id = "test"
	run.final_choice = "go_public"
	check(save.store_story(run, meta.profile_path), "Second save")
	meta.close_meta()
	meta.open_meta()
	check(meta._prints.get_child(0).texture == Art.texture("confirmed"), "Stale rescue")
	await shot("end")
	meta._selected_run = previous
	meta.refresh_meta()
	check(meta._prints.get_child(1).texture == Art.texture("seal_file"), "Stale decision")
	meta.free()
	await process_frame
	print("Dossier failures: ", errors)
	quit(int(errors > 0))
