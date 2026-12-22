class_name MenuDiorama
extends SubViewportContainer

## Live 3D Title Screen Diorama rendered softly behind MainMenu:
## Desk with vintage_radio_transceiver, alarm_clock_01 (03:14), rainy night window,
## warm tungsten desk lamp, and gentle breathing camera sway.
## Automatically stays disabled on headless / low-spec mode for zero CI overhead.

var _cam: Camera3D = null
var _t: float = 0.0
var _active: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate = Color(1.0, 1.0, 1.0, 0.42)

	var is_headless := DisplayServer.get_name().to_lower().contains("headless")
	if is_headless:
		visible = false
		return

	_active = true
	var vp := SubViewport.new()
	vp.size = Vector2i(960, 540)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	add_child(vp)

	var root := Node3D.new()
	vp.add_child(root)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.014, 0.020, 0.032)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.08, 0.12, 0.20)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = env
	root.add_child(we)

	_cam = Camera3D.new()
	_cam.fov = 52.0
	_cam.position = Vector3(0.0, 1.18, 1.55)
	_cam.look_at(Vector3(0.0, 0.88, -0.45), Vector3.UP)
	root.add_child(_cam)

	# Rainy window backdrop pane
	var win := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.6, 1.8)
	win.mesh = qm
	win.position = Vector3(0.0, 1.25, -1.35)
	var rmat := ShaderMaterial.new()
	rmat.shader = load("res://shaders/rain_window.gdshader") as Shader
	win.material_override = rmat
	root.add_child(win)

	# Real Poly Haven AssetSlots (never box furniture!)
	var desk := AssetSlot.new()
	desk.asset_id = "WoodenTable_01"
	desk.expected_size_m = Vector3(1.45, 0.76, 0.80)
	desk.generate_collision = false
	desk.position = Vector3(0.0, 0.0, -0.40)
	root.add_child(desk)

	var radio := AssetSlot.new()
	radio.asset_id = "vintage_radio_transceiver"
	radio.expected_size_m = Vector3(0.42, 0.24, 0.28)
	radio.generate_collision = false
	radio.position = Vector3(-0.24, 0.76, -0.35)
	radio.rotation_degrees = Vector3(0.0, 18.0, 0.0)
	root.add_child(radio)

	var clock := AssetSlot.new()
	clock.asset_id = "alarm_clock_01"
	clock.expected_size_m = Vector3(0.14, 0.16, 0.09)
	clock.generate_collision = false
	clock.position = Vector3(0.32, 0.76, -0.28)
	clock.rotation_degrees = Vector3(0.0, -22.0, 0.0)
	root.add_child(clock)

	# Warm desk tungsten + cool moonlight (no shadows needed for lightweight backdrop)
	var warm := OmniLight3D.new()
	warm.light_color = Color("#ffbe76")
	warm.light_energy = 1.65
	warm.omni_range = 3.5
	warm.shadow_enabled = false
	warm.position = Vector3(-0.35, 1.28, -0.15)
	root.add_child(warm)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color("#7fb3ff")
	moon.light_energy = 0.55
	moon.shadow_enabled = false
	moon.rotation_degrees = Vector3(-24.0, 145.0, 0.0)
	root.add_child(moon)


func _process(delta: float) -> void:
	if not _active or _cam == null:
		return
	_t += delta
	_cam.position = Vector3(sin(_t * 0.28) * 0.10, 1.18 + sin(_t * 0.45) * 0.025, 1.55)
	_cam.look_at(Vector3(0.0, 0.88, -0.45), Vector3.UP)
