class_name WorldAnimator
extends Node

## Lightweight horror environment animation controller.
## Drives haunted rocking chairs, swaying chandeliers/hanging lamps, draft-billowing
## curtains & crime-scene police tape, grandfather clock 03:14 shudders, and sequential
## breaker power-up ignition flickers — zero physics overhead, tension-reactive!

var _t: float = 0.0
var _rocking_nodes: Array[Dictionary] = []
var _swaying_nodes: Array[Dictionary] = []
var _draft_nodes: Array[Dictionary] = []
var _clock_nodes: Array[Dictionary] = []


func register_rocking_chair(node: Node3D) -> void:
	if node != null:
		_rocking_nodes.append({"node": node, "base_rot": node.rotation})


func register_swaying_lamp(node: Node3D, amp_deg: float = 1.6) -> void:
	if node != null:
		_swaying_nodes.append({"node": node, "base_rot": node.rotation, "amp": deg_to_rad(amp_deg), "phase": randf() * TAU})


func register_draft_sway(node: Node3D, amp_deg: float = 2.2) -> void:
	if node != null:
		_draft_nodes.append({"node": node, "base_rot": node.rotation, "amp": deg_to_rad(amp_deg), "phase": randf() * TAU})


func register_haunted_clock(node: Node3D) -> void:
	if node != null:
		_clock_nodes.append({"node": node, "base_rot": node.rotation})


func animate_power_sequence(lights: Array[Light3D], power_on: bool) -> void:
	## Staggered tungsten/fluorescent ignition when flipping breaker ON (instead of instant flat pop).
	if not is_inside_tree() or DisplayServer.get_name().to_lower().contains("headless"):
		for l in lights:
			if l != null:
				l.visible = power_on
				if power_on:
					l.light_energy = float(l.get_meta("base_energy", 0.8))
		return

	if not power_on:
		for l in lights:
			if l != null:
				l.visible = false
		return

	for i in range(lights.size()):
		var l := lights[i]
		if l == null:
			continue
		var base_e: float = float(l.get_meta("base_energy", 0.8))
		l.visible = true
		l.light_energy = 0.0
		var tw := create_tween()
		tw.tween_interval(float(i) * 0.11)
		tw.tween_property(l, "light_energy", base_e * 1.35, 0.05)
		tw.tween_property(l, "light_energy", base_e * 0.25, 0.06)
		tw.tween_property(l, "light_energy", base_e, 0.14)


func _process(delta: float) -> void:
	_t += delta
	var tension := 18.0
	var surge := false
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and gs.case_state != null:
		tension = float(gs.case_state.tension)
		surge = bool(gs.case_state.surge_active)

	var t_norm := clampf((tension - 25.0) / 75.0, 0.0, 1.0)
	if surge:
		t_norm = 1.0

	# Haunted rocking chairs: idle at low tension, eerie rhythmic rocking as dread climbs.
	for entry in _rocking_nodes:
		var n := entry["node"] as Node3D
		if n == null or not is_instance_valid(n):
			continue
		var base_r: Vector3 = entry["base_rot"] as Vector3
		var rock_amp := deg_to_rad(1.2 + t_norm * 8.5) if (tension > 30.0 or surge) else deg_to_rad(0.45)
		var rock_spd := 1.45 + t_norm * 1.4
		n.rotation.x = base_r.x + sin(_t * rock_spd) * rock_amp

	# Chandeliers & hanging industrial lamps: subtle pendulum sway boosted by tension/surge.
	for entry in _swaying_nodes:
		var n := entry["node"] as Node3D
		if n == null or not is_instance_valid(n):
			continue
		var base_r: Vector3 = entry["base_rot"] as Vector3
		var amp: float = float(entry["amp"]) * (0.45 + t_norm * 1.65)
		var ph: float = float(entry["phase"])
		n.rotation.x = base_r.x + sin(_t * 1.1 + ph) * amp
		n.rotation.z = base_r.z + cos(_t * 0.85 + ph) * amp * 0.7

	# Window drapes & crime scene police tape gentle draft sway.
	for entry in _draft_nodes:
		var n := entry["node"] as Node3D
		if n == null or not is_instance_valid(n):
			continue
		var base_r: Vector3 = entry["base_rot"] as Vector3
		var amp: float = float(entry["amp"]) * (0.7 + t_norm * 0.9)
		var ph: float = float(entry["phase"])
		n.rotation.z = base_r.z + sin(_t * 1.8 + ph) * amp

	# Grandfather clock 03:14 subtle shudder pulse at high tension.
	if t_norm > 0.35:
		var pulse := pow(maxf(0.0, sin(_t * 3.14159)), 12.0) * deg_to_rad(0.85) * t_norm
		for entry in _clock_nodes:
			var n := entry["node"] as Node3D
			if n == null or not is_instance_valid(n):
				continue
			var base_r: Vector3 = entry["base_rot"] as Vector3
			n.rotation.z = base_r.z + pulse * sin(_t * 28.0)
