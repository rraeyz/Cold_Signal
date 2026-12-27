extends SceneTree

var errors := 0


func check(ok: bool, msg: String) -> void:
	if not ok:
		errors += 1
		push_error(msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var i18n := root.get_node("I18n")
	var data := CaseData.load_from_file()
	var state := CaseState.new(data)
	var goals := ObjectiveRules.new()
	if not goals.load_rules(state,i18n):
		quit(1)
		return
	check(goals.evaluate(state).leads == ["opening.goal"],"Opening spoiler")
	var invalid := goals.rules.duplicate(true)
	invalid.append(invalid[0])
	check(not goals.validate(invalid,state,i18n),"Duplicate accepted")
	for bad in [{"any":[]},{"all":["A03"]},{"any":["seen.unknown"]},{"not":[]},null]:
		invalid = goals.rules.duplicate(true)
		invalid[1].resolve_if = bad
		check(not goals.validate(invalid,state,i18n),"Invalid condition accepted")
	invalid = goals.rules.duplicate(true)
	invalid[2].title_key = "missing.key"
	check(not goals.validate(invalid,state,i18n),"Missing locale accepted")
	state.observations.living_dial = true
	check(goals.evaluate(state).leads == ["opening.compare"],"Single dial")
	state.apply_action({"type":"set_radio_plug","connected":false})
	state.observations.radio_carrier = true
	check(goals.evaluate(state).leads[0]=="goal.source","Carrier alone")
	state.observations.radio_played = true
	state.discovered_clues.clue_radio_tape = {"badges":[],"photos":[]}
	check(goals.evaluate(state).leads[0]=="goal.reconnect","Early unplug")
	state.apply_action({"type":"set_radio_plug","connected":true})
	check(goals.evaluate(state).leads[0]=="goal.disconnect","Reconnected")
	state.apply_action({"type":"set_radio_plug","connected":false})
	state.radio_test.advance(5.0,"hallway",false)
	var restored := CaseState.new(data)
	check(restored.deserialize(state.serialize()),"Round trip")
	check(goals.evaluate(restored).leads[0]=="goal.listen","Resume mid experiment")
	restored.radio_test.advance(4.1,"hallway",false)
	check(goals.evaluate(restored).status.A03=="resolved","Echo")
	restored.testimony.k_s3 = ["clue_burnt_clipping"]
	check(goals.evaluate(restored).status.A05!="resolved","Partial testimony")
	restored.testimony.k_s3.append("clue_receipt")
	check(goals.evaluate(restored).status.A05=="resolved","Prior resolution")
	for cid in data.get_all_clue_ids():
		restored.discovered_clues[cid] = {"badges":[],"photos":[]}
	check(goals.evaluate(restored).leads[0]=="opening.report","Report priority")
	state.report_submitted = true
	check(goals.evaluate(state).status.A03=="superseded","Optional remains mandatory")
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	gs.settings.show_objectives = true
	var hud := InvestigationHUD.new()
	root.add_child(hud)
	var notes := FieldNotebookOverlay.new()
	root.add_child(notes)
	gs.dispatch({"type":"observe_source","clue_id":"clue_stopped_clocks","source":"living_dial"})
	check(hud._objective_lbl.text == i18n.t("opening.compare"),"HUD first clock")
	gs.dispatch({"type":"observe_source","clue_id":"clue_radio_tape","source":"radio_carrier"})
	gs.dispatch({"type":"finish_tuning","clue_id":"clue_radio_tape","source":"radio_transcript","tenths":1047,"held_ms":800})
	gs.dispatch({"type":"set_radio_plug","connected":false})
	notes.open_notebook()
	check(notes._notes_log.get_parsed_text().contains(i18n.t("opening.compare")),"Journal side lead")
	check(hud._objective_lbl.text == i18n.t("goal.listen"),"HUD power cut")
	gs.settings.show_objectives = false
	hud.refresh_all()
	notes.refresh_notes()
	check(not hud._objective_lbl.visible and not notes._notes_log.text.contains(i18n.t("goal.listen")),"Hidden objectives")
	notes.free()
	hud.free()
	await process_frame
	print("Objective failures: ",errors)
	quit(int(errors>0))
