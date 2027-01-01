extends SceneTree

var errors := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		print("FAIL ",message)


func run() -> void:
	var gs := root.get_node("GameSession")
	var lang := root.get_node("I18n")
	var capture := "--capture" in OS.get_cmdline_user_args()
	if capture:
		root.disable_3d = true
	gs.settings.guided_play = true
	var counts := [6,6,6,17,3]
	for cid in ObjectiveRules.CASES:
		gs.start_case_by_id(cid)
		var game = preload("res://scenes/game/case_4b_main.tscn").instantiate()
		root.add_child(game)
		await physics_frame
		await physics_frame
		if game.opening != null:
			game.opening.finish()
		if game.has_meta("briefing_overlay"):
			game.get_meta("briefing_overlay").close_briefing()
		var map := game.get_meta("blueprint_map") as BlueprintMapOverlay
		for locale in ["en","tr"]:
			lang.set_locale(locale)
			var event := InputEventKey.new()
			event.keycode = KEY_M
			event.pressed = true
			game._unhandled_input(event)
			for frame in 4:
				await process_frame
			check(map.is_open and not map._report.visible,cid+" initial map")
			print(map.get_global_rect()," ",cid," ",map.route.lead," ",map.route.steps)
			check(map.route.rooms.size()==counts[ObjectiveRules.CASES.find(cid)],cid+" room count")
			check(not map.route.steps.is_empty(),cid+" opening route")
			check(map.get_viewport_rect().encloses(map.get_global_rect()),cid+" clipping")
			for room in map.route.rooms:
				check(not room.label.is_empty(),cid+" label")
				if cid=="case_complex_karasu" and room.id=="ward_isolation":
					check(map.route.path(map.route.current,room.id).is_empty(),"Locked ward shown as reachable")
					continue
				if cid=="case_complex_karasu" and room.id.begins_with("relay_"):
					continue
				check(not map.route.path(map.route.current,room.id).is_empty(),cid+" disconnected "+room.id)
			if capture and locale=="tr":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("/tmp/map-"+cid+".png")
			if map.route.steps.size()>1:
				check(map._guide.visible,cid+" guide button")
				map._guide.pressed.emit()
				check(not map.is_open and game.bearing.next_room==map.route.steps[1],cid+" first door")
			else:
				map.close_map()
				game.bearing.guide()
				check(game.bearing.station!="",cid+" first station")
			game.bearing._process(25.)
			check(game.bearing.remaining==0.,cid+" guide expiry")
			gs.settings.mutator_no_map = true
			game.bearing.guide()
			check(game.bearing.remaining==0.,cid+" no-map mode")
			gs.settings.mutator_no_map = false
			if cid != "case_01_4b":
				check(game.request_dispatch_hint().contains(lang.t(map.route.lead)),cid+" dispatch mismatch")
		if cid=="case_complex_karasu":
			var search = game.apartment.find_child("IsolationSearch",true,false)
			game.player.global_position = Vector3(2.4,0,-3.3)
			search.rattle()
			check(game.hud._objective_lbl.text==lang.t("duty.hint"),"Tracker follows drawer search")
			map.open_map()
			check(map.route.target=="ward_records" and map.route.lead=="duty.hint","Map follows drawer search")
			map.close_map()
			check(game.bearing.station=="drawer_duty","No key reveal through shut drawer")
			search.drawer.set_open_visual(true,true)
			game.bearing.refresh()
			check(game.bearing.station=="duty_key","Track exposed key")
			check(search.search("duty_key").ok,"Take duty key")
			game.bearing.refresh()
			check(game.bearing.station=="door_isolation","Return key to gate")
			map.open_map()
			check(map.route.target=="ward_records" and not map.route.path(map.route.current,"ward_isolation").is_empty(),"Route to newly accessible gate")
			map.close_map()
			search.unbolt()
			map.open_map()
			check(map.route.target=="ward_isolation" and not map.route.steps.is_empty(),"Route to hidden duplicate number")
			map.close_map()
		for clue in gs.case_data.get_all_clue_ids():
			preload("res://tests/report_fixture.gd").collect(gs.case_state,clue)
		if cid == "case_02_karasu":
			gs.dispatch({"type":"verify_ward_gap","minutes":56})
		game.bearing.guide()
		check(not game.bearing.visible and game.bearing.remaining==0.,cid+" no stale report route")
		map.open_map()
		check(map._report.visible and map.route.target=="",cid+" report readiness")
		map._report.pressed.emit()
		await process_frame
		check(not map.is_open and game.evidence_board.visible and game.evidence_board._tab_container.current_tab==2,cid+" direct report")
		if cid=="case_00_tutorial":
			var board := game.evidence_board as EvidenceBoardUI
			var question: Dictionary = gs.case_data.final_questions.front()
			var form: Dictionary = board._question_widgets[question.id]
			var menu: OptionButton = form.option_btn
			for index in menu.item_count:
				if menu.get_item_metadata(index)==question.correct_option:
					menu.select(index)
			form.checks.clue_tut_uv.button_pressed = true
			form.checks.clue_tut_camera.button_pressed = true
			board._on_submit_report()
			check(gs.case_state.report_submitted and game.closure_screen.visible,"Tutorial report from map")
		game.free()
		await process_frame
	await create_timer(.45).timeout
	print("Wayfinding failures: ",errors)
	quit(int(errors>0))
