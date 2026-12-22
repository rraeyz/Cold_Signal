class_name OccludedAudioPlayer3D
extends AudioStreamPlayer3D

## Lightweight Raycast 3D Audio Occlusion component.
## Casts PhysicsRayQueryParameters3D between the audio source and the listener on
## collision layer 1 (walls & closed doors). Routes to `Occluded` (900 Hz low-pass)
## when blocked and restores `base_bus` immediately when line-of-sight clears.

@export var audio_id: String = ""
@export var base_bus: StringName = &"Room_Dry"
@export var occluded_bus: StringName = &"Occluded"
@export var base_volume_db: float = -2.0
@export var occluded_attenuation_db: float = 8.5
@export var check_interval_sec: float = 0.12
@export var autoplay_if_available: bool = false

var is_occluded: bool = false
var _timer: float = 0.0


func _ready() -> void:
	bus = base_bus
	volume_db = base_volume_db
	max_distance = 16.0
	attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_load_stream_safe()
	if autoplay_if_available and stream != null:
		play()


func _load_stream_safe() -> void:
	if audio_id.is_empty():
		return
	if has_node("/root/GameSession"):
		var loaded: AudioStream = get_node("/root/GameSession").load_audio_stream_safe(audio_id)
		if loaded != null:
			stream = loaded
		var manifest_bus: String = get_node("/root/GameSession").get_audio_bus(audio_id)
		if not manifest_bus.is_empty() and base_bus == &"Room_Dry":
			base_bus = StringName(manifest_bus)
			bus = base_bus


func play_safe(from_pos: float = 0.0) -> bool:
	if stream == null:
		_load_stream_safe()
	if stream == null:
		return false
	play(from_pos)
	return true


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = check_interval_sec

	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	check_occlusion_against(cam.global_position)


func check_occlusion_against(listener_pos: Vector3) -> bool:
	var world := get_world_3d()
	if world == null:
		is_occluded = false
		_apply_bus_state()
		return false

	var space := world.direct_space_state
	if space == null:
		is_occluded = false
		_apply_bus_state()
		return false

	var from_pos := global_position
	if from_pos.distance_to(listener_pos) < 0.25:
		is_occluded = false
		_apply_bus_state()
		return false

	var query := PhysicsRayQueryParameters3D.create(from_pos, listener_pos, 1)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := space.intersect_ray(query)
	is_occluded = not hit.is_empty()
	_apply_bus_state()
	return is_occluded


func _apply_bus_state() -> void:
	var target_bus := occluded_bus if is_occluded else base_bus
	if bus != target_bus:
		bus = target_bus
	var target_db := (base_volume_db - occluded_attenuation_db) if is_occluded else base_volume_db
	volume_db = target_db
