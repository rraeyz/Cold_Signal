extends SceneTree
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, why: String) -> void:
	if not ok:
		push_error(why)
		errors += 1


func shot(tag: String) -> void:
	for i in 3:
		await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://var-"+tag+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	root.get_node("I18n").set_locale("tr")
	var reader := DocumentReaderOverlay.new()
	root.add_child(reader)
	for cid in ["clue_eviction_note","clue_notebook","clue_police_file"]:
		gs.dispatch({"type":"observe_source","source":EvidenceRules.DOCUMENTS[cid],"clue_id":cid})
		check(reader.open_document(cid) and not reader._actions.visible,"Visible checklist")
		check(gs.case_state.is_clue_discovered(cid),"Paper requires clicks "+cid)
		if cid=="clue_police_file":
			await shot("paper")
		reader.close_document()
	var radio := RadioTunerOverlay.new()
	root.add_child(radio)
	radio.open_tuner()
	radio.tune_to(103.2)
	check(not radio._ghost_lbl.text.contains("104") and not radio.is_locked,"Spoiler on dial")
	await shot("dial")
	var press := InputEventMouseButton.new()
	press.pressed = true
	press.button_index = MOUSE_BUTTON_LEFT
	press.position.x = 16.+(radio._dial_canvas.size.x-32.)*.835
	radio._drag_dial(press)
	radio._process(.85)
	check(radio.is_locked,"Dial does not respond")
	radio.close_tuner()
	var board := EvidenceBoardUI.new()
	root.add_child(board)
	board.open_board()
	board._note_input.text = "Kapı içeriden kilitliydi. Peki ya ikinci ses?"
	board._on_add_sticky_note()
	await shot("board")
	check(board._card_nodes.size()==4,"Notes and evidence")
	board.free()
	reader.free()
	radio.free()
	print("Discovery failures: ",errors)
	quit(int(errors>0))
