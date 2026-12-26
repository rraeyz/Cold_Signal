extends SceneTree

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var manager := DynamicShadowManager.new()
	manager.max_active_shadow_lights = 1
	stage.add_child(manager)
	var lamps: Array[Light3D] = []
	for x in [1.0, 2.0, 3.0]:
		var lamp := OmniLight3D.new()
		stage.add_child(lamp)
		lamp.position.x = x
		lamps.append(lamp)
		lamp.set_meta("shadow_candidate", true)
	lamps[2].add_to_group("player_flashlight")
	lamps[2].shadow_enabled = true
	manager.refresh_candidates()
	manager.set_budget(5)
	check(manager.get_candidate_count() == 2 and manager.get_active_shadow_count() == 1, "World cap")
	check(lamps[0].shadow_enabled and lamps[2].shadow_enabled, "Dedicated flashlight")
	lamps[1].position.x = 0.8
	manager.update_shadows_now(1.0)
	check(lamps[0].shadow_enabled, "Threshold")
	lamps[1].position.x = 0.1
	manager.update_shadows_now()
	manager.update_shadows_now(0.4)
	check(lamps[0].shadow_enabled, "Hysteresis too short")
	manager.update_shadows_now(0.11)
	check(lamps[1].shadow_enabled and not lamps[0].shadow_enabled, "No promotion")
	manager.priority_at = func(_viewer: Vector3, lamp: Light3D) -> int: return int(lamp != lamps[0])
	manager.update_shadows_now()
	manager.update_shadows_now(0.51)
	check(lamps[0].shadow_enabled, "Room priority")
	lamps[0].visible = false
	manager.update_shadows_now()
	check(lamps[1].shadow_enabled and not lamps[0].shadow_enabled, "Disabled light")
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_energy = 0.16
	world.environment = env
	stage.add_child(world)
	for profile in ["high_visibility", "high_visibility", "cold_noir"]:
		GraphicsManager.apply_to_tree(self, {"graphics_preset":"low", "atmosphere_profile":profile, "fps_cap":60})
		var expected := 0.16 if profile == "cold_noir" else 0.232
		check(is_equal_approx(env.ambient_light_energy, expected), "Cumulative colour shift")
		check(not env.ssr_enabled and not env.ssil_enabled and not env.volumetric_fog_enabled, "Low profile")
		check(Engine.max_fps == 60, "FPS cap")
	stage.free()
	print("Shadow probe: ", failures, " failures")
	quit(int(failures > 0))
