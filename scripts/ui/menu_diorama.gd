class_name MenuDiorama
extends SubViewportContainer

## AAA Live 3D Title Screen Diorama rendered full-screen behind MainMenu:
## Enclosed rainy-night Apartment 4B study corner with weathered wallpaper, wood
## wainscoting, rain-streaked window, glowing tungsten desk lamp, 104.7 MHz radio,
## brass candleholders, magnifying glass, packed bookshelf, subtle lightning pulses,
## and slow cinematic breathing camera sway.
## Framed on the RIGHT two-thirds so the left-rail title typography has deep shadow contrast.

var _cam: Camera3D = null
var _candle_light: OmniLight3D = null
var _lightning_light: DirectionalLight3D = null
var _t: float = 0.0
var _lightning_timer: float = 7.5
var _active: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate = Color(1.0, 1.0, 1.0, 1.0)

	var is_headless := DisplayServer.get_name().to_lower().contains("headless")
	if is_headless:
		visible = false
		return

	_active = true
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.world_3d = World3D.new()
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)

	var root := Node3D.new()
	vp.add_child(root)

	# Atmospheric moody night WorldEnvironment
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var hdri_path := "res://assets/hdri/cobblestone_street_night_1k.hdr"
	if ResourceLoader.exists(hdri_path):
		var loaded := ResourceLoader.load(hdri_path)
		if loaded is Texture2D:
			var ps := PanoramaSkyMaterial.new()
			ps.panorama = loaded as Texture2D
			ps.energy_multiplier = 0.55
			sky.sky_material = ps
	else:
		var proc := ProceduralSkyMaterial.new()
		proc.sky_top_color = Color(0.02, 0.035, 0.068)
		proc.sky_horizon_color = Color(0.05, 0.085, 0.14)
		sky.sky_material = proc
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.10, 0.14, 0.22)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.12
	we.environment = env
	root.add_child(we)

	# Build real enclosed moody study corner (walls, wainscot, crown molding, wood floor, rain window)
	var wall_mat := PBRMaterialLoader.get_pbr_material("decrepit_wallpaper", Vector2(2.6, 1.8), Color(0.32, 0.30, 0.27))
	var wood_mat := PBRMaterialLoader.get_pbr_material("old_wood_floor", Vector2(3.0, 3.0), Color(0.24, 0.18, 0.14))
	var trim_mat := PBRMaterialLoader.get_pbr_material("wood_floor_worn", Vector2(2.0, 1.0), Color(0.16, 0.12, 0.09))
	var ceil_mat := PBRMaterialLoader.get_pbr_material("dirty_concrete", Vector2(2.5, 2.5), Color(0.18, 0.19, 0.20))

	_box(root, Vector3(0.4, -0.05, -0.4), Vector3(6.5, 0.10, 5.2), wood_mat) # Floor
	_box(root, Vector3(0.4, 2.75, -0.4), Vector3(6.5, 0.10, 5.2), ceil_mat)  # Ceiling
	# Back wall split around rainy window opening (window at X in [0.1, 1.7], Y in [0.95, 2.25], Z = -1.55)
	_box(root, Vector3(-1.35, 1.35, -1.55), Vector3(2.9, 2.7, 0.14), wall_mat)
	_box(root, Vector3(2.55, 1.35, -1.55), Vector3(1.7, 2.7, 0.14), wall_mat)
	_box(root, Vector3(0.90, 0.47, -1.55), Vector3(1.65, 0.95, 0.14), wall_mat)
	_box(root, Vector3(0.90, 2.50, -1.55), Vector3(1.65, 0.50, 0.14), wall_mat)
	# Right side wall
	_box(root, Vector3(3.10, 1.35, -0.1), Vector3(0.14, 2.7, 4.4), wall_mat)
	# Architectural depth: wainscoting rail, baseboard, crown molding, ceiling beam, window mullions
	_box(root, Vector3(0.4, 0.08, -1.46), Vector3(6.0, 0.16, 0.04), trim_mat)
	_box(root, Vector3(0.4, 0.88, -1.46), Vector3(6.0, 0.06, 0.05), trim_mat)
	_box(root, Vector3(0.4, 2.66, -1.46), Vector3(6.0, 0.10, 0.07), trim_mat)
	_box(root, Vector3(0.4, 2.62, -0.50), Vector3(6.0, 0.14, 0.16), trim_mat) # Ceiling wood beam
	# Window frame & mullions
	_box(root, Vector3(0.90, 0.95, -1.49), Vector3(1.68, 0.06, 0.16), trim_mat)
	_box(root, Vector3(0.90, 2.25, -1.49), Vector3(1.68, 0.06, 0.16), trim_mat)
	_box(root, Vector3(0.90, 1.60, -1.52), Vector3(0.05, 1.30, 0.06), trim_mat)
	_box(root, Vector3(0.90, 1.60, -1.52), Vector3(1.62, 0.04, 0.06), trim_mat)

	# Rain-streaked glass window
	var win := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.62, 1.30)
	win.mesh = qm
	win.position = Vector3(0.90, 1.60, -1.53)
	var rmat := ShaderMaterial.new()
	rmat.shader = load("res://shaders/rain_window.gdshader") as Shader
	win.material_override = rmat
	root.add_child(win)

	# Richly dressed Detective Desk composed on the RIGHT side of frame (X ~ 0.65)
	_prop(root, "WoodenTable_01", Vector3(0.65, 0.0, -0.62), 0.0)
	_prop(root, "dining_chair_02", Vector3(0.42, 0.0, 0.15), 158.0)
	_prop(root, "desk_lamp_arm_01", Vector3(0.05, 0.76, -0.82), 38.0)
	_prop(root, "vintage_radio_transceiver", Vector3(0.84, 0.76, -0.78), -16.0)
	_prop(root, "alarm_clock_01", Vector3(0.32, 0.76, -0.76), 20.0)
	_prop(root, "binder_notebook", Vector3(0.48, 0.76, -0.44), -12.0)
	_prop(root, "Camera_01", Vector3(1.06, 0.76, -0.44), -32.0)
	_prop(root, "brass_candleholders", Vector3(1.18, 0.76, -0.82), -12.0)
	_prop(root, "wine_bottles_01", Vector3(2.15, 0.36, -1.18), 10.0)

	# Background packed bookshelf, ornate frame, plant, vintage suitcase & wall sconce
	_prop(root, "wooden_bookshelf_worn", Vector3(2.22, 0.0, -1.24), 0.0)
	_prop(root, "book_encyclopedia_set_01", Vector3(2.05, 0.72, -1.20), 0.0)
	_prop(root, "book_encyclopedia_set_01", Vector3(2.34, 1.12, -1.20), 8.0)
	_prop(root, "book_encyclopedia_set_01", Vector3(2.02, 1.50, -1.20), -4.0)
	_prop(root, "brass_vase_01", Vector3(2.42, 1.50, -1.20), 0.0)
	_prop(root, "potted_plant_01", Vector3(-0.32, 0.0, -1.16), 25.0)
	_prop(root, "vintage_suitcase", Vector3(-0.42, 0.0, -0.52), 28.0)
	_prop(root, "fancy_picture_frame_01", Vector3(-0.62, 1.65, -1.45), 0.0)
	_prop(root, "industrial_wall_lamp", Vector3(2.96, 1.85, -0.45), -90.0)

	# Dramatic Cinematic Horror Lighting: warm desk lamp pool + candle glow + cool blue window moonlight!
	var desk_spot := SpotLight3D.new()
	desk_spot.position = Vector3(0.12, 1.48, -0.62)
	desk_spot.light_color = Color("#ffaa55")
	desk_spot.light_energy = 5.5
	desk_spot.spot_range = 5.5
	desk_spot.spot_angle = 52.0
	desk_spot.spot_attenuation = 1.4
	desk_spot.shadow_enabled = true
	root.add_child(desk_spot)
	desk_spot.look_at(Vector3(0.62, 0.72, -0.58), Vector3.UP)

	var fill_omni := OmniLight3D.new()
	fill_omni.position = Vector3(0.85, 1.85, 0.35)
	fill_omni.light_color = Color("#7da8e6")
	fill_omni.light_energy = 0.95
	fill_omni.omni_range = 6.5
	fill_omni.shadow_enabled = false
	root.add_child(fill_omni)

	_candle_light = OmniLight3D.new()
	_candle_light.position = Vector3(1.26, 1.08, -0.82)
	_candle_light.light_color = Color("#ff8833")
	_candle_light.light_energy = 1.65
	_candle_light.omni_range = 3.2
	_candle_light.shadow_enabled = false
	root.add_child(_candle_light)

	var moon_spot := SpotLight3D.new()
	moon_spot.position = Vector3(0.95, 2.25, -2.55)
	moon_spot.light_color = Color("#5a9bff")
	moon_spot.light_energy = 3.8
	moon_spot.spot_range = 7.5
	moon_spot.spot_angle = 54.0
	moon_spot.shadow_enabled = true
	root.add_child(moon_spot)
	moon_spot.look_at(Vector3(0.75, 0.55, 0.15), Vector3.UP)

	_lightning_light = DirectionalLight3D.new()
	_lightning_light.light_color = Color("#b8d8ff")
	_lightning_light.light_energy = 0.0
	_lightning_light.shadow_enabled = false
	_lightning_light.rotation_degrees = Vector3(-20.0, 160.0, 0.0)
	root.add_child(_lightning_light)

	# Add camera to tree FIRST, make_current(), then call look_at (0 errors!)
	_cam = Camera3D.new()
	_cam.fov = 48.0
	_cam.position = Vector3(-0.32, 1.32, 1.38)
	root.add_child(_cam)
	_cam.make_current()
	_cam.look_at(Vector3(0.55, 0.94, -0.68), Vector3.UP)


func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)


func _prop(parent: Node3D, aid: String, pos: Vector3, rot_y_deg: float) -> void:
	var slot := AssetSlot.new()
	slot.asset_id = aid
	slot.generate_collision = false
	slot.position = pos
	slot.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(slot)


func _process(delta: float) -> void:
	if not _active or _cam == null:
		return
	_t += delta
	_cam.position = Vector3(-0.32 + sin(_t * 0.25) * 0.08, 1.32 + sin(_t * 0.42) * 0.02, 1.38)
	_cam.look_at(Vector3(0.45, 0.96, -0.68), Vector3.UP)
	if _candle_light != null:
		_candle_light.light_energy = 1.05 + sin(_t * 9.5) * 0.12 + sin(_t * 17.3) * 0.06
	if _lightning_light != null:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = 11.0 + fmod(_t * 3.7, 7.0)
			_lightning_light.light_energy = 2.4
		elif _lightning_light.light_energy > 0.01:
			_lightning_light.light_energy = lerpf(_lightning_light.light_energy, 0.0, clampf(delta * 8.0, 0.0, 1.0))
