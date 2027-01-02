class_name FPSController
extends CharacterBody3D

## First-person detective controller (Zero 3D hands/arms/human models).
## Left hand (always active): Normal / 365nm UV Flashlight with smooth sway & uv_reveal uniforms.
## Right hand (1/2/3 or scroll): 1=Inspect, 2=SLR Camera (SubViewport PNG + PhotoOnly layer), 3=EMF 1-5.

signal tool_changed(tool_id: int)
signal flashlight_changed(is_on: bool, is_uv: bool)
signal emf_updated(level: int)
signal examination_changed(fraction: float)
signal hover_prompt_changed(prompt: String, has_target: bool)
signal inspect_3d_requested(clue_id: String)
signal radio_transcript_requested()
signal photo_failed(reason: String)
signal photo_captured(photo_record: Dictionary)
signal flash_fired()
signal blackout_triggered()

const TOOL_INSPECT := 1
const TOOL_CAMERA := 2
const TOOL_EMF := 3

const WALK_SPEED := 1.65
const SPRINT_SPEED := 2.85
const CROUCH_SPEED := 0.95
const STAND_EYE_H := 1.66
const CROUCH_EYE_H := 1.02
const GRAVITY := 18.0

var hand := preload("res://scripts/player/contact_hand.gd").new()
var instruments := FieldInstruments.new()
var active_tool: int = TOOL_INSPECT
var flashlight_on: bool = true
var uv_mode: bool = false
var is_crouching: bool = false
var is_zooming: bool = false
var _unlock_frame := -1
var ui_locked: bool = false
var board_or_inspect_open: bool = false
var current_emf_level: int = 1
var _room_source: Apartment4B
var _needs_recovery := false
var recovery_info := {}
var room_id := ""
var _room_candidate := ""
var _room_time := 0.0
var _parcel_prompt := ""
var _pending_contact: Interactable
var _contact_time := 0.0
var examination := 0.
var _hold_time := 0.
var _requested_contact: Interactable
var _requested_peek := false
var _stand_clearance := CapsuleShape3D.new()
var current_interactable: Interactable = null
var stamina: float = 100.0
var base_fov: float = 75.0
var head_bob_enabled: bool = true
var invert_y: bool = false
var toggle_crouch: bool = false

const STAND_CAPSULE_H := 1.72
const CROUCH_CAPSULE_H := 1.08

var _yaw: float = 0.0
var _pitch: float = 0.0
var _roll_deg: float = 0.0
const LightProfile := preload("res://scripts/player/light_profile.gd")
const WHITE_PROFILE := preload("res://scripts/player/white_beam.tres")
const UV_PROFILE := preload("res://scripts/player/uv_beam.tres")
var _profile: LightProfile = WHITE_PROFILE
var _beam_gain := 1.0
var _pulse_time := 0.0
var _flashlight_warmup: float = 1.0
var _sway_offset: Vector2 = Vector2.ZERO
var _bob_phase: float = 0.0
var _prev_bob_sin: float = 0.0
var _breath_phase: float = 0.0
var _land_dip: float = 0.0
var _tool_switch_dip: float = 0.0
var _was_on_floor: bool = true
var _last_air_vy: float = 0.0
var _footstep_timer: float = 0.0
var _emf_beep_timer: float = 0.0
var _pending_exposure := false
var _camera_cooldown: float = 0.0
var _flash_light_timer: float = 0.0
var _uv_scan_timer: float = 0.0
var _emf_scan_timer: float = 0.0

var _capsule_col: CollisionShape3D = null
var _capsule_shape: CapsuleShape3D = null
var head: Node3D = null
var camera: Camera3D = null
var flashlight_pivot: Node3D = null
var flashlight: SpotLight3D = null
var camera_flash_light: OmniLight3D = null
var floor_surface_ray: RayCast3D = null
var photo_viewport: SubViewport = null
var photo_camera: Camera3D = null
var footstep_player: AudioStreamPlayer3D = null
var forensic_tools: ForensicTools = null


func _ready() -> void:
	add_to_group("player")
	collision_layer = 4 # Layer 3 (Player)
	collision_mask = 1 | 8 # Layer 1 (World) + Layer 4 (ReverbZones)
	_build_rig()
	_sync_from_session()

	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		gs.surge_resolved.connect(_on_surge_resolved)
		gs.settings_changed.connect(_on_settings_changed)
		_on_settings_changed(gs.settings)


