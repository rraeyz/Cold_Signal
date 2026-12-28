extends SceneTree

var errors := 0


func check(ok: bool, msg: String) -> void:
	if not ok:
		errors += 1
		push_error(msg)


func _initialize() -> void:
	call_deferred("_run")


func frame(tag: String) -> void:
	if DisplayServer.get_name() == "headless":
		await process_frame
		await process_frame
		return
	for i in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://seal_"+tag+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	var i18n := root.get_node("I18n")
	var goals := ObjectiveRules.new()
	for reverse in [false,true]:
		i18n.set_locale("tr" if reverse else "en")
		gs.start_case_by_id("case_02_karasu")
		var st: CaseState = gs.case_state
		check(goals.load_rules(st,i18n),"Invalid ward story")
		var notes := FieldNotebookOverlay.new()
		root.add_child(notes)
		var clues := ["clue_k2_evac_order","clue_k2_melted_clock"]
		if reverse:
			clues.reverse()
		gs.dispatch({"type":"discover_clue","clue_id":clues[0]})
		check(not gs.dispatch({"type":"verify_ward_gap","minutes":56}).ok,"One source")
		gs.dispatch({"type":"discover_clue","clue_id":clues[1]})
		notes.open_notebook()
		check(notes._comparison.visible and goals.evaluate(st).leads[0]=="goal.interval","No comparison")
		await frame("times")
		notes._minutes.text = "64"
		notes._verify.pressed.emit()
		check(not st.ward_gap_verified and notes._question.text == i18n.t("ward.retry"),"Incorrect interval")
		notes._minutes.text = "56"
		notes._minutes.text_submitted.emit("56")
		check(st.ward_gap_verified and goals.evaluate(st).status.K01=="resolved","Interval not verified")
		check(not notes._comparison.visible and notes._notes_log.text.contains("56"),"Note absent")
		check(not gs.dispatch({"type":"verify_ward_gap","minutes":56}).ok,"Double credit")
		var save := st.serialize()
		var copy := CaseState.new(gs.case_data)
		check(copy.deserialize(save) and copy.ward_gap_verified,"Reload")
		save.discovered_clues.erase(clues[1])
		check(not copy.deserialize(save),"Orphaned interval")
		notes.free()
	var preview := Inspect3DOverlay.new()
	root.add_child(preview)
	preview.open_for_clue("clue_k2_melted_clock")
	var slot: AssetSlot = preview._pivot.get_child(0)
	if slot.loaded_real_asset:
		var dial := preload("res://scripts/world/stopped_dials.gd")
		var body := slot.find_child("alarm_clock_01",true,false) as MeshInstance3D
		check(body != null and body.mesh.resource_path.is_empty(),"Heat deformation missing")
		for i in 2:
			var hand := slot.find_child(dial.CLOCKS["bedroom.nightstand.alarm"][i],true,false)
			check(absf(rad_to_deg(dial.direction(slot,hand))-dial.READING[i])<.1,"Wrong clock hand")
	await frame("clock")
	preview.free()
	var reader := DocumentReaderOverlay.new()
	root.add_child(reader)
	await process_frame
	await process_frame
	for route in ["report","recording"]:
		gs.start_case_by_id("case_02_karasu")
		var st: CaseState = gs.case_state
		var ids: Array = CaseState.ORIGIN_ROUTES[route]
		gs.dispatch({"type":"discover_clue","clue_id":ids[0]})
		check(reader.open_document(ids[0]),"Fire origin source")
		await frame(route)
		reader._turn.pressed.emit()
		check(not reader.click_hotspot("hydrotherapy"),"One source solves fire")
		for id in ids.slice(1):
			gs.dispatch({"type":"discover_clue","clue_id":id})
		check(not reader.click_hotspot("observation_ward"),"False location")
		await frame(route+"_plan")
		for room in reader.PLAN:
			var center := reader._room_box(room,reader._page_rect()).get_center()
			check(reader._at(center)==room,"Map hit: "+room)
		check(reader.click_hotspot("hydrotherapy"),"Correct location")
		check(st.fire_origin_route == route and goals.evaluate(st).status.K02=="resolved","Fire verification")
		await frame(route+"_solved")
		var save := st.serialize()
		var copy := CaseState.new(gs.case_data)
		check(copy.deserialize(save) and copy.fire_origin_route==route,"Fire restore")
		save.discovered_clues.erase(ids[0])
		check(not copy.deserialize(save),"Orphaned fire verification")
		reader.close_document()
	for method in CaseState.SHIPPING_PROOFS:
		gs.start_case_by_id("case_02_karasu")
		var st: CaseState = gs.case_state
		var order := CaseState.SHIPPING_RECORDS.duplicate()
		if method=="k2_carbon":
			order.reverse()
		for id in order:
			check(not gs.dispatch({"type":"match_shipment","source":method}).ok,"Missing evidence accepted")
			gs.dispatch({"type":"discover_clue","clue_id":id})
			check(reader.open_document(id),"Missing record "+id)
			reader.close_document()
		check(reader.open_document(reader.MANIFEST),"Cannot reopen shipping record")
		reader._compare.button_pressed = true
		check(not reader.click_hotspot("k2_desk") and st.shipment_proof.is_empty(),"Wrong seal")
		check(reader.click_hotspot(method),"Correct proof rejected")
		check(not reader._compare.visible and goals.evaluate(st).status.K05=="resolved","K05 incomplete")
		await frame(method)
		var snapshot := st.serialize()
		var copy := CaseState.new(gs.case_data)
		check(copy.deserialize(snapshot) and copy.shipment_proof==method,"Shipping restore")
		snapshot.discovered_clues.erase(order[0])
		check(not copy.deserialize(snapshot),"Shipping proof without source")
		reader.close_document()
	gs.start_case_by_id("case_02_karasu")
	var case_state: CaseState = gs.case_state
	check(not gs.dispatch({"type":"align_carbon","command":"rotate"}).ok,"Locked sheet")
	gs.dispatch({"type":"discover_clue","clue_id":reader.LEDGER})
	check(reader.open_document(reader.LEDGER),"No carbon source")
	reader._turn.pressed.emit()
	await frame("inverted")
	var controls := reader._carbon.buttons
	controls.hydrotherapy.pressed.emit()
	check(not case_state.carbon.verified,"Answer accepted inverted")
	controls.rotate.pressed.emit()
	var midway := CaseState.new(gs.case_data)
	check(midway.deserialize(JSON.parse_string(JSON.stringify(case_state.serialize()))) and midway.carbon.turn==3 and midway.carbon.row==1,"Partial alignment lost")
	controls.rotate.pressed.emit()
	check(not case_state.carbon.aligned(),"Off by one row")
	controls.up.pressed.emit()
	check(case_state.carbon.aligned(),"Pin alignment")
	controls.boiler.pressed.emit()
	check(not case_state.carbon.verified,"Wrong column")
	controls.hydrotherapy.pressed.emit()
	check(case_state.carbon.verified and goals.evaluate(case_state).status.K04=="resolved","Carbon verification")
	await frame("aligned")
	var done: Dictionary = JSON.parse_string(JSON.stringify(case_state.serialize()))
	check(midway.deserialize(done) and midway.carbon.verified,"Lost result")
	done.carbon.row = -1
	check(not midway.deserialize(done),"Invalid verified pose")
	reader.close_document()
	gs.start_case_by_id("case_02_karasu")
	for id in ["clue_k2_ward_broadcast","clue_k2_melted_clock"]:
		gs.dispatch({"type":"discover_clue","clue_id":id})
	check(goals.evaluate(gs.case_state).status.K04=="resolved" and not gs.case_state.carbon.verified,"Backup route")
	gs.dispatch({"type":"discover_clue","clue_id":"clue_k2_evac_order"})
	check(reader.open_document("clue_k2_evac_order"),"Shift form")
	reader.click_hotspot("k2_shift")
	await frame("shift")
	check(reader._shift.visible,"No date choice")
	reader._shift.get_child(1).pressed.emit()
	check(not gs.case_state.attendant_cleared,"Unproven correction")
	var initial := DossierExporter.export_case_dossier(gs.case_state, gs.case_data)
	check(initial.ok and not FileAccess.get_file_as_string(initial.html_path).contains("Negligence"),"Premature correction")
	reader._shift.get_child(0).pressed.emit()
	check(gs.case_state.attendant_cleared and not reader._shift.visible,"Correction missing")
	var verified_copy := CaseState.new(gs.case_data)
	var corrected: Dictionary = JSON.parse_string(JSON.stringify(gs.case_state.serialize()))
	check(verified_copy.deserialize(corrected) and verified_copy.attendant_cleared,"Lost correction")
	corrected.discovered_clues.erase("clue_k2_ward_broadcast")
	check(not verified_copy.deserialize(corrected),"Orphaned correction")
	await frame("correction")
	reader.close_document()
	reader.free()
	var closure := CaseClosureScreen.new()
	root.add_child(closure)
	closure.show_result({"rank":"A","clues_found":3})
	closure._export_btn.pressed.emit()
	for path in [initial.html_path, initial.md_path]:
		var content := FileAccess.get_file_as_string(path)
		check(content.contains("Negligence allegation withdrawn") and content.contains("pending"),"Missing appendix")
	check(not closure._next.visible,"Tower access before acceptance")
	closure.hide()
	var board := EvidenceBoardUI.new()
	root.add_child(board)
	board.open_board()
	board._tab_container.current_tab = 2
	await process_frame
	var fire := board.find_child("Year_fire",true,false) as OptionButton
	var freight := board.find_child("Year_shipment",true,false) as OptionButton
	fire.select(1)
	fire.item_selected.emit(1)
	freight.select(2)
	freight.item_selected.emit(2)
	check(gs.case_state.ward_dates == {"fire":"1978","shipment":"1984"},"Report dates swapped")
	await frame("dates")
	board.free()
	gs.case_state.report_submitted = true
	closure.show_result({"rank":"A","clues_found":9})
	check(closure._next.visible,"No tower link")
	closure._export_btn.pressed.emit()
	check(FileAccess.get_file_as_string(initial.md_path).contains("Return circuit 09"),"Return lost")
	if DisplayServer.get_name() != "headless":
		await create_timer(1.4).timeout
	await frame("closure")
	closure.free()
	await process_frame
	print("Seal failures: ",errors)
	quit(int(errors>0))
