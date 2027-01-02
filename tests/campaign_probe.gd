extends SceneTree

var failures := 0
var gs: Node
var sm: Node
var closure: CaseClosureScreen


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)


func solve() -> void:
	for cid in gs.case_data.get_all_clue_ids():
		preload("res://tests/report_fixture.gd").collect(gs.case_state,cid)
	if gs.active_case_id=="case_02_karasu":
		gs.dispatch({"type":"verify_ward_gap","minutes":56})
		gs.dispatch({"type":"date_ward_event","event":"fire","year":"1978"})
		gs.dispatch({"type":"date_ward_event","event":"shipment","year":"1984"})
		gs.dispatch({"type":"date_warning","time":"03:13"})
	for q in gs.case_data.final_questions:
		gs.dispatch({"type":"set_answer","question_id":q.id,"option":q.correct_option,"relation":q.get("relation",""),"evidence":q.supporting_clues})
	var result: Dictionary = gs.dispatch({"type":"submit_report"}).result
	check(result.accepted,gs.active_case_id+" rejected "+str(result.errors))
	closure.show_result(result)


func shot(tag: String) -> void:
	for i in 3:
		await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://story_"+tag+".png")


func _run() -> void:
	gs = root.get_node("GameSession")
	sm = root.get_node("SaveManager")
	root.get_node("I18n").set_locale("tr")
	closure = CaseClosureScreen.new()
	root.add_child(closure)
	var old := {"ranks":{"case_01_4b":"S","case_02_karasu":"S","case_03_relay":"S"}}
	check(not MetaBoardOverlay.evaluate_campaign_ending(old).unlocked,"Rank unlocked ending")
	old.ending_id = "true_ending_sealed"
	check(MetaBoardOverlay.evaluate_campaign_ending(old).ending_id==old.ending_id,"Lost legacy ending")
	gs.start_case_by_id("case_03_relay")
	solve()
	check(not gs.finalize_story("go_public"),"Standalone tower triggered campaign")
	var previous := ""
	for custody in ["sealed","sampled"]:
		gs.start_case_by_id("case_01_4b")
		check(not gs.advance_story(custody),"Skipped first report")
		if custody=="sampled":
			gs.dispatch({"type":"add_note","note_id":"night_steps","text":"Double exposure"})
		solve()
		await shot("custody")
		var restored := CaseState.new(gs.case_data)
		var payload := JSON.stringify(gs.case_state.serialize())
		check(restored.deserialize(JSON.parse_string(payload)) and JSON.stringify(restored.serialize())==payload,"History drift")
		check(not gs.advance_story(""),"Skipped custody")
		if not gs.advance_story(custody):
			check(false,"No transfer")
			break
		var id: String = gs.case_state.story.campaign_id
		check(previous!=id,"Leaked run id")
		previous = id
		check(gs.save_current_case() and gs.continue_case_by_id("case_02_karasu"),"Cannot resume second case")
		check(gs.case_state.story.custody==custody,"Lost handoff")
		check(gs.case_state.story.get("double_exposed",false)==(custody=="sampled"),"Lost negative")
		var door := "open" if custody=="sampled" else "sealed"
		gs.dispatch({"type":"add_note","note_id":"night_"+door,"text":door})
		solve()
		check(gs.advance_story(),"No tower")
		var st: CaseState = gs.case_state
		check(st.story.get("observation","")==door,"Lost ward door")
		check(st.story.attendant_cleared and st.story.campaign_id==id,"Lost K06")
		check(gs.save_current_case(),"No checkpoint")
		for confirmed in [true,false]:
			if not confirmed:
				check(gs.continue_case_by_id("case_03_relay"),"No replay")
			else:
				gs.dispatch({"type":"discover_clue","clue_id":CaseState.SLIP})
				gs.dispatch({"type":"trace_call","origin":"B-17"})
				var request: Dictionary = gs.dispatch({"type":"dispatch_team","entrance":"adjacent"})
				gs.dispatch({"type":"operator_reply","request_id":request.request_id})
			solve()
			await shot("decision")
			check(not MetaBoardOverlay.evaluate_campaign_ending(sm.load_profile()).unlocked,"Vote selected automatically")
			var decision := "go_public" if custody=="sealed" else "seal_file"
			closure._choices.get_node(decision).pressed.emit()
			check(not gs.finalize_story("seal_file"),"Overwrote ending")
			var result := MetaBoardOverlay.evaluate_campaign_ending(sm.load_profile())
			check(result.unlocked and result.ending_id==("true_ending_public" if custody=="sealed" else "true_ending_sealed"),"Wrong ending")
			check(closure._summary_lbl.text.contains("İhmal") and closure._summary_lbl.text.contains("Mert")==confirmed,"Incorrect epilogue")
			closure._export_btn.pressed.emit()
			var text := FileAccess.get_file_as_string("user://exports/case_report_case_03_relay.md")
			check(text.contains(decision) and text.contains("Negligence"),"False dossier")
			await shot(decision+str(int(confirmed)))
		check(sm.load_profile().campaigns[id].rescue=="confirmed","Replay overwrote original ending")
	closure.free()
	gs.settings["first_run_complete"] = true
	var menu := MainMenu.new()
	root.add_child(menu)
	await process_frame
	menu._archive_btn.pressed.emit()
	var archive := menu._archive
	check(archive.visible and archive._picker.item_count>=4,"No history picker")
	archive._picker.item_selected.emit(0)
	check(not archive._decisions.visible,"Completed history editable")
	await shot("archive")
	menu.free()
	await create_timer(.4).timeout
	print("Campaign failures: ",failures)
	quit(int(failures>0))
