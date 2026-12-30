extends SceneTree
## Run with a temporary XDG_DATA_HOME. -- --capture records the 4B board.

var failures := 0
var samples := []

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

func settle() -> void:
	for i in 4:
		await process_frame

func _run() -> void:
	var label := Label.new()
	root.add_child(label)
	var font := label.get_theme_font("font")
	check(font.resource_path == "res://assets/fonts/LiberationSans-Regular.ttf", "Unexpected UI font " + font.resource_path)
	check(font.has_char(0x130) and font.has_char(0x11f), "Missing Turkish glyphs")
	label.free()
	var gs := root.get_node("GameSession")
	var lang := root.get_node("I18n")
	var capture := "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if capture:
		root.disable_3d = true
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1280, 720)
	var out := "user://qa/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	for id in ["case_01_4b", "case_00_tutorial", "case_02_karasu", "case_03_relay", "case_complex_karasu"]:
		check(gs.start_case_by_id(id), id)
		var game := load("res://scenes/game/case_4b_main.tscn").instantiate() as Node
		root.add_child(game)
		await physics_frame
		await physics_frame
		if id == "case_00_tutorial":
			var contact: Interactable = game.player._pick_contact()
			check(contact != null and contact.target_id == "clue_tut_brief", "Manual out of reach on arrival")
		var board := game.evidence_board as EvidenceBoardUI
		var state := gs.case_state as CaseState
		for cid in gs.case_data.get_all_clue_ids():
			state._act_discover_clue({"clue_id":cid})
		if id == "case_03_relay":
			game._open_inspect_3d(RelayTest.REEL)
			check(game.inspect_overlay.film_btn.is_visible_in_tree(), "Projector action missing")
			game.inspect_overlay.film_btn.pressed.emit()
			await settle()
			check(board._films.is_visible_in_tree() and board._films._current == RelayTest.REEL, "Wrong film from projector")
			key(KEY_ESCAPE)
			await settle()
			check(board.visible and game.player.ui_locked and not board._films.visible, "Archive lost board focus")
			board.close_board()
			await settle()
			check(not game.player.ui_locked, "Projector trapped input")
		for locale in ["tr", "en"]:
			lang.set_locale(locale)
			key(KEY_TAB)
			await settle()
			check(board.visible and game.player.ui_locked, "TAB: " + id)
			if DeductionEngine.is_ready_to_deduce(gs.case_data, state):
				check(board._tab_container.current_tab == 2, "TAB missed ready report " + id)
				board._tab_container.current_tab = 0
				await settle()
			var world := board._cork_canvas
			var sample := {"case":id, "locale":locale, "cards":board._card_nodes.size()}
			var node: Node = world
			while node is Control:
				sample[node.name] = [str(node.get_global_rect()), str(node.get_combined_minimum_size())]
				node = node.get_parent()
			samples.append(sample)
			print(id, " ", locale, " root=", board.size, " view=", world.get_parent().size, " cards=", board._card_nodes.size())
			check(board.size.is_equal_approx(root.get_visible_rect().size), "Root bounds")
			check(world.get_parent().size.y >= 400, "Board height")
			check(board._card_nodes.size() == state.discovered_clues.size(), "Missing cards")
			var rects := []
			for card in board._card_nodes.values():
				for rect in rects:
					check(not rect.intersects(card.get_rect()), "Overlap: " + card.name)
				rects.append(card.get_rect())
			if capture:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out + locale + ".png")
				break
			if id == "case_01_4b" and locale == "en":
				await stress_board(board, state)
			for tab in range(5):
				board._tab_container.current_tab = tab
				await process_frame
			board._tab_container.current_tab = 0
			key(KEY_ESCAPE if locale == "tr" else KEY_TAB)
			await settle()
			check(not board.visible and not game.player.ui_locked, "Return to world")
		game.queue_free()
		await settle()
		if capture:
			break
	var report := {"engine":Engine.get_version_info().string, "gpu":RenderingServer.get_video_adapter_name(),
		"renderer":RenderingServer.get_current_rendering_method(), "display":DisplayServer.get_name(),
		"resolution":str(root.size), "models":DirAccess.dir_exists_absolute("res://assets/models"),
		"commit":OS.get_environment("GITHUB_SHA"), "errors":failures, "samples":samples}
	var file := FileAccess.open(out + "board.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	print("Board probe: ", samples.size(), " samples, ", failures, " failures")
	quit(int(failures > 0))


func mouse(at: Vector2, button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = button
	event.pressed = down
	root.push_input(event, true)


func move(at: Vector2, mask: MouseButtonMask) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	event.button_mask = mask
	root.push_input(event, true)


func stress_board(board: EvidenceBoardUI, state: CaseState) -> void:
	var world := board._cork_canvas
	var card: Control = board._card_nodes["clue_police_file"]
	for zoom in [0.6, 1.0, 1.6]:
		board.set_board_zoom(zoom)
		var origin := card.position
		var point := card.get_global_rect().get_center()
		var delta := Vector2(5, 7)
		mouse(point, MOUSE_BUTTON_LEFT, true)
		move(point + delta * zoom, MOUSE_BUTTON_MASK_LEFT)
		mouse(point + delta * zoom, MOUSE_BUTTON_LEFT, false)
		check(card.position.distance_to(origin + delta) < 2, "Drag at %s: %s" % [zoom, card.position])
		var saved := CaseState.new(state.case_data)
		check(saved.deserialize(JSON.parse_string(JSON.stringify(state.serialize()))), "Reload")
		var pos: Dictionary = saved.board_cards.clue_police_file
		check(card.position.distance_to(Vector2(pos.x, pos.y)) < 2, "Pin mismatch")
	var pivot := board._view.get_global_rect().get_center()
	var local := world.get_global_transform().affine_inverse() * pivot
	mouse(pivot, MOUSE_BUTTON_WHEEL_DOWN, true)
	mouse(pivot, MOUSE_BUTTON_WHEEL_DOWN, false)
	check(is_equal_approx(board.board_zoom, 1.5), "Wheel")
	check((world.get_global_transform() * local).distance_to(pivot) < 2, "Zoom anchor")
	for i in 12:
		state.apply_action({"type":"record_photo", "photo_id":"fixture_%d" % i})
	for i in 8:
		state.apply_action({"type":"add_note", "text":"Note %d" % i})
	var removed: String = state.board_notes[3].id
	state.apply_action({"type":"delete_note", "note_id":removed})
	state.apply_action({"type":"add_note", "text":"Replacement"})
	state.apply_action({"type":"auto_arrange_board"})
	board._note_input.text = "draft"
	board.rebuild_all()
	await settle()
	check(board._card_nodes.size() == 30, "Expected 30 unique cards")
	check(board._note_input.text == "draft" and board._card_nodes.clue_police_file == card, "Lost draft or card")
	var rects := []
	for item in board._card_nodes.values():
		for rect in rects:
			check(not rect.intersects(item.get_rect()), "Crowded: " + item.name)
		rects.append(item.get_rect())
		check(Rect2(Vector2.ZERO, world.size).encloses(item.get_rect()), "Outside board")
	mouse(pivot, MOUSE_BUTTON_MIDDLE, true)
	move(pivot - Vector2(120, 260), MOUSE_BUTTON_MASK_MIDDLE)
	mouse(pivot - Vector2(120, 260), MOUSE_BUTTON_MIDDLE, false)
	check(world.position.y < -200, "Pan")
	for resolution in [Vector2i(1920, 1080), Vector2i(1280, 800), Vector2i(1280, 720)]:
		root.size = resolution
		await settle()
		check(board.size.is_equal_approx(root.get_visible_rect().size), "Resize %s" % resolution)
	var visited := {}
	for i in 30:
		board._next_card.pressed.emit()
		var id := board._selected_id
		visited[id] = true
		check(board._view.get_global_rect().encloses(board._card_nodes[id].get_global_rect()), "Unreachable " + id)
	check(visited.size() == 30, "Incomplete card traversal")
	var note_id := "note:%s" % state.board_notes[0].id
	board._focus_card(note_id)
	board._link_first_card = note_id
	state.apply_action({"type":"toggle_link", "from":note_id, "to":"clue_receipt"})
	board._delete_note.pressed.emit()
	check(not board._card_nodes.has(note_id) and state.board_links.is_empty(), "Stale note link")
	check(board._selected_id.is_empty() and board._link_first_card.is_empty(), "Stale selection")
