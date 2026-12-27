class_name AtmosphereFX
extends Node3D

## Unified photorealistic atmosphere controller attached to 3D investigation worlds:
## - LightningController (ZERO extra shadow lights! Uses sky energy pulse + distant flash + thunder)
## - Floating dust motes & sub-zero cold-spot mist (GPUParticles3D, scaled by GraphicsManager)
## - Exterior night backdrop + streetlamp glow outside windows
## - Dynamic tension-scaled rain intensity on rain_window.gdshader materials
## - UV Footprints / Handprints helper (visible ONLY under 365nm UV flashlight!)

@export var lightning_enabled: bool = true
@export var cold_spot_pos: Vector3 = Vector3(4.35, 0.55, -4.45)
@export var center_pos: Vector3 = Vector3(1.5, 1.4, -1.8)

var _lightning_timer: float = 18.0
var _flash_decay: float = 0.0
var _thunder_delay: float = -1.0
var _flash_light: DirectionalLight3D = null
var _rain_materials: Array[ShaderMaterial] = []
var _dust_particles: GPUParticles3D = null
var _cold_particles: GPUParticles3D = null


func _ready() -> void:
	name = "AtmosphereFX"
	_build_lightning_light()
	_build_particles()
	call_deferred("_collect_rain_materials")


func _build_lightning_light() -> void:
	# Shadow-free distant lightning pulse (NEVER consumes a shadow slot!).
	_flash_light = DirectionalLight3D.new()
	_flash_light.name = "LightningFlash_NoShadow"
	_flash_light.shadow_enabled = false
	_flash_light.light_color = Color(0.76, 0.88, 1.0)
	_flash_light.light_energy = 0.0
	_flash_light.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
	_flash_light.visible = false
	add_child(_flash_light)


func move_cold_spot(world_point: Vector3) -> void:
	cold_spot_pos = to_local(world_point)
	_cold_particles.position = cold_spot_pos


static func _mist_mask() -> ImageTexture:
	var image := Image.create(96,96,false,Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 314
	noise.frequency = .064
	for y in 96:
		for x in 96:
			var radius := Vector2(x-47.5,y-47.5).length()/47.5
			var density := .6+.4*noise.get_noise_2d(x,y)
			image.set_pixel(x,y,Color(1,1,1,density*(1.-smoothstep(.08,1.,radius))))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _build_particles() -> void:
	# Subtle airborne dust motes across the apartment/complex.
	_dust_particles = GPUParticles3D.new()
	_dust_particles.name = "DustMotesParticles"
	_dust_particles.position = center_pos
	_dust_particles.amount = 64
	_dust_particles.lifetime = 8.0
	_dust_particles.preprocess = 2.0
	_dust_particles.add_to_group("atmosphere_particles")

	var dmat := ParticleProcessMaterial.new()
	dmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	dmat.emission_box_extents = Vector3(5.0, 1.1, 4.5)
	dmat.gravity = Vector3(0.0, -0.015, 0.0)
	dmat.initial_velocity_min = 0.01
	dmat.initial_velocity_max = 0.04
	dmat.scale_min = 0.008
	dmat.scale_max = 0.018
	dmat.color = Color(0.72, 0.78, 0.88, 0.22)
	_dust_particles.process_material = dmat

	var dq := QuadMesh.new()
	dq.size = Vector2(0.025, 0.025)
	var dq_mat := StandardMaterial3D.new()
	dq_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dq_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dq_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dq_mat.albedo_color = Color(0.82, 0.86, 0.94, 0.26)
	dq.material = dq_mat
	_dust_particles.draw_pass_1 = dq
	add_child(_dust_particles)

	# Sub-zero cold-spot mist right over the cursed anomaly zone.
	_cold_particles = GPUParticles3D.new()
	_cold_particles.name = "ColdSpotMistParticles"
	_cold_particles.position = cold_spot_pos
	_cold_particles.amount = 28
	_cold_particles.lifetime = 4.5
	_cold_particles.add_to_group("atmosphere_particles")

	var cmat := ParticleProcessMaterial.new()
	cmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	cmat.emission_sphere_radius = 0.85
	cmat.gravity = Vector3(0.0, 0.04, 0.0)
	cmat.initial_velocity_min = 0.02
	cmat.initial_velocity_max = 0.06
	cmat.scale_min = 0.12
	cmat.scale_max = 0.28
	cmat.color = Color(.77,.88,.96,.32)
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.,.28,.55,1.])
	fade.gradient.colors = PackedColorArray([Color(1,1,1,0),Color.WHITE,Color.WHITE,Color(1,1,1,0)])
	cmat.color_ramp = fade
	_cold_particles.process_material = cmat

	var cq := QuadMesh.new()
	cq.size = Vector2(1.36,.94)
	var cq_mat := StandardMaterial3D.new()
	cq_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cq_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cq_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	cq_mat.vertex_color_use_as_albedo = true
	cq_mat.albedo_texture = _mist_mask()
	cq_mat.albedo_color = Color(0.70, 0.86, 1.0, 0.28)
	cq.material = cq_mat
	_cold_particles.draw_pass_1 = cq
	add_child(_cold_particles)


