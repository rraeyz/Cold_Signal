extends SceneTree

var failures := 0
var replies := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var state: CaseState = gs.case_state
	var io := InterrogationOverlay.new()
	root.add_child(io)
	io.contradiction_exposed.connect(func(_person: String, _clue: String) -> void: replies += 1)
	io.open_interrogation()
	io._step_statement(1)
	check(not io.present_evidence("clue_receipt").ok, "Undiscovered receipt accepted")
	# Isolate interview logic from document collection, covered by document_probe.
	for clue in gs.case_data.clues:
		state._act_discover_clue({"clue_id":clue.id})
	io._refresh_view()
	check(io.present_evidence("clue_eviction_note").message == "interrog.date", "Unrelated date accepted")
	check(io.present_evidence("clue_cursed_candle").message == "interrog.stamp", "Unexamined brass accepted")
	check(io.present_evidence("clue_notebook").message == "interrog.partial", "Journal alone exposed Kemal")
	check(not io.present_evidence("clue_notebook").exposed, "Duplicate source counted")
	var data: Dictionary = JSON.parse_string(JSON.stringify(state.serialize()))
	var saved := CaseState.new(gs.case_data)
	check(saved.deserialize(data), "Partial interview rejected")
	gs.case_state = saved
	check(saved.apply_action({"type":"inspect_stamp"}).ok, "Stamp inspection failed")
	check(io.present_evidence("clue_cursed_candle").exposed, "Corroborated journal rejected")
	check(not io.present_evidence("clue_receipt").exposed and replies == 1, "Duplicate reply")
	io.close_interrogation()
	check(not io.present_evidence("clue_receipt").ok, "Hidden interrogation accepted")
	for locale in ["tr","en"]:
		root.get_node("I18n").set_locale(locale)
		io.open_interrogation()
		io._step_statement(1)
		await process_frame
		await process_frame
		check(io.exposed_suspects.has("kemal_demir") and io._feedback_lbl.text.contains("KS-78"), "Lost amended statement")
		check(io._close_btn.get_global_rect().end.x <= root.get_visible_rect().size.x, "Offscreen close")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://interview_" + locale + ".png")
		io.close_interrogation()
	io.open_interrogation()
	io._active_suspect_idx = 1
	io._step_statement(1)
	check(not io.present_evidence("clue_eviction_note").exposed, "Notice treated as guilt")
	var res := io.present_evidence("clue_police_file")
	check(res.message == "interrog.corroborated" and not res.exposed and replies == 1, "Selin falsely implicated")
	data.testimony.k_s2 = ["clue_notebook","clue_notebook"]
	check(not state.deserialize(data), "Invalid duplicate evidence restored")
	io.close_interrogation()
	gs.start_case_by_id("case_02_karasu")
	io.open_interrogation()
	check(not io.visible and io.exposed_suspects.is_empty(), "4B leaked into another case")
	io.free()
	await create_timer(.28).timeout
	print("Interview probe: ", failures, " failures")
	quit(int(failures > 0))
