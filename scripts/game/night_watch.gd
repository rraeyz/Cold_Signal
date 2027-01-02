extends Node3D
## Unscripted approaches are allowed. These scenes only use actual player
## movement, light and shutter events. No automatic grant of required clues.
const CASES := {"case_00_tutorial":"negative","case_01_4b":"steps","case_02_karasu":"minute","case_03_relay":"line","case_complex_karasu":"second"}
const NOTE := "night_"
var mode: String
var state: CaseState
var actor: FPSController
var session: Node
var hud: InvestigationHUD
var world: Node3D
var phase := 0
var age := 0.
var dwell := 0.
var last_tick := -1
var steps: Array[Dictionary] = []
var last_pos: Vector3
var ghost: MeshInstance3D
var shade: StandardMaterial3D
var cue: AudioStreamPlayer3D
var lamp: OmniLight3D
var overlay: Label
var elapsed := 0.
var _started := false
var _done := false
var _film := false
var _key: Interactable


static func outcome(st: CaseState) -> String:
	for id in ["negative","steps","open","sealed","contact","second"]:
		if st.board_cards.has("note:"+NOTE+id):
			return id
	return ""


static func question(st: CaseState) -> String:
	if st.report_submitted or not outcome(st).is_empty():
		return ""
	match st.case_id:
		"case_00_tutorial":
			if not st.is_clue_discovered("clue_tut_camera"): return ""
		"case_01_4b":
			if not st.is_clue_discovered("clue_radio_tape"): return ""
		"case_02_karasu":
			if not (st.is_clue_discovered("clue_k2_melted_clock") and st.is_clue_discovered("clue_k2_evac_order")): return ""
		"case_03_relay":
			if st.rescue!="team_sent": return ""
		"case_complex_karasu":
			if not st.board_cards.has("note:double_bed"): return ""
		_: return ""
	return "night.question."+str(CASES[st.case_id])


func install(game: Case4BMain) -> void:
	session = game.get_node("/root/GameSession")
	state = session.case_state
	if not state.case_id in CASES or state.report_submitted or not outcome(state).is_empty():
		free()
		return
	mode = CASES[state.case_id]
	world = game.apartment
	actor = game.player
	hud = game.hud
	game.add_child(self)
	name = "NightWatch"
	last_pos = actor.global_position
	cue = AudioStreamPlayer3D.new()
	cue.bus = &"Room_Dry"
	cue.unit_size = 3.
	cue.volume_db = -7.
	add_child(cue)
	lamp = OmniLight3D.new()
	lamp.omni_range = 2.4
	lamp.light_color = Color("e48b54")
	lamp.light_energy = 0.
	add_child(lamp)
	overlay = Label.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(overlay)
	overlay.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	overlay.offset_left = 27
	overlay.offset_top = 48
	overlay.add_theme_font_override("font",preload("res://assets/fonts/LiberationMono-Bold.ttf"))
	overlay.add_theme_font_size_override("font_size",18)
	overlay.add_theme_constant_override("outline_size",6)
	overlay.modulate = Color("edc59a")
	overlay.hide()
	actor.flash_fired.connect(_shutter)
	session.photo_recorded.connect(_develop)
	if mode=="line":
		_key = world.interactables.get("dispatch_adjacent")
	if mode in ["steps","second","negative"]:
		ghost = MeshInstance3D.new()
		var plane := QuadMesh.new()
		plane.size = Vector2(.71,1.72)
		ghost.mesh = plane
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shade = StandardMaterial3D.new()
		shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shade.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		shade.albedo_texture = PhotoAnomalySilhouette._generate_silhouette_texture()
		shade.albedo_color = Color(.08,.1,.13,.86)
		ghost.material_override = shade
		ghost.layers = 2 if mode=="negative" else 1
		add_child(ghost)
		ghost.hide()


func _say(id: String) -> void:
	if session.settings.get("speech_text",true):
		session.toast_requested.emit(get_node("/root/I18n").t("night."+id),false)


func _sound(id: String, spot: Vector3) -> void:
	var sound: AudioStream = session.load_audio_stream_safe("sfx_"+id)
	if sound:
		cue.global_position = spot
		cue.stream = sound
		cue.play()


func _finish(id: String) -> void:
	if _done or session.case_state != state or state.report_submitted:
		return
	var words: String = get_node("/root/I18n").t("night."+id)
	var result: Dictionary = session.dispatch({"type":"add_note","note_id":NOTE+id,"text":words})
	if result.ok:
		session.toast_requested.emit(words,false)
	_stop()


func _stop() -> void:
	_done = true
	set_process(false)
	overlay.hide()
	lamp.light_energy = 0.
	if ghost:
		ghost.hide()


func _process(dt: float) -> void:
	if session.case_state != state or state.report_submitted:
		_stop()
		return
	var pause := actor.ui_locked or hud._opening_mode or hud._radio_playing or hud._surge_banner.visible or not hud.visible
	cue.stream_paused = pause
	overlay.hide()
	if pause:
		return
	age += dt
	elapsed += dt
	match mode:
		"negative":
			if state.is_clue_discovered("clue_tut_camera") and not _started:
				_started = true
				_say("negative_hint")
			ghost.global_position = Vector3(.29,1.28,-6.10)
			ghost.scale = Vector3(.54,.52,.54)
			ghost.visible = _started and actor.uv_mode and actor.flashlight_on
		"steps": _trail(dt)
		"minute": _minute(dt)
		"line": _line(dt)
		"second": _isolation(dt)


