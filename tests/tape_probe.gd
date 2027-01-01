extends SceneTree

var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, msg: String) -> void:
	if not ok:
		errors += 1
		push_error(msg)


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var lines: Array = gs.case_data.get_clue("clue_radio_tape").transcript_lines
	check(absf(ExperimentTape.BED.get_length()-9.0)<.01,"Wrong tape length")
	var player := FPSController.new()
	root.add_child(player)
	player.set_physics_process(false)
	var hud := InvestigationHUD.new()
	root.add_child(hud)
	hud.bind_player(player)
	var socket := Node3D.new()
	root.add_child(socket)
	gs.settings.steady_lights = true
	var still := OpeningCall.new()
	root.add_child(still)
	still.begin(hud, player, socket)
	still.advance(.25)
	check(still._exterior == null and still._photo.visible, "Steady lights should show only the photo")
	still.finish()
	still.clock.free()
	still._caption.free()
	still.free()
	gs.settings.steady_lights = false
	for language in ["en","tr"]:
		var i18n := root.get_node("I18n")
		i18n.set_locale(language)
		var intro := OpeningCall.new()
		root.add_child(intro)
		player.ui_locked = false
		intro.begin(hud,player,socket)
		check(intro._exterior != null, "No establishing shot")
		if language == "tr":
			player.position.x += .1
			intro.advance(.05)
			check(intro._exterior == null and not intro.finished, "Movement must uncover the room without ending dispatch")
		for i in lines.size():
			var cue_time: float = [0.0,.7,2.4,4.7,5.7,7.8][i]
			while intro.elapsed < 3.0+cue_time+.01:
				intro.advance(.05)
			check(intro._line.text==i18n.t("radio.line_"+str(i+1)), "Cue mismatch "+str(i))
			check(not intro._line.text.contains("03:14"),"Echo presented as live")
			if i == 2:
				await create_timer(.12).timeout
				var frozen := intro.elapsed
				player.ui_locked = true
				intro.advance(.2)
				if language == "en":
					check(intro._exterior.paused and not intro._matte.visible, "Film obscured menu")
				check(intro.elapsed==frozen and intro._field.stream_paused,"Tape didn't pause")
				player.ui_locked = false
		while intro.elapsed < 12.5:
			intro.advance(.05)
		check(not intro._field.playing and intro.clock.get_parent()==socket and intro._line.text==i18n.t("opening.knock"),"Clock belongs in room")
		await create_timer(.10).timeout
		intro.finish()
		check(not intro.clock.playing and not intro._caption.visible,"Skip leaked sound or caption")
		intro.clock.free()
		intro._caption.free()
		intro.free()
	gs.settings.large_subtitles = true
	hud.start_radio_transcript()
	check(hud._subtitle_lbl.get_theme_font_size("font_size") > 16, "Transcript ignored large subtitles")
	hud.stop_radio_transcript()
	gs.settings.large_subtitles = false
	hud.start_radio_transcript()
	check(hud._subtitle_lbl.get_theme_font_size("font_size") == 16, "Transcript size did not reset")
	hud._process(8.99)
	check(hud._radio_playing,"Cut before end")
	hud._process(.02)
	check(not hud._radio_playing,"Transcript outlived tape")
	hud.free()
	player.free()
	socket.free()
	await create_timer(.18).timeout
	await process_frame
	print("Tape failures: ", errors)
	quit(int(errors>0))
