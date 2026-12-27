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
	root.get_node("I18n").set_locale("tr")
	gs.dispatch({"type":"discover_clue","clue_id":"clue_cursed_candle"})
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