func _build_rig() -> void:
	_capsule_col = CollisionShape3D.new()
	_capsule_col.name = "PlayerCapsule"
	_capsule_shape = CapsuleShape3D.new()
	_capsule_shape.radius = 0.30
	_capsule_shape.height = STAND_CAPSULE_H
	_capsule_col.shape = _capsule_shape
	_capsule_col.position = Vector3(0.0, STAND_CAPSULE_H * 0.5, 0.0)
	add_child(_capsule_col)

	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, STAND_EYE_H, 0.0)
	add_child(head)

	camera = Camera3D.new()
	camera.name = "MainCamera"
	camera.fov = base_fov
	camera.near = 0.06
	camera.far = 65.0
	# Main eye camera sees World (Layer 1) + UVOnly (Layer 3) + LiveMirrors (Layer 5), EXCLUDES PhotoOnly (Layer 2)!
	camera.cull_mask = 1 | 4 | 16
	camera.current = true
	head.add_child(camera)
	instruments.name = "ToolMount"
	camera.add_child(instruments)
	add_child(hand)

	# Smoothly swaying flashlight pivot (Left Hand — always active alongside Camera/EMF).
	flashlight_pivot = Node3D.new()
	flashlight_pivot.name = "FlashlightPivot"
	flashlight_pivot.position = Vector3(-0.18, -0.14, -0.12)
	camera.add_child(flashlight_pivot)

	flashlight = SpotLight3D.new()
	flashlight.name = "FlashlightSpot"
	flashlight.add_to_group("player_flashlight")
	flashlight.shadow_enabled = true
	flashlight.shadow_bias = 0.03
	flashlight.light_volumetric_fog_energy = 1.4
	flashlight_pivot.add_child(flashlight)
	_apply_flashlight_visuals()

	# Brief camera flash burst light.
	camera_flash_light = OmniLight3D.new()
	camera_flash_light.name = "CameraFlashLight"
	camera_flash_light.light_color = Color(0.95, 0.98, 1.0)
	camera_flash_light.light_energy = 0.0
	camera_flash_light.omni_range = 9.0
	camera_flash_light.shadow_enabled = false
	camera_flash_light.visible = false
	camera.add_child(camera_flash_light)

	# Test the swept upper hemisphere without touching the floor or the lower body.
	_stand_clearance.radius = _capsule_shape.radius
	_stand_clearance.height = STAND_CAPSULE_H - CROUCH_CAPSULE_H + 2.0 * _capsule_shape.radius

	# Surface-aware footstep RayCast (reads `surface_type` metadata from floor slabs).
	floor_surface_ray = RayCast3D.new()
	floor_surface_ray.name = "FloorSurfaceRay"
	floor_surface_ray.position = Vector3(0.0, 0.25, 0.0)
	floor_surface_ray.target_position = Vector3(0.0, -0.55, 0.0)
	floor_surface_ray.collision_mask = 1
	add_child(floor_surface_ray)

	# Dedicated SubViewport for SLR Photo Capture (sees Layer 1 + Layer 2 PhotoOnly + Layer 3 + Layer 5 Mirrors!).
	photo_viewport = SubViewport.new()
	photo_viewport.name = "PhotoCaptureViewport"
	photo_viewport.size = Vector2i(640, 360)
	photo_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	photo_viewport.world_3d = get_world_3d()
	add_child(photo_viewport)

	photo_camera = Camera3D.new()
	photo_camera.name = "PhotoCaptureCamera"
	photo_camera.fov = 62.0
	photo_camera.near = 0.06
	photo_camera.far = 65.0
	photo_camera.cull_mask = 1 | 2 | 4 | 16 # INCLUDES PhotoOnly Layer 2 & LiveMirrors Layer 5!
	photo_viewport.add_child(photo_camera)

	footstep_player = AudioStreamPlayer3D.new()
	footstep_player.name = "FootstepPlayer"
	footstep_player.bus = &"Room_Dry"
	footstep_player.volume_db = -8.0
	add_child(footstep_player)

	forensic_tools = ForensicTools.new()
	forensic_tools.name = "ForensicTools"
	add_child(forensic_tools)
	forensic_tools.bind_player(self)


func _sync_from_session() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and gs.case_state != null:
		var pos: Array = gs.case_state.player_pos
		if pos.size() == 3:
			global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
		_yaw = float(gs.case_state.player_yaw)
		rotation.y = _yaw
		_pitch = gs.case_state.player_pitch
		head.rotation.x = _pitch
		is_crouching = gs.case_state.player_crouched
		if is_crouching:
			_capsule_shape.height = CROUCH_CAPSULE_H
			_capsule_col.position.y = CROUCH_CAPSULE_H * 0.5
			head.position.y = CROUCH_EYE_H


func bind_apartment(world: Apartment4B, restored: bool) -> void:
	_room_source = world
	_needs_recovery = restored
	room_id = world.get_room_id_at(global_position)


func _update_room(delta: float) -> void:
	if not is_instance_valid(_room_source):
		return
	if _needs_recovery:
		_needs_recovery = false
		recovery_info = _room_source.recover_position(global_position, _capsule_shape.radius, _capsule_shape.height)
		if not recovery_info.is_empty():
			global_position = recovery_info.position
			room_id = _room_source.get_room_id_at(global_position)
			print("4B position recovery: ", recovery_info)
			get_node("/root/GameSession").capture_pose()
	var next := _room_source.get_room_id_at(global_position, room_id)
	if next != _room_candidate:
		_room_time = 0.0
		_room_candidate = next
	_room_time += delta
	if _room_time >= 0.15:
		room_id = next


func _on_settings_changed(s: Dictionary) -> void:
	if s.has("fov"):
		base_fov = clampf(float(s["fov"]), 60.0, 100.0)
		if camera != null and not is_zooming:
			camera.fov = base_fov
	head_bob_enabled = bool(s.get("head_bob", true))
	invert_y = bool(s.get("invert_y", false))
	toggle_crouch = bool(s.get("toggle_crouch", false))


