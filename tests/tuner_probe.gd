extends SceneTree

var failures := 0
const CID := "clue_radio_tape"

func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var tuner := RadioTunerOverlay.new()
	root.add_child(tuner)
	tuner.set_process(false)
	var state: CaseState = gs.case_state
	var action := {"type":"finish_tuning", "clue_id":CID, "source":"radio_played",
		"tenths":1047, "held_ms":800}
	check(not state.apply_action(action).ok, "Missing receiver")
	check(not EvidenceRules.valid_rule(CID, {"all_of":["unknown"]}), "Invalid source")
	check(not EvidenceRules.valid_rule(CID, {"any_of":[]}), "Empty condition")
	var host := CoopSyncBridge.new(CaseState.new(gs.case_data, 77))
	var peer := CoopSyncBridge.new(CaseState.new(gs.case_data, 77), false)
	check(not host.submit_host_action(1, {"type":"discover_clue","clue_id":CID,"badge":"emf"}).ok, "EMF bypass")
	for command in [{"type":"observe_source","clue_id":CID,"source":"radio_carrier"}, action]:
		var result := host.submit_host_action(1, command)
		check(result.ok and peer.apply_remote_packet(result.packet).get("in_sync", false), "Rejected scan broke replication")
	check(peer.state.is_clue_discovered(CID), "Peer did not verify signal")
	tuner.open_tuner()
	action.held_ms = 799
	check(not state.apply_action(action).ok, "Short lock")
	tuner.tune_to(104.6)
	tuner._process(0.7)
	tuner.tune_to(104.8)
	tuner._process(0.2)
	check(not tuner.is_locked, "Dial drift retained lock")
	tuner._process(0.6)
	check(tuner.is_locked, "Exact boundary")
	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	root.push_input(wheel, true)
	check(tuner._tenths == 1049 and not tuner.is_locked, "Wheel step or lock lost")
	tuner._process(2.0)
	tuner._on_play_tape()
	check(not state.is_clue_discovered(CID), "Out of band")
	tuner._assist.button_pressed = true
	tuner.tune_to(104.4)
	tuner._process(0.8)
	check(tuner.is_locked and not state.is_clue_discovered(CID), "Assisted range")
	tuner._read_transcript()
	check(state.is_clue_discovered(CID), "Transcript verification")
	var tension := state.tension
	tuner._read_transcript()
	check(state.tension == tension and state.board_cards.size() == 1, "Replay awarded duplicate evidence")
	var i18n := root.get_node("I18n")
	for locale in ["tr", "en"]:
		i18n.set_locale(locale)
		tuner._read_transcript()
		await process_frame
		await process_frame
		check(absf(tuner._close_btn.get_global_rect().get_center().x - root.get_visible_rect().size.x * 0.5) < 320, "Off-centre dial")
		# This is the 02:58 experiment. 03:14 belongs to the later dispatch log.
		var expected := PackedStringArray()
		for index in range(1, 7):
			var key := "radio.line_%d" % index
			check(i18n.has_key(key, locale) and not i18n.t(key).strip_edges().is_empty(), locale + " missing " + key)
			expected.append(i18n.t(key))
		check(tuner._ghost_lbl.text == "\n".join(expected), locale + " incomplete or reordered tape transcript")
		check(not tuner._ghost_lbl.text.contains("03:14") and not tuner._ghost_lbl.text.contains("03.14"),
			locale + " transcript confused recording and broadcast")
		check(tuner._close_btn.get_global_rect().end.y <= root.get_visible_rect().size.y, "Close control clipped")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://tuner_" + locale + ".png")
	var restored := CaseState.new(gs.case_data)
	check(restored.deserialize(JSON.parse_string(JSON.stringify(state.serialize()))), "Save rejected")
	check(restored.is_clue_discovered(CID) and restored.observations.has("radio_transcript"), "Observation lost")
	tuner.close_tuner()
	tuner._on_play_tape()
	check(not tuner.is_locked, "Close retained lock")
	tuner.free()
	print("Tuner probe: ", failures, " failures")
	quit(int(failures > 0))
