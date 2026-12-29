extends SceneTree
## Run with a disposable data directory. Uses the in-world camera in graphical mode.
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _run() -> void:
	var gs := root.get_node("GameSession")
	root.get_node("I18n").set_locale("tr")
	gs.start_case_by_id("case_01_4b")
	var game := load("res://scenes/game/case_4b_main.tscn").instantiate() as Case4BMain
	root.add_child(game)
	await physics_frame
	await physics_frame
	var st: CaseState = gs.case_state
	var actor := game.player
	var graphical := DisplayServer.get_name()!="headless"
	if graphical:
		actor.set_physics_process(false)
		actor.position = Vector3(3.4,0,-3.25)
		actor.camera.look_at(game.apartment.interactables.clue_cursed_candle.global_position)
		actor.camera.fov = 58.
		await process_frame
		actor.capture_photo()
		for i in 8:
			await process_frame
			if not st.photos.is_empty():
				break
		check(st.photos.size()==1,"Missing field exposure")
	for cid in gs.case_data.get_all_clue_ids():
		preload("res://tests/report_fixture.gd").collect(st,cid)
	for q in gs.case_data.final_questions:
		gs.dispatch({"type":"set_answer","question_id":q.id,"option":q.correct_option,"relation":q.relation,"evidence":q.supporting_clues})
	gs.dispatch({"type":"submit_report"})
	var report := game.closure_screen as CaseClosureScreen
	check(report.visible and actor.ui_locked and report._return.visible,"Missing closure")
	check(report._exhibit._image.visible==graphical and report._exhibit._source.visible!=graphical,"Incorrect exhibit")
	report._return.pressed.emit()
	check(not actor.ui_locked and st.report_submitted,"Lost report on return")
	game.evidence_board.open_board()
	check(game.evidence_board._review.visible,"No route back")
	game.evidence_board._review.pressed.emit()
	check(report.visible and not game.evidence_board.visible and actor.ui_locked,"Review stack")
	if graphical:
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://review.png")
	game.free()
	await create_timer(.4).timeout
	print("Report failures: ",errors)
	quit(int(errors>0))