func set_ui_locked(locked: bool, is_board_or_inspect: bool = false) -> void:
	if ui_locked and not locked:
		_unlock_frame = Engine.get_process_frames()
	ui_locked = locked
	board_or_inspect_open = is_board_or_inspect
	if locked:
		_cancel_contact()
		is_zooming = false
	if not DisplayServer.get_name().to_lower().contains("headless"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if locked else Input.MOUSE_MODE_CAPTURED


func can_stand_up() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _stand_clearance
	query.collision_mask = 1
	query.exclude = [get_rid()]
	var center := (CROUCH_CAPSULE_H + STAND_CAPSULE_H) * 0.5 - _stand_clearance.radius
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * center)
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _unhandled_input(event: InputEvent) -> void:
	if ui_locked or _needs_recovery:
		return

	if event is InputEventMouseMotion:
		if Engine.get_process_frames()==_unlock_frame:
			return
		var mm := event as InputEventMouseMotion
		var sens := 0.0024
		var gs := get_node_or_null("/root/GameSession")
		if gs != null and gs.settings.has("mouse_sensitivity"):
			sens = float(gs.settings["mouse_sensitivity"])
		if is_zooming:
			sens *= 0.65
		var y_sign := -1.0 if invert_y else 1.0
		_yaw -= mm.relative.x * sens
		_pitch = clampf(_pitch - mm.relative.y * sens * y_sign, deg_to_rad(-85.0), deg_to_rad(85.0))
		rotation.y = _yaw
		head.rotation.x = _pitch
		_sway_offset.x = clampf(_sway_offset.x - mm.relative.x * 0.00055, -0.045, 0.045)
		_sway_offset.y = clampf(_sway_offset.y + mm.relative.y * 0.00045, -0.035, 0.035)

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			is_zooming = mb.pressed
		elif mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				select_tool(1 + (active_tool % 3))
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				select_tool(3 if active_tool == 1 else active_tool - 1)
			elif mb.button_index == MOUSE_BUTTON_LEFT and active_tool == TOOL_CAMERA:
				capture_photo()

	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if event.is_action_pressed("flashlight_toggle"):
			toggle_flashlight()
		elif event.is_action_pressed("uv_toggle"):
			toggle_uv_mode()
		elif event.is_action_pressed("tool_1"):
			select_tool(TOOL_INSPECT)
		elif event.is_action_pressed("tool_2"):
			select_tool(TOOL_CAMERA)
		elif event.is_action_pressed("tool_3"):
			select_tool(TOOL_EMF)
		elif event.is_action_pressed("interact"):
			_cancel_contact()
			_requested_contact = current_interactable
			if is_instance_valid(_requested_contact):
				_hold_time = _requested_contact.hold_seconds()
			_requested_peek = Input.is_action_pressed("sprint")
		elif toggle_crouch and event.is_action_pressed("crouch"):
			if is_crouching:
				if can_stand_up():
					is_crouching = false
			else:
				is_crouching = true
		elif (event as InputEventKey).keycode == KEY_V and forensic_tools != null:
			forensic_tools.toggle_ir_mode()
		elif (event as InputEventKey).keycode == KEY_G and forensic_tools != null:
			forensic_tools.drop_evidence_marker(uv_mode)
		elif (event as InputEventKey).keycode == KEY_R and forensic_tools != null:
			forensic_tools.start_evp_recording()


func toggle_flashlight() -> void:
	flashlight_on = not flashlight_on
	if flashlight_on:
		_flashlight_warmup = 0.0
	_apply_flashlight_visuals()
	flashlight_changed.emit(flashlight_on, uv_mode)
	if has_node("/root/GameSession"):
		get_node("/root/GameSession").play_ui_sound("sfx_flashlight_click")


func toggle_uv_mode() -> void:
	uv_mode = not uv_mode
	if not flashlight_on:
		flashlight_on = true
		_flashlight_warmup = 0.0
	_apply_flashlight_visuals()
	flashlight_changed.emit(flashlight_on, uv_mode)
	if has_node("/root/GameSession"):
		get_node("/root/GameSession").play_ui_sound("sfx_flashlight_click")


func select_tool(tool_id: int) -> void:
	var clamped := clampi(tool_id, TOOL_INSPECT, TOOL_EMF)
	if active_tool == clamped:
		return
	active_tool = clamped
	if active_tool == TOOL_EMF and is_inside_tree():
		_emf_scan_timer = 0.
		_update_emf_meter(0.)
	_tool_switch_dip = 1.0 if head_bob_enabled else 0.0
	tool_changed.emit(active_tool)
	if has_node("/root/GameSession"):
		get_node("/root/GameSession").play_ui_sound("ui_click")


func _apply_flashlight_visuals() -> void:
	if flashlight == null:
		return
	_profile = UV_PROFILE if uv_mode else WHITE_PROFILE
	_profile.configure(flashlight)
	_write_beam()


func _write_beam() -> void:
	var gs := get_node_or_null("/root/GameSession")
	var surge: bool = gs != null and gs.case_state != null and gs.case_state.surge_active
	var pulse := 1.0
	if surge and not gs.settings.get("steady_lights", false):
		pulse = 0.6 + 0.35 * sin(_pulse_time * 14.0) + 0.05 * sin(_pulse_time * 31.0)
	flashlight.visible = flashlight_on
	flashlight.light_energy = _profile.energy * _beam_gain * _flashlight_warmup * pulse


func _sample_beam(delta: float) -> void:
	if not flashlight_on:
		return
	var space := get_world_3d().direct_space_state
	var origin := camera.global_position
	var desired := flashlight_pivot.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, desired, 1)
	var barrier := space.intersect_ray(query)
	if not barrier.is_empty():
		var safe_length := maxf(0.0, origin.distance_to(barrier.position) - 0.035)
		flashlight_pivot.global_position = origin.move_toward(desired, safe_length)
	# Sample from the eye so even surfaces closer than the light mount count.
	var axes := camera.global_basis
	var distances: Array[float] = []
	for offset: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var ray := -axes.z + (axes.x * offset.x + axes.y * offset.y) * 0.085
		query.to = origin + ray * 1.5
		var hit := space.intersect_ray(query)
		distances.append(1.5 if hit.is_empty() else origin.distance_to(hit.position))
	distances.sort()
	var target := _profile.gain_at(distances[2])
	var rate := 19.0 if target < _beam_gain else 11.0
	_beam_gain = lerpf(_beam_gain, target, 1.0 - exp(-rate * delta))


