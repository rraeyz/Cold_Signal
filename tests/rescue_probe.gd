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
	reader.free()
	await process_frame
	print("Rescue failures: ",errors)
	quit(int(errors>0))
