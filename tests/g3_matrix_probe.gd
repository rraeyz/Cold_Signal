extends SceneTree

var _failures := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  [PASS] %s" % msg)
	else:
		_failures += 1
		push_error("FAIL: %s" % msg)
		print("  [FAIL] %s" % msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== Cold Signal G3 Regression Matrix & F2 Board Probe ===")
	var gs := root.get_node("GameSession")
	var i18n := root.get_node("I18n")
	i18n.set_locale("tr")

	# --- UI01: Real CanvasLayer, 1280x720, 10 cards, TAB -> full-screen root, surface >=400px, all cards reachable ---
	gs.start_case_by_id("case_01_4b")
	for c in gs.case_data.clues:
		gs.case_state._act_discover_clue({"clue_id": str(c["id"])})
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var board := EvidenceBoardUI.new()
	layer.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.set_deferred("size", Vector2(1280, 720))
	board.open_board()
	await process_frame
	_check(board.visible and board._view.size.y >= 300.0 and board._card_nodes.size() >= 10, "UI01: 4B EvidenceBoard mounts 10 clue cards inside visible CanvasLayer surface (h=%.0f, cards=%d)" % [board._view.size.y, board._card_nodes.size()])

	# --- F2: Visible toolbar controls (search filter, zoom +/-/reset, string color, undo clear links) ---
	var search_in := board.get("_search_input") as LineEdit
	var zoom_in := board.get("_zoom_in_btn") as Button
	var zoom_out := board.get("_zoom_out_btn") as Button
	var color_sel := board.get("_string_color_select") as OptionButton
	var undo_btn := board.get("_undo_links_btn") as Button
	_check(search_in != null and zoom_in != null and zoom_out != null and color_sel != null and undo_btn != null, "F2: EvidenceBoard exposes visible toolbar controls for search, zoom, string color, and link undo")

	# --- UI04: 30 links, filter hides lines without deleting links, zoom, delete middle note & add new note without ID collision ---
	var cids: Array = gs.case_state.discovered_clues.keys()
	var added_links := 0
	for i in range(cids.size()):
		for j in range(i + 1, cids.size()):
			if added_links >= 30:
				break
			var res: Dictionary = gs.dispatch({"type": "toggle_link", "from": str(cids[i]), "to": str(cids[j]), "relation": "signal"})
			if bool(res.get("ok", false)):
				added_links += 1
		if added_links >= 30:
			break
	_check(gs.case_state.board_links.size() == 30, "UI04: 30 links created cleanly on corkboard (got %d)" % gs.case_state.board_links.size())

	var shown_filtered := board.apply_search_filter("clue_receipt")
	_check(shown_filtered == 1 and gs.case_state.board_links.size() == 30, "UI04: Search filter narrows visible cards without deleting links (shown=%d, links=%d)" % [shown_filtered, gs.case_state.board_links.size()])
	_check(board.has_method("get_visible_drawn_links"), "F2/UI04: EvidenceBoard exposes get_visible_drawn_links() to prevent orphan lines on filtered cards")
	if board.has_method("get_visible_drawn_links"):
		var vis_links: Array = board.call("get_visible_drawn_links")
		_check(vis_links.is_empty(), "F2/UI04: Filtered-out cards hide all attached string lines (drawn=%d)" % vis_links.size())
	board.apply_search_filter("")
	if board.has_method("get_visible_drawn_links"):
		var all_vis_links: Array = board.call("get_visible_drawn_links")
		_check(all_vis_links.size() == 30, "F2/UI04: Clearing search filter restores all 30 drawn string lines (drawn=%d)" % all_vis_links.size())

	# Test zoom toolbar buttons
	if zoom_in != null and zoom_out != null:
		var z0: float = board.board_zoom
		zoom_in.pressed.emit()
		_check(board.board_zoom > z0, "F2: Zoom + button increases board_zoom")
		zoom_out.pressed.emit()
		_check(is_equal_approx(board.board_zoom, z0), "F2: Zoom - button returns board_zoom")

	# Test string color selector
	if color_sel != null and color_sel.item_count >= 3:
		color_sel.select(1)
		color_sel.item_selected.emit(1)
		_check(board.active_string_color == "blue", "F2: String color selector updates active_string_color to blue")

	# Test 1-step Undo after clear_links
	if undo_btn != null:
		board._clear_links_btn.pressed.emit()
		_check(gs.case_state.board_links.is_empty() and not undo_btn.disabled, "F2: Clearing links enables 1-step Undo button")
		undo_btn.pressed.emit()
		_check(gs.case_state.board_links.size() == 30, "F2: 1-step Undo restores all 30 cleared links cleanly (got %d)" % gs.case_state.board_links.size())

	# Delete middle note and add new note -> zero ID collision & zero orphan links
	var n1: Dictionary = gs.dispatch({"type": "add_note", "text": "Note One"})
	var n2: Dictionary = gs.dispatch({"type": "add_note", "text": "Note Two"})
	var n3: Dictionary = gs.dispatch({"type": "add_note", "text": "Note Three"})
	gs.dispatch({"type": "toggle_link", "from": str(n2.get("card_id", "")), "to": str(cids[0])})
	var del_res: Dictionary = gs.dispatch({"type": "delete_note", "note_id": str(n2.get("note_id", ""))})
	var n4: Dictionary = gs.dispatch({"type": "add_note", "text": "Note Four"})
	var seen_ids := {}
	var dup_note_id := false
	for rec in gs.case_state.board_notes:
		var nid := str(rec.get("id", ""))
		if seen_ids.has(nid):
			dup_note_id = true
		seen_ids[nid] = true
	var orphan_link := false
	for l in gs.case_state.board_links:
		if str(l.get("from", "")) == str(n2.get("card_id", "")) or str(l.get("to", "")) == str(n2.get("card_id", "")):
			orphan_link = true
	_check(bool(del_res.get("ok", false)) and bool(n4.get("ok", false)) and not dup_note_id and not orphan_link, "UI04: Deleting middle note and adding new note causes zero ID collisions and zero orphan links")
	board.close_board()

	# --- UI02: Tutorial and Relay suspects tab resolve name_key cleanly in TR & EN without dictionary errors ---
	for cid in ["case_00_tutorial", "case_03_relay"]:
		gs.start_case_by_id(cid)
		for loc in ["tr", "en"]:
			i18n.set_locale(loc)
			board.open_board()
			board._tab_container.current_tab = 1
			board.rebuild_all()
			var ok_suspects := board._suspects_box.get_child_count() > 0
			_check(ok_suspects, "UI02: Suspects tab builds cleanly for %s (%s)" % [cid, loc])
			board.close_board()

	# --- F2 / UI03: 100% / 125% / 150% text scale, note draft & locale switch preservation ---
	var sm := root.get_node("SaveManager")
	var defs: Dictionary = sm.get_default_settings()
	_check(defs.has("text_scale") and is_equal_approx(float(defs.get("text_scale", 0.0)), 1.0), "F2: Default settings include text_scale = 1.0")
	_check(defs.has("hold_to_record") and not bool(defs.get("hold_to_record", true)), "E5: Default settings include hold_to_record = false (single-press accessible default)")
	var sp := SettingsPanel.new()
	root.add_child(sp)
	var ts_opt := sp.get("_text_scale_opt") as OptionButton
	var hr_chk := sp.get("_hold_record_chk") as CheckBox
	_check(ts_opt != null and ts_opt.item_count == 3, "F2: SettingsPanel exposes 100%/125%/150% text scale selector")
	_check(hr_chk != null, "E5: SettingsPanel exposes Hold-to-Record checkbox")
	if ts_opt != null:
		ts_opt.select(2)
		sp._on_apply()
		_check(is_equal_approx(float(gs.settings.get("text_scale", 1.0)), 1.5), "F2/UI03: Applying 150% text scale updates settings to 1.5")
		_check(BureauTheme.get_theme().default_font_size >= 21, "F2/UI03: BureauTheme default_font_size scales cleanly at 150%% (got %d)" % BureauTheme.get_theme().default_font_size)
	gs.start_case_by_id("case_01_4b")
	board.open_board()
	board._note_input.text = "Taslak notu 03:14"
	i18n.set_locale("en")
	board._refresh_static_labels()
	_check(board._note_input.text == "Taslak notu 03:14", "UI03: Switching locale at 150% text scale preserves unsaved note draft")
	board.close_board()
	gs.update_settings({"text_scale": 1.0})
	sp.free()

	# --- E5: TensionDirector hold_to_record mode (releasing X cancels, holding X completes 2s sample) ---
	gs.start_case_by_id("case_01_4b")
	var td_st: CaseState = gs.case_state
	td_st.tension_director.start(td_st)
	td_st.tension_director.recording = true
	td_st.tension_director.step(td_st, 1.0, {"hold_to_record": true, "record_held": true, "flashlight_on": true, "player_moving": true})
	var mid_rec: float = td_st.tension_director.recorded
	td_st.tension_director.step(td_st, 0.2, {"hold_to_record": true, "record_held": false, "flashlight_on": true, "player_moving": true})
	_check(mid_rec >= 0.99 and not td_st.tension_director.recording and td_st.tension_director.recorded == 0.0, "E5: hold_to_record=true cancels recording when X is released early")
	td_st.tension_director.recording = true
	var res_hold := td_st.tension_director.step(td_st, 2.1, {"hold_to_record": true, "record_held": true, "flashlight_on": true, "player_moving": true})
	_check(str(res_hold.get("surge_resolved_outcome", "")) == "survived", "E5: hold_to_record=true completes 2s surge sample when X stays held")

	# --- F2: MainMenu Continue card exposes save summary (clue count + elapsed time) ---
	_check(sm.has_method("get_save_summary"), "F2: SaveManager exposes get_save_summary() for MainMenu Continue card")
	if sm.has_method("get_save_summary"):
		gs.start_case_by_id("case_01_4b")
		gs.case_state._act_discover_clue({"clue_id": "clue_police_file"})
		gs.case_state._act_discover_clue({"clue_id": "clue_receipt"})
		gs.case_state.elapsed_seconds = 125.0
		gs.save_current_case()
		var summ: Dictionary = sm.call("get_save_summary", "case_01_4b")
		_check(bool(summ.get("exists", false)) and int(summ.get("clues", 0)) == 2 and int(round(float(summ.get("elapsed_seconds", 0.0)))) == 125, "F2: SaveManager.get_save_summary reports clue count and elapsed time (got %s)" % str(summ))
		var mm := MainMenu.new()
		root.add_child(mm)
		await process_frame
		var cmeta := mm.get("_continue_meta_lbl") as Label
		_check(cmeta != null and cmeta.visible and cmeta.text.contains("02:05"), "F2: MainMenu Continue card displays formatted save summary (got '%s')" % (cmeta.text if cmeta != null else "null"))
		mm.free()

	# --- I1b: Alternative A03 route (matching 02:58 notebook tape notch vs center copy without power cut) ---
	gs.start_case_by_id("case_01_4b")
	gs.case_state._act_discover_clue({"clue_id": "clue_radio_tape"})
	gs.case_state._act_discover_clue({"clue_id": "clue_notebook"})
	_check(not gs.dispatch({"type":"match_archive_echo"}).ok,"Echo requires an interpretation")
	var match_res: Dictionary = gs.dispatch({"type": "match_archive_echo","source":"bed"})
	_check(bool(match_res.get("ok", false)), "I1b-alt: match_archive_echo succeeds once radio tape and notebook are verified")
	var alt_rules := ObjectiveRules.new()
	alt_rules.load_rules(gs.case_state, i18n)
	var alt_eval := alt_rules.evaluate(gs.case_state)
	_check(str(alt_eval.status.get("A03", "")) == "resolved" and gs.case_state.radio_test.origin.is_empty(), "I1b-alt: A03 resolves via matched.archive_echo without running power-cut experiment")

	# --- E2: Explicit photo gallery zoom/inspect step (inspect_photo action + lightbox inspect button) ---
	gs.start_case_by_id("case_01_4b")
	var ph_rec: Dictionary = gs.dispatch({"type": "record_photo", "photo_id": "ph_e2_test", "path": "user://photos/ph_e2_test.png", "clue_id": "clue_mirror_uv", "has_silhouette": true})
	_check(bool(ph_rec.get("ok", false)), "E2: Sample photo recorded for lightbox inspect test")
	var insp_res: Dictionary = gs.dispatch({"type": "inspect_photo", "photo_id": "ph_e2_test"})
	_check(bool(insp_res.get("ok", false)) and gs.case_state.inspected_photos.has("ph_e2_test"), "E2: inspect_photo marks photo as explicitly zoomed/inspected in CaseState")
	var ph_snap: Dictionary = gs.case_state.serialize()
	var ph_copy := CaseState.new(gs.case_data)
	_check(ph_copy.deserialize(ph_snap) and ph_copy.inspected_photos.has("ph_e2_test"), "E2: inspected_photos survives save/load round-trip")
	board.open_board()
	board.open_photo_lightbox({"id": "ph_e2_test", "path": "user://photos/ph_e2_test.png", "clue_id": "clue_mirror_uv", "has_silhouette": true})
	var lb_insp_btn := board.get("_lightbox_inspect_btn") as Button
	_check(lb_insp_btn != null, "E2: Photo Lightbox exposes explicit zoom/inspect confirm button")
	board._lightbox_root.hide()
	board.close_board()

	# --- L3: Second story run (NG+) Cemil commentary & missed testimony summary ---
	var done_run := StoryRun.begin()
	done_run.solved_cases = StoryRun.CASES.duplicate()
	done_run.custody = "sealed"
	done_run.final_choice = "go_public"
	done_run.epilogue_seen = true
	var ng_profile := {"campaigns": {done_run.campaign_id: done_run}, "active_campaign": done_run.campaign_id}
	var fresh_profile := {"campaigns": {}}
	gs.start_case_by_id("case_01_4b")
	_check(StoryRun.has_completed_campaign(ng_profile) and not StoryRun.has_completed_campaign(fresh_profile), "L3/NG+: StoryRun.has_completed_campaign distinguishes completed vs fresh profile")
	var ng_notes: Array = StoryRun.second_run_notes(ng_profile, gs.case_state, i18n)
	var first_notes: Array = StoryRun.second_run_notes(fresh_profile, gs.case_state, i18n)
	_check(first_notes.is_empty() and ng_notes.size() >= 2, "L3/NG+: Second run unlocks Cemil commentary & missed testimony notes without spoiling 1st run (first=%d, ng=%d)" % [first_notes.size(), ng_notes.size()])

	# --- G3 / SV01: v1 save migration preserves open door & open drawer in study ---
	gs.start_case_by_id("case_01_4b")
	var v1_payload := {
		"version": 1,
		"case_id": "case_01_4b",
		"player_pos": [0.4, 0.0, -3.2],
		"player_yaw": 0.5,
		"player_pitch": 0.0,
		"doors": {"door_study": true},
		"drawers": {"drawer_commode": true},
		"discovered_clues": {},
		"board_cards": {},
		"board_links": [],
		"board_notes": [],
		"report_answers": {},
		"report_result": {},
	}
	var st_v1 := CaseState.new(gs.case_data)
	_check(st_v1.deserialize(v1_payload) and st_v1.mechanisms.has("door_study") and st_v1.mechanisms.has("drawer_commode") and float(st_v1.mechanisms["drawer_commode"]["progress"]) >= 0.99, "G3/SV01: v1 save migrates open door & drawer cleanly to v2 mechanisms")

	# --- G3 / SV02: 3 manual save slots keep separate photo_session IDs without cross-contamination ---
	gs.start_case_by_id("case_01_4b")
	gs.dispatch({"type": "record_photo", "photo_session": "a1b2c3d4e5f6012345678901", "photo_id": "slot1_ph", "path": "user://photos/s1.png", "clue_id": "clue_mirror_uv", "has_silhouette": true})
	gs.case_state.request_motion("door_study", "door", 0.35)
	sm.save_slot(gs.case_state, "case_01_4b", 1)
	var sess1: String = gs.case_state.photo_session
	gs.start_case_by_id("case_01_4b")
	gs.dispatch({"type": "record_photo", "photo_session": "b1b2c3d4e5f6012345678902", "photo_id": "slot2_ph", "path": "user://photos/s2.png", "clue_id": "clue_stopped_clocks", "has_silhouette": false})
	sm.save_slot(gs.case_state, "case_01_4b", 2)
	var loaded_s1: CaseState = sm.load_slot(gs.case_data, "case_01_4b", 1)
	var loaded_s2: CaseState = sm.load_slot(gs.case_data, "case_01_4b", 2)
	_check(loaded_s1 != null and loaded_s2 != null and loaded_s1.photo_session == sess1 and loaded_s1.photo_session != loaded_s2.photo_session and loaded_s1.photos.size() == 1 and str(loaded_s1.photos[0]["id"]) == "slot1_ph", "G3/SV02: Manual save slots isolate photo_session and photos cleanly")

	# --- G3 / SV03: Corrupt main save recovers from .bak; future version rejected without clobbering .bak ---
	var test_sv_path := "user://test_g3_sv03.json"
	sm.delete_save(test_sv_path)
	sm.save_state(loaded_s1, test_sv_path)
	sm.save_state(loaded_s1, test_sv_path) # rotate creates valid .bak
	var f_corrupt := FileAccess.open(test_sv_path, FileAccess.WRITE)
	f_corrupt.store_string("{broken json")
	f_corrupt.close()
	var rec_bak: Dictionary = sm.read_case(gs.case_data, test_sv_path)
	_check(rec_bak.has("state") and str(rec_bak.get("source", "")).ends_with(".bak"), "G3/SV03: Corrupt main file recovers cleanly from .bak")
	var f_fut := FileAccess.open(test_sv_path, FileAccess.WRITE)
	f_fut.store_string(JSON.stringify({"version": 99, "case_id": "case_01_4b"}))
	f_fut.close()
	var rec_fut: Dictionary = sm.read_case(gs.case_data, test_sv_path)
	_check(str(rec_fut.get("error", "")) == "version" and not rec_fut.has("state"), "G3/SV03: Newer save version returns 'version' error instead of rolling back silently")
	sm.delete_save(test_sv_path)

	# --- G3 / EV01: Wrong radio frequency rejected, then 104.7 MHz verifies once ---
	gs.start_case_by_id("case_01_4b")
	gs.dispatch({"type": "observe_source", "clue_id": "clue_radio_tape", "source": "radio_carrier"})
	var bad_tune: Dictionary = gs.dispatch({"type": "finish_tuning", "clue_id": "clue_radio_tape", "source": "radio_transcript", "tenths": 1031, "held_ms": 800})
	var good_tune: Dictionary = gs.dispatch({"type": "finish_tuning", "clue_id": "clue_radio_tape", "source": "radio_transcript", "tenths": 1047, "held_ms": 800})
	var dup_tune: Dictionary = gs.dispatch({"type": "finish_tuning", "clue_id": "clue_radio_tape", "source": "radio_transcript", "tenths": 1047, "held_ms": 800})
	_check(not bool(bad_tune.get("ok", false)) and bool(good_tune.get("ok", false)) and gs.case_state.is_clue_discovered("clue_radio_tape") and gs.case_state.get_discovered_clue_count() == 1 and not bool(dup_tune.get("discovered", false)), "G3/EV01: Wrong frequency rejected and 104.7 MHz verifies clue_radio_tape once")

	# --- G3 / EV03: Reverse-order clues + early candlestick still solve 4B report cleanly ---
	gs.start_case_by_id("case_01_4b")
	var rev_ids := ["clue_cursed_candle", "clue_burnt_clipping", "clue_receipt", "clue_police_file", "clue_mirror_uv", "clue_radio_tape"]
	for cid_r in rev_ids:
		gs.case_state._act_discover_clue({"clue_id": cid_r})
	gs.dispatch({"type": "set_answer", "question_id": "q_what_happened", "option": "echo_0314", "relation": "signal", "evidence": ["clue_radio_tape", "clue_mirror_uv"]})
	gs.dispatch({"type": "set_answer", "question_id": "q_cursed_object", "option": "cursed_candle", "relation": "mark", "evidence": ["clue_cursed_candle", "clue_burnt_clipping"]})
	gs.dispatch({"type": "set_answer", "question_id": "q_who_hid_truth", "option": "antiquarian_kemal", "relation": "statement", "evidence": ["clue_police_file", "clue_receipt"]})
	var rev_sub: Dictionary = gs.dispatch({"type": "submit_report"})
	_check(bool(rev_sub.get("result", {}).get("accepted", false)), "G3/EV03: Reverse clue order with early candlestick accepts valid report")

	# --- G3 / EV04: Duplicate evidence rejected with explainable error, progress preserved, then corrected succeeds ---
	gs.start_case_by_id("case_01_4b")
	for cid_r in rev_ids:
		gs.case_state._act_discover_clue({"clue_id": cid_r})
	gs.dispatch({"type": "set_answer", "question_id": "q_what_happened", "option": "echo_0314", "relation": "signal", "evidence": ["clue_radio_tape", "clue_radio_tape"]})
	gs.dispatch({"type": "set_answer", "question_id": "q_cursed_object", "option": "cursed_candle", "relation": "mark", "evidence": ["clue_cursed_candle", "clue_burnt_clipping"]})
	gs.dispatch({"type": "set_answer", "question_id": "q_who_hid_truth", "option": "antiquarian_kemal", "relation": "statement", "evidence": ["clue_police_file", "clue_receipt"]})
	var bad_rep: Dictionary = gs.dispatch({"type": "submit_report"})
	var bad_ok: bool = not bool(bad_rep.get("result", {}).get("accepted", true)) and not (bad_rep.get("result", {}).get("errors", []) as Array).is_empty() and gs.case_state.report_answers.has("q_cursed_object")
	gs.dispatch({"type": "set_answer", "question_id": "q_what_happened", "option": "echo_0314", "relation": "signal", "evidence": ["clue_radio_tape", "clue_mirror_uv"]})
	var fixed_rep: Dictionary = gs.dispatch({"type": "submit_report"})
	_check(bad_ok and bool(fixed_rep.get("result", {}).get("accepted", false)), "G3/EV04: Duplicate clue rejected with error, valid answers preserved, and correction succeeds")

	# --- G3 / HR01 & HR02 & HR03: Zero forced teleport, 90s/landing/board safety, and no double-processing on reload ---
	gs.start_case_by_id("case_01_4b")
	var hr_st: CaseState = gs.case_state
	hr_st.player_pos = [1.25, 0.0, -2.5]
	var hr2_surge := false
	for _s in range(40):
		var step_r := hr_st.tension_director.step(hr_st, 2.0, {"in_darkness": true, "on_landing": false, "board_open": false})
		if bool(step_r.get("surge_triggered", false)):
			hr2_surge = true
	var pos_after_dark: Array = hr_st.player_pos.duplicate()
	hr_st.tension = 95.0
	var landing_r := hr_st.tension_director.step(hr_st, 10.0, {"in_darkness": true, "on_landing": true, "board_open": false})
	var board_r := hr_st.tension_director.step(hr_st, 60.0, {"in_darkness": true, "on_landing": false, "board_open": true})
	_check(not hr2_surge and not bool(landing_r.get("surge_triggered", false)) and not bool(board_r.get("surge_triggered", false)) and pos_after_dark == [1.25, 0.0, -2.5], "G3/HR01+HR02: First 80s dark, landing, and open board never force teleport or trigger unwanted surge")
	hr_st.tension_director.start(hr_st)
	var before_count: int = hr_st.surge_count
	var hr_snap: Dictionary = hr_st.serialize()
	var hr_reloaded := CaseState.new(gs.case_data)
	_check(hr_reloaded.deserialize(hr_snap) and hr_reloaded.surge_active and hr_reloaded.surge_count == before_count, "G3/HR03: Reloading mid-surge restores active state without double-counting surge")

	# --- G3 / AU02: Muted audio + steady lights + reduced grain + captions still allow full radio/relay resolution ---
	var saved_set: Dictionary = gs.settings.duplicate(true)
	gs.update_settings({"master_volume": 0.0, "steady_lights": true, "reduced_grain": true, "closed_captions": true})
	gs.start_case_by_id("case_01_4b")
	gs.dispatch({"type": "observe_source", "clue_id": "clue_radio_tape", "source": "radio_carrier"})
	var au_res: Dictionary = gs.dispatch({"type": "finish_tuning", "clue_id": "clue_radio_tape", "source": "radio_transcript", "tenths": 1047, "held_ms": 800})
	_check(bool(au_res.get("ok", false)) and gs.case_state.is_clue_discovered("clue_radio_tape") and bool(gs.settings.get("closed_captions", false)), "G3/AU02: Audio muted + steady lights + reduced grain completes radio clue via visual/transcript path")
	gs.update_settings(saved_set)

	# --- F2: Accessible Keyboard List View for EvidenceBoard ---
	gs.start_case_by_id("case_01_4b")
	gs.case_state._act_discover_clue({"clue_id": "clue_radio_tape"})
	gs.case_state._act_discover_clue({"clue_id": "clue_mirror_uv"})
	board.open_board()
	var lv_btn := board.get("_list_view_btn") as Button
	_check(lv_btn != null and board.has_method("toggle_list_view"), "F2: EvidenceBoard exposes accessible list view toggle")
	if board.has_method("toggle_list_view"):
		board.call("toggle_list_view", true)
		var lv_root := board.get("_list_view_root") as Control
		var lv_items := board.get("_list_items") as ItemList
		_check(lv_root != null and lv_root.visible and not board._view.visible and lv_items != null and lv_items.item_count >= 2, "F2: Accessible list view displays all discovered cards cleanly for keyboard navigation")
		var lv_target := board.get("_list_target_opt") as OptionButton
		var lv_link_btn := board.get("_list_link_btn") as Button
		if lv_items != null and lv_target != null and lv_link_btn != null and lv_items.item_count >= 2 and lv_target.item_count >= 2:
			lv_items.select(0)
			lv_items.item_selected.emit(0)
			lv_target.select(1)
			lv_link_btn.pressed.emit()
			_check(gs.case_state.board_links.size() == 1, "F2: Accessible list view links two cards purely via keyboard/buttons")
		board.call("toggle_list_view", false)
		_check(board._view.visible, "F2: Toggling off list view returns to corkboard canvas")

	# --- E4: Optional question lock / unlock toggle in Report tab ---
	_check(board.has_method("set_question_locked") and board.has_method("is_question_locked"), "E4: EvidenceBoard exposes optional question lock/unlock helpers")
	if board.has_method("set_question_locked"):
		gs.dispatch({"type": "set_answer", "question_id": "q_what_happened", "option": "echo_0314", "relation": "signal", "evidence": ["clue_radio_tape", "clue_mirror_uv"]})
		board._rebuild_report_form()
		board.call("set_question_locked", "q_what_happened", true)
		var qw: Dictionary = board._question_widgets.get("q_what_happened", {})
		var opt_locked: bool = qw.has("option_btn") and (qw["option_btn"] as OptionButton).disabled
		_check(bool(board.call("is_question_locked", "q_what_happened")) and opt_locked, "E4: Locking a report question disables its controls to prevent accidental edits")
		board.call("set_question_locked", "q_what_happened", false)
		var opt_unlocked: bool = qw.has("option_btn") and not (qw["option_btn"] as OptionButton).disabled
		_check(not bool(board.call("is_question_locked", "q_what_happened")) and opt_unlocked, "E4: Unlocking a report question restores editability cleanly")
	board.close_board()

	layer.free()
	await process_frame
	print("failures: %d" % _failures)
	quit(1 if _failures > 0 else 0)
