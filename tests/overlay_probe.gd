extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	root.push_input(ev)
	ev.pressed = false
	root.push_input(ev)


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	root.disable_3d = true
	var game := load("res://scenes/game/case_4b_main.tscn").instantiate() as Case4BMain
	root.add_child(game)
	await physics_frame
	await physics_frame
	var board := game.evidence_board as EvidenceBoardUI
	var doc: DocumentReaderOverlay = game.get_meta("document_reader")
	var briefing: CaseBriefingOverlay = game.get_meta("briefing_overlay")
	var state: CaseState = gs.case_state
	state._act_discover_clue({"clue_id":"clue_receipt"})
	briefing.open_for_case(state.case_id)
	check(game.player.ui_locked,"Briefing did not lock movement")
	key(KEY_ESCAPE)
	check(not game.player.ui_locked,"Briefing kept lock")
	var graphical := DisplayServer.get_name()!="headless"
	var count := game._ui_layer.get_child_count()
	var connections := board.visibility_changed.get_connections().size()
	for i in 50:
		key(KEY_TAB)
		check(game.player.ui_locked and board.visible,"Board input")
		board.open_photo_lightbox({"clue_id":"clue_receipt","path":"user://absent.png"})
		key(KEY_ESCAPE)
		check(board.visible and not board._lightbox_root.visible,"Photo took board down")
		board._close_btn.grab_focus()
		board._selected_detail_clue = "clue_receipt"
		board._open_doc_btn.pressed.emit()
		check(board.visible and doc.visible and game.router.stack.size()==2,"Document lost board")
		if graphical and i==0:
			check(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"Mouse hidden in document")
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://overlay.png")
		var before := state.elapsed_seconds
		gs.advance_investigation(600.,game.player)
		check(state.elapsed_seconds==before,"Clock advanced")
		key(KEY_TAB)
		check(board.visible and doc.visible,"Tab closed parent")
		doc._zoom = 2.
		key(KEY_ESCAPE)
		check(doc.visible and doc._zoom==1.,"Document zoom")
		key(KEY_ESCAPE)
		check(not doc.visible and board.visible and board._close_btn.has_focus(),"Restore board focus")
		board._note_input.grab_focus()
		key(KEY_I)
		check(game.router.stack.size()==1,"Shortcut in note")
		key(KEY_ESCAPE)
		check(board.visible and not board._note_input.has_focus(),"Note focus")
		key(KEY_TAB)
		check(not board.visible and not game.player.ui_locked and game.router.stack.is_empty(),"Unlock")
		if graphical:
			check(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"Mouse capture")
		await process_frame
	check(count==game._ui_layer.get_child_count() and connections==board.visibility_changed.get_connections().size(),"Leaked screens")
	key(KEY_J)
	key(KEY_I)
	key(KEY_ESCAPE)
	check(game.router.stack.is_empty(),"Notebook leaked key")
	key(KEY_ESCAPE)
	var menu := game.pause_menu as PauseMenu
	menu._show_subpanel("settings")
	var settings := menu._settings_panel
	var btn: Button = settings._keybind_btns.interact
	var original := InputRemapper.get_action_key_label("interact")
	btn.pressed.emit()
	key(KEY_W)
	check(btn.text.contains("W") and InputRemapper.get_action_key_label("interact")==original,"Conflict")
	btn.pressed.emit()
	key(KEY_ESCAPE)
	check(settings.visible and not menu.capturing_key(),"Cancel rebind")
	key(KEY_ESCAPE)
	check(menu.visible and not settings.visible,"Settings parent")
	key(KEY_ESCAPE)
	check(game.router.stack.is_empty(),"Pause remained open")
	game.free()
	await create_timer(.4).timeout
	print("Overlay failures: ",failures)
	quit(int(failures>0))
