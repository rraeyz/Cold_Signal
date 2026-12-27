extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func shot(key: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://stamp_" + key + ".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	_check_reconstruction(gs.case_data)
	root.get_node("I18n").set_locale("tr")
	gs.dispatch({"type":"observe_source","source":"brass_seen","clue_id":EvidenceRules.BRASS})
	var view := Inspect3DOverlay.new()
	root.add_child(view)
	view.open_for_clue("clue_cursed_candle")
	await process_frame
	await process_frame
	await shot("upright")
	check(view.inspect_forensic_hotspot().is_empty(), "Wrong face")
	view._key_light.hide()
	check(view.align_base().is_empty() and not gs.case_state.stamp_seen, "Unlit stamp accepted")
	view._key_light.show()
	check(not view.align_base().is_empty() and gs.case_state.stamp_seen, "Assisted inspection failed")
	await process_frame
	await shot("base")
	view.close_overlay()
	check(view.inspect_forensic_hotspot().is_empty(), "Closed view")
	view.open_for_clue("clue_receipt")
	check(view.align_base().is_empty(), "Stale stamp")
	view.free()
	await process_frame
	print("Inspection failures: ", failures)
	quit(int(failures > 0))


func _check_reconstruction(data: CaseData) -> void:
	var cid := EvidenceRules.BRASS
	for sample in ["uv","emf","photo"]:
		for first in [true,false]:
			var state := CaseState.new(data)
			var snap := {"type":"record_photo","photo_id":"blur","clue_id":cid,"framing_quality":"PARTIAL"}
			state.apply_action(snap)
			check(not state.observations.has("brass_photo") and state.photos[0].clue_id.is_empty(),"Partial photo identified brass")
			var reading := {"type":"measure_brass","source":"brass_"+sample,"clue_id":cid}
			if sample == "photo":
				reading = {"type":"record_photo","photo_id":"clear","clue_id":cid,"framing_quality":"CLEAR"}
			if first:
				state.apply_action(reading)
				check(not state.is_clue_discovered(cid),"Equipment alone awarded brass")
			state.apply_action({"type":"observe_source","source":"brass_seen","clue_id":cid})
			check(not state.is_clue_discovered(cid),"Missing stamp")
			if not first:
				state.apply_action({"type":"inspect_stamp"})
				check(not state.is_clue_discovered(cid),"Stamp alone awarded brass")
			var restored := CaseState.new(data)
			check(restored.deserialize(JSON.parse_string(JSON.stringify(state.serialize()))),"Rejected partial investigation")
			var result := restored.apply_action({"type":"inspect_stamp"} if first else reading)
			check(result.ok and restored.stamp_seen and restored.is_clue_discovered(cid),"Incomplete outcome "+sample)
			check(restored.get_clue_badges(cid)==[sample],"Unexpected badges "+sample)
			if sample == "photo":
				check(restored.photos[1].clue_id==cid and restored.discovered_clues[cid].photos==["clear"],"Lost association with original photo")
