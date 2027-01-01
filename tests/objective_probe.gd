extends SceneTree

var errors := 0


func check(ok: bool, msg: String) -> void:
	if not ok:
		errors += 1
		push_error(msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var i18n := root.get_node("I18n")
	var initial: String = i18n.get_locale()
	for locale in ["tr", "en"]:
		i18n.set_locale(locale)
		for item in ["living_dial", "bedside_dial", "mirror_hint", "salt_hint", "brass_next", "brass_sample"]:
			check(i18n.has_key("detail." + item) and i18n.has_key("observe." + item), "Missing " + item)
			check(i18n.field_observation(item, false) == i18n.t("detail." + item), "Unsolicited hint " + item)
			check(i18n.field_observation(item, true) == i18n.t("observe." + item), "Lost guided hint " + item)
	i18n.set_locale(initial)
	for prefix in ["cx","tut"]:
		var is_training: bool = prefix == "tut"
		var case_id := "case_00_tutorial" if is_training else "case_complex_karasu"
		var extra := CaseState.new(CaseData.load_from_file("res://data/cases/"+case_id+".json"))
		var tracker := ObjectiveRules.new()
		check(tracker.load_rules(extra,i18n), "Load "+case_id)
		if is_training:
			var question: Dictionary = extra.case_data.final_questions[0]
			var desk := ["clue_tut_brief","clue_tut_radio"]
			check(not DeductionEngine.supported(question,desk,{}),"Two desk items bypass fieldwork")
			for sample in ["clue_tut_camera","clue_tut_uv","clue_tut_emf"]:
				check(DeductionEngine.supported(question,[desk[1],sample],{}),"Rejected fieldwork "+sample)
		var route := ["brief","uv"] if is_training else ["keycard_log","ward_chart","relay_log","serial_manifest","cursed_relic"]
		for step in route:
			var leads: Array = tracker.evaluate(extra).leads
			check(not leads.is_empty() and leads[0]=="goal."+prefix+"."+step, "Lead for "+step)
			extra.apply_action({"type":"discover_clue","clue_id":"clue_"+prefix+"_"+step})
		check(tracker.evaluate(extra).leads == ["opening.report"], "Report before optional evidence "+case_id)
	var data := CaseData.load_from_file()
	var state := CaseState.new(data)
	var goals := ObjectiveRules.new()
	if not goals.load_rules(state,i18n):
		quit(1)
		return
	check(goals.evaluate(state).leads == ["opening.goal"],"Opening spoiler")
	var invalid := goals.rules.duplicate(true)
	invalid.append(invalid[0])
	check(not goals.validate(invalid,state,i18n),"Duplicate accepted")
	for bad in [{"any":[]},{"all":["A03"]},{"any":["seen.unknown"]},{"not":[]},null]:
		invalid = goals.rules.duplicate(true)
		invalid[1].resolve_if = bad
		check(not goals.validate(invalid,state,i18n),"Invalid condition accepted")
	invalid = goals.rules.duplicate(true)
	invalid[2].title_key = "missing.key"
	check(not goals.validate(invalid,state,i18n),"Missing locale accepted")
	state.observations.living_dial = true
	check(goals.evaluate(state).leads == ["opening.compare"],"Single dial")
	state.apply_action({"type":"set_radio_plug","connected":false})
	state.observations.radio_carrier = true
	check(goals.evaluate(state).leads[0]=="goal.source","Carrier alone")
	state.observations.radio_played = true
	state.discovered_clues.clue_radio_tape = {"badges":[],"photos":[]}
	check(goals.evaluate(state).leads[0]=="goal.reconnect","Early unplug")
	state.apply_action({"type":"set_radio_plug","connected":true})
	check(goals.evaluate(state).leads[0]=="goal.disconnect","Reconnected")
	state.apply_action({"type":"set_radio_plug","connected":false})
	state.radio_test.advance(5.0,"hallway",false)
	var restored := CaseState.new(data)
	check(restored.deserialize(state.serialize()),"Round trip")
	check(goals.evaluate(restored).leads[0]=="goal.listen","Resume mid experiment")
	restored.radio_test.advance(4.1,"hallway",false)
	check(goals.evaluate(restored).status.A03=="resolved","Echo")
	restored.testimony.k_s3 = ["clue_burnt_clipping"]
	check(goals.evaluate(restored).status.A05!="resolved","Partial testimony")
	restored.testimony.k_s3.append("clue_receipt")
	check(goals.evaluate(restored).status.A05=="resolved","Prior resolution")
	for cid in data.get_all_clue_ids():
		restored.discovered_clues[cid] = {"badges":[],"photos":[]}
	check(goals.evaluate(restored).leads[0]=="opening.report","Report priority")
	state.report_submitted = true
	check(goals.evaluate(state).status.A03=="superseded","Optional remains mandatory")
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	gs.settings.guided_play = true
	gs.settings.show_objectives = true
	var hud := InvestigationHUD.new()
	root.add_child(hud)
	var notes := FieldNotebookOverlay.new()
	root.add_child(notes)
	gs.dispatch({"type":"observe_source","clue_id":"clue_stopped_clocks","source":"living_dial"})
	check(hud._objective_lbl.text == i18n.t("opening.compare"),"HUD first clock")
	gs.dispatch({"type":"observe_source","clue_id":"clue_radio_tape","source":"radio_carrier"})
	gs.dispatch({"type":"finish_tuning","clue_id":"clue_radio_tape","source":"radio_transcript","tenths":1047,"held_ms":800})
	gs.dispatch({"type":"set_radio_plug","connected":false})
	notes.open_notebook()
	check(notes._notes_log.get_parsed_text().contains(i18n.t("opening.compare")),"Journal side lead")
	check(hud._objective_lbl.text == i18n.t("goal.listen"),"HUD power cut")
	gs.settings.show_objectives = false
	hud.refresh_all()
	notes.refresh_notes()
	check(not hud._objective_lbl.visible and not notes._notes_log.text.contains(i18n.t("goal.listen")),"Hidden objectives")
	var reader := DocumentReaderOverlay.new()
	root.add_child(reader)
	for dial in ["living_dial","bedside_dial"]:
		gs.start_case_by_id("case_01_4b")
		var st: CaseState = gs.case_state
		var dial_action := {"type":"observe_source","clue_id":"clue_stopped_clocks","source":dial}
		var compare := {"type":"compare_call","source":"hs_0314"}
		if dial == "living_dial":
			gs.dispatch(dial_action)
		check(not gs.dispatch(compare).ok,"Unverified records")
		gs.dispatch({"type":"observe_source","clue_id":"clue_police_file","source":"police_file_seen"})
		check(reader.open_document("clue_police_file"),"Police file missing")
		for key in ["hs_0314","hs_0342","hs_kemal"]:
			check(reader.click_hotspot(key),"Missed file line")
		if dial == "bedside_dial":
			check(not reader._compare.visible and not gs.dispatch(compare).ok,"Missing dial")
			reader.close_document()
			gs.dispatch(dial_action)
			check(reader.open_document("clue_police_file"),"Reopening file")
		check(reader._compare.visible,"No comparison")
		reader._compare.button_pressed = true
		var before := st.action_seq
		check(not reader.click_hotspot("hs_0342") and before==st.action_seq,"Wrong line changed state")
		check(not st.is_clue_discovered("clue_stopped_clocks"),"False match")
		check(reader.click_hotspot("hs_0314") and not reader._compare.visible,"Correct match")
		check(st.is_clue_discovered("clue_stopped_clocks") and not gs.dispatch(compare).ok,"Credit once")
		check(goals.evaluate(st).status.A02=="resolved","A02 not resolved")
		reader.close_document()
		var snapshot := st.serialize()
		var copy := CaseState.new(data)
		check(copy.deserialize(snapshot) and copy.observations.has("call_match"),"Match lost")
		snapshot.observations.erase(dial)
		check(not copy.deserialize(snapshot),"Orphaned match accepted")
	reader.free()
	notes.free()
	hud.free()
	await process_frame
	await check_report_route(gs, i18n)
	print("Objective failures: ",errors)
	quit(int(errors>0))


func check_report_route(gs: Node, i18n: Node) -> void:
	gs.settings.guided_play = true
	gs.settings.show_objectives = true
	for locale in ["tr", "en"]:
		i18n.set_locale(locale)
		for cid in ObjectiveRules.CASES:
			gs.start_case_by_id(cid)
			InputRemapper.rebind_action_key("evidence_board", KEY_B)
			var board := EvidenceBoardUI.new()
			var hud := InvestigationHUD.new()
			root.add_child(board)
			root.add_child(hud)
			board.open_board(true)
			check(board._tab_container.current_tab == 0, "Premature report "+cid)
			board._report_jump_btn.pressed.emit()
			check(board._tab_container.current_tab == 2, "Report shortcut "+cid)
			var next := board._report_scroll_box.get_node_or_null("NextLead") as Label
			check(next != null and next.text.contains(hud._objective_lbl.text) and not hud._objective_lbl.text.is_empty(), "Missing field lead "+cid)
			board._tab_container.current_tab = 0
			board.close_board()
			for clue in gs.case_data.get_all_clue_ids():
				preload("res://tests/report_fixture.gd").collect(gs.case_state, clue)
				if cid == "case_00_tutorial" and gs.case_state.get_discovered_clue_count() == 2:
					break
			if cid == "case_02_karasu":
				gs.dispatch({"type":"verify_ward_gap","minutes":56})
			hud.refresh_all()
			board.open_board(true)
			await process_frame
			check(board._tab_container.current_tab == 2, "Direct report "+cid)
			check(board._report_scroll_box.get_node_or_null("NextLead") == null, "Obsolete lead "+cid)
			check(hud._objective_report_lbl.text.contains("[B]") and board._close_btn.text.contains("[B]"), "Rebound shortcut "+cid)
			board.free()
			hud.free()
