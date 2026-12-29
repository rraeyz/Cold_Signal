class_name GraphicsManager
extends RefCounted

## Graphics quality preset, gamma/brightness calibration, atmosphere profile,
## and FPS/VSync manager for Cold Signal.
## Designed so players on both modest laptops and RTX 4050/4090 GPUs enjoy
## rock-solid, stutter-free framerates AND streamer-readable lighting.

const PRESETS: Dictionary = {
	"low": {
		"shadow_budget": 2,
		"ssao": false,
		"ssil": false,
		"ssr": false,
		"volumetric_fog": false,
		"msaa": Viewport.MSAA_DISABLED,
		"scaling_3d_scale": 0.85,
		"particle_ratio": 0.35,
	},
	"medium": {
		"shadow_budget": 3,
		"ssao": true,
		"ssil": false,
		"ssr": false,
		"volumetric_fog": true,
		"msaa": Viewport.MSAA_2X,
		"scaling_3d_scale": 1.0,
		"particle_ratio": 0.65,
	},
	"high": {
		"shadow_budget": 4,
		"ssao": true,
		"ssil": true,
		"ssr": false,
		"volumetric_fog": true,
		"msaa": Viewport.MSAA_2X,
		"scaling_3d_scale": 1.0,
		"particle_ratio": 1.0,
	},
	"ultra": {
		"shadow_budget": 5,
		"ssao": true,
		"ssil": true,
		"ssr": true,
		"volumetric_fog": true,
		"msaa": Viewport.MSAA_4X,
		"scaling_3d_scale": 1.0,
		"particle_ratio": 1.0,
	},
}

const ATMOSPHERE_PROFILES: Dictionary = {
	"cold_noir": {
		"exposure_mult": 1.0,
		"ambient_energy_mult": 1.0,
		"saturation": 0.90,
		"contrast": 1.06,
		"fog_density": 0.018,
		"grain_mult": 1.0,
	},
	"high_visibility": {
		"exposure_mult": 1.28,
		"ambient_energy_mult": 1.45,
		"saturation": 1.0,
		"contrast": 1.02,
		"fog_density": 0.010,
		"grain_mult": 0.45,
	},
	"retro_1978": {
		"exposure_mult": 0.96,
		"ambient_energy_mult": 0.92,
		"saturation": 0.78,
		"contrast": 1.14,
		"fog_density": 0.022,
		"grain_mult": 1.45,
	},
}


static func get_preset(preset_name: String) -> Dictionary:
	return PRESETS.get(preset_name, PRESETS["high"])


static func get_atmosphere(profile_name: String) -> Dictionary:
	return ATMOSPHERE_PROFILES.get(profile_name, ATMOSPHERE_PROFILES["cold_noir"])


static func resolve_target_window_mode(settings: Dictionary, current_mode: int, explicit_window_mode: bool) -> int:
	if not explicit_window_mode:
		return current_mode
	var win_mode: String = str(settings.get("window_mode", "windowed"))
	if win_mode == "fullscreen":
		return DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if win_mode == "borderless":
		return DisplayServer.WINDOW_MODE_FULLSCREEN
	return DisplayServer.WINDOW_MODE_WINDOWED


static func current_window_mode_name() -> String:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return "windowed"
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		return "fullscreen"
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		return "borderless"
	return "windowed"


static func apply_to_tree(tree: SceneTree, settings: Dictionary, explicit_window_mode: bool = false) -> void:
	if tree == null:
		return
	var is_headless := DisplayServer.get_name().to_lower().contains("headless")
	var preset_name: String = str(settings.get("graphics_preset", "high"))
	var preset: Dictionary = get_preset(preset_name)
	var atmo_name: String = str(settings.get("atmosphere_profile", "cold_noir"))
	var atmo: Dictionary = get_atmosphere(atmo_name)
	var gamma_val: float = clampf(float(settings.get("gamma", 1.0)), 0.7, 1.6)

	# FPS cap & VSync
	var fps_cap: int = int(settings.get("fps_cap", settings.get("fps_limit", 0)))
	Engine.max_fps = clampi(fps_cap, 0, 240)
	if not is_headless:
		var vsync_on: bool = bool(settings.get("vsync", true))
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if vsync_on else DisplayServer.VSYNC_DISABLED
		)
		var cur_mode := DisplayServer.window_get_mode()
		var target_mode := resolve_target_window_mode(settings, cur_mode, explicit_window_mode)
		if target_mode != cur_mode:
			DisplayServer.window_set_mode(target_mode)

	# Viewport MSAA & 3D resolution scale
	var root_vp := tree.root
	if root_vp != null:
		root_vp.msaa_3d = int(preset.get("msaa", Viewport.MSAA_2X))
		root_vp.scaling_3d_scale = float(preset.get("scaling_3d_scale", 1.0))

	# Shadow managers
	var shadow_budget: int = int(preset.get("shadow_budget", 4))
	for mgr in tree.get_nodes_in_group("dynamic_shadow_manager"):
		if mgr.has_method("set_budget"):
			mgr.call("set_budget", shadow_budget)

	# WorldEnvironment settings (gamma/brightness + preset + atmosphere)
	var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
	var envs := _find_world_environments(tree.root)
	for we in envs:
		if we.environment == null:
			continue
		var env := we.environment
		env.ssao_enabled = forward and bool(preset.get("ssao", true))
		env.ssil_enabled = forward and bool(preset.get("ssil", true))
		env.ssr_enabled = forward and bool(preset.get("ssr", false))
		env.volumetric_fog_enabled = forward and bool(preset.get("volumetric_fog", true))
		env.volumetric_fog_density = float(atmo.get("fog_density", 0.018))
		if not env.has_meta("scene_ambient"):
			env.set_meta("scene_ambient", env.ambient_light_energy)
			env.set_meta("scene_exposure", env.tonemap_exposure)
		env.ambient_light_energy = float(env.get_meta("scene_ambient")) * float(atmo.get("ambient_energy_mult", 1.0))
		env.tonemap_exposure = clampf(float(env.get_meta("scene_exposure")) * float(atmo.get("exposure_mult", 1.0)) * gamma_val, 0.5, 2.2)
		env.adjustment_enabled = true
		env.adjustment_brightness = clampf(0.85 + (gamma_val - 1.0) * 0.45, 0.65, 1.45)
		env.adjustment_contrast = float(atmo.get("contrast", 1.06))
		env.adjustment_saturation = float(atmo.get("saturation", 0.90))

	# Particles density ratio
	var p_ratio: float = float(preset.get("particle_ratio", 1.0))
	for p in tree.get_nodes_in_group("atmosphere_particles"):
		if p is GPUParticles3D:
			(p as GPUParticles3D).amount_ratio = p_ratio


static func _find_world_environments(node: Node) -> Array[WorldEnvironment]:
	var out: Array[WorldEnvironment] = []
	if node == null:
		return out
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is WorldEnvironment:
			out.append(cur as WorldEnvironment)
		for ch in cur.get_children():
			stack.append(ch)
	return out
