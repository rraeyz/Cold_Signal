class_name CustodyBench
extends Control

signal accepted(choice: String)
signal cancelled
const KIT := preload("res://assets/original/custody.glb")
const SPINDLE := preload("res://assets/original/custody_brass.glb")
const CONTACT := preload("res://assets/story/contact_09.ogg")
var impacts: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/contact_marks.json"))
var _kit: Node3D
var _lid: Node3D
var _mic: Node3D
var _needle: Node3D
var _brass := Node3D.new()
var _viewport := SubViewport.new()
var _camera := Camera3D.new()
var _status := Label.new()
var _action := Button.new()
var _cancel := Button.new()
var _speaker := AudioStreamPlayer.new()
var _seal := Label3D.new()
var choice := ""
var elapsed := 0.
var pulses := 0
var started := false
var complete := false
var bounds: AABB


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var view := SubViewportContainer.new()
	add_child(view)
	view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	view.stretch = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	view.add_child(_viewport)
	_kit = KIT.instantiate()
	_viewport.add_child(_kit)
	_lid = _kit.find_child("Shield",true,false)
	_mic = _kit.find_child("Probe",true,false)
	_needle = _kit.find_child("Pointer",true,false)
	_viewport.add_child(_brass)
	var slot := AssetSlot.new()
	slot.asset_id = "brass_candleholders"
	slot.generate_collision = false
	slot.expected_size_m = Vector3(.16,.192,.16)
	slot.fit_scale_to_expected = true
	_brass.add_child(slot)
	if not slot.loaded_real_asset:
		slot.free()
		_brass.add_child(SPINDLE.instantiate())
	bounds = AssetSlot.model_bounds(_brass)
	var offset := -bounds.get_center()
	offset.y = -bounds.position.y
	_brass.get_child(0).position += offset
	_seal.text = "B4  /  017"
	_seal.font_size = 48
	_seal.outline_size = 0
	_seal.pixel_size = .00067
	_seal.modulate = Color("862513")
	_seal.position = Vector3(0,.11,.37)
	_lid.add_child(_seal)
	_viewport.add_child(_camera)
	_camera.near = .025
	_camera.fov = 40.
	for model in _kit.find_children("*","MeshInstance3D",true,false):
		for idx in model.mesh.get_surface_count():
			if model.mesh.surface_get_material(idx).resource_name=="Walnut":
				model.set_surface_override_material(idx,PBRMaterialLoader.get_pbr_material("wood_floor_worn",Vector2(.68,.68),Color("44291b"),.61,true,Color("976949"),.7,true))
	var env := Environment.new()
	env.sky = Sky.new()
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var path := "res://assets/hdri/unfinished_office_night_1k.hdr"
	if ResourceLoader.exists(path):
		var sky := PanoramaSkyMaterial.new()
		sky.panorama = load(path)
		sky.energy_multiplier = 1.6
		env.sky.sky_material = sky
	else:
		env.sky.sky_material = ProceduralSkyMaterial.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("11171c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b1cdee")
	env.ambient_light_energy = .42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_camera.environment = env
	for warm in [true,false]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(-.48,.74,.38) if warm else Vector3(.63,.45,-.4)
		lamp.light_color = Color("ffd29a") if warm else Color("8fbafc")
		lamp.light_energy = 1.42 if warm else .69
		lamp.omni_range = 1.65
		lamp.shadow_enabled = warm
		_viewport.add_child(lamp)
	_speaker.bus = &"Room_Dry"
	add_child(_speaker)
	var strip := ColorRect.new()
	strip.color = Color("080e15f5")
	strip.anchor_top = .85
	strip.anchor_right = 1.
	strip.anchor_bottom = 1.
	add_child(strip)
	var row := HBoxContainer.new()
	strip.add_child(row)
	row.anchor_left = .035
	row.anchor_top = .18
	row.anchor_right = .965
	row.anchor_bottom = .82
	row.add_theme_constant_override("separation",18)
	_status.size_flags_horizontal = SIZE_EXPAND_FILL
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size",20)
	row.add_child(_status)
	row.add_child(_cancel)
	row.add_child(_action)
	_cancel.text = get_node("/root/I18n").t("kit.back")
	_cancel.pressed.connect(_back)
	_action.pressed.connect(_press)
	_action.grab_focus()
	_draw_state()
	set_process(false)


func _press() -> void:
	if complete:
		accepted.emit(choice)
	elif not started:
		started = true
		_action.disabled = true
		_speaker.stream = CONTACT if choice=="sampled" else WorldEventPlayer.CLIPS.heard
		_speaker.play()
		set_process(true)


func _back() -> void:
	_speaker.stop()
	cancelled.emit()


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		_back()


func _process(dt: float) -> void:
	advance(dt)


func advance(dt: float) -> void:
	if not started or complete:
		return
	elapsed += dt
	if choice=="sampled":
		while pulses<impacts.size() and elapsed>=impacts[pulses]:
			pulses += 1
	elif elapsed>=2.25 and elapsed-dt<2.25:
		_speaker.play()
	complete = elapsed>=(9. if choice=="sampled" else 3.25)
	_draw_state()
	if complete:
		_action.disabled = false
		_action.grab_focus()
		set_process(false)


func _draw_state() -> void:
	var sealed := choice=="sealed"
	var close := smoothstep(1.28,2.36,elapsed) if sealed else 0.
	_lid.rotation.x = -1.96*(1.-close)
	_seal.visible = close>.92
	_mic.visible = not sealed
	var rise := smoothstep(0.,.33,elapsed)
	var lower := smoothstep(.75,1.1,elapsed)
	var across := smoothstep(.23,.86,elapsed)
	_mic.position = Vector3(.179,.002+.148*rise-.09*lower,.31-.3*across)
	_brass.position = Vector3(-.041,.063,0)
	if sealed:
		_brass.position = Vector3(-.405+.364*across,.002+.155*rise-.094*lower,0)
	var strength := .56+.055*sin(elapsed*18.)
	if sealed:
		strength *= 1.-smoothstep(2.32,3.16,elapsed)
	elif pulses>0:
		strength = .09+.9*exp(-9.*(elapsed-impacts[pulses-1]))
	_needle.rotation.y = .77-1.54*strength
	var focus := Vector3(.064,.096,0.)
	var eye := Vector3(.27,.865,1.11)
	if not get_node("/root/GameSession").settings.get("steady_lights",false):
		eye = eye.lerp(Vector3(.27,.71,.97),smoothstep(1.,3.,elapsed))
	_camera.look_at_from_position(eye,focus)
	var trn := get_node("/root/I18n")
	var key := "sealed" if sealed else "sampled"
	_status.text = trn.t("kit."+key+(".done" if complete else ".hint"))
	if started and not complete and not sealed:
		_status.text = "REC   %04.1f / 09.0      ·      %02d" % [elapsed,pulses]
	_action.text = trn.t("kit.next" if complete else "kit."+key)
