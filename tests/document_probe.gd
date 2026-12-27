extends SceneTree

const CID := "clue_receipt"
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func pointer(reader: DocumentReaderOverlay, point: Vector2, button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point + reader._paper.global_position
	event.button_index = button
	event.pressed = down
	root.push_input(event, true)


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var st: CaseState = gs.case_state
	var discoveries: Array[String] = []
	gs.clue_discovered.connect(func(key: String, fresh: bool, _badge: String, _added: bool) -> void:
		if fresh:
			discoveries.append(key)
	)
	var reader := DocumentReaderOverlay.new()
	root.add_child(reader)
	var open := {"type":"observe_source","clue_id":CID,"source":"receipt_seen"}
	var mark := {"type":"inspect_hotspot","clue_id":CID,"source":"hs_ks78"}
	check(not reader.open_document(CID) and not gs.dispatch(open).ok, "Closed drawer bypass")
	gs.dispatch({"type":"set_drawer_open","drawer_id":"drawer_commode","open":true})
	check(gs.dispatch(open).ok and reader.open_document(CID), "Receipt did not open")
	await process_frame
	await process_frame
	check(reader._at(Vector2(1, 1)).is_empty(), "Letterbox accepted")
	var page := reader._page_rect()
	var point := page.position + page.size * Vector2(.5,.4)
	pointer(reader, point, MOUSE_BUTTON_LEFT, true)
	pointer(reader, point, MOUSE_BUTTON_LEFT, false)
	check(st.observations.has("hs_signature") and not st.is_clue_discovered(CID), "Signature isolation")
	reader.close_document()
	check(not gs.dispatch(mark).ok and not reader.click_hotspot("hs_ks78"), "Hidden reader accepted evidence")
	var restored := CaseState.new(gs.case_data)
	check(restored.deserialize(JSON.parse_string(JSON.stringify(st.serialize()))), "Partial save rejected")
	check(restored.observations.has("hs_signature") and not restored.apply_action(mark).ok, "Restored open shortcut")
	check(gs.dispatch(open).ok and reader.open_document(CID), "Reopen failed")
	await process_frame
	pointer(reader, point, MOUSE_BUTTON_WHEEL_UP, true)
	check(reader._zoom > 1, "Zoom lost")
	var enlarged := reader._page_rect()
	point = enlarged.position + enlarged.size * Vector2(.5,.65)
	check(reader._at(point) == "hs_ks78", "Incorrect inverse transform")
	pointer(reader, point, MOUSE_BUTTON_LEFT, true)
	pointer(reader, point, MOUSE_BUTTON_LEFT, false)
	check(discoveries == [CID] and st.is_clue_discovered(CID) and st.board_cards.size() == 1, "Receipt verification failed")
	reader.close_document()
	gs.dispatch({"type":"set_drawer_open","drawer_id":"drawer_commode","open":false})
	for locale in ["tr","en"]:
		root.get_node("I18n").set_locale(locale)
		for cid in EvidenceRules.DOCUMENTS:
			if cid != CID:
				gs.dispatch({"type":"observe_source","clue_id":cid,"source":EvidenceRules.DOCUMENTS[cid]})
			check(reader.open_document(cid), "Cannot review " + cid)
			await process_frame
			await process_frame
			check(reader._close.get_global_rect().end.y <= root.get_visible_rect().size.y, "Controls clipped")
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://" + cid + locale + ".png")
			reader.close_document()
	reader.free()
	print("Document probe: ", failures, " failures")
	quit(int(failures > 0))
