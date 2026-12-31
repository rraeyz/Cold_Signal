extends SceneTree
const Archive := preload("res://scripts/ui/film_archive.gd")
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, why: String) -> void:
	if not ok:
		errors += 1
		push_error(why)


func shot(tag: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://archive_" + tag + ".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	var lang := root.get_node("I18n")
	var count := 0
	for cid in ObjectiveRules.CASES:
		lang.set_locale("tr")
		gs.start_case_by_id(cid)
		var board := EvidenceBoardUI.new()
		root.add_child(board)
		board.open_board()
		var films := board._films
		check(not board._films_btn.visible, "Spoiler on entry " + cid)
		for id in gs.case_data.get_all_clue_ids():
			if not Archive.REELS.has(id):
				continue
			count += 1
			gs.start_case_by_id(cid)
			check(Archive.available(id), "Missing " + id)
			preload("res://tests/report_fixture.gd").collect(gs.case_state,id)
			board.rebuild_all()
			check(board._films_btn.visible, "Unreachable " + id)
			board._films_btn.pressed.emit()
			await process_frame
			await process_frame
			check(films.visible and films._current == id, "Wrong item " + id)
			if films.screen.visible:
				await create_timer(.6).timeout
				check(films.screen.is_playing() and films.screen.stream_position > 0., "No frames " + id)
				films._toggle.pressed.emit()
				check(films.screen.paused, "Pause " + id)
				if Archive.PAIRS.has(id):
					var pair: String = Archive.PAIRS[id]
					check(not films._slider.visible, "Undiscovered comparison")
					check(films.screen.paused, "Lost paused frame")
					preload("res://tests/report_fixture.gd").collect(gs.case_state, pair)
					board.rebuild_all()
					check(films._slider.visible and films._before.texture != null, "Comparison unavailable " + id)
					films._slider.value = 36.
					await shot("comparison_" + id)
					gs.case_state.discovered_clues.erase(pair)
					board.rebuild_all()
					check(not films._slider.visible and films._before.texture == null, "Stale print")
				films._toggle.pressed.emit()
				check(not films.screen.paused, "Resume " + id)
			else:
				check(films.print_view.texture != null, "No print " + id)
				if Archive.REELS[id] == "news":
					check(films._before.texture != null, "No pre-fire photograph")
					for edge in [0., 100., 47.]:
						films._slider.value = edge
						check(absf(films._wipe.size.x - films.print_view.size.x * edge / 100.) < 1.1, "Wipe bounds")
			await shot(id)
			var old := films._caption.text
			lang.set_locale("en")
			check(films._caption.text != old and not films._caption.text.begins_with("film."), "Language " + id)
			lang.set_locale("tr")
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.physical_keycode = KEY_ESCAPE
			ev.pressed = true
			root.push_input(ev)
			check(board.visible and not films.visible and films.screen.stream == null, "Back " + id)
			gs.case_state.discovered_clues.erase(id)
			board.rebuild_all()
			check(not board._films_btn.visible, "Stale access " + id)
		board.free()
		await process_frame
	check(count == Archive.REELS.size(), "Unmapped recording")
	print("Archive items ", count, " errors ", errors)
	quit(int(errors > 0))
