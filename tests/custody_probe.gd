extends SceneTree
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	if not condition:
		errors += 1
		push_error(message)


func shot(id: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://kit_"+id+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	root.get_node("I18n").set_locale("tr")
	var closure := CaseClosureScreen.new()
	root.add_child(closure)
	gs.case_state.report_submitted = true
	StoryRun.record(gs.case_state)
	closure.show_result({})
	for choice in ["sealed","sampled"]:
		closure._choices.get_node(choice).pressed.emit()
		var desk := closure.bench
		check(not closure._report.visible,"Hidden form has focus")
		check(desk.bounds.size.y>.17 and desk.bounds.size.y<.22 and desk.bounds.size.x<.29 and desk.bounds.size.z<.28,"Brass outside chest")
		if choice=="sealed":
			await shot("open")
		desk._action.pressed.emit()
		desk.set_process(false)
		for step in 121:
			desk.advance(.01)
			var pos := desk._brass.position
			if absf(pos.x+.266)<desk.bounds.size.x*.5+.01:
				check(pos.y>.1,"Crossed case wall")
		check(desk._brass.position.y<.064 and desk._lid.rotation.x< -1.9,"Lid closed before settling")
		await shot(choice+"_seat")
		desk.advance(2.1)
		if choice=="sealed":
			check(desk.complete and desk._seal.visible and desk._needle.rotation.y>.75,"Seal incomplete")
		else:
			check(not desk.complete and desk.pulses==3,"First pulse group")
			desk.advance(5.7)
			check(desk.complete and desk.pulses==9,"Signal incomplete")
		await shot(choice)
		desk._cancel.pressed.emit()
		check(closure.bench==null and closure._report.visible and gs.case_state.story.custody.is_empty(),"Cancellation changed choice")
		await process_frame
	closure.free()
	await create_timer(.4).timeout
	print("Custody failures: ",errors)
	quit(int(errors>0))
