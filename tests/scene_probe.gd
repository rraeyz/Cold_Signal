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
		var board := game.evidence_board as EvidenceBoardUI
		var state := gs.case_state as CaseState
		for cid in gs.case_data.get_all_clue_ids():
			state.apply_action({"type":"discover_clue", "clue_id":cid})
		for locale in ["tr", "en"]:
			lang.set_locale(locale)
			key(KEY_TAB)
			await settle()
			check(board.visible and game.player.ui_locked, "TAB: " + id)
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
