extends SceneTree

var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func shot(tag: String) -> void:
	for i in 3:
		await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://rescue_"+tag+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	var i18n := root.get_node("I18n")
	i18n.set_locale("tr")
	gs.start_case_by_id("case_03_relay")
	var st: CaseState = gs.case_state
	var reader := DocumentReaderOverlay.new()
	root.add_child(reader)
	var goals := ObjectiveRules.new()
	check(goals.load_rules(st,i18n),"No relay objectives")
	check(not gs.dispatch({"type":"trace_call","origin":"B-17"}).ok,"No slip")
	check(not gs.dispatch({"type":"dispatch_team","entrance":"adjacent"}).ok,"Blind dispatch")
	gs.dispatch({"type":"discover_clue","clue_id":CaseState.SLIP})
	check(reader.open_document(CaseState.SLIP),"Slip missing")
	check(not reader.click_hotspot("R-09") and not st.traced_call,"Transfer mistaken for caller")
	await shot("transfer")
	check(reader.click_hotspot("B-17") and goals.evaluate(st).status.R02=="resolved","Caller not recognized")
	reader._dispatch.get_child(0).pressed.emit()
	check(st.rescue=="unresolved","Water tank accepted")
	reader._dispatch.get_child(1).pressed.emit()
	var request := st.dispatch_request_id
	check(st.rescue=="team_sent" and not request.is_empty(),"No team")
	check(gs.dispatch({"type":"dispatch_team","entrance":"adjacent"}).request_id==request,"Duplicate dispatch")
	check(not gs.dispatch({"type":"operator_reply","request_id":"other"}).ok,"Foreign confirmation")
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(st.serialize()))
	var resumed := CaseState.new(gs.case_data)
	check(resumed.deserialize(snapshot) and resumed.rescue=="team_sent" and resumed.dispatch_request_id==request,"Lost dispatch")
	snapshot.discovered_clues.erase(CaseState.SLIP)
	check(not resumed.deserialize(snapshot),"Orphaned call")
	reader._dispatch.get_child(2).pressed.emit()
	reader.close_document()
	check(reader.open_document(CaseState.SLIP),"No reconnect")
	await shot("sent")
	await create_timer(3.4).timeout
	check(st.rescue=="team_sent","Stale callback confirmed team")
	reader._dispatch.get_child(2).pressed.emit()
	await create_timer(3.4).timeout
	check(st.rescue=="confirmed" and goals.evaluate(st).status.R07=="resolved","No confirmation")
	gs.dispatch({"type":"dispatch_team","entrance":"adjacent"})
	check(st.rescue=="confirmed" and not st.report_submitted,"Rescue requires report or regressed")
	await shot("found")
	reader.close_document()
	var board := EvidenceBoardUI.new()
	root.add_child(board)
	board.document_requested.connect(reader.open_document)
	for stage in ["unresolved","team_sent","confirmed"]:
		gs.start_case_by_id("case_03_relay")
		for clue in gs.case_data.get_all_clue_ids():
			preload("res://tests/report_fixture.gd").collect(gs.case_state,clue)
		for q in gs.case_data.final_questions:
			gs.dispatch({"type":"set_answer","question_id":q.id,"option":q.correct_option,"evidence":q.supporting_clues})
		if stage!="unresolved":
			gs.dispatch({"type":"trace_call","origin":"B-17"})
			gs.dispatch({"type":"dispatch_team","entrance":"adjacent"})
		if stage=="confirmed":
			gs.dispatch({"type":"operator_reply","request_id":gs.case_state.dispatch_request_id})
		board.open_board()
		board._tab_container.current_tab = 2
		await process_frame
		board._submit_btn.pressed.emit()
		if stage!="confirmed":
			check(board._rescue_review.visible and not gs.case_state.report_submitted,"Silent closure "+stage)
			if stage=="team_sent":
				await shot("review")
			board._review_route.pressed.emit()
			check(reader.visible and not board.visible,"Return to search failed")
			reader.close_document()
			board.open_board()
			board._submit_btn.pressed.emit()
			board._review_finish.pressed.emit()
		check(gs.case_state.report_submitted and gs.case_state.rescue==stage,"Unexpected result "+stage)
		board.close_board()
		check(gs.continue_case_by_id("case_03_relay") and not gs.case_state.report_submitted and gs.case_state.rescue==stage,"Checkpoint broken "+stage)
	await create_timer(.8).timeout
	board.free()
	reader.free()
	await process_frame
	print("Rescue failures: ",errors)
	quit(int(errors>0))
