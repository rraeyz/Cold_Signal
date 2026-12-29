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

var storm: StormLightning
var _last_rain := -1.
var _flash_light: DirectionalLight3D = null
var _rain_materials: Array[ShaderMaterial] = []
var _dust_particles: GPUParticles3D = null
var _cold_particles: GPUParticles3D = null


func _ready() -> void:
	name = "AtmosphereFX"
	if storm == null:
		storm = StormLightning.new()
		add_child(storm)
	storm.automatic = lightning_enabled
	_flash_light = storm._flash_light
	_build_particles()
	call_deferred("_collect_rain_materials")


func move_cold_spot(world_point: Vector3) -> void:
	cold_spot_pos = to_local(world_point)
	_cold_particles.position = cold_spot_pos


static func _mist_mask() -> ImageTexture:
	var image := Image.create(96,96,false,Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 314
	noise.frequency = .072
	for y in 96:
		for x in 96:
			var radius := Vector2(x-47.5,y-47.5).length()/47.5
			var radial := pow(1.0 - smoothstep(0.05, 1.0, radius), 2.1)
			var density := clampf(0.45 + 0.55 * noise.get_noise_2d(x, y), 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, density * radial))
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
	dmat.scale_min = 0.11
	dmat.scale_max = 0.34
	dmat.color = Color(0.72, 0.78, 0.88, 0.22)
	_dust_particles.process_material = dmat

	var dq := QuadMesh.new()
	dq.size = Vector2(0.025, 0.025)
	var dq_mat := StandardMaterial3D.new()
	dq_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dq_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dq_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var soft := GradientTexture2D.new()
	soft.width = 32
	soft.height = 32
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(.5,.5)
	soft.fill_to = Vector2(1.,.5)
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	dq_mat.albedo_texture = soft
	dq_mat.vertex_color_use_as_albedo = true
	dq_mat.albedo_color = Color(0.82, 0.86, 0.94, 0.48)
	dq.material = dq_mat
	_dust_particles.draw_pass_1 = dq
	add_child(_dust_particles)

	# Sub-zero cold-spot mist: low, wispy haze so parcel and brass remain readable.
	_cold_particles = GPUParticles3D.new()
	_cold_particles.name = "ColdSpotMistParticles"
	_cold_particles.position = cold_spot_pos
	_cold_particles.amount = 16
	_cold_particles.lifetime = 5.2
	_cold_particles.add_to_group("atmosphere_particles")

	var cmat := ParticleProcessMaterial.new()
	cmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	cmat.emission_box_extents = Vector3(0.58, 0.16, 0.58)
	cmat.gravity = Vector3(0.0, 0.018, 0.0)
	cmat.initial_velocity_min = 0.01
	cmat.initial_velocity_max = 0.035
	cmat.scale_min = 0.22
	cmat.scale_max = 0.44
	cmat.color = Color(0.68, 0.83, 0.94, 0.16)
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.,.28,.60,1.])
	fade.gradient.colors = PackedColorArray([Color(1,1,1,0),Color.WHITE,Color.WHITE,Color(1,1,1,0)])
	cmat.color_ramp = fade
	_cold_particles.process_material = cmat

	var cq := QuadMesh.new()
	cq.size = Vector2(0.76, 0.46)
	var cq_mat := StandardMaterial3D.new()
	cq_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cq_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cq_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	cq_mat.vertex_color_use_as_albedo = true
	cq_mat.albedo_texture = _mist_mask()
	cq_mat.albedo_color = Color(0.66, 0.82, 0.95, 0.14)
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
				if sm.shader != null and sm.shader.resource_path.ends_with("rain_window.gdshader") and not _rain_materials.has(sm):
					_rain_materials.append(sm)
		for ch in cur.get_children():
			stack.append(ch)


	storm.glass = _rain_materials


func trigger_lightning_now() -> void:
	storm.trigger_strike(randf_range(1.1,2.6))


func _process(_delta: float) -> void:
	storm.automatic = lightning_enabled
	if _rain_materials.is_empty():
		return
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and gs.case_state != null:
		var intensity := lerpf(.65,1.45,clampf(gs.case_state.tension/100.,0.,1.))
		if absf(_last_rain-intensity) > .005:
			_last_rain = intensity
			for sm in _rain_materials:
				sm.set_shader_parameter("rain_intensity",intensity)


static func add_uv_footprint_trail(parent: Node3D, points: Array[Vector3]) -> Array[UVRevealSurface]:
	## Places subtle 365nm UV-only forensic footprints leading toward anomalies/clues.
	var created: Array[UVRevealSurface] = []
	for i in range(points.size()):
		var surf := UVRevealSurface.new()
		surf.name = "UVFootprint_%02d" % i
		# A trail leads to evidence. It cannot award the destination clue.
		surf.pattern_kind = "left_sole" if i%2 == 0 else "right_sole"
		surf.surface_size = Vector2(.126,.295)
		surf.glow_color = Color(0.55, 0.32, 1.0, 1.0)
		surf.position = points[i]
		surf.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		if points.size() > 1:
			var d := (points[mini(i+1,points.size()-1)] - points[maxi(0,i-1)]).normalized()
			var side := -1. if i%2 == 0 else 1.
			surf.position += d.cross(Vector3.UP)*side*.072
			surf.rotation.y = atan2(-d.x,-d.z)-side*.075
		parent.add_child(surf)
		created.append(surf)
	return created
