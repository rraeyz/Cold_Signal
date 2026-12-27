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
		root.get_texture().get_image().save_png("user://opening_" + key + ".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	root.get_node("I18n").set_locale("tr")
	gs.settings.large_subtitles = true
	gs.settings.closed_captions = true
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.player.set_physics_process(false)
	var call := game.opening
	check(not game.player.ui_locked and game.hud._opening_mode, "Movement blocked or instructions visible")
	check(call.clock.get_parent() == game.apartment._socket("living_room.clock"), "Knock detached from clock")
	call.advance(.25)
	call.advance(.25)
	await process_frame
	await process_frame
	check(call._caption.visible and call._source.text.contains("MERKEZ"), "Opening subtitle missing")
	check(call._caption.get_global_rect().end.y <= root.get_visible_rect().end.y, "Caption overflow")
	await shot("tr")
	game.player.set_ui_locked(true)
	call.advance(1)
	check(call.elapsed == .5 and not call._caption.visible, "Call continued behind menu")
	game.player.set_ui_locked(false)
	for step in 33:
		call.advance(.25)
	if call._field.stream != null:
		check(call._field.playing and not call.clock.playing, "Field recording did not play")
	root.get_node("I18n").set_locale("en")
	for step in 16:
		call.advance(.25)
	check(call._source.text.contains("LIVING ROOM") and not call._field.playing, "Wrong caption or overlapping field playback")
	if call.clock.stream != null:
		check(call.clock.playing, "Clock did not strike")
	await process_frame
	await shot("en")
	var skip := InputEventKey.new()
	skip.keycode = KEY_SPACE
	skip.pressed = true
	root.push_input(skip, true)
	check(call.finished and not call._caption.visible and not game.hud._opening_mode, "Skip did not restore HUD")
	check(gs.case_state.discovered_clues.is_empty(), "Opening granted evidence")
	game.free()
	await create_timer(.35).timeout
	print("Opening probe: ", failures, " failures")
	quit(int(failures > 0))
