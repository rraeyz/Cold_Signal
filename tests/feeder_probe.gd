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
	var goals := ObjectiveRules.new()
	var st: CaseState = gs.case_state
	check(goals.load_rules(st,root.get_node("I18n")),"Tower rules")
	actor.position = Vector3(.98,.02,-.53)
	actor.camera.fov = 65
	await physics_frame
	await physics_frame
	actor.camera.look_at(Vector3(1.04,1.54,-1.68))
	await frame("feeder")
	for row in [[CaseState.ORDER,"line_b","line_a","R01"],[CaseState.TOWER_MANIFEST,"ks01","ks02","R04"]]:
		var sheet: String = row[0]
		var source: String = CaseState.TOWER_PAIRS[sheet].source
		if sheet == CaseState.ORDER:
			for id in [sheet,source]:
				var body: Interactable = game.apartment.interactables[id]
				actor.camera.look_at(body.global_position)
				check(actor._pick_contact()==body,"Cannot reach "+id)
			actor.current_interactable = game.apartment.interactables[sheet]
			actor.camera.look_at(actor.current_interactable.global_position)
			actor.try_interact()
		else:
			preload("res://tests/report_fixture.gd").collect(st,sheet)
			reader.open_document(sheet)
		check(reader.visible and reader.active_clue_id==sheet,"Read "+sheet)
		check(not reader.click_hotspot(row[2]) and not st.tower_matches.has(sheet),"Guessed without evidence")
		reader.close_document()
		gs.dispatch({"type":"discover_clue","clue_id":source})
		reader.open_document(sheet)
		check(not reader.click_hotspot(row[1]),"Rejected wrong assignment")
		check(reader.click_hotspot(row[2]) and goals.evaluate(st).status[row[3]]=="resolved","Confirmed pair "+sheet)
		await frame(row[3])
		reader.close_document()
		var restored := CaseState.new(gs.case_data)
		var snapshot: Dictionary = JSON.parse_string(JSON.stringify(st.serialize()))
		check(restored.deserialize(snapshot) and restored.tower_matches.has(sheet),"Save match")
		snapshot.discovered_clues.erase(source)
		check(not restored.deserialize(snapshot),"Forged match accepted")
	game.queue_free()
	await process_frame
	print("Feeder failures: ",errors)
	quit(int(errors>0))
