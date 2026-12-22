class_name RemoteAgentAvatar
extends Node3D

## Non-Human 4-Color Co-op Squadmate Visual Representation (100% Red-Line Compliant!).
## Zero 3D human body/face models: displays a directional flashlight beam (shadow-free
## to protect the 4-shadow budget), subtle colored radio beacon light, floating name/role
## Label3D tag, and spatial 3D footsteps.

var peer_id: int = 0
var agent_name: String = "Agent"
var role_id: String = "standard"
var accent_color: Color = Color("#4da6ff")

var _target_pos: Vector3 = Vector3.ZERO
var _target_yaw: float = 0.0
var _spot: SpotLight3D = null
var _beacon: OmniLight3D = null
var _tag_lbl: Label3D = null
var _step_audio: AudioStreamPlayer3D = null
var _step_accum: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO


func setup(pid: int, pname: String, prole: String, col: Color) -> void:
	peer_id = pid
	agent_name = pname
	role_id = prole
	accent_color = col
	name = "RemoteAgent_%d" % pid
	_build_visuals()


func _build_visuals() -> void:
	# Shadow-free directional flashlight cone (keeps global shadow count strictly <= 4!).
	_spot = SpotLight3D.new()
	_spot.position = Vector3(0.0, 1.52, -0.15)
	_spot.shadow_enabled = false
	_spot.light_color = Color("#fff3de")
	_spot.light_energy = 1.9
	_spot.spot_angle = 34.0
	_spot.spot_range = 10.5
	add_child(_spot)

	# Colored radio transceiver shoulder beacon (shadow-free).
	_beacon = OmniLight3D.new()
	_beacon.position = Vector3(0.0, 1.42, 0.0)
	_beacon.shadow_enabled = false
	_beacon.light_color = accent_color
	_beacon.light_energy = 0.65
	_beacon.omni_range = 1.9
	add_child(_beacon)

	_tag_lbl = Label3D.new()
	_tag_lbl.text = "%s\n[%s]" % [agent_name, role_id.replace("_", " ").to_upper()]
	_tag_lbl.position = Vector3(0.0, 1.88, 0.0)
	_tag_lbl.pixel_size = 0.0028
	_tag_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag_lbl.modulate = accent_color
	add_child(_tag_lbl)

	# Spatial 3D footstep emitter for remote squadmate footsteps.
	_step_audio = AudioStreamPlayer3D.new()
	_step_audio.name = "RemoteFootsteps"
	_step_audio.position = Vector3(0.0, 0.1, 0.0)
	_step_audio.bus = &"Room_Dry"
	_step_audio.max_distance = 16.0
	_step_audio.volume_db = -6.0
	add_child(_step_audio)


func apply_network_pose(pos: Vector3, yaw: float, flash_on: bool, uv_on: bool) -> void:
	_target_pos = pos
	_target_yaw = yaw
	if _spot != null:
		_spot.visible = flash_on
		_spot.light_color = Color("#8a3dff") if uv_on else Color("#fff3de")


func update_distance_to(viewer_pos: Vector3) -> void:
	if _tag_lbl == null:
		return
	var dist := global_position.distance_to(viewer_pos)
	_tag_lbl.text = "%s (%.1fm)\n[%s]" % [agent_name, dist, role_id.replace("_", " ").to_upper()]


func _process(delta: float) -> void:
	var prev := global_position
	global_position = global_position.lerp(_target_pos, clampf(delta * 12.0, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, _target_yaw, clampf(delta * 12.0, 0.0, 1.0))
	var moved := global_position.distance_to(prev)
	if moved > 0.01:
		_step_accum += moved
		if _step_accum >= 1.45:
			_step_accum = 0.0
			if _step_audio != null and _step_audio.stream != null and not _step_audio.playing:
				_step_audio.play()
	_last_pos = global_position