func _collect_rain_materials() -> void:
	_rain_materials.clear()
	var root := get_parent()
	if root == null:
		return
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.material_override is ShaderMaterial:
				var sm := mi.material_override as ShaderMaterial
				if sm.shader != null and sm.shader.resource_path.ends_with("rain_window.gdshader"):
					_rain_materials.append(sm)
		for ch in cur.get_children():
			stack.append(ch)


func trigger_lightning_now() -> void:
	_flash_decay = 0.42
	_thunder_delay = randf_range(1.1, 2.6)
	if _flash_light != null:
		_flash_light.visible = true
		_flash_light.light_energy = 1.65


func _process(delta: float) -> void:
	if lightning_enabled:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = randf_range(26.0, 52.0)
			trigger_lightning_now()

	if _flash_decay > 0.0:
		_flash_decay = maxf(0.0, _flash_decay - delta)
		if _flash_light != null:
			var pulse := sin(_flash_decay * 26.0) * 0.35 + 0.65
			_flash_light.light_energy = (_flash_decay / 0.42) * 1.65 * pulse
			_flash_light.visible = _flash_decay > 0.01

	if _thunder_delay > 0.0:
		_thunder_delay -= delta
		if _thunder_delay <= 0.0:
			_thunder_delay = -1.0
			var gs := get_node_or_null("/root/GameSession")
			if gs != null:
				gs.play_ui_sound("sfx_thunder_distant")

	# Tension-scaled dynamic rain speed/density on rain_window shaders.
	if not _rain_materials.is_empty() and has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		if gs.case_state != null:
			var t_norm := clampf(float(gs.case_state.tension) / 100.0, 0.0, 1.0)
			for sm in _rain_materials:
				sm.set_shader_parameter("rain_intensity", lerpf(0.65, 1.45, t_norm))


static func add_uv_footprint_trail(parent: Node3D, points: Array[Vector3], clue_id: String = "") -> Array[UVRevealSurface]:
	## Places subtle 365nm UV-only forensic footprints leading toward anomalies/clues.
	var created: Array[UVRevealSurface] = []
	for i in range(points.size()):
		var surf := UVRevealSurface.new()
		surf.name = "UVFootprint_%02d" % i
		surf.clue_id = clue_id
		surf.pattern_kind = "salt_line"
		surf.surface_size = Vector2(0.32, 0.18)
		surf.glow_color = Color(0.55, 0.32, 1.0, 1.0)
		surf.position = points[i]
		surf.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		if i + 1 < points.size():
			var d := points[i + 1] - points[i]
			surf.rotation.y = atan2(d.x, d.z)
		parent.add_child(surf)
		created.append(surf)
	return created