func _physics_process(delta: float) -> void:
	_update_room(delta)
	_camera_cooldown = maxf(0.0, _camera_cooldown - delta)
	_tool_switch_dip = lerpf(_tool_switch_dip, 0.0, clampf(delta * 9.0, 0.0, 1.0))
	_land_dip = lerpf(_land_dip, 0.0, clampf(delta * 10.0, 0.0, 1.0))

	if _flash_light_timer > 0.0:
		_flash_light_timer = maxf(0.0, _flash_light_timer - delta)
		camera_flash_light.visible = _flash_light_timer > 0.0
		camera_flash_light.light_energy = (_flash_light_timer / 0.14) * 5.5

	var moving := false
	if not ui_locked:
		moving = _process_movement(delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		move_and_slide()

	# Smooth focus-zoom (RMB 48 deg) and sprint FOV kick (+4.5 deg).
	if camera != null:
		var horiz := Vector2(velocity.x, velocity.z).length()
		var sprinting_now := horiz > WALK_SPEED + 0.45 and not is_crouching and not ui_locked
		var target_fov := 48.0 if (is_zooming and not ui_locked) else (base_fov + 4.5 if sprinting_now and head_bob_enabled else base_fov)
		if head_bob_enabled and not is_zooming:
			target_fov -= 6. * smoothstep(0.,.8,examination)
		camera.fov = lerpf(camera.fov, target_fov, clampf(delta * 9.5, 0.0, 1.0))

	_update_flashlight_sway_and_surge(delta, moving)
	_update_uv_surfaces(delta)
	_update_interaction_hover(delta)
	_advance_contact(delta, Input.is_action_pressed("interact"))
	_update_emf_meter(delta)
	instruments.advance(delta,self)
	if DisplayServer.get_name()!="headless":
		hand.advance(delta,self)


func _cancel_contact() -> void:
	if examination > 0. and is_instance_valid(_requested_contact):
		_requested_contact.handling.emit(0.)
	_requested_contact = null
	_hold_time = 0.
	if examination > 0.:
		examination = 0.
		examination_changed.emit(0.)


func _advance_contact(delta: float, pressed: bool) -> void:
	if _requested_contact == null:
		if examination > 0.:
			_cancel_contact()
		return
	if ui_locked or not is_instance_valid(_requested_contact) or current_interactable != _requested_contact:
		_cancel_contact()
		return
	if _hold_time > 0.:
		if not pressed or _pending_contact != null:
			_cancel_contact()
			return
		examination = minf(1.,examination + delta / _hold_time)
		_requested_contact.handling.emit(examination)
		examination_changed.emit(examination)
		if examination < 1.:
			return
	_cancel_contact()
	try_interact(_requested_peek)


func _process_movement(delta: float) -> bool:
	var input_dir := Vector2.ZERO
	if Input.is_action_pressed("move_forward"):
		input_dir.y -= 1.0
	if Input.is_action_pressed("move_back"):
		input_dir.y += 1.0
	if Input.is_action_pressed("move_left"):
		input_dir.x -= 1.0
	if Input.is_action_pressed("move_right"):
		input_dir.x += 1.0

	# Gamepad left-stick movement support (deadzone 0.18).
	var joy_x := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	var joy_y := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	if absf(joy_x) > 0.18:
		input_dir.x = clampf(input_dir.x + joy_x, -1.0, 1.0)
	if absf(joy_y) > 0.18:
		input_dir.y = clampf(input_dir.y + joy_y, -1.0, 1.0)

	# Gamepad right-stick look support.
	var r_x := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var r_y := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(r_x) > 0.16 or absf(r_y) > 0.16:
		var look_spd := 2.1 * delta
		var y_sign := -1.0 if invert_y else 1.0
		_yaw -= r_x * look_spd
		_pitch = clampf(_pitch - r_y * look_spd * y_sign, deg_to_rad(-85.0), deg_to_rad(85.0))
		rotation.y = _yaw
		head.rotation.x = _pitch

	if not toggle_crouch:
		var want_crouch := Input.is_action_pressed("crouch")
		if want_crouch:
			is_crouching = true
		elif is_crouching and can_stand_up():
			is_crouching = false

	# Real physical capsule height transition when crouching/standing.
	if _capsule_shape != null and _capsule_col != null:
		var target_h := CROUCH_CAPSULE_H if is_crouching else STAND_CAPSULE_H
		_capsule_shape.height = lerpf(_capsule_shape.height, target_h, clampf(delta * 10.0, 0.0, 1.0))
		_capsule_col.position.y = _capsule_shape.height * 0.5

	var trying_sprint := Input.is_action_pressed("sprint") and not is_crouching and input_dir.length() > 0.15 and stamina > 8.0
	if trying_sprint:
		stamina = maxf(0.0, stamina - delta * 22.0)
	else:
		stamina = minf(100.0, stamina + delta * 14.0)

	var speed := CROUCH_SPEED if is_crouching else (SPRINT_SPEED if trying_sprint else WALK_SPEED)
	var dir := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	# Grounded detective movement inertia (smooth accel/decel).
	var flat := Vector2(velocity.x, velocity.z)
	var duration := 0.16 if not dir.is_zero_approx() else 0.12
	var rate := maxf(speed, flat.length()) / duration
	flat = flat.move_toward(Vector2(dir.x, dir.z) * speed, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.y

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
		_last_air_vy = velocity.y

	move_and_slide()

	# Landing impact camera dip & thud footstep.
	var on_floor_now := is_on_floor()
	if on_floor_now and not _was_on_floor and _last_air_vy < -2.2:
		_land_dip = clampf(absf(_last_air_vy) * 0.018, 0.02, 0.09)
		_play_footstep()
		_last_air_vy = 0.0
	_was_on_floor = on_floor_now

	var gs := get_node_or_null("/root/GameSession")
	var tension_val := float(gs.case_state.tension) if (gs != null and gs.case_state != null) else 0.0

	# Smooth strafe tilt + subtle EMF-5 tremor + heartbeat surge pulse + breath sway.
	var target_roll := -input_dir.x * 1.65 if head_bob_enabled else 0.0
	_roll_deg = lerpf(_roll_deg, target_roll, clampf(delta * 8.5, 0.0, 1.0))
	var tremor := 0.0
	if head_bob_enabled and active_tool == TOOL_EMF and current_emf_level >= 5:
		tremor = sin(Time.get_ticks_msec() * 0.045) * 0.38
	elif tension_val >= 72.0 and head_bob_enabled:
		tremor = sin(Time.get_ticks_msec() * 0.018) * 0.18
	_breath_phase += delta * (3.6 if stamina < 35.0 or tension_val >= 70.0 else 1.55)
	if camera != null:
		camera.rotation_degrees.z = _roll_deg + tremor

	# Figure-8 Lissajous procedural head-bob synced to footstep cadence!
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var is_moving := horiz_speed > 0.25
	var target_eye := CROUCH_EYE_H if is_crouching else STAND_EYE_H
	var bob_y_off := 0.0
	var bob_x_off := 0.0
	if is_moving and on_floor_now:
		var cadence := 11.4 if trying_sprint else (5.6 if is_crouching else 7.8)
		_bob_phase += delta * cadence
		var cur_sin := sin(_bob_phase)
		if head_bob_enabled:
			var amp_y := 0.036 if trying_sprint else (0.014 if is_crouching else 0.024)
			var amp_x := 0.022 if trying_sprint else (0.008 if is_crouching else 0.014)
			bob_y_off = cur_sin * amp_y
			bob_x_off = cos(_bob_phase * 0.5) * amp_x
		# Trigger footstep right at bottom trough of stride cycle!
		if _prev_bob_sin >= -0.82 and cur_sin < -0.82:
			_play_footstep()
		_prev_bob_sin = cur_sin
	else:
		_prev_bob_sin = 0.0
		if head_bob_enabled:
			bob_y_off = sin(_breath_phase) * (0.010 if stamina < 35.0 or tension_val >= 70.0 else 0.004)

	var desired_head := Vector3(bob_x_off, target_eye + bob_y_off - (_land_dip if head_bob_enabled else 0.), 0.0)
	head.position = head.position.lerp(desired_head, clampf(delta * 14.0, 0.0, 1.0))

	if gs != null and gs.case_state != null:
		gs.case_state.player_pos = [global_position.x, global_position.y, global_position.z]
		gs.case_state.player_yaw = _yaw
		gs.case_state.player_pitch = _pitch
		gs.case_state.player_crouched = is_crouching

	return is_moving


func detect_floor_surface() -> String:
	if floor_surface_ray != null:
		floor_surface_ray.force_raycast_update()
		if floor_surface_ray.is_colliding():
			var col := floor_surface_ray.get_collider()
			if col != null and col.has_meta("surface_type"):
				return str(col.get_meta("surface_type"))
	if absf(global_position.x) < 1.25 and global_position.z > -2.25:
		return "carpet"
	if global_position.x < -1.25:
		return "tile"
	return "wood"


func _play_footstep() -> void:
	if footstep_player == null or not has_node("/root/GameSession"):
		return
	var gs := get_node("/root/GameSession")
	var surf := detect_floor_surface()
	var aid := "sfx_footstep_wood_1"
	match surf:
		"carpet":
			aid = "sfx_footstep_carpet_1"
		"tile":
			aid = "sfx_footstep_tile_1"
		"concrete":
			aid = "sfx_footstep_concrete_1"
		"metal":
			aid = "sfx_footstep_metal_1"
		_:
			aid = "sfx_footstep_wood_1" if randf() < 0.5 else "sfx_footstep_wood_2"
	var stream: AudioStream = gs.load_audio_stream_safe(aid)
	if stream == null:
		stream = gs.load_audio_stream_safe("sfx_footstep_wood_1")
	if stream != null:
		footstep_player.stream = stream
		footstep_player.pitch_scale = randf_range(0.92, 1.08)
		footstep_player.play()


func _update_flashlight_sway_and_surge(delta: float, moving: bool) -> void:
	if flashlight_pivot == null or flashlight == null:
		return
	_sway_offset = _sway_offset.lerp(Vector2.ZERO, clampf(delta * 6.0, 0.0, 1.0)) if head_bob_enabled else Vector2.ZERO
	var bob_x := cos(_bob_phase * 0.5) * 0.015 if (moving and head_bob_enabled) else 0.0
	var bob_y := sin(_bob_phase) * 0.012 if (moving and head_bob_enabled) else 0.0
	var breath_y := sin(_breath_phase) * (0.008 if stamina < 35.0 else 0.003) if head_bob_enabled else 0.0
	flashlight_pivot.position = Vector3(-0.18 + _sway_offset.x + bob_x, -0.14 + _sway_offset.y + bob_y + breath_y - _tool_switch_dip * 0.055, -0.12)
	flashlight_pivot.rotation = Vector3(_sway_offset.y * 1.4 - _tool_switch_dip * 0.18, -_sway_offset.x * 1.4, 0.0)

	# 0.06s incandescent filament warmup when switched ON.
	if flashlight_on and _flashlight_warmup < 1.0:
		_flashlight_warmup = minf(1.0, _flashlight_warmup + delta / 0.06)

	_pulse_time = fmod(_pulse_time + delta, TAU)
	_sample_beam(delta)
	_write_beam()


func _update_uv_surfaces(delta: float) -> void:
	var uv_active := flashlight_on and uv_mode
	var light_pos := flashlight.global_position if flashlight != null else global_position
	var light_dir := -flashlight.global_transform.basis.z.normalized() if flashlight != null else Vector3.FORWARD
	var cone_cos := cos(deg_to_rad(UV_PROFILE.half_angle))
	var light_range: float = UV_PROFILE.reach

	_uv_scan_timer -= delta
	var check_discover := uv_active and _uv_scan_timer <= 0.0
	if check_discover:
		_uv_scan_timer = 0.35

	var gs := get_node_or_null("/root/GameSession")
	for node in get_tree().get_nodes_in_group("uv_reveal_surfaces"):
		if node is UVRevealSurface:
			var surf := node as UVRevealSurface
			var illuminated := uv_active and light_pos.distance_squared_to(surf.global_position) <= light_range * light_range
			if illuminated:
				var path := PhysicsRayQueryParameters3D.create(light_pos, surf.global_position, 1)
				path.hit_from_inside = true
				illuminated = get_world_3d().direct_space_state.intersect_ray(path).is_empty()
			surf.update_uv_light(light_pos, light_dir, illuminated, cone_cos, light_range)
			if illuminated and check_discover and not surf.trace_id.is_empty() and gs != null:
				if surf.is_hit_by_uv(light_pos,light_dir,true,cone_cos,2.65):
					var view := surf.trace_id
					if view=="barrier":
						var offset := light_pos.x-surf.global_position.x
						view = "west" if offset<-.84 else ("east" if offset>.25 else "")
					if not view.is_empty() and not gs.case_state.ash_views.has(view):
						gs.dispatch({"type":"trace_ash","view":view})
			if illuminated and check_discover and not surf.clue_id.is_empty() and gs != null:
				if surf.is_hit_by_uv(light_pos, light_dir, true, cone_cos, 4.2):
					var badges: Array = gs.case_state.get_clue_badges(surf.clue_id) if gs.case_state != null else []
					if surf.clue_id == EvidenceRules.BRASS and gs.case_data.rules_version == 2:
						_measure_brass("brass_uv")
					elif surf.clue_id in [EvidenceRules.MIRROR, EvidenceRules.SALT] and gs.case_data.rules_version == 2:
						if not badges.has("uv"):
							var source := "mirror_uv" if surf.clue_id == EvidenceRules.MIRROR else "salt_uv"
							gs.dispatch({"type":"scan_uv","source":source,"clue_id":surf.clue_id})
					elif not badges.has("uv"):
						gs.dispatch({"type": "discover_clue", "clue_id": surf.clue_id, "badge": "uv"})


func _pick_contact(for_photo := false) -> Interactable:
	if ui_locked or not is_inside_tree():
		return null
	var origin := camera.global_position
	var basis := camera.global_basis
	var space := get_world_3d().direct_space_state
	var reach := 5.5 if for_photo else 2.15
	var query := PhysicsRayQueryParameters3D.create(origin, origin - basis.z * reach, 3, [get_rid()])
	query.hit_from_inside = true
	var candidate: Interactable
	for offset: Vector2 in [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var ray := -basis.z + (basis.x * offset.x + basis.y * offset.y) * 0.034
		query.to = origin + ray.normalized() * reach
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var target := hit.collider as Interactable
		if target == null or (target.collision_layer & 2) == 0:
			continue
		if for_photo and target.kind == "search_prop":
			continue
		if not for_photo and origin.distance_to(hit.position) > target.contact_distance():
			continue
		# Each cast already returns its first surface. Never follow a ray past a blocker.
		if (target.target_id in ["clue_receipt","duty_key"] or target.target_id.begins_with("print_")) and (candidate == null or candidate.kind == "drawer"):
			return target
		if candidate == null or (candidate.kind == "search_prop" and target.kind != "search_prop"):
			candidate = target
			if offset == Vector2.ZERO and target.kind not in ["drawer", "search_prop"]:
				break
	return candidate


func _update_interaction_hover(delta: float = 0.0) -> void:
	var next := _pick_contact()
	if next == current_interactable:
		if next != null and (next.kind == "parcel" or Interactable.INSTRUMENTS.has(next.target_id)):
			var prompt := next.get_prompt_text()
			if prompt != _parcel_prompt:
				_parcel_prompt = prompt
				hover_prompt_changed.emit(prompt,true)
		_pending_contact = null
		return
	if next != null and is_instance_valid(current_interactable):
		if next != _pending_contact:
			_pending_contact = next
			_contact_time = 0.0
		_contact_time += delta
		if _contact_time < 0.08:
			return
	_pending_contact = null
	current_interactable = next
	hover_prompt_changed.emit(next.get_prompt_text() if next != null else "", next != null)


func try_interact(force_peek: bool = false) -> Dictionary:
	if not is_instance_valid(current_interactable) or _pick_contact() != current_interactable:
		return {"ok": false}
	var peek := force_peek or Input.is_action_pressed("sprint")
	var on_drag := false
	if current_interactable.target_id == EvidenceRules.SALT and (is_zooming or is_crouching):
		var origin := camera.global_position
		var ray := PhysicsRayQueryParameters3D.create(origin,origin-camera.global_basis.z*2.15,3,[get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.get("collider") == current_interactable:
			var point := current_interactable.to_local(hit.position)
			on_drag = Vector2(point.x,point.z).distance_to(preload("res://scripts/world/salt_trace.gd").DRAG) < .094
	var item := current_interactable
	var pull := item.kind=="drawer" and not item._is_open
	var res := current_interactable.interact({
		"salt_drag":on_drag,
		"uv_active": flashlight_on and uv_mode,
		"emf_active": active_tool == TOOL_EMF,
		"peek_mode": peek,
	})
	if res.get("ok",false) and item.kind in ["door","drawer","breaker","light_switch","faucet","radio_plug"]:
		hand.touch(item.kind,pull)
	if bool(res.get("play_radio", false)):
		radio_transcript_requested.emit()
	if bool(res.get("open_inspect_3d", false)):
		inspect_3d_requested.emit(str(res.get("clue_id", "")))
	if current_interactable != null:
		hover_prompt_changed.emit(current_interactable.get_prompt_text(), true)
	return res


func _update_emf_meter(delta: float) -> void:
	var max_lvl := 1
	var peak_clue := ""
	var session := get_node_or_null("/root/GameSession")
	var disconnected: bool = session and session.case_state and session.case_state.case_id=="case_01_4b" and not session.case_state.radio_test.connected
	for node in get_tree().get_nodes_in_group("emf_sources"):
		if node is EMFSource:
			var src := node as EMFSource
			if disconnected and src.clue_id=="clue_radio_tape":
				continue
			var lvl := src.sample_level(global_position)
			if lvl > max_lvl:
				max_lvl = lvl
				peak_clue = src.clue_id

	# A reading taken directly across the isolated receiver rejects room noise.
	if disconnected and active_tool==TOOL_EMF and is_instance_valid(current_interactable) and current_interactable.target_id in ["radio_plug","clue_radio_tape"]:
		max_lvl = 1
		peak_clue = ""
	if max_lvl != current_emf_level:
		current_emf_level = max_lvl
		emf_updated.emit(current_emf_level)

	if active_tool == TOOL_EMF:
		_emf_beep_timer -= delta
		if current_emf_level >= 2 and _emf_beep_timer <= 0.0:
			_emf_beep_timer = lerpf(0.95, 0.16, float(current_emf_level - 2) / 3.0)
			if has_node("/root/GameSession"):
				get_node("/root/GameSession").play_ui_sound("sfx_emf_beep")

		_emf_scan_timer -= delta
		if current_emf_level >= 5 and not peak_clue.is_empty() and _emf_scan_timer <= 0.0:
			_emf_scan_timer = 0.5
			var gs := get_node_or_null("/root/GameSession")
			if gs != null and gs.case_state != null:
				if peak_clue == EvidenceRules.BRASS and gs.case_data.rules_version == 2:
					_measure_brass("brass_emf")
				elif not gs.case_state.get_clue_badges(peak_clue).has("emf"):
					gs.dispatch({"type": "discover_clue", "clue_id": peak_clue, "badge": "emf"})


func _measure_brass(source: String) -> void:
	var gs := get_node("/root/GameSession")
	if gs.case_state.observations.has(source):
		return
	var target := _pick_contact()
	if target == null or target.target_id != EvidenceRules.BRASS or target.covered():
		return
	var res: Dictionary = gs.dispatch({"type":"measure_brass","source":source,"clue_id":target.target_id})
	if res.get("fresh",false):
		gs.toast_requested.emit(get_node("/root/I18n").field_observation("brass_sample", gs.settings.get("guided_play", false)),false)


func capture_photo(forced_clue_id: String = "") -> Dictionary:
	var offline := DisplayServer.get_name() == "headless"
	if _pending_exposure or (_camera_cooldown > 0.0 and (not offline or forced_clue_id.is_empty())):
		return {"ok": false, "error": "cooldown"}
	var gs := get_node_or_null("/root/GameSession")
	if gs == null or gs.case_state == null:
		return {"ok": false, "error": "no_case"}
	_camera_cooldown = 0.85
	_flash_light_timer = 0.14
	camera_flash_light.visible = true
	camera_flash_light.light_energy = 5.5
	flash_fired.emit()
	gs.play_ui_sound("sfx_camera_shutter")
	photo_camera.global_transform = camera.global_transform
	photo_camera.fov = camera.fov
	photo_viewport.world_3d = get_world_3d()
	var shot := {"state":gs.case_state, "case":gs.active_case_id, "timestamp":gs.case_state.elapsed_seconds,
		"clue_id":"", "has_silhouette":false, "framing_quality":"DISTANT",
		"fov":photo_camera.fov, "layers":photo_camera.cull_mask, "pose":str(photo_camera.global_transform)}
	var best := 0.0
	for node in get_tree().get_nodes_in_group("photo_anomalies"):
		if node is PhotoAnomalySilhouette:
			var score: float = node.frame_score(photo_camera)
			if offline and not forced_clue_id.is_empty():
				score = 1.0 if forced_clue_id == node.clue_id else 0.0
			if score > best:
				best = score
				shot.clue_id = node.clue_id
				shot.has_silhouette = true
				shot.framing_quality = "CLEAR" if score >= 0.5 else "PARTIAL"
	if offline and not forced_clue_id.is_empty():
		shot.clue_id = forced_clue_id
	if shot.clue_id.is_empty():
		var subject := _pick_contact(true)
		if subject != null and subject.kind in ["clue","parcel"] and not subject.covered() and subject.target_id != EvidenceRules.MIRROR and subject.instrument_hint().is_empty():
			shot.clue_id = subject.target_id
			shot.framing_quality = "CLEAR"
	if offline:
		return _store_photo(shot, _generate_headless_evidence_png(shot.clue_id, shot.has_silhouette))
	_pending_exposure = true
	_expose(shot)
	return {"ok":true, "pending":true}


func _expose(shot: Dictionary) -> void:
	for attempt in 2:
		photo_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		var image := photo_viewport.get_texture().get_image()
		if image != null and not image.is_empty() and not image.is_invisible():
			_pending_exposure = false
			var result := _store_photo(shot, image)
			if not result.ok:
				photo_failed.emit(result.error)
			return
	_pending_exposure = false
	photo_failed.emit("empty_frame")


func _store_photo(shot: Dictionary, img: Image) -> Dictionary:
	var gs := get_node("/root/GameSession")
	if gs.case_state != shot.state or gs.active_case_id != shot.case:
		return {"ok":false, "error":"case_changed"}
	var session: String = shot.state.photo_session
	if session.is_empty():
		session = Crypto.new().generate_random_bytes(12).hex_encode()
	var directory := "user://photos/%s/%s" % [String(shot.case).validate_filename(), session]
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory)) != OK:
		return {"ok":false, "error":"write_failed"}
	var id := "photo_" + Crypto.new().generate_random_bytes(12).hex_encode()
	var path := directory.path_join(id + ".png")
	_stamp_forensic_watermark(img, shot.framing_quality)
	if img.save_png(path) != OK:
		return {"ok":false, "error":"write_failed"}
	var thumb := path.get_basename() + ".thumb.png"
	img.resize(192, 108, Image.INTERPOLATE_BILINEAR)
	if img.save_png(thumb) != OK:
		push_warning("No thumbnail for " + id)
	var cid: String = shot.clue_id
	var res: Dictionary = gs.dispatch({
		"type":"record_photo", "photo_id":id, "photo_session":session, "path":path, "clue_id":cid,
		"has_silhouette":shot.has_silhouette, "framing_quality":shot.framing_quality,
		"timestamp":shot.timestamp, "pose":shot.pose, "fov":shot.fov, "layers":shot.layers,
		"caption_key":("clue.%s.title" % cid.trim_prefix("clue_")) if not cid.is_empty() else "",
	})
	res["framing_quality"] = shot.framing_quality
	if res.ok:
		photo_captured.emit(res.photo)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(thumb))
	return res


func _stamp_forensic_watermark(img: Image, quality: String) -> void:
	## Stamps a crisp dark bottom film strip + amber ISO 1600 / 03:14 pixel header onto saved PNGs.
	var w := img.get_width()
	var h := img.get_height()
	if w < 32 or h < 32:
		return
	var bar_h := maxi(10, int(h * 0.08))
	var strip_col := Color(0.03, 0.035, 0.045, 0.92)
	var accent := Color(0.95, 0.68, 0.25, 1.0) if quality == "CLEAR" else Color(0.68, 0.74, 0.82, 1.0)
	for y in range(h - bar_h, h):
		for x in range(w):
			img.set_pixel(x, y, accent if y == h - bar_h else strip_col)
	# Crisp 3-dot quality marker in bottom-right corner (CLEAR=3 dots, PARTIAL=2, DISTANT=1).
	var dots := 3 if quality == "CLEAR" else (2 if quality == "PARTIAL" else 1)
	for d in range(dots):
		var dx0 := w - 12 - d * 8
		var dy0 := h - int(bar_h * 0.5) - 1
		if dx0 > 4 and dy0 > 0:
			for oy in range(3):
				for ox in range(3):
					img.set_pixel(dx0 + ox, dy0 + oy, accent)


func _generate_headless_evidence_png(clue_id: String, has_sil: bool) -> Image:
	var img := Image.create(320, 180, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.06, 0.08, 0.11, 1.0))
	# Subtle flash falloff + silhouette mark if anomaly captured.
	for y in range(180):
		for x in range(320):
			var dx := (float(x) / 319.0 - 0.5) * 2.0
			var dy := (float(y) / 179.0 - 0.5) * 2.0
			var vig := clampf(1.0 - (dx * dx + dy * dy) * 0.55, 0.15, 1.0)
			var c := Color(0.16 * vig, 0.20 * vig, 0.26 * vig, 1.0)
			if has_sil and absf(dx) < 0.18 and dy > -0.55 and dy < 0.65:
				c = Color(0.02, 0.02, 0.04, 1.0)
			img.set_pixel(x, y, c)
	if not clue_id.is_empty():
		img.set_pixel(0, 0, Color(0.3, 0.8, 0.6, 1.0))
	return img


func _on_surge_resolved(outcome: String) -> void:
	if outcome == "blackout":
		blackout_triggered.emit()
