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
	var io := InterrogationOverlay.new()
	root.add_child(io)
	var goals := ObjectiveRules.new()
	const BADGE := "clue_k3_burned_badge"
	const LOG := "clue_k3_generator_log"
	for reverse in [false,true]:
		gs.start_case_by_id("case_03_relay")
		var st: CaseState = gs.case_state
		check(goals.load_rules(st,root.get_node("I18n")),"Tower objectives")
		var evidence := [CaseState.ORDER, BADGE]
		if reverse:
			evidence.reverse()
		for clue in evidence+[LOG, CaseState.TOWER_MANIFEST]:
			preload("res://tests/report_fixture.gd").collect(st,clue)
		io.open_interrogation()
		check(io.present_evidence(LOG).message=="relay.circuit.need","Skipped line trace")
		gs.dispatch({"type":"match_tower","sheet":CaseState.ORDER,"row":"line_a"})
		var scope := io.present_evidence(LOG)
		check(scope.message=="interrog.n.scope" and not scope.exposed,"Truth treated as a lie")
		io._step_statement(1)
		check(io.present_evidence(BADGE).message=="interrog.n.date" and not st.testimony.has("n_return"),"Premature objection")
		io.close_interrogation()
		gs.dispatch({"type":"date_order","date":"09.11.2026"})
		io.open_interrogation()
		check(io._active_stmt_idx==1,"Did not recognize prior review")
		check(not io.present_evidence(evidence[0]).exposed,"Single record")
		check(not io.present_evidence(evidence[0]).exposed,"Duplicate record")
		check(io.present_evidence(evidence[1]).exposed and goals.evaluate(st).status.R05=="resolved","Objection rejected")
		if not reverse:
			await frame("R05")
		check(not io.present_evidence(evidence[1]).exposed,"Repeated confession")
		io.close_interrogation()
		var restored := CaseState.new(gs.case_data)
		var snapshot: Dictionary = JSON.parse_string(JSON.stringify(st.serialize()))
		check(restored.deserialize(snapshot) and restored.confirmed_statement("n_return"),"Lost testimony")
		snapshot.order_dated = false
		check(not restored.deserialize(snapshot),"Undated testimony loaded")
	io.queue_free()
	await create_timer(.6).timeout
	await process_frame
	print("Arslan failures: ",errors)
	quit(int(errors>0))
