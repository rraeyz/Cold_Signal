extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.settings.first_run_complete = true
	gs.settings.steady_lights = true
	gs.settings.head_bob = false
	var lang := root.get_node("I18n")
	lang.set_locale("tr")
	var menu := MainMenu.new()
	root.add_child(menu)
	await process_frame
	var desk := menu._menu_diorama
	var original := desk._object.transform
	var pose := desk._cam.transform
	var cases := ["case_01_4b", "case_02_karasu", "case_03_relay", "case_01_4b"]
	for i in cases.size():
		if i == 3:
			lang.set_locale("en")
		menu.select_case(cases[i])
		_check(("4B" in menu._new_btn.text) == (cases[i] == "case_01_4b"), "Wrong new case label")
		desk._process(2.)
		await process_frame
		_check(desk._print.albedo_texture == [desk.FLAT, desk.WARD, desk.RELAY, desk.FLAT][i], cases[i])
		_check(desk._object.get_child_count() == 1, "Overlapping exhibits")
		_check(desk._cam.transform.is_equal_approx(pose), "Camera drift")
		_check(is_equal_approx(desk._rim.light_energy, 1.52), "Unexpected flash")
		_check(desk._stamp.text.begins_with(["04 B", "B 4", "09", "04 B"][i]), "Print stamp")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var path := "user://menu_%s.png" % ["test", "ward", "relay", "en"][i]
			_check(root.get_texture().get_image().save_png(path) == OK, path)
	_check(desk._object.transform.is_equal_approx(original), "Exhibit scale drift")
	menu.free()
	await create_timer(.3).timeout
	print("Menu failures: ", failures)
	quit(int(failures > 0))
