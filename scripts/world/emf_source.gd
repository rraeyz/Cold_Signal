class_name EMFSource
extends Node3D

## Spatial paranormal EMF signal emitter read by the player's EMF Meter tool (1-5 LEDs).

@export var clue_id: String = ""
@export_range(1, 5) var max_level: int = 5
@export var peak_radius_m: float = 1.5
@export var detect_radius_m: float = 4.5


func _ready() -> void:
	add_to_group("emf_sources")


func sample_level(observer_pos: Vector3) -> int:
	var dist := global_position.distance_to(observer_pos)
	if dist > detect_radius_m:
		return 1
	if dist <= peak_radius_m:
		return max_level
	var t := 1.0 - ((dist - peak_radius_m) / maxf(0.1, detect_radius_m - peak_radius_m))
	return clampi(1 + int(round(t * float(max_level - 1))), 1, max_level)
