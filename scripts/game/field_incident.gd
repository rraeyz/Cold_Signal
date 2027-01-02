extends Node3D
## Read the actual instrument and the player's unobstructed contact. The two
## measurements can be made in either order, including across a save.
var player: FPSController
var session: Node
var state: CaseState
var hud: InvestigationHUD
var sample := ""
var dwell := 0.
var strip := ProgressBar.new()
var shadow: MeshInstance3D
var light: OmniLight3D
var sound: AudioStreamPlayer3D
var crossing := -1.
var start: Vector3
var finish: Vector3
var cue := ""
var last_step := -1


func install(game: Case4BMain) -> void:
	name = "FieldIncident"
	game.add_child(self)
	player = game.player
	session = game.get_node("/root/GameSession")
	state = session.case_state
	hud = game.hud
	hud.add_child(strip)
	strip.set_anchors_preset(Control.PRESET_CENTER)
	strip.offset_left = -52
	strip.offset_right = 52
	strip.offset_top = 28
	strip.offset_bottom = 33
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.show_percentage = false
	strip.max_value = 1.25
	strip.step = .01
	for slot in ["background","fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("c6d8b2") if slot=="fill" else Color("111712cd")
		strip.add_theme_stylebox_override(slot,style)
	strip.hide()
	match state.case_id:
		"case_02_karasu":
			start = Vector3(-.94,.86,-1.34)
			finish = Vector3(.95,.86,-1.34)
			cue = "smoke"
		"case_03_relay":
			start = Vector3(3.78,.86,-1.05)
			finish = Vector3(2.17,.86,-1.05)
			cue = "call"
	if not cue.is_empty():
		sound = AudioStreamPlayer3D.new()
		sound.bus = &"Room_Dry"
		sound.stream = session.load_audio_stream_safe("sfx_footstep_tile_1")
		add_child(sound)


func _process(dt: float) -> void:
	if state!=session.case_state or state.report_submitted:
		strip.hide()
		if shadow: shadow.hide()
		if light: light.hide()
		if sound: sound.stop()
		set_process(false)
		return
	var paused := player.ui_locked or hud._opening_mode or hud._radio_playing or not hud.visible
	if not cue.is_empty():
		sound.stream_paused = paused
	if paused:
		_scan("",0.)
		return
	if state.case_id=="case_01_4b":
		var contact := player.current_interactable
		var reading := ""
		if player.active_tool==FPSController.TOOL_EMF and is_instance_valid(contact) and not contact.covered() and player.velocity.length()<.35:
			if contact.target_id in ["clue_radio_tape","radio_plug"] and not state.radio_test.connected and state.is_clue_discovered("clue_radio_tape"):
				reading = "reference"
			if contact.target_id==EvidenceRules.BRASS and player.current_emf_level>=4:
				reading = "induction"
		_scan(reading,dt)
	elif not cue.is_empty():
		_cross(dt)


func _scan(reading: String, dt: float) -> void:
	if reading.is_empty() or state.board_cards.has("note:"+reading):
		sample = ""
		dwell = 0.
		strip.hide()
		return
	if sample!=reading:
		dwell = 0.
		sample = reading
	dwell += dt
	strip.value = dwell
	strip.show()
	if dwell>=strip.max_value:
		var message: String = get_node("/root/I18n").t("work.socket" if reading=="reference" else "work.brass")
		if session.dispatch({"type":"add_note","note_id":reading,"text":message}).ok:
			session.play_ui_sound("sfx_keypad_beep")
			hud.show_toast(message)
		strip.hide()


func _cross(dt: float) -> void:
	if crossing<0.:
		if cue=="smoke" and (state.fire_origin_route.is_empty() or player.room_id!="intake_corridor"): return
		if cue=="call" and (not state.relay_test.verified or player.room_id!="relay_control"): return
		var eye := player.camera
		var mid := start.lerp(finish,.5)
		if eye.global_position.distance_to(mid)<1.3 or not eye.is_position_in_frustum(mid): return
		var query := PhysicsRayQueryParameters3D.create(eye.global_position,mid,1,[player.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty(): return
		shadow = MeshInstance3D.new()
		var plane := QuadMesh.new()
		plane.size = Vector2(.72,1.73)
		shadow.mesh = plane
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		mat.albedo_texture = PhotoAnomalySilhouette._generate_silhouette_texture()
		mat.albedo_color = Color("090b0c")
		shadow.material_override = mat
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shadow)
		light = OmniLight3D.new()
		light.omni_range = 2.8
		light.light_color = Color("e8ac76" if cue=="smoke" else "92bbbc")
		add_child(light)
		light.global_position = mid+Vector3(0,.46,-.52)
		crossing = 0.
	crossing += dt
	var t := minf(1.,crossing/(2.75 if cue=="smoke" else 1.55))
	var weight := smoothstep(0.,.14,t)*(1.-smoothstep(.75,1.,t))
	var stride := t*PI*4.
	shadow.global_position = start.lerp(finish,t)+Vector3.UP*.038*absf(sin(stride))
	shadow.scale.y = 1.-.19*smoothstep(.52,.94,t) if cue=="smoke" else 1.
	(shadow.material_override as StandardMaterial3D).albedo_color.a = weight
	light.light_energy = weight*.75
	if int(t*4.)!=last_step and t<1.:
		last_step = int(t*4.)
		sound.global_position = shadow.global_position
		if sound.stream: sound.play()
	if t>=1.:
		shadow.hide()
		if session.settings.get("speech_text",true):
			hud.show_toast(get_node("/root/I18n").t("work."+cue))
		cue = ""
