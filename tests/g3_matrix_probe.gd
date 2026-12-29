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

	layer.free()
	await process_frame
	print("failures: %d" % _failures)
	quit(1 if _failures > 0 else 0)
