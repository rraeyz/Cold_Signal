extends SceneTree
## Fixed camera comparisons in a real window. Pass -- --strict to reject missing models.

const SHOTS := {
	"landing": Vector3(0, 3.85, 0),
	"living": Vector3(2.02, 0, -PI / 2),
	"study": Vector3(0, -2.85, 0),
	"bedroom": Vector3(3.78, -2.96, 0),
	"bath": Vector3(-1.87, -1, PI / 2),
	"wall": Vector3(0.84, 0.9, -PI / 2),
}
# Add the arrival route in a separate run, leaving the six reference poses intact.
const ARRIVAL := {
	"threshold": Vector3(0, 3.85, 0),
	"entry": Vector3(0.08, 3.43, 0),
	"hall": Vector3(0, 1.45, 0),
	"passage": Vector3(0, 0.52, 0),
	"workbench": Vector3(0, -2.85, 0),
	"powered": Vector3(0, -2.85, 0),
	"courtyard": Vector3(4.64, 0, -PI / 2),
}
const OUTPUT := "user://qa/4b/"
const SEED := 3141978

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A rendering window is required")
		quit(2)
		return
	seed(SEED)
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var game := load("res://scenes/game/case_4b_main.tscn").instantiate() as Node
	root.add_child(game)
	await physics_frame
	await physics_frame
	_freeze(game)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player := game.player as FPSController
	player.camera.fov = 75
	player.head.position = Vector3.UP * 1.66
	var missing := []
	for slot: AssetSlot in game.apartment.asset_slots:
		if not slot.loaded_real_asset:
			missing.append(slot.asset_id)
	var report := {"commit":OS.get_environment("GITHUB_SHA"), "engine":Engine.get_version_info().string,
		"gpu":RenderingServer.get_video_adapter_name(), "renderer":RenderingServer.get_current_rendering_method(),
		"resolution":str(root.size), "case":gs.active_case_id, "seed":SEED, "settings":gs.settings.get("graphics_preset"),
		"slots":game.apartment.asset_slots.size(), "missing":missing, "captures":[]}
	var path := ProjectSettings.globalize_path(OUTPUT)
	DirAccess.make_dir_recursive_absolute(path)
	print("Capture directory: ", path, " missing: ", missing)
	var failed := not missing.is_empty() and "--strict" in OS.get_cmdline_user_args()
	var arrival := "--arrival" in OS.get_cmdline_user_args()
	var profile := "--profile-views" in OS.get_cmdline_user_args()
	if profile:
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		report["profile"] = {"os":OS.get_name(), "vsync_mode":DisplayServer.window_get_vsync_mode(),
			"scale_3d":root.scaling_3d_scale, "views":{}}
	var shots := ARRIVAL if arrival else SHOTS
	for id in shots:
		var shot: Vector3 = shots[id]
		if arrival:
			if id == "entry":
				game.apartment.interactables.door_entry_4b._apply_pose(1.0)
			if id == "passage":
				game.apartment.interactables.door_study._apply_pose(1.0)
			if id == "powered":
				gs.dispatch({"type":"set_power_on", "on":true})
				game.apartment._circuit.advance(1.0, true)
			player.flashlight_on = id not in ["powered", "courtyard"]
			player._apply_flashlight_visuals()
			await physics_frame
		player.global_position = Vector3(shot.x, 0, shot.y)
		player.rotation.y = shot.z
		player.head.rotation.x = -0.15
		for manager in get_nodes_in_group("dynamic_shadow_manager"):
			manager.update_shadows_now()
			manager.update_shadows_now(0.51)
		var shadows := int(game.apartment.get_shadow_casting_world_light_count())
		report.get_or_add("world_shadows", {})[id] = shadows
		if shadows > 3 or not player.flashlight.shadow_enabled:
			push_error("Unexpected world/flashlight shadow budget")
			failed = true
		player._sample_beam(1.0)
		player._write_beam()
		print(id, " gain=", player._beam_gain, " energy=", player.flashlight.light_energy)
		report.get_or_add("gain", {})[id] = player._beam_gain
		if id == "wall" and player._beam_gain > 0.3:
			push_error("Wall missing from beam probe")
			failed = true
		if profile:
			game.hud.hide()
			report.profile.views[id] = await _measure_view()
			print("Static view ", id, " ", report.profile.views[id])
		for hud_on in ([false] if arrival else [false, true]):
			game.hud.visible = hud_on
			await process_frame
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			var filename := str(id) + ("_hud" if hud_on else "") + ".png"
			if frame.is_empty() or frame.save_png(OUTPUT + filename) != OK:
				failed = true
			else:
				report.captures.append(filename)
				if id == "wall" and not hud_on:
					report.wall = _sample_wall(frame)
					if report.wall.white_fraction >= 0.01:
						push_error("Wall highlight clipping exceeds 1%")
						failed = true
					print("Wall ROI: ", report.wall)
				print("Captured ", filename)
	var file := FileAccess.open(OUTPUT + "report.json", FileAccess.WRITE)
	report.failed = failed
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	game.queue_free()
	await process_frame
	await process_frame
	quit(int(failed))


# Wall-clock intervals between rendered frames. Keep PNG readback outside the sample.
func _measure_view() -> Dictionary:
	for warmup in 30:
		await RenderingServer.frame_post_draw
	var intervals: Array[float] = []
	var start := Time.get_ticks_usec()
	var previous := start
	for sample in 180:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		intervals.append((now - previous) / 1000.0)
		previous = now
	return _summarize_frames(intervals, previous - start)


func _summarize_frames(intervals: Array[float], elapsed_us: int) -> Dictionary:
	intervals.sort()
	var n := intervals.size()
	return {"frames":n, "mean_fps":n * 1000000.0 / maxi(1, elapsed_us),
		"p95_ms":intervals[ceili(n * 0.95) - 1], "p99_ms":intervals[ceili(n * 0.99) - 1],
		"over_60hz":intervals.filter(func(ms: float) -> bool: return ms > 1000.0 / 60.0).size()}


func _sample_wall(frame: Image) -> Dictionary:
	# Fixed patch on plaster, clear of the dark wall-mounted panel and HUD.
	var count := 0
	var clipped := 0
	var total := 0.0
	for y in range(int(frame.get_height() * 0.63), int(frame.get_height() * 0.85)):
		for x in range(int(frame.get_width() * 0.22), int(frame.get_width() * 0.42)):
			var c := frame.get_pixel(x, y)
			clipped += int(mini(c.r8, mini(c.g8, c.b8)) >= 250)
			total += c.get_luminance()
			count += 1
	return {"pixels": count, "white_fraction": float(clipped) / count, "mean_luma": total / count}


func _freeze(node: Node) -> void:
	# PROCESS_MODE_DISABLED removes collision bodies, invalidating beam metering.
	node.set_process(false)
	node.set_physics_process(false)
	for child in node.get_children():
		_freeze(child)
