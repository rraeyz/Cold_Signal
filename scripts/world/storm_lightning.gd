class_name StormLightning
extends Node3D

## Dynamic Outdoor Storm Lightning & Delayed Thunder Controller.
## Produces realistic double-flash cold-blue lightning bursts outside windows
## (shadow_enabled = false to strictly preserve the 4-shadow budget!), followed by
## distance-delayed thunder audio & subtle closed-caption alerts.

signal lightning_flashed(intensity: float)
signal thunder_rolled()

@export var min_interval_s: float = 16.0
@export var max_interval_s: float = 34.0

var _flash_light: DirectionalLight3D = null
var _thunder_player: AudioStreamPlayer = null
var _next_strike_timer: float = 12.0
var _flash_timer: float = 0.0
var _pending_thunder_timer: float = -1.0
var strike_count: int = 0


func _ready() -> void:
	add_to_group("storm_controllers")
	_flash_light = DirectionalLight3D.new()
	_flash_light.name = "StormLightningDirectional"
	_flash_light.light_color = Color("#9dc6ff")
	_flash_light.light_energy = 0.0
	_flash_light.shadow_enabled = false # Strictly preserves <= 4 active shadow budget!
	_flash_light.rotation_degrees = Vector3(-28.0, 145.0, 0.0)
	add_child(_flash_light)

	_thunder_player = AudioStreamPlayer.new()
	_thunder_player.name = "StormThunderPlayer"
	_thunder_player.bus = &"Ambience"
	_thunder_player.volume_db = -4.0
	add_child(_thunder_player)

	_next_strike_timer = randf_range(min_interval_s * 0.6, max_interval_s * 0.8)


func trigger_strike(thunder_delay_s: float = 1.45) -> void:
	## Fires an atmospheric double-pulse lightning flash and schedules delayed thunder.
	strike_count += 1
	_flash_timer = 0.42
	_pending_thunder_timer = clampf(thunder_delay_s, 0.4, 3.2)
	if _flash_light != null:
		_flash_light.light_energy = 2.6
	lightning_flashed.emit(1.0)


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_light != null:
			# Realistic double-peak lightning decay envelope
			if _flash_timer > 0.30:
				_flash_light.light_energy = 2.6
			elif _flash_timer > 0.22:
				_flash_light.light_energy = 0.45
			elif _flash_timer > 0.14:
				_flash_light.light_energy = 2.1
			else:
				_flash_light.light_energy = maxf(0.0, (_flash_timer / 0.14) * 1.6)
	elif _flash_light != null and _flash_light.light_energy > 0.0:
		_flash_light.light_energy = 0.0

	if _pending_thunder_timer > 0.0:
		_pending_thunder_timer -= delta
		if _pending_thunder_timer <= 0.0:
			_pending_thunder_timer = -1.0
			_play_thunder()

	_next_strike_timer -= delta
	if _next_strike_timer <= 0.0:
		var gs := get_node_or_null("/root/GameSession")
		var tension := float(gs.case_state.tension) if (gs != null and gs.case_state != null) else 20.0
		var freq_scale := lerpf(1.0, 0.55, clampf(tension / 100.0, 0.0, 1.0))
		_next_strike_timer = randf_range(min_interval_s, max_interval_s) * freq_scale
		trigger_strike(randf_range(0.95, 2.35))


func _play_thunder() -> void:
	thunder_rolled.emit()
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and _thunder_player != null:
		var st: AudioStream = gs.load_audio_stream_safe("sfx_thunder_distant")
		if st == null:
			st = gs.load_audio_stream_safe("sfx_door_slam")
		if st != null:
			_thunder_player.stream = st
			_thunder_player.pitch_scale = randf_range(0.72, 0.94)
			_thunder_player.play()
