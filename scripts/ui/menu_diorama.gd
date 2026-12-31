class_name MenuDiorama
extends SubViewportContainer

## The archive desk has its own 3D world. Coordinates are metres above the wood.
const DECK := preload("res://assets/archive/deck.glb")
const FLAT := preload("res://assets/archive/flat.webp")
const WARD := preload("res://assets/archive/ward.webp")
const RELAY := preload("res://assets/archive/relay.webp")
const MONO := preload("res://assets/fonts/LiberationMono-Bold.ttf")
var _cam := Camera3D.new()
var _deck: Node3D
var _left: Node3D
var _right: Node3D
var _vu_a: Node3D
var _vu_b: Node3D
var _stamp: Label3D
var _glass := ShaderMaterial.new()
var _print := StandardMaterial3D.new()
var _light := SpotLight3D.new()
var _rim := SpotLight3D.new()
var _object := Node3D.new()
var _t := 0.
var _active := false
var _case := ""
var _target := Color.WHITE

var _stage := Node3D.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	vp.add_child(_stage)
	_stage.add_child(_cam)
	_stage.add_child(_light)
	_stage.add_child(_rim)
	_stage.add_child(_object)
	if DisplayServer.get_name() == "headless":
		hide()
	var env := Environment.new()
	env.sky = Sky.new()
	var path := "res://assets/hdri/unfinished_office_night_1k.hdr"
	if ResourceLoader.exists(path):
		var sky := PanoramaSkyMaterial.new()
		sky.panorama = load(path)
		sky.energy_multiplier = .32
		env.sky.sky_material = sky
	else:
		env.sky.sky_material = ProceduralSkyMaterial.new()
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("080f19")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("6783af")
	env.ambient_light_energy = .36
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_cam.environment = env
	_cam.near = .03
	_cam.fov = 44.
	_cam.make_current()
	var wood := PBRMaterialLoader.get_pbr_material("wood_floor_worn",Vector2(.65,.65),Color("332821"),.69,true,Color("76533f"),.6,true)
	_box(_stage,Vector3(0,-.035,0),Vector3(3,.07,1.26),wood)
	var frame := _finish("1c2126")
	for x in [-.93,-.48,.03,.54,1.05]:
		_box(_stage,Vector3(x,.6,-.64),Vector3(.025,1.32,.042),frame)
	for h in [.065,.49,.95]:
		_box(_stage,Vector3(0,h,-.645),Vector3(3,.026,.045),frame)
	var pane := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(3.,1.3)
	pane.mesh = sheet
	pane.position = Vector3(0,.61,-.68)
	_glass.shader = preload("res://shaders/rain_window.gdshader")
	_glass.set_shader_parameter("rain_intensity",1.25)
	pane.material_override = _glass
	_stage.add_child(pane)
	_deck = DECK.instantiate()
	_stage.add_child(_deck)
	_deck.position = Vector3(.065,0,-.104)
	_deck.rotation.y = -.19
	_left = _deck.find_child("ReelL",true,false)
	_right = _deck.find_child("ReelR",true,false)
	_vu_a = _deck.find_child("LeftVU",true,false)
	_vu_b = _deck.find_child("RightVU",true,false)
	_tag(_deck,"K A R A S U     •     7 8",Vector3(0,.192,.118),.00014,Color("e7d7b8"))
	_tag(_deck,"104.7    MHz",Vector3(-.147,.047,.083),.00019,Color("d6c4a0"))
	for model in _deck.find_children("*","MeshInstance3D",true,false):
		for i in model.mesh.get_surface_count():
			var mat: StandardMaterial3D = model.mesh.surface_get_material(i)
			if mat.resource_name in ["Tungsten","Record lacquer"]:
				var lit := mat.duplicate() as StandardMaterial3D
				lit.emission_enabled = true
				lit.emission = Color("ff961e") if mat.resource_name=="Tungsten" else Color("ff3010")
				lit.emission_energy_multiplier = .75 if mat.resource_name=="Tungsten" else .23
				model.set_surface_override_material(i,lit)
	var paper := _finish("e4ddc5")
	for idx in 3:
		var print_card := Node3D.new()
		_stage.add_child(print_card)
		print_card.position = Vector3(.131-idx*.014,.0008+idx*.0016,.208)
		print_card.rotation.y = [-.14,.24,.08][idx]
		_box(print_card,Vector3.ZERO,Vector3(.297,.0015,.206),paper)
		if idx==2:
			var pic := MeshInstance3D.new()
			var plane := PlaneMesh.new()
			plane.size = Vector2(.275,.155)
			pic.mesh = plane
			pic.position = Vector3(0,.0009,-.012)
			_print.roughness = .54
			pic.material_override = _print
			print_card.add_child(pic)
			_stamp = _tag(print_card,"",Vector3(0,.001,.084),.00039,Color("362423"))
			_stamp.rotation.x = -PI*.5
	var clock := AssetSlot.new()
	clock.asset_id = "alarm_clock_01"
	clock.generate_collision = false
	clock.expected_size_m = Vector3(.17,.178,.08)
	clock.fit_scale_to_expected = true
	_stage.add_child(clock)
	if clock.loaded_real_asset:
		var bounds := AssetSlot.model_bounds(clock)
		clock.position = Vector3(-.31,-bounds.position.y,.115)
		var dial := preload("res://scripts/world/stopped_dials.gd")
		dial._set_reading(clock,dial.CLOCKS["bedroom.nightstand.alarm"])
	else:
		clock.free()
	_light.position = Vector3(.59,.82,.51)
	_light.spot_range = 1.65
	_light.spot_angle = 42.
	_light.spot_attenuation = .84
	_light.shadow_enabled = true
	_light.light_energy = 3.3
	_light.look_at(Vector3(.115,.11,.04))
	_rim.position = Vector3(-.28,.69,-.49)
	_rim.spot_range = 2.
	_rim.spot_angle = 54.
	_rim.light_color = Color("77b9ff")
	_rim.shadow_enabled = true
	_rim.look_at(Vector3(.15,.14,.19))
	_active = true
	focus_case("case_01_4b")
	_light.light_color = _target
	_process(0.)


