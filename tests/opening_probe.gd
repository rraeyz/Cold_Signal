extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func shot(key: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://opening_" + key + ".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	root.get_node("I18n").set_locale("tr")
	gs.settings.large_subtitles = true
	gs.settings.closed_captions = true
	gs.settings.dispatch_voice = true
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.player.set_physics_process(false)
	var call := game.opening
	check(not game.player.ui_locked and game.hud._opening_mode, "Movement blocked or instructions visible")
	check(call.clock.get_parent() == game.apartment._socket("living_room.clock"), "Knock detached from clock")
	call.advance(.25)
	call.advance(.25)
	await process_frame
	await process_frame
	check(call._caption.visible and call._source.text.contains("MERKEZ"), "Opening subtitle missing")
	check(call._caption.get_global_rect().end.y <= root.get_visible_rect().end.y, "Caption overflow")
	await shot("tr")
	check(call._voice.playing,"Dispatch audio missing")
	gs.settings.speech_text = false
	call.advance(0.)
	check(not call._caption.visible and call._voice.playing,"Dialogue subtitles not independent")
	gs.settings.speech_text = true
	game.player.set_ui_locked(true)
	call.advance(1)
	check(call.elapsed == .5 and not call._caption.visible, "Call continued behind menu")
	game.player.set_ui_locked(false)
	for step in 33:
		call.advance(.25)
	if call._field.stream != null:
		check(call._field.playing and not call.clock.playing, "Field recording did not play")
	root.get_node("I18n").set_locale("en")
	for step in 16:
		call.advance(.25)
	check(call._source.text.contains("LIVING ROOM") and not call._field.playing, "Wrong caption or overlapping field playback")
	if call.clock.stream != null:
		check(call.clock.playing, "Clock did not strike")
	await process_frame
	await shot("en")
	for i in 9:
		call.advance(.25)
	check(call._voice.playing and call._voice.stream.resource_path.ends_with("reply.ogg"),"Reply audio missing")
	check(call._caption.visible and call._line.text==root.get_node("I18n").t("opening.reply"),"Reply subtitle missing")
	var skip := InputEventKey.new()
	skip.keycode = KEY_SPACE
	skip.pressed = true
	root.push_input(skip, true)
	check(call.finished and not call._voice.playing and not call._caption.visible and not game.hud._opening_mode, "Skip did not restore HUD")
	check(gs.case_state.discovered_clues.is_empty(), "Opening granted evidence")
	var entry := game.apartment.interactables.door_entry_4b as Interactable
	var hardware := entry.get_node("EntryFittings") as Node3D
	var seal := entry.get_node("EvidenceSeal") as Node3D
	var closed := hardware.global_transform
	var relative := seal.global_transform.affine_inverse() * closed
	for angle in [20.,88.,0.]:
		entry._apply_pose(angle / absf(entry.open_angle_deg))
		var moved := closed.origin.distance_to(hardware.global_position)
		check(moved > .1 if angle > 0. else moved < .001, "Fittings detached from hinge")
		check((seal.global_transform * relative).is_equal_approx(hardware.global_transform), "Seal drift")
	var hall := game.apartment.get_node("GeneratedApartment/Rooms/hallway/HallJoinery")
	var panels := hall.find_children("*","MultiMeshInstance3D",false,false)
	check(panels.size() == 3, "Joinery must batch by finish")
	for part: MultiMeshInstance3D in panels:
		check(part.layers == (1 | preload("res://scripts/world/room_light_layers.gd").BITS.hallway), "Joinery received light from another room")
	# The dummy renderer returns identity for MultiMesh readback. Test its source poses.
	var layout := preload("res://scripts/world/hall_joinery.gd").new()
	layout._layout()
	var cube := BoxMesh.new().get_aabb()
	var corridor := AABB(Vector3(-.55,0,-2.07),Vector3(1.1,2.04,4.14))
	var doors := AABB(Vector3(-.42,0,-2.25),Vector3(.84,2.04,4.5))
	for poses: Array in layout.batches.values():
		for pose: Transform3D in poses:
			var bounds := pose * cube
			check(not bounds.intersects(corridor) and not bounds.intersects(doors),"Hall route obstructed")
	layout.free()
	game.free()
	await create_timer(.35).timeout
	print("Opening probe: ", failures, " failures")
	quit(int(failures > 0))
