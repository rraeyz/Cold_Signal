class_name FieldInstruments
extends Node3D
## The sight is in the world. Rigid instrument meshes use a cropped, independent
## transparent viewport so they cannot enter a mirror, photograph or wall.
const LOWER := .13
const RAISE := .18
const RANGE := .45
const METER := preload("res://assets/original/field_meter.glb")
const CAMERA := preload("res://assets/original/field_camera.glb")
var aim := Marker3D.new()
var screen: SubViewportContainer
var viewport: SubViewport
var offset: Node3D
var meter: Node3D
var camera: Node3D
var pointer: Node3D
var lamps: Array[StandardMaterial3D] = []
var _key: DirectionalLight3D
var _display: Label3D
var _counter: Label3D
var shown := FPSController.TOOL_INSPECT
var raised := 0.
var clearance := 0.
var _angle := 0.
var _speed := 0.
var _level := -1
var _palette := false
var _query := PhysicsRayQueryParameters3D.new()


const HAND := preload("res://scripts/player/contact_hand.gd")
var grip: HAND


func _ready() -> void:
	aim.name = "AimSocket"
	add_child(aim)
	_query.collision_mask = 1


func _mount() -> void:
	_counter = Label3D.new()
	_display = Label3D.new()
	_key = DirectionalLight3D.new()
	pointer = Node3D.new()
	offset = Node3D.new()
	viewport = SubViewport.new()
	screen = SubViewportContainer.new()
	var overlay := CanvasLayer.new()
	overlay.layer = 2
	add_child(overlay)
	overlay.add_child(screen)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.anchor_left = .575
	screen.anchor_top = .45
	screen.anchor_right = 1.
	screen.anchor_bottom = 1.
	screen.stretch = true
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X
	screen.add_child(viewport)
	var lens := Camera3D.new()
	lens.fov = 39.
	lens.near = .02
	lens.far = 1.
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = .32
	env.ambient_light_color = Color("85a8cd")
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	lens.environment = env
	viewport.add_child(lens)
	_key.light_color = Color("ffdda9")
	_key.rotation_degrees = Vector3(-42,-36,0)
	viewport.add_child(_key)
	offset.name = "Offset"
	viewport.add_child(offset)
	meter = METER.instantiate()
	camera = CAMERA.instantiate()
	offset.add_child(meter)
	offset.add_child(camera)
	grip = HAND.new()
	add_child(grip)
	grip.build_glove(offset)
	camera.position.y = -.026
	var needle := MeshInstance3D.new()
	var line := BoxMesh.new()
	line.size = Vector3(.0011,.0005,.036)
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color("b32c13")
	line.material = ink
	needle.mesh = line
	needle.position.y = .018
	pointer.position = Vector3(0,.009,.0381)
	pointer.add_child(needle)
	meter.add_child(pointer)
	for i in 5:
		var bulb := MeshInstance3D.new()
		var glass := SphereMesh.new()
		glass.radius = .0046
		glass.height = .0092
		glass.radial_segments = 12
		glass.rings = 6
		var mat := StandardMaterial3D.new()
		mat.emission_enabled = true
		lamps.append(mat)
		glass.material = mat
		bulb.mesh = glass
		bulb.position = Vector3(.015*(i-2),-.009,.0385)
		meter.add_child(bulb)
	_label(meter,_display,Vector3(0,-.032,.034),.00033)
	_label(camera,_counter,Vector3(-.018,-.005,.044),.00044)
	var plate := Label3D.new()
	_label(meter,plate,Vector3(0,.068,.0335),.00024)
	plate.text = "EMF    /    K–05"


func _label(parent: Node3D, text: Label3D, pos: Vector3, scale_px: float) -> void:
	text.position = pos
	text.pixel_size = scale_px
	text.font_size = 32
	text.outline_size = 0
	text.modulate = Color("b5dbc4")
	parent.add_child(text)


func advance(dt: float, actor: FPSController) -> void:
	var wanted := actor.active_tool
	if meter==null:
		if wanted==FPSController.TOOL_INSPECT or actor.ui_locked:
			return
		_mount()
	if actor.ui_locked:
		screen.hide()
		return
	var remaining := dt
	if wanted!=shown and not actor._pending_exposure:
		remaining = maxf(0.,dt-raised*LOWER)
		raised = maxf(0.,raised-dt/LOWER)
		if raised<=.00001:
			shown = wanted
	if shown==wanted and shown!=FPSController.TOOL_INSPECT:
		raised = minf(1.,raised+remaining/RAISE)
	screen.visible = shown!=FPSController.TOOL_INSPECT and raised>0.
	if not screen.visible:
		return
	meter.visible = shown==FPSController.TOOL_EMF
	camera.visible = not meter.visible
	grip.hold(camera.visible,smoothstep(0.,.22,actor._camera_cooldown))
	_query.from = aim.global_position
	_query.to = _query.from-aim.global_basis.z*RANGE
	_query.exclude = [actor.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(_query)
	var distance := RANGE if hit.is_empty() else _query.from.distance_to(hit.position)
	clearance = lerpf(clearance,.067*(1.-smoothstep(.16,RANGE,distance)),1.-exp(-18.*dt))
	var f := smoothstep(0.,1.,raised)
	var drift := Vector2.ZERO
	if actor.head_bob_enabled and not actor.is_zooming:
		drift = actor._sway_offset*.23+Vector2(.002*cos(actor._bob_phase*.5),.002*sin(actor._bob_phase))
	offset.position = Vector3(.022+drift.x,-.061-(1.-f)*.32+drift.y-clearance*.78,-.375+clearance)
	var lowered := smoothstep(0.,.8,actor.examination)
	offset.position.y -= .055 * lowered
	offset.rotation = Vector3(-.29 - .28 * lowered-(1.-f)*.59-clearance*2.,-.24,.09+drift.x)
	var gs := get_node("/root/GameSession")
	_key.light_energy = .98 if actor.flashlight_on else (.54 if gs.case_state!=null and gs.case_state.power_on else .095)
	if camera.visible:
		var count: int = gs.case_state.photos.size() if gs.case_state!=null else 0
		_counter.text = "SLR   /   %03d\n\n%s" % [count,"●" if actor._camera_cooldown>0. else "1/60    F2.8"]
	else:
		_readout(actor.current_emf_level,dt,gs.settings.get("colorblind_emf",false))


func _readout(level: int, dt: float, alternative: bool) -> void:
	if _level!=level or _palette!=alternative:
		_level = level
		_palette = alternative
		_display.text = "%02d    /    05" % level
		var colors := ["64cf9a","a6e77d","f9ce58","ff8f27","ff382a"]
		if alternative:
			colors = ["56b4e9","0072b2","f0e442","e69f00","cc79a7"]
		for i in 5:
			lamps[i].albedo_color = Color(colors[i]).darkened(.35 if i<level else .88)
			lamps[i].emission = Color(colors[i])
			lamps[i].emission_energy_multiplier = 1.12 if i<level else 0.
	# Exact critically damped response, including low frame rates.
	var target := .73-.365*(level-1)
	var error := _angle-target
	var c := _speed+23.*error
	var decay := exp(-23.*dt)
	_angle = target+(error+c*dt)*decay
	_speed = (_speed-23.*c*dt)*decay
	pointer.rotation.z = _angle