func _shutter() -> void:
	_film = false
	if _done or actor.ui_locked or session.case_state != state or not ghost or not ghost.visible:
		return
	var camera := actor.camera
	var ray := ghost.global_position-camera.global_position
	if ray.length()>5. or -camera.global_basis.z.dot(ray.normalized())<.88:
		return
	var check := PhysicsRayQueryParameters3D.create(camera.global_position,ghost.global_position,1,[actor.get_rid()])
	if mode=="second":
		# The collision box fills the gaps between iron bars.
		check.exclude = [actor.get_rid(),world.interactables.door_isolation.get_rid()]
	if mode!="negative" and not get_world_3d().direct_space_state.intersect_ray(check).is_empty():
		return
	_film = true


func _develop(photo: Dictionary) -> void:
	if not _film or _done:
		return
	_film = false
	if mode=="negative" and photo.get("clue_id","")=="clue_tut_camera":
		_finish(mode)
	elif mode in ["steps","second"]:
		_finish(mode)


func _trail(_dt: float) -> void:
	if not state.is_clue_discovered("clue_radio_tape"):
		return
	var p := actor.global_position
	if p.distance_to(last_pos)>.55:
		last_pos = p
		steps.append({"pos":p,"at":elapsed+9.})
		if steps.size()>64:
			steps.pop_front()
	if not steps.is_empty() and elapsed>=steps[0].at:
		var echo: Dictionary = steps.pop_front()
		var at: Vector3 = echo.pos
		if p.distance_to(at)>1.1:
			_sound("footstep_wood_1",at)
			ghost.global_position = at+Vector3.UP*.88
			if not _started:
				_started = true
				_say("tail")
			age = 0.
			phase = 1
	if phase==1:
		var distance := p.distance_to(ghost.global_position-Vector3.UP*.88)
		ghost.visible = distance>1. and age<4. and not actor.flashlight_on
		shade.albedo_color.a = .8*(1.-smoothstep(2.,4.,age))
		if age>=4.:
			phase = 0


func _minute(_dt: float) -> void:
	if not state.is_clue_discovered("clue_k2_melted_clock") or not state.is_clue_discovered("clue_k2_evac_order"):
		return
	if not _started:
		_started = true
		age = 0.
		_say("alarm")
		lamp.global_position = Vector3(1.95,1.87,.17)
	var gate: Interactable = world.interactables.door_obs
	var second := int(age)
	if second!=last_tick:
		last_tick = second
		if second in [0,1,2,30,31,32,55,56,57]:
			_sound("wood_knock",Vector3(2.18,1.22,-.12))
		if second==51 and state.story.get("double_exposed",false):
			_say("follow")
			_sound("footstep_wood_1",actor.global_position+actor.global_basis.z*1.5)
		if second==30:
			_say("minute_half")
	var open := gate.travel>.72
	overlay.show()
	overlay.text = "B4   /   03.13.%02d   %s" % [mini(second,59),"□" if open else "■"]
	lamp.light_energy = .48 if session.settings.get("steady_lights",false) else .7+.38*sin(age*3.)
	if age>=60.:
		_sound("door_slam" if not open else "footstep_tile_1",Vector3(1.62,1.25,0))
		_finish("open" if open else "sealed")


func _line(dt: float) -> void:
	if not _key or state.rescue!="team_sent":
		if _started:
			lamp.light_energy = 0.
		return
	if not _started:
		_started = true
		_say("listen")
		lamp.global_position = _key.global_position+Vector3(.12,.12,0)
		age = 0.
	# A quiet receiver can hear the reply even without pressing the send key again.
	var echo: String = state.story.get("observation","")
	if echo!="" and phase<3 and age>=phase*.65:
		_sound("wood_knock" if echo=="sealed" else "footstep_tile_1",_key.global_position)
		phase += 1
	var on_line := actor.current_interactable==_key and not actor.flashlight_on and actor.velocity.length()<.18
	dwell = minf(5.,dwell+dt) if on_line else maxf(0.,dwell-dt*2.)
	lamp.light_color = Color("9fd1b2")
	lamp.light_energy = .11+dwell*.12
	if dwell>0.:
		overlay.show()
		overlay.text = "B–17    "+"■".repeat(int(dwell))+"·".repeat(5-int(dwell))
		if int(dwell)!=last_tick:
			last_tick = int(dwell)
			_sound("keypad_beep",_key.global_position)
	if dwell>=5. and session.dispatch({"type":"operator_reply","request_id":state.dispatch_request_id}).ok:
		_finish("contact")


func _isolation(dt: float) -> void:
	if not state.board_cards.has("note:double_bed"):
		return
	var p := actor.global_position
	var gate: Interactable = world.interactables.door_isolation
	if not _started:
		_started = true
		_say("breath")
		_sound("wood_knock",Vector3(3.1,1.3,-5.7))
	ghost.global_position = Vector3(3.1,.88,-5.68)
	var inside := p.z < -6.2 and p.x < 8.
	var shut := gate.travel<.04
	dwell = minf(3.,dwell+dt) if inside and shut and not actor.flashlight_on else 0.
	if dwell>=1.6 and phase==0:
		phase = 1
		_sound("footstep_tile_1",ghost.global_position)
		_say("outside")
	if not inside or not shut:
		phase = 0
	ghost.visible = phase==1 and inside and shut
	lamp.global_position = Vector3(3.12,1.47,-5.12)
	lamp.light_color = Color("b7cbde")
	lamp.light_energy = .86 if ghost.visible else 0.
