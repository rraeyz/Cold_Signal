extends SceneTree

var failures := 0


func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var gs := root.get_node("GameSession")
	root.get_node("I18n").set_locale("tr")
	gs.start_case_by_id("case_01_4b")
	var st: CaseState = gs.case_state
	var d := st.tension_director
	var receiver := WorldEventPlayer.new()
	root.add_child(receiver)
	var previous := ""
	for i in 1800:
		var result := d.step(st,1.,{"in_darkness":true})
		for cue in result.events:
			check(cue!=previous and st.event_cooldown>=20. and st.event_cooldown<=45.,"Repeated or unbudgeted cue")
			previous = cue
	check(st.tension==35. and not previous.is_empty() and st.surge_count==0,"Idle room escalated")
	var twin := CaseState.new(gs.case_data)
	check(twin.deserialize(JSON.parse_string(JSON.stringify(st.serialize()))),"Reopen quiet room")
	for i in 90:
		check(d.step(st,1.,{"in_darkness":true})==twin.tension_director.step(twin,1.,{"in_darkness":true}),"RNG drift")
	st.elapsed_seconds = 0.
	for i in 20:
		d.mark(st,"radio",8.,true,true)
	check(st.tension==43.,"Duplicate trigger")
	d.step(st,89.)
	check(st.tension_phase=="BUILD_UP","Grace")
	d.step(st,2.,{"on_landing":true})
	check(st.tension_phase=="BUILD_UP","Landing")
	st.power_on = true
	st.radio_test.set_connected(false,true)
	d.step(st,8.)
	check(st.tension_phase=="BUILD_UP","Warning interrupted unplugged experiment")
	st.radio_test.advance(9.,"study",false)
	d.step(st,.1)
	receiver.sync(st,false)
	check(st.surge_timer==3. and receiver.playing,"Warning")
	d.step(st,600.,{"board_open":true})
	receiver.sync(st,true)
	check(st.surge_timer==3. and receiver.stream_paused,"Reading")
	gs.dispatch({"type":"step_tension","dt":3.})
	receiver.sync(st,false)
	check(not st.power_on and st.surge_active and not receiver.playing,"Signal onset")
	check(gs.dispatch({"type":"record_surge"}).ok,"Arm recording")
	d.step(st,.8)
	var data: Dictionary = JSON.parse_string(JSON.stringify(st.serialize()))
	check(st.deserialize(data),"Mid-recording load")
	var broken := data.duplicate(true)
	broken.pacing.recording = false
	check(not twin.deserialize(broken),"Accepted orphaned audio")
	gs.dispatch({"type":"step_tension","dt":1.2})
	check(st.power_on and d.samples==["recorded"] and receiver.stream==WorldEventPlayer.CLIPS.recorded,"Incomplete sample")
	d.step(st,4.)
	d.step(st,149.)
	check(st.tension_phase=="RELAX","Recovery")
	d.step(st,32.)
	st.tension = 80.
	d.step(st,.1,{"in_darkness":false})
	d.step(st,3.)
	gs.dispatch({"type":"set_power_on","on":false})
	gs.dispatch({"type":"step_tension","dt":8.,"player_moving":true})
	check(d.samples==["recorded","static"] and st.blackout_count==1 and not st.power_on,"Timeout")
	d.step(st,4.)
	d.step(st,181.)
	st.tension = 100.
	d.step(st,.1)
	check(st.tension_phase=="BUILD_UP" and not gs.dispatch({"type":"trigger_surge"}).ok,"Exceeded surge budget")
	var book := FieldNotebookOverlay.new()
	root.add_child(book)
	book.open_notebook()
	for row in book._samples.get_children():
		row.pressed.emit()
		check(book._deck.playing and book._deck.stream==WorldEventPlayer.CLIPS[d.samples[row.get_index()]],"Replay")
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://samples.png")
	book.close_notebook()
	check(not book._deck.playing,"Audio leaked after close")
	book.free()
	receiver.free()
	await create_timer(.35).timeout
	print("Pacing failures: ",failures)
	quit(int(failures>0))
