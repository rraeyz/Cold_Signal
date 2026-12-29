extends SceneTree
## Narrative, deduction, E4 link-note, J2 reader-locale, I1b objective, and M2 regression probe.

var _failures := 0


func _check(ok: bool, msg: String) -> void:
	if ok:
		print("  [PASS] ", msg)
	else:
		_failures += 1
		push_error("FAIL: " + msg)
		print("  [FAIL] ", msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== Cold Signal Story & Board Regression Probe (E4/J2/I1b/M2) ===")
	var gs := root.get_node("GameSession")
	var i18n := root.get_node("I18n")

	# --- E4: Keyboard link-note editing, midpoint display & persistence ---
	gs.start_case_by_id("case_01_4b")
	gs.dispatch({"type": "discover_clue", "clue_id": "clue_receipt"})
	gs.dispatch({"type": "discover_clue", "clue_id": "clue_cursed_candle"})
	gs.dispatch({"type": "toggle_link", "from": "clue_receipt", "to": "clue_cursed_candle", "relation": "mark"})
	var edit_res: Dictionary = gs.dispatch({
		"type": "set_link_note",
		"from": "clue_cursed_candle",
		"to": "clue_receipt",
		"note": "KS-78 matches receipt margin",
	})
	_check(bool(edit_res.get("ok", false)), "E4: CaseState supports set_link_note without deleting existing link")
	_check(gs.case_state.board_links.size() == 1 and str(gs.case_state.board_links[0].get("note", "")) == "KS-78 matches receipt margin", "E4: Link free-text note persists in canonical link entry")
	var restored_e4 := CaseState.new(gs.case_data)
	_check(restored_e4.deserialize(gs.case_state.serialize()) and str(restored_e4.board_links[0].get("note", "")) == "KS-78 matches receipt margin", "E4: Link note survives serialize/deserialize round-trip")

	var board := EvidenceBoardUI.new()
	root.add_child(board)
	board.open_board()
	await process_frame
	board._show_card_detail("clue_receipt")
	var ln_input := board.get("_link_note_input") as LineEdit
	var ln_box := board.get("_link_note_box") as Control
	_check(ln_input != null and ln_box != null and ln_box.visible, "E4: EvidenceBoard exposes link-note editor for selected linked card")
	if ln_input != null:
		_check(ln_input.text == "KS-78 matches receipt margin", "E4: Link-note editor populates existing note")
		ln_input.text = "Same blue ink and stamp"
		ln_input.text_submitted.emit(ln_input.text)
		_check(str(gs.case_state.board_links[0].get("note", "")) == "Same blue ink and stamp", "E4: Submitting link-note via keyboard Enter updates CaseState")
	_check(board.has_method("get_link_badge_text") and str(board.call("get_link_badge_text", gs.case_state.board_links[0])) == "Same blue ink and stamp", "E4: Board renders free-text note on link midpoint badge")
	board.close_board()
	board.free()
	await process_frame

	# --- J2: doc.hs.ks78.note text & locale switch preserves verified_hotspots ---
	i18n.set_locale("tr")
	_check(str(i18n.t("doc.hs.ks78.note")).contains("Satıcı ne demişti"), "J2: Turkish doc.hs.ks78.note points to sales receipt and antiquarian statement")
	i18n.set_locale("en")
	_check(str(i18n.t("doc.hs.ks78.note")).to_lower().contains("receipt"), "J2: English doc.hs.ks78.note points to sales receipt")
	gs.start_case_by_id("case_01_4b")
	gs.dispatch({"type": "set_drawer_open", "drawer_id": "drawer_commode", "open": true})
	gs.case_state.record_travel("drawer_commode", 1.0)
	gs.dispatch({"type": "observe_source", "source": "receipt_seen", "clue_id": "clue_receipt"})
	var reader := DocumentReaderOverlay.new()
	root.add_child(reader)
	_check(reader.open_document("clue_receipt"), "J2: Receipt opens in DocumentReaderOverlay")
	_check(reader.click_hotspot("hs_ks78"), "J2: KS-78 hotspot verifies cleanly")
	var hdr_en := reader._header.text
	i18n.set_locale("tr")
	await process_frame
	_check(reader.verified_hotspots.has("hs_ks78"), "J2: Switching locale keeps verified hotspot mark intact")
	_check(reader._header.text != hdr_en, "J2: Switching locale refreshes open document header without clearing marks")
	i18n.set_locale("en")
	reader.close_document()
	reader.free()
	await process_frame

	# --- I1b: A06, A08 & all 3 story case objective rules ---
	var rules := ObjectiveRules.new()
	for cid in ObjectiveRules.CASES:
		var entry: Dictionary = gs.get_case_entry(cid)
		var cd := CaseData.load_from_file(str(entry.data_path))
		var st := CaseState.new(cd)
		_check(rules.load_rules(st, i18n), "I1b: ObjectiveRules validates %s cleanly" % cid)
	var cd4b := CaseData.load_from_file()
	var st4b := CaseState.new(cd4b)
	rules.load_rules(st4b, i18n)
	var ids_4b: Array = rules.rules.map(func(r: Dictionary) -> String: return str(r.id))
	_check(ids_4b.has("A06") and ids_4b.has("A08"), "I1b: case_01_4b.json includes A06 (service/unsearched lead) and A08 (custody handoff)")
	st4b.discovered_clues["clue_eviction_note"] = {"badges": [], "photos": []}
	var eval_a06 := rules.evaluate(st4b)
	_check(eval_a06.status.get("A06", "") in ["active", "available"], "I1b: A06 activates after reading eviction notice")
	st4b.discovered_clues["clue_police_file"] = {"badges": [], "photos": []}
	_check(rules.evaluate(st4b).status.get("A06", "") == "resolved", "I1b: A06 resolves once police search record is verified")
	st4b.report_submitted = true
	_check(rules.evaluate(st4b).status.get("A08", "") in ["active", "available"], "I1b: A08 activates after report acceptance before custody choice")
	st4b.story = StoryRun.begin()
	st4b.story.custody = "sealed"
	_check(rules.evaluate(st4b).status.get("A08", "") == "resolved", "I1b: A08 resolves once custody handoff is chosen")

	# --- M2: Narrative & Puzzle Regressions (STORY01-05, PUZ01-03, END01-02) ---
	# STORY01+02: Radio before file never leaks Nermin or falsely claims '03:14'
	var radio_clue: Dictionary = cd4b.get_clue("clue_radio_tape")
	var radio_blob := ""
	for line in radio_clue.get("transcript_lines", []):
		radio_blob += " " + str(i18n.t(str(line.get("text_key", ""))))
	_check(not radio_blob.to_lower().contains("nermin") and not radio_blob.contains("03:14"), "M2/STORY01+02: 02:58 tape never leaks Nermin or falsely claims '03:14'")

	# STORY03: Solving 4B without eviction note or suspect interrogation succeeds via verified proof pairs
	var st_s3 := CaseState.new(cd4b)
	for cid in ["clue_radio_tape", "clue_stopped_clocks", "clue_cursed_candle", "clue_burnt_clipping", "clue_receipt", "clue_police_file"]:
		st_s3.discovered_clues[cid] = {"badges": [], "photos": []}
	st_s3.apply_action({"type": "set_answer", "question_id": "q_what_happened", "option": "echo_0314", "evidence": ["clue_radio_tape", "clue_stopped_clocks"], "relation": "signal"})
	st_s3.apply_action({"type": "set_answer", "question_id": "q_cursed_object", "option": "cursed_candle", "evidence": ["clue_cursed_candle", "clue_burnt_clipping"], "relation": "mark"})
	st_s3.apply_action({"type": "set_answer", "question_id": "q_who_hid_truth", "option": "antiquarian_kemal", "evidence": ["clue_receipt", "clue_police_file"], "relation": "statement"})
	var s3_res := DeductionEngine.evaluate(cd4b, st_s3)
	_check(bool(s3_res.get("accepted", false)) and not st_s3.is_clue_discovered("clue_eviction_note") and st_s3.testimony.is_empty(), "M2/STORY03: 4B solves cleanly without eviction notice or interrogation")

	# PUZ01: Scanning one clue with multiple tools never counts as two separate clues
	var st_p1 := CaseState.new(cd4b)
	st_p1.apply_action({"type": "observe_source", "source": "brass_seen", "clue_id": "clue_cursed_candle"})
	st_p1.apply_action({"type": "inspect_stamp", "source": "brass_stamp", "clue_id": "clue_cursed_candle"})
	st_p1.apply_action({"type": "measure_brass", "source": "brass_uv", "clue_id": "clue_cursed_candle"})
	st_p1.apply_action({"type": "measure_brass", "source": "brass_emf", "clue_id": "clue_cursed_candle"})
	_check(st_p1.discovered_clues.size() == 1 and st_p1.is_clue_discovered("clue_cursed_candle"), "M2/PUZ01: Multiple forensic scans on one clue never inflate clue count")

	# PUZ03: Live rhythm (J7) rejects repeating the same question twice
	var rt := RelayTest.new()
	rt.offsets = [0, -15, 10]
	rt.isolated = true
	var q_opts := rt.options()
	var r1 := rt.apply({"command": "send", "pattern": q_opts[0], "request_id": 1})
	var r_dup := rt.apply({"command": "send", "pattern": q_opts[0], "request_id": 2})
	var r2 := rt.apply({"command": "send", "pattern": q_opts[1], "request_id": 2})
	_check(r1 and not r_dup and r2, "M2/PUZ03: Relay live rhythm rejects duplicate question and accepts two distinct questions")

	# END01: 2 custody x 2 final choices x 3 rescue outcomes all produce coherent StoryRun records & epilogues
	var end01_ok := true
	for custody in ["sealed", "sampled"]:
		for final_c in StoryRun.CHOICES:
			for rescue_s in ["confirmed", "team_sent", "unresolved"]:
				var run := StoryRun.begin()
				run.solved_cases = StoryRun.CASES.duplicate()
				run.custody = custody
				run.rescue = rescue_s
				run.dispatch_request_id = "" if rescue_s == "unresolved" else "req-001"
				run.final_choice = final_c
				if not StoryRun.valid(run) or not StoryRun.complete(run) or StoryRun.epilogue(run, i18n).is_empty():
					end01_ok = false
	_check(end01_ok, "M2/END01: All 12 combinations (2 custody x 2 final x 3 rescue) validate and render epilogue")

	# END02: Starting a fresh story case after Karasu Complex leaves story history clean
	gs.start_case_by_id("case_complex_karasu")
	gs.start_case_by_id("case_01_4b")
	_check(gs.case_state.story.is_empty() and not gs.case_state.report_submitted, "M2/END02: New campaign after Karasu Complex starts with clean story state")

	# --- J4: 3-step progressive carbon alignment hint (idea -> location -> twin-hole action) ---
	gs.start_case_by_id("case_02_karasu")
	var carbon_ui := CarbonOverlay.new()
	root.add_child(carbon_ui)
	var seen_hints: Array[String] = []
	carbon_ui.feedback.connect(func(k: String) -> void: seen_hints.append(k))
	carbon_ui.refresh()
	_check(carbon_ui.buttons.has("hint"), "J4: CarbonOverlay exposes progressive hint button")
	if carbon_ui.buttons.has("hint"):
		seen_hints.clear()
		for _i in 3:
			(carbon_ui.buttons["hint"] as Button).pressed.emit()
		_check(seen_hints == ["carbon.hint_1", "carbon.hint_2", "carbon.hint_3"], "J4: Progressive hint steps through all 3 tiers (got %s)" % str(seen_hints))
		_check(i18n.has_key("carbon.hint_3", "tr") and str(i18n.t("carbon.hint_3")).length() > 8, "J4: 3rd-tier carbon hint is localized in EN and TR")
	carbon_ui.free()
	await process_frame

	# --- J6: Resetting RelayConsole track alignment never deletes verified evidence ---
	gs.start_case_by_id("case_03_relay")
	gs.dispatch({"type": "discover_clue", "clue_id": RelayTest.TAPE})
	gs.dispatch({"type": "discover_clue", "clue_id": RelayTest.REEL})
	var rconsole := RelayConsole.new()
	root.add_child(rconsole)
	_check(rconsole.open_console(), "J6: RelayConsole opens with tape discovered")
	gs.dispatch({"type": "relay_test", "command": "move", "row": 1, "offset": -15})
	gs.dispatch({"type": "relay_test", "command": "move", "row": 2, "offset": 10})
	var reset_btn := rconsole.get("_reset") as Button
	_check(reset_btn != null, "J6: RelayConsole exposes alignment reset button")
	if reset_btn != null:
		reset_btn.pressed.emit()
		_check(gs.case_state.relay_test.offsets == [0, 0, 0], "J6: Reset returns track offsets to [0, 0, 0]")
		_check(gs.case_state.is_clue_discovered(RelayTest.TAPE) and gs.case_state.is_clue_discovered(RelayTest.REEL), "J6: Resetting alignment preserves discovered tape & reel evidence")
	# Once isolated, reset must not undo isolation or delete evidence
	gs.dispatch({"type": "relay_test", "command": "move", "row": 1, "offset": -15})
	gs.dispatch({"type": "relay_test", "command": "move", "row": 2, "offset": 10})
	gs.dispatch({"type": "relay_test", "command": "isolate"})
	var post_reset: Dictionary = gs.dispatch({"type": "relay_test", "command": "reset"})
	_check(not bool(post_reset.get("ok", false)) and gs.case_state.relay_test.isolated, "J6: Reset after isolation is rejected and preserves isolated signal")
	rconsole.close_console()
	rconsole.free()
	await process_frame

	print("failures: %d" % _failures)
	quit(1 if _failures > 0 else 0)
