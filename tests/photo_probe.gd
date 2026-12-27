extends SceneTree
## Independent two-wall shutter test. Use a disposable user directory.

var failed := 0
var saved: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed += 1


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var player := FPSController.new()
	root.add_child(player)
	player.set_physics_process(false)
	player.position = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player.photo_captured.connect(func(record: Dictionary) -> void: saved.append(record))
	var subject := PhotoAnomalySilhouette.new()
	subject.clue_id = "clue_cursed_candle"
	subject.position = Vector3(0, 1.66, -2)
	root.add_child(subject)
	var wall := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4, 4, 0.1)
	col.shape = box
	wall.add_child(col)
	wall.position = Vector3(0, 1.66, -1)
	root.add_child(wall)
	await physics_frame
	await physics_frame
	player.photo_camera.global_transform = player.camera.global_transform
	check(subject.frame_score(player.photo_camera) == 0.0, "Wall failed to block photo evidence")
	wall.position.x = 10
	await physics_frame
	await physics_frame
	check(subject.frame_score(player.photo_camera) > 0.5, "Centered visible silhouette missed")
	check(subject.frame_score(player.camera) == 0.0, "Silhouette visible in player view")
	subject.free()
	wall.free()
	for i in 2:
		var panel := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(10, 10, 0.1)
		panel.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color.RED if i == 0 else Color.BLUE
		panel.material_override = mat
		panel.position.z = -2 if i == 0 else 2
		root.add_child(panel)
	await process_frame
	var offline := DisplayServer.get_name() == "headless"
	for i in 2:
		player.rotation.y = PI * i
		player.camera.fov = 65.0 + 15.0 * i
		player._camera_cooldown = 0.0
		var result := player.capture_photo()
		check(result.ok, "Shutter failed")
		player.rotation.y += PI
		for frame in 6:
			if saved.size() > i:
				break
			await process_frame
		if saved.size() <= i:
			check(false, "No photo record")
			break
		var record := saved[i]
		var img := Image.load_from_file(ProjectSettings.globalize_path(record.path))
		check(FileAccess.file_exists(record.path.get_basename() + ".thumb.png"), "No thumbnail")
		check(record.fov == 65.0 + 15.0 * i, "FOV lost")
		check(img != null and not img.is_empty(), "PNG unreadable")
		if not offline and img != null:
			var c := img.get_pixel(img.get_width() / 2, img.get_height() / 2)
			print("Frame ", i, " center ", c)
			check(c.r > 0.8 if i == 0 else c.b > 0.8, "Stale frame or lost pose")
	var restored := CaseState.new(gs.case_data)
	var original := JSON.stringify(gs.case_state.serialize())
	check(restored.deserialize(JSON.parse_string(original)), "Restore")
	check(JSON.stringify(restored.serialize()) == original, "JSON changed")
	check(restored.photo_session == gs.case_state.photo_session and restored.photos.size() == 2, "Session records missing")
	if saved.size() == 2:
		check(saved[0].path != saved[1].path and saved[0].id != saved[1].id, "File collision")
	var stale := {"state":gs.case_state, "case":gs.active_case_id}
	var old_session: String = gs.case_state.photo_session
	gs.start_case_by_id("case_01_4b")
	check(gs.case_state.photo_session != old_session, "New game inherited file namespace")
	var rejected := player._store_photo(stale, Image.create(64, 64, false, Image.FORMAT_RGBA8))
	check(not rejected.ok and gs.case_state.photos.is_empty(), "Late exposure changed new game")
	player.free()
	print("Photo probe: ", failed, " failures")
	quit(int(failed > 0))
