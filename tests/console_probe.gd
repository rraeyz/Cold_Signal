extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)


func shot(tag: String) -> void:
	for i in 4:
		await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://console_"+tag+".png")


func _run() -> void:
	var pairs := 0
	for fixed in RelayTest.PATTERNS:
		var test := RelayTest.new()
		test.fixed = fixed
		check(test.options().size()==4,"Not four options")
		for a in test.options():
			for b in test.options():
				if a==b:
					continue
				pairs += 1
				var trial := RelayTest.new()
				trial.fixed = fixed
				trial.offsets = [0,-14,11]
				check(trial.apply({"command":"isolate"}),"Tolerance")
				check(trial.apply({"command":"send","pattern":a,"request_id":1}),"First prompt")
				check(trial.apply({"command":"send","pattern":a,"request_id":1}) and trial.questions.size()==1,"Duplicate packet")
				check(not trial.apply({"command":"send","pattern":a,"request_id":2}),"Repeated question")
				var other := RelayTest.new()
				check(other.restore(JSON.parse_string(JSON.stringify(trial.snapshot())),true),"Lost question")
				check(other.apply({"command":"send","pattern":b,"request_id":2}),"Second prompt")
				for i in 2:
					var valid: bool = other.reply(a,i)==(15^a) and other.reply(b,i)==(15^b)
					check(valid==(other.live_channel()==i),"Recording impersonated live response")
					check(other.apply({"command":"identify","channel":i})==valid,"Wrong channel")
	check(pairs==72,"Incomplete motif coverage")
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_03_relay")
	root.get_node("I18n").set_locale("tr")
	var console := RelayConsole.new()
	root.add_child(console)
	check(not console.open_console(),"No tape")
	gs.dispatch({"type":"discover_clue","clue_id":RelayTest.TAPE})
	check(console.open_console() and not console._controls.visible,"No reel")
	console.close_console()
	gs.dispatch({"type":"discover_clue","clue_id":RelayTest.REEL})
	console.open_console()
	check(console._peaks.size()==450,"Peak count")
	await shot("start")
	console._play()
	check(console._pending[0] and console._copies[1].playing,"Track offsets not applied")
	console._sliders[0].value = -13
	console._sliders[1].value = 10
	check(console._isolate.disabled,"Outside tolerance")
	console._sliders[0].value = -15
	check(not console._isolate.disabled,"Failed alignment")
	check(console._copies[0].playing and console._copies[1].playing,"Could not align tracks")
	await shot("ready")
	console._isolate.pressed.emit()
	check(not console._copies[0].playing and not console._bed.playing and console._return.playing,"Return not isolated")
	console._pads.get_child(0).pressed.emit()
	console._pads.get_child(1).pressed.emit()
	console._identify(1-gs.case_state.relay_test.live_channel())
	check(not gs.case_state.relay_test.verified,"Wrong identification")
	await shot("compare")
	console._identify(gs.case_state.relay_test.live_channel())
	check(gs.case_state.relay_test.verified and gs.case_state.rescue=="unresolved","Live line implies identity")
	await shot("verified")
	console.close_console()
	var copy := CaseState.new(gs.case_data)
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(gs.case_state.serialize()))
	check(copy.deserialize(snapshot) and copy.relay_test.verified,"Lost verification")
	snapshot.relay_test.questions=[3,3]
	check(not copy.deserialize(snapshot),"Duplicate answers")
	await create_timer(.6).timeout
	console.free()
	print("Console pairs: ",pairs,", failures: ",failures)
	quit(int(failures>0))
