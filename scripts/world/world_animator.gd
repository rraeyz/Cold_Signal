class_name WorldAnimator
extends Node

## Lightweight horror environment animation controller.
## Drives haunted rocking chairs, swaying chandeliers/hanging lamps, draft-billowing
## curtains & crime-scene police tape, grandfather clock 03:14 shudders. Circuit transitions live in lighting_controller.gd.

var _rock_age := 6.0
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


func start_rocking() -> void:
	_rock_age = 0.0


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

	# A surge pushes the rocker once. Let friction bring it back to rest.
	_rock_age = minf(_rock_age+delta,6.)
	var swing := deg_to_rad(7.)*exp(-.76*_rock_age)*sin(PI*1.5*_rock_age)
	for entry in _rocking_nodes:
		var n := entry["node"] as Node3D
		if n == null or not is_instance_valid(n):
			continue
		var base_r: Vector3 = entry["base_rot"] as Vector3
		n.rotation.x = base_r.x+swing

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
	if not _clock_nodes.is_empty():
		var pulse := pow(maxf(0.0, sin(_t * 3.14159)), 12.0) * deg_to_rad(0.85) * smoothstep(.35,1.,t_norm)
		for entry in _clock_nodes:
			var n := entry["node"] as Node3D
			if n == null or not is_instance_valid(n):
				continue
			var base_r: Vector3 = entry["base_rot"] as Vector3
			n.rotation.z = base_r.z + pulse * sin(_t * 28.0)
