class_name RelayFinale
extends Control

## A live cutaway inside the loaded tower. The durable decision precedes playback.
signal finished
const DURATION := 9.
var camera := Camera3D.new()
var fill := OmniLight3D.new()
var _previous: Camera3D
var _still := TextureRect.new()
var _caption := Label.new()
var _channel := Label.new()
var _skip := Button.new()
var _sound := AudioStreamPlayer.new()
var _beam: OmniLight3D
var _power := 0.
var _time := 0.
var _cue := -1
var _publish := false
var _rescue := ""
var _steady := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	for bottom in [false,true]:
		var strip := ColorRect.new()
		strip.color = Color("06090c")
		strip.anchor_right = 1.
		strip.anchor_top = .85 if bottom else 0.
		strip.anchor_bottom = 1. if bottom else .09
		add_child(strip)
	add_child(_still)
	_still.anchor_left = .04
	_still.anchor_right = .29
	_still.anchor_top = .145
	_still.anchor_bottom = .79
	_still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_still.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_still.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_channel)
	_channel.anchor_left = .035
	_channel.anchor_bottom = .09
	_channel.anchor_right = .7
	_channel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_channel.modulate = Color("efc887")
	_channel.add_theme_font_size_override("font_size",18)
	add_child(_caption)
	_caption.anchor_left = .05
	_caption.anchor_right = .95
	_caption.anchor_top = .85
	_caption.anchor_bottom = 1.
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size",22)
	add_child(_skip)
	_skip.anchor_left = .82
	_skip.anchor_right = .98
	_skip.anchor_top = .014
	_skip.anchor_bottom = .078
	_skip.text = get_node("/root/I18n").t("finale.skip")
	_skip.pressed.connect(finish)
	add_child(_sound)
	_sound.bus = &"Room_Dry"
	_sound.volume_db = -5.
	set_process(false)


func begin(world: KarasuRelay, run: Dictionary) -> void:
	_publish = run.final_choice=="go_public"
	_rescue = run.rescue
	_steady = get_node("/root/GameSession").settings.get("steady_lights",false)
	_previous = get_viewport().get_camera_3d()
	camera.cull_mask = 1 | 4 | 16
	camera.near = .035
	world.add_child(camera)
	camera.add_child(fill)
	fill.omni_range = 2.6
	_beam = world._world_root.get_node("Architecture/AerialPilot")
	_power = _beam.light_energy
	camera.make_current()
	advance(0.)
	set_process(true)


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	_time += delta
	if _time>=DURATION:
		finish()
		return
	var phase := 0 if _time<1.5 else (1 if _time<4. else (2 if _time<6.5 else 3))
	var progress := 0.5 if _steady else smoothstep(0.,1.,(_time-1.5)/5.)
	var cue := "silence"
	var channel := "A  +  B"
	var focus := Vector3(3.8,1.23,-4.9)
	var eye := Vector3(3.22,1.48,-3.48).lerp(Vector3(3.52,1.24,-3.62),progress)
	camera.fov = 45.
	fill.light_color = Color("ffce99")
	fill.light_energy = .48
	if phase==1:
		channel = "A    /    104.7"
		cue = "repeat"
	elif phase==2:
		channel = "B    /    B–17"
		cue = _rescue
		eye = Vector3(4.26,1.54,-.02).lerp(Vector3(4.52,1.42,-.36),progress)
		focus = Vector3(5.88,1.49,-.29)
		camera.fov = 48.
		fill.light_color = Color("bddaff")
		fill.light_energy = .19
	elif phase==3:
		channel = "09    /    03.15"
		cue = "public" if _publish else "sealed"
		var end := .5 if _steady else smoothstep(6.5,9.,_time)
		eye = Vector3(4.71,1.67,-4.98).lerp(Vector3(5.18,1.73,-4.97),end)
		focus = Vector3(8.36,1.92,-4.88)
		camera.fov = 50.
		fill.light_energy = .09
		_beam.light_energy = _power*lerpf(1.,1.65 if _publish else .03,end)
	camera.look_at_from_position(eye,focus)
	_sound.volume_db = -5.-45.*smoothstep(8.68,9.,_time)
	if phase!=_cue:
		_cue = phase
		if phase >= 2:
			var choice := "go_public" if _publish else "seal_file"
			_still.texture = preload("res://scripts/ui/dossier_art.gd").texture(_rescue if phase == 2 else choice)
			if not _steady:
				_still.modulate.a = 0.
				create_tween().tween_property(_still, "modulate:a", 1., .25)
		_channel.text = channel
		_caption.text = get_node("/root/I18n").t("finale."+cue)
		if phase>0:
			var clip := "heard" if phase==1 else ("recorded" if _rescue=="confirmed" else "static")
			if phase==3:
				clip = "warning" if _publish else "heard"
			_sound.stream = WorldEventPlayer.CLIPS[clip]
			_sound.play()


func _input(event: InputEvent) -> void:
	if is_processing() and (event.is_action_pressed("pause_menu") or (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_SPACE)):
		get_viewport().set_input_as_handled()
		finish()


func finish() -> void:
	if not is_instance_valid(camera) or camera.is_queued_for_deletion():
		return
	set_process(false)
	_sound.stop()
	_beam.light_energy = _power
	if is_instance_valid(_previous):
		_previous.make_current()
	camera.queue_free()
	hide()
	finished.emit()
	queue_free()
