extends SceneTree

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var hall := OmniLight3D.new()
	var bath := OmniLight3D.new()
	hall.name = "Light_Hallway"
	bath.name = "Light_Bathroom"
	bath.set_meta("base_energy", 0.78)
	var circuit := preload("res://scripts/world/lighting_controller.gd").new()
	circuit.bind_lamps([hall, bath], true)
	check(bath.visible and is_equal_approx(bath.light_energy, 0.78), "Restore lamp instantly")
	circuit.switch_power(false)
	for i in 10:
		circuit.switch_power(i % 2 == 0)
		circuit.disturb(2.2)
		circuit.advance(0.2, false)
		check(hall.visible == (i % 2 == 0) and not bath.visible, "Room delay or interruption")
	circuit.advance(3.0, false)
	check(not hall.visible and not bath.visible, "Stale ignition")
	circuit.switch_power(true)
	circuit.disturb(2.2)
	circuit.advance(0.7, true)
	check(bath.visible and is_equal_approx(bath.light_energy, 0.78), "Steady mode")
	hall.free()
	bath.free()

	var player := FPSController.new()
	root.add_child(player)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var wall := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5, 5, 0.02)
	col.shape = box
	wall.add_child(col)
	root.add_child(wall)
	for fov in [60, 90]:
		player.camera.fov = fov
		var previous := 0.0
		for distance: float in [0.3, 0.6, 1.0, 2.0, 4.0]:
			wall.position.z = -distance - 0.01
			await physics_frame
			await physics_frame
			player._sample_beam(1.0)
			player._write_beam()
			var energy := player.flashlight.light_energy
			print("FOV ", fov, " distance ", distance, " energy ", energy)
			check(energy >= previous and energy <= 2.86, "Distance response")
			if distance < 0.4:
				check(energy < 0.5, "Close exposure")
			previous = energy
	box.size = Vector3(0.03, 5, 0.03)
	wall.position = Vector3(0, 1.6, -0.4)
	await physics_frame
	await physics_frame
	player._sample_beam(1.0)
	check(player._beam_gain > 0.99, "Thin object dimmed entire beam")
	box.size = Vector3(0.02, 5, 1)
	wall.position.x = -0.1
	await physics_frame
	await physics_frame
	player._sample_beam(1.0)
	check(player.flashlight.global_position.x > -0.09, "Emitter crossed corner")
	player.uv_mode = true
	player._apply_flashlight_visuals()
	check(is_equal_approx(player.flashlight.spot_angle, 30.0), "UV profile")
	player.free()
	wall.free()
	print("Lighting probe: ", failures, " failures")
	quit(int(failures > 0))
