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

	# --- I1b: on_first_resolve one-shot journal insights ---
	gs.start_case_by_id("case_01_4b")
	var ob_rules := ObjectiveRules.new()
	_check(ob_rules.load_rules(gs.case_state, i18n), "I1b-insights: case_01_4b rules load")
	var bad_insights := ob_rules.rules.duplicate(true)
	bad_insights[0]["on_first_resolve"] = ["missing.insight.key"]
	_check(not ObjectiveRules.validate(bad_insights, gs.case_state, i18n), "I1b-insights: validate rejects unlocalized on_first_resolve key")
	_check(ob_rules.has_method("sync_insights"), "I1b-insights: ObjectiveRules exposes sync_insights()")
	if ob_rules.has_method("sync_insights"):
		gs.dispatch({"type": "observe_source", "clue_id": "clue_radio_tape", "source": "radio_carrier"})
		gs.dispatch({"type": "finish_tuning", "clue_id": "clue_radio_tape", "source": "radio_transcript", "tenths": 1047, "held_ms": 800})
		gs.dispatch({"type": "set_radio_plug", "connected": false})
		gs.case_state.radio_test.advance(9.1, "hallway", false)
		var unlocked: Array = ob_rules.call("sync_insights", gs.case_state)
		_check(unlocked.has("journal.4b.signal_repeats"), "I1b-insights: Resolving A03 unlocks journal.4b.signal_repeats once")
		var replay_unlocked: Array = ob_rules.call("sync_insights", gs.case_state)
		_check(replay_unlocked.is_empty(), "I1b-insights: Re-evaluating does not re-emit already unlocked insight")
		var snap: Dictionary = gs.case_state.serialize()
		var restored_ins := CaseState.new(gs.case_data)
		_check(restored_ins.deserialize(snap), "I1b-insights: State with resolved_insights deserializes cleanly")
		var post_load_unlocked: Array = ob_rules.call("sync_insights", restored_ins)
		_check(post_load_unlocked.is_empty(), "I1b-insights: Save reload never replays on_first_resolve side effects")
		var nb := FieldNotebookOverlay.new()
		root.add_child(nb)
		nb.open_notebook()
		_check(nb._notes_log.get_parsed_text().contains(i18n.t("journal.4b.signal_repeats")), "I1b-insights: FieldNotebookOverlay displays unlocked journal insight")
		nb.close_notebook()
		nb.free()
		await process_frame

	# --- L1: Legacy profile migration (no campaign_id) ---
	var sm_node := root.get_node("SaveManager")
	_check(sm_node.has_method("migrate_legacy_profile"), "L1: SaveManager exposes migrate_legacy_profile()")
	if sm_node.has_method("migrate_legacy_profile"):
		var legacy_open: Dictionary = sm_node.call("migrate_legacy_profile", {
			"ranks": {"case_01_4b": "A", "case_02_karasu": "S", "case_03_relay": "A"}
		})
		var eval_open := MetaBoardOverlay.evaluate_campaign_ending(legacy_open)
		_check(not eval_open.unlocked and eval_open.solved_count == 3 and StoryRun.complete(eval_open.run), "L1: Legacy 3-rank profile without ending_id migrates cleanly for final review without auto-unlock")
		var legacy_sealed: Dictionary = sm_node.call("migrate_legacy_profile", {
			"ranks": {"case_01_4b": "S", "case_02_karasu": "S", "case_03_relay": "S"},
			"ending_id": "true_ending_sealed"
		})
		var eval_sealed := MetaBoardOverlay.evaluate_campaign_ending(legacy_sealed)
		_check(eval_sealed.unlocked and eval_sealed.ending_id == "true_ending_sealed" and eval_sealed.run.get("final_choice", "") == "seal_file", "L1: Legacy profile preserves existing true_ending_sealed")
		var legacy_partial: Dictionary = sm_node.call("migrate_legacy_profile", {
			"ranks": {"case_01_4b": "S", "case_02_karasu": "A"}
		})
		var eval_partial := MetaBoardOverlay.evaluate_campaign_ending(legacy_partial)
		_check(not eval_partial.unlocked and eval_partial.solved_count == 0, "L1: Legacy 2-rank profile does not fabricate a complete campaign")

	# --- M2 / STORY04: Early dispatch + R07 produces single dispatch & single confirmation ---
	gs.start_case_by_id("case_03_relay")
	gs.dispatch({"type": "discover_clue", "clue_id": CaseState.SLIP})
	gs.dispatch({"type": "trace_call", "origin": "B-17"})
	var d1: Dictionary = gs.dispatch({"type": "dispatch_team", "entrance": "adjacent"})
	var d2: Dictionary = gs.dispatch({"type": "dispatch_team", "entrance": "adjacent"})
	_check(bool(d1.get("ok", false)) and str(d1.get("request_id", "")) == str(d2.get("request_id", "")), "M2/STORY04: Repeat dispatch reuses the single dispatch request_id")
	var conf1: Dictionary = gs.dispatch({"type": "operator_reply", "request_id": str(d1.get("request_id", ""))})
	var d3: Dictionary = gs.dispatch({"type": "dispatch_team", "entrance": "adjacent"})
	_check(bool(conf1.get("ok", false)) and gs.case_state.rescue == "confirmed" and str(d3.get("request_id", "")) == str(d1.get("request_id", "")), "M2/STORY04: Confirmation stays confirmed and single dispatch never downgrades")

	# --- M2 / STORY05: Incomplete verdict / 2 reports / different slots never auto-unlocks ending ---
	var two_case_run := StoryRun.begin()
	two_case_run.solved_cases = ["case_01_4b", "case_02_karasu"]
	two_case_run.custody = "sealed"
	var prof_s5 := {"campaigns": {two_case_run.campaign_id: two_case_run}, "active_campaign": two_case_run.campaign_id}
	var eval_s5 := MetaBoardOverlay.evaluate_campaign_ending(prof_s5)
	_check(not eval_s5.unlocked and eval_s5.ending_id == "locked", "M2/STORY05: Two solved reports never auto-unlock ending")
	var undecided_run := StoryRun.begin()
	undecided_run.solved_cases = StoryRun.CASES.duplicate()
	undecided_run.custody = "sampled"
	var prof_s5b := {"campaigns": {undecided_run.campaign_id: undecided_run}, "active_campaign": undecided_run.campaign_id}
	var eval_s5b := MetaBoardOverlay.evaluate_campaign_ending(prof_s5b)
	_check(not eval_s5b.unlocked and eval_s5b.ending_id == "locked", "M2/STORY05: Three reports without explicit final choice never auto-reveal go_public")

	# --- M2 / PUZ02: J4 scale independence & J6 silent completion ---
	gs.start_case_by_id("case_02_karasu")
	gs.dispatch({"type": "discover_clue", "clue_id": "clue_k2_inventory_ledger"})
	var c_scaled := CarbonOverlay.new()
	c_scaled.scale = Vector2(1.5, 1.5)
	root.add_child(c_scaled)
	c_scaled.refresh()
	gs.dispatch({"type": "align_carbon", "command": "rotate"})
	gs.dispatch({"type": "align_carbon", "command": "rotate"})
	gs.dispatch({"type": "align_carbon", "command": "up"})
	gs.dispatch({"type": "align_carbon", "command": "hydrotherapy"})
	c_scaled.refresh()
	_check(gs.case_state.carbon.verified, "M2/PUZ02: J4 CarbonSheet solves identically under non-1.0 UI scale")
	c_scaled.free()
	gs.start_case_by_id("case_03_relay")
	var prev_master: float = float(gs.settings.get("master_volume", 0.85))
	gs.settings["master_volume"] = 0.0
	gs.dispatch({"type": "discover_clue", "clue_id": RelayTest.TAPE})
	gs.dispatch({"type": "discover_clue", "clue_id": RelayTest.REEL})
	gs.dispatch({"type": "relay_test", "command": "move", "row": 1, "offset": -15})
	gs.dispatch({"type": "relay_test", "command": "move", "row": 2, "offset": 10})
	gs.dispatch({"type": "relay_test", "command": "isolate"})
	var q_silent: Array = gs.case_state.relay_test.options()
	gs.dispatch({"type": "relay_test", "command": "send", "pattern": q_silent[0], "request_id": 1})
	gs.dispatch({"type": "relay_test", "command": "send", "pattern": q_silent[1], "request_id": 2})
	gs.dispatch({"type": "relay_test", "command": "identify", "channel": gs.case_state.relay_test.live_channel()})
	_check(gs.case_state.relay_test.isolated and gs.case_state.relay_test.verified, "M2/PUZ02: J6 RelayConsole completes cleanly with audio muted")
	gs.settings["master_volume"] = prev_master
	await process_frame

	# --- M2 / MOT01: Pre-contact & post-contact motion cancel leaves consistent state without duplicate events ---
	gs.start_case_by_id("case_01_4b")
	var pre_seq: int = gs.case_state.action_seq
	gs.case_state.request_motion("door_study", "door", 0.4)
	gs.case_state.request_motion("door_study", "door", 0.0)
	_check(float(gs.case_state.mechanisms["door_study"]["target"]) == 0.0 and gs.case_state.action_seq == pre_seq, "M2/MOT01: Pre-contact cancel returns door target to 0 cleanly without bogus action_seq bump")
	var p_off: Dictionary = gs.dispatch({"type": "set_radio_plug", "connected": false})
	var p_dup: Dictionary = gs.dispatch({"type": "set_radio_plug", "connected": false})
	_check(bool(p_off.get("changed", false)) and not bool(p_dup.get("changed", true)), "M2/MOT01: Post-contact plug release does not fire duplicate state change")

	# --- M2 / MOT03: Scene switch during active radio power experiment never leaks into next case ---
	gs.start_case_by_id("case_01_4b")
	gs.dispatch({"type": "observe_source", "clue_id": "clue_radio_tape", "source": "radio_carrier"})
	gs.dispatch({"type": "finish_tuning", "clue_id": "clue_radio_tape", "source": "radio_transcript", "tenths": 1047, "held_ms": 800})
	gs.dispatch({"type": "set_radio_plug", "connected": false})
	gs.case_state.radio_test.advance(4.0, "hallway", false)
	var old_case_state: CaseState = gs.case_state
	gs.start_case_by_id("case_02_karasu")
	old_case_state.radio_test.advance(6.0, "hallway", false)
	_check(gs.active_case_id == "case_02_karasu" and gs.case_state.radio_test.origin.is_empty() and gs.case_state.case_id == "case_02_karasu", "M2/MOT03: Advancing detached 4B experiment never mutates active Karasu case")

	# --- L3: ColdCaseEngine distinct Complex Orhan key, 1000-seed uniqueness/determinism, relaxed mode & tutorial E5 sync ---
	var has_story_orhan_collision := false
	var has_complex_orhan := false
	for sp in ColdCaseEngine.SUSPECT_POOL:
		if str(sp.get("id", "")) == "dr_orhan":
			has_story_orhan_collision = true
		if str(sp.get("id", "")) == "complex_orhan_kaya":
			has_complex_orhan = true
	_check(not has_story_orhan_collision and has_complex_orhan, "L3: ColdCaseEngine uses complex_orhan_kaya distinct from story dr_orhan")
	var eng_a := ColdCaseEngine.new()
	var eng_b := ColdCaseEngine.new()
	var br_a: Dictionary = eng_a.generate_operation("KARASU-0314")
	var br_b: Dictionary = eng_b.generate_operation("KARASU-0314")
	_check(int(br_a.get("generator_version", 0)) >= 2, "L3: ColdCaseEngine exports generator_version >= 2")
	_check(br_a == br_b and not str(br_a.get("verification_path", "")).is_empty() and not str(br_a.get("elimination_path", "")).is_empty(), "L3: ColdCaseEngine produces deterministic briefing with verification and elimination paths")
	var all_1000_valid := true
	var bad_seed := ""
	for i in range(1000):
		var sc := "KARASU-%04d" % i
		var e_seed := ColdCaseEngine.new()
		var br_s: Dictionary = e_seed.generate_operation(sc)
		if not ColdCaseEngine.CORE_ROOMS.has(str(br_s.get("core_room_id", ""))) or not e_seed.has_method("validate_unique_solution") or not bool(e_seed.call("validate_unique_solution")):
			all_1000_valid = false
			bad_seed = sc
			break
	_check(all_1000_valid, "L3: 1,000 ColdCaseEngine seeds all yield reachable core room & unique culprit (first bad=%s)" % bad_seed)
	var eng_rel := ColdCaseEngine.new()
	eng_rel.generate_operation("KARASU-0314", true)
	var w_rel: Dictionary = eng_rel.lock_in_warrant(str(eng_rel.crime_scenario.get("id", "")), eng_rel.true_suspect_id, eng_rel.catalyst_id)
	_check(bool(w_rel.get("accepted", false)) and eng_rel.containment_complete and eng_rel.containment_remaining == 0.0, "L3: Relaxed mode skips 45s containment countdown")
	i18n.set_locale("tr")
	var tut_tr: String = i18n.t("report.tut.q1.opt_correct")
	i18n.set_locale("en")
	var tut_en: String = i18n.t("report.tut.q1.opt_correct")
	i18n.set_locale("tr")
	_check(tut_tr.contains("2 sn") and tut_tr.contains("X") and tut_en.contains("2 seconds") and tut_en.contains("X"), "L3: Tutorial protocol matches E5 (2s light-off or X record, no 4s forced darkness)")

	# --- E5: PsychDirector non-repetition, safe non-evidence decor guard & deserialize ---
	var pd := PsychDirector.new(40314)
	var repeated_micro := false
	var prev_ev := ""
	for _k in range(24):
		var ev := pd.pick_micro_event(70.0, "living_room")
		if ev == prev_ev and not ev.is_empty():
			repeated_micro = true
			break
		prev_ev = ev
	_check(not repeated_micro, "E5: PsychDirector never repeats the exact same micro-event back-to-back")
	var study_shifts: Array = []
	for visit_i in range(6):
		pd.record_room_entry("hallway", 80.0)
		var res_st := pd.record_room_entry("study", 80.0)
		if not str(res_st.get("shift", "")).is_empty():
			study_shifts.append(str(res_st["shift"]))
	_check(not study_shifts.has("drawer_half_ajar"), "E5: PsychDirector never applies drawer_half_ajar in study (protects receipt drawer)")
	_check(pd.has_method("deserialize"), "E5: PsychDirector exposes deserialize() for room memory persistence")
	if pd.has_method("deserialize"):
		var pd_copy := PsychDirector.new(1)
		pd_copy.call("deserialize", pd.serialize())
		_check(pd_copy.get_room_familiarity("study") == pd.get_room_familiarity("study"), "E5: PsychDirector room familiarity survives serialize/deserialize")

	# --- H2: Kemal single-pedestal objection ("Was it there when I sold it?") ---
	gs.start_case_by_id("case_01_4b")
	gs.case_state._act_discover_clue({"clue_id": "clue_cursed_candle"})
	gs.case_state.stamp_seen = true
	var ped_res: Dictionary = gs.dispatch({"type": "present_evidence", "statement": "k_s2", "clue_id": "clue_cursed_candle"})
	_check(bool(ped_res.get("ok", false)) and not bool(ped_res.get("exposed", true)) and str(ped_res.get("message", "")) == "interrog.kemal.pedestal_alone", "H2: Presenting candlestick alone to Kemal k_s2 returns specific sale-time objection (got %s)" % str(ped_res.get("message", "")))
	_check(i18n.has_key("interrog.kemal.pedestal_alone", "tr") and i18n.has_key("interrog.kemal.pedestal_alone", "en"), "H2: interrog.kemal.pedestal_alone is localized in TR and EN")

	# --- H2: Statement source_date metadata & archived/unreachable witness label ---
	var raw_int: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/interrogations.json"))
	var all_have_date := raw_int is Dictionary
	if all_have_date:
		for cid_k in (raw_int as Dictionary).get("cases", {}):
			var cdef: Dictionary = (raw_int as Dictionary)["cases"][cid_k]
			for s_entry in cdef.get("suspects", []):
				for st_entry in s_entry.get("statements", []):
					if str(st_entry.get("source_date", "")).is_empty():
						all_have_date = false
	_check(all_have_date, "H2: All interrogation statements in data/interrogations.json declare source_date")
	_check(InterrogationOverlay.get_action_label_key({"archived": true}) == "interrog.listen_archive", "H2: Archived witness uses interrog.listen_archive label")
	_check(InterrogationOverlay.get_action_label_key({"archived": false}) == "interrog.sources", "H2: Live witness keeps interrog.sources label")
	_check(i18n.has_key("interrog.listen_archive", "tr") and i18n.has_key("interrog.listen_archive", "en"), "H2: interrog.listen_archive is localized in TR and EN")

	# --- J2: Digits-only '78' selection prompts 'Harfler de aynı mı?' / 'Do the letters match too?' ---
	_check(DocumentReaderOverlay.check_partial_code_selection("78") == "doc.hs.ks78.digits_only", "J2: Selecting only '78' returns doc.hs.ks78.digits_only")
	_check(DocumentReaderOverlay.check_partial_code_selection("KS-78").is_empty(), "J2: Selecting full 'KS-78' clears digits-only warning")
	_check(i18n.has_key("doc.hs.ks78.digits_only", "tr") and i18n.has_key("doc.hs.ks78.digits_only", "en"), "J2: doc.hs.ks78.digits_only is localized in TR and EN")

	print("failures: %d" % _failures)
	quit(1 if _failures > 0 else 0)
