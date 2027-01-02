extends SceneTree
## Exercise each encounter after staging only the earlier investigation.
const FIXTURE := preload("res://tests/report_fixture.gd")
const WATCH := preload("res://scripts/game/night_watch.gd")
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)


func _run() -> void:
	var gs := root.get_node("GameSession")
	var lang := root.get_node("I18n")
	for lang_id in ["en","tr"]:
		lang.set_locale(lang_id)
		gs.settings.guided_play = false
		check(lang.field_text("deck.need")==lang.t("field.deck.need"),"Quiet reel")
		gs.settings.guided_play = true
		check(lang.field_text("deck.need")==lang.t("deck.need"),"Guide reel")
		gs.settings.guided_play = false
		for take in ["flat","ward","access","relay"]:
			for part in ["a","b"]:
				check(lang.has_key("reel."+take+"."+part),"Missing caption")
	for id in ["case_00_tutorial","case_01_4b","case_02_karasu","case_03_relay","case_complex_karasu"]:
		gs.start_case_by_id(id)
		var state: CaseState = gs.case_state
		var game := load("res://scenes/game/case_4b_main.tscn").instantiate() as Case4BMain
		root.add_child(game)
		await physics_frame
		await physics_frame
		var actor := game.player
		actor.set_physics_process(false)
		var watch := game.get_node("NightWatch") as WATCH
		watch.set_process(false)
		var initial_age := watch.age
		actor.ui_locked = true
		watch._process(1.)
		check(watch.age==initial_age,"Paused "+id)
		actor.ui_locked = false
		var expected := watch.mode
		match watch.mode:
			"negative":
				FIXTURE.collect(state,"clue_tut_camera")
				actor.position = Vector3(0,0,-4.3)
				actor.camera.look_at(Vector3(0,1.45,-6.12))
				actor.flashlight_on = true
				actor.uv_mode = false
				watch._process(.15)
				check(not watch.ghost.visible,"UV required")
				actor.uv_mode = true
				watch._process(.15)
				actor.select_tool(FPSController.TOOL_CAMERA)
				actor.capture_photo()
			"steps":
				FIXTURE.collect(state,"clue_radio_tape")
				watch.elapsed = 0.
				actor.position = Vector3(0,0,-1.1)
				actor.flashlight_on = false
				watch._trail(.1)
				actor.position = Vector3(0,0,1.35)
				watch.elapsed = 8.9
				watch._trail(.1)
				check(not watch.ghost.visible,"Premature steps")
				watch.elapsed = 9.1
				watch._trail(.1)
				check(watch.ghost.visible,"Footsteps in the dark")
				actor.camera.look_at(watch.ghost.global_position)
				watch._shutter()
				watch._develop({})
			"minute":
				FIXTURE.collect(state,"clue_k2_evac_order")
				FIXTURE.collect(state,"clue_k2_melted_clock")
				watch._minute(.1)
				watch.age = 59.
				watch._minute(.1)
				check(WATCH.outcome(state)=="","Early verdict")
				game.apartment.interactables.door_obs.set_open_visual(true,true)
				watch.age = 60.
				watch._minute(.1)
				expected = "open"
			"line":
				FIXTURE.collect(state,CaseState.SLIP)
				gs.dispatch({"type":"trace_call","origin":"B-17"})
				gs.dispatch({"type":"dispatch_team","entrance":"adjacent"})
				actor.current_interactable = game.apartment.interactables.dispatch_adjacent
				actor.velocity = Vector3.ZERO
				actor.flashlight_on = true
				watch._line(6.)
				check(state.rescue=="team_sent","Torch interference")
				actor.flashlight_on = false
				watch._line(5.)
				check(state.rescue=="confirmed","Rescue via quiet line")
				expected = "contact"
			"second":
				gs.dispatch({"type":"add_note","note_id":"double_bed","text":lang.t("duty.note")})
				actor.position = Vector3(3.1,0,-7.6)
				actor.flashlight_on = false
				watch._isolation(1.)
				check(not watch.ghost.visible,"Too soon at gate")
				watch._isolation(.7)
				actor.camera.look_at(watch.ghost.global_position)
				actor.select_tool(FPSController.TOOL_CAMERA)
				actor.capture_photo()
		print(id," encounter ",WATCH.outcome(state)," expected ",expected)
		check(WATCH.outcome(state)==expected,"Missing "+expected)
		var copy := CaseState.new(gs.case_data)
		check(copy.deserialize(JSON.parse_string(JSON.stringify(state.serialize()))) and WATCH.outcome(copy)==expected,"Restore "+expected)
		game.free()
		await process_frame
	await create_timer(.3).timeout
	print("Night watch failures: ",errors)
	quit(int(errors>0))
