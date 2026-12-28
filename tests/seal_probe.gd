extends SceneTree

var errors := 0


func check(ok: bool, msg: String) -> void:
	if not ok:
		errors += 1
		push_error(msg)


func _initialize() -> void:
	call_deferred("_run")


func frame(tag: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://seal_"+tag+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	var i18n := root.get_node("I18n")
	var goals := ObjectiveRules.new()
	for reverse in [false,true]:
		i18n.set_locale("tr" if reverse else "en")
		gs.start_case_by_id("case_02_karasu")
		var st: CaseState = gs.case_state
		check(goals.load_rules(st,i18n),"Invalid ward story")
		var notes := FieldNotebookOverlay.new()
		root.add_child(notes)
		var clues := ["clue_k2_evac_order","clue_k2_melted_clock"]
		if reverse:
			clues.reverse()
		gs.dispatch({"type":"discover_clue","clue_id":clues[0]})
		check(not gs.dispatch({"type":"verify_ward_gap","minutes":56}).ok,"One source")
		gs.dispatch({"type":"discover_clue","clue_id":clues[1]})
		notes.open_notebook()
		check(notes._comparison.visible and goals.evaluate(st).leads[0]=="goal.interval","No comparison")
		await frame("times")
		notes._minutes.text = "64"
		notes._verify.pressed.emit()
		check(not st.ward_gap_verified and notes._question.text == i18n.t("ward.retry"),"Incorrect interval")
		notes._minutes.text = "56"
		notes._minutes.text_submitted.emit("56")
		check(st.ward_gap_verified and goals.evaluate(st).status.K01=="resolved","Interval not verified")
		check(not notes._comparison.visible and notes._notes_log.text.contains("56"),"Note absent")
		check(not gs.dispatch({"type":"verify_ward_gap","minutes":56}).ok,"Double credit")
		var save := st.serialize()
		var copy := CaseState.new(gs.case_data)
		check(copy.deserialize(save) and copy.ward_gap_verified,"Reload")
		save.discovered_clues.erase(clues[1])
		check(not copy.deserialize(save),"Orphaned interval")
		notes.free()
	var preview := Inspect3DOverlay.new()
	root.add_child(preview)
	preview.open_for_clue("clue_k2_melted_clock")
	var slot: AssetSlot = preview._pivot.get_child(0)
	if slot.loaded_real_asset:
		var dial := preload("res://scripts/world/stopped_dials.gd")
		var body := slot.find_child("alarm_clock_01",true,false) as MeshInstance3D
		check(body != null and body.mesh.resource_path.is_empty(),"Heat deformation missing")
		for i in 2:
			var hand := slot.find_child(dial.CLOCKS["bedroom.nightstand.alarm"][i],true,false)
			check(absf(rad_to_deg(dial.direction(slot,hand))-dial.READING[i])<.1,"Wrong clock hand")
	await frame("clock")
	preview.free()
	await process_frame
	print("Seal failures: ",errors)
	quit(int(errors>0))
