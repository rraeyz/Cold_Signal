extends Resource
## Photometric controls for the handheld lamp. All distances are in metres.

@export var energy := 2.85
@export var color := Color("#fff3de")
@export var half_angle := 41.0
@export var reach := 14.0
@export var edge_falloff := 1.45
@export var close_gain := 0.14

func gain_at(distance: float) -> float:
	return lerpf(close_gain, 1.0, smoothstep(0.25, 1.50, distance))


func configure(light: SpotLight3D) -> void:
	light.light_color = color
	light.spot_angle = half_angle
	light.spot_range = reach
	light.spot_attenuation = edge_falloff
