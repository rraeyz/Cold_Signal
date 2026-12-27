extends RefCounted
## One clock per circuit. Replacing the state cancels all pending room ignitions.

const DELAYS := {"Hallway": 0.0, "Living": 0.07, "Study": 0.15, "Bedroom": 0.22, "Bathroom": 0.30}

var powered := false
var _lights: Array[Light3D]
var _delays: Array[float] = []
var _age := 0.0
var _remaining := 0.0

func bind_lamps(lamps: Array[Light3D], initial_power: bool) -> void:
	_lights = lamps
	_delays.clear()
	for lamp in lamps:
		_delays.append(DELAYS.get(String(lamp.name).get_slice("_", 1), 0.0))
	powered = initial_power
	_remaining = 0.0
	_age = 1.0
	_render()


func switch_power(value: bool) -> bool:
	if powered == value:
		return false
	powered = value
	_age = 0.0
	_remaining = 0.0
	_render()
	return true


func disturb(seconds: float) -> void:
	if powered:
		_remaining = maxf(_remaining, seconds)


func advance(delta: float, steady: bool) -> void:
	if not powered or (_age >= 0.6 and _remaining <= 0.0):
		return
	_age += delta
	_remaining = 0.0 if steady else maxf(0.0, _remaining - delta)
	_render()


func _render() -> void:
	var envelope := smoothstep(0.0, 0.28, _remaining)
	var gain := 1.0 - envelope * (0.4 + 0.32 * sin(16.0 * _remaining) + 0.13 * sin(27.0 * _remaining))
	for i in _lights.size():
		var lamp := _lights[i]
		var ignition := smoothstep(0.0, 0.24, _age - _delays[i]) if powered else 0.0
		lamp.visible = ignition > 0.0
		lamp.light_energy = float(lamp.get_meta("base_energy", 1.2)) * ignition * gain
		if lamp.has_meta("diffuser"):
			var diffuser := lamp.get_meta("diffuser") as StandardMaterial3D
			diffuser.emission_energy_multiplier = lamp.light_energy * 2.2