func _finish(hex: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(hex)
	mat.roughness = .65
	return mat


func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = sz
	mi.mesh = box
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)


func _tag(parent: Node3D, value: String, at: Vector3, pixels: float, ink: Color) -> Label3D:
	var label := Label3D.new()
	label.font = MONO
	label.text = value
	label.font_size = 32
	label.outline_size = 0
	label.modulate = ink
	label.pixel_size = pixels
	label.position = at
	parent.add_child(label)
	return label


func focus_case(id: String) -> void:
	if not _active or _case==id:
		return
	_case = id
	for old in _object.get_children():
		_object.remove_child(old)
		old.queue_free()
	var model: Node3D
	var image := FLAT
	var code := "04 B     /     03.14"
	_target = Color("ffb16c")
	match id:
		"case_02_karasu","case_complex_karasu":
			image = WARD
			code = "B 4     /     14 XI 1978"
			model = preload("res://assets/original/relay_pass.glb").instantiate()
			_target = Color("b8e6c9")
		"case_03_relay":
			image = RELAY
			code = "09     /     104.7 MHz"
			model = preload("res://assets/original/field_meter.glb").instantiate()
			_target = Color("ff7457")
		_:
			model = preload("res://assets/original/custody_brass.glb").instantiate()
	_object.transform = Transform3D.IDENTITY
	_object.add_child(model)
	var bounds := AssetSlot.model_bounds(_object)
	var factor := .19/maxf(.001,bounds.get_longest_axis_size())
	_object.scale = Vector3.ONE*factor
	_object.position = Vector3(.333,-bounds.position.y*factor,.128)
	_object.rotation.y = -.57
	if id in ["case_00_tutorial", "case_complex_karasu"]:
		image = preload("res://scripts/ui/dossier_art.gd").texture(id)
		code = "00     /     UV 365" if id == "case_00_tutorial" else "04 + 09     /     03.09"
	_print.albedo_texture = image
	_print.uv1_scale.y = .5 if image == FLAT or image == WARD else 1.
	_print.uv1_offset.y = 1.-_print.uv1_scale.y
	_print.emission_enabled = true
	_print.emission_texture = image
	_print.emission = Color.WHITE
	_print.emission_energy_multiplier = .35
	_stamp.text = code


func _process(delta: float) -> void:
	if not _active:
		return
	var settings: Dictionary = get_node("/root/GameSession").settings
	_t += delta
	var sway := sin(_t*.23) if settings.get("head_bob",true) else 0.
	_cam.look_at_from_position(Vector3(-.076+.033*sway,.524,.942),Vector3(-.140,.15,0.))
	_left.rotation.z = -_t*1.09
	_right.rotation.z = -_t*1.48
	var beat := fmod(_t,9.)
	_vu_a.rotation.z = .46*sin(_t*8.)+.11*sin(_t*18.)
	_vu_b.rotation.z = _vu_a.rotation.z*.67-.54*exp(-5.*absf(beat-4.2))
	_light.light_color = _light.light_color.lerp(_target,1.-exp(-6.*delta))
	var flash := 0. if settings.get("steady_lights",false) else exp(-7.*absf(beat-7.6))
	_rim.light_energy = 1.52+flash*2.1
	_glass.set_shader_parameter("sky_flash",flash*.62)
