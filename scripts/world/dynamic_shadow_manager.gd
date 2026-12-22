class_name DynamicShadowManager
extends Node

## Performance safeguard: strictly caps active `shadow_enabled=true` world lights
## to `max_active_shadow_lights` (default 4, dynamically lowered by GraphicsManager)
## closest to the active player/camera. Runs on a low-overhead 0.25s interval so
## even the 16-room Karasu Complex maintains rock-solid FPS without shadow stutter.

@export var max_active_shadow_lights: int = 4
@export var update_interval_sec: float = 0.25
@export var max_shadow_distance_m: float = 16.0

var _candidates: Array[Light3D] = []
var _timer: float = 0.0
var _active_count: int = 0


func _ready() -> void:
	add_to_group("dynamic_shadow_manager")
	call_deferred("refresh_candidates")


func set_budget(limit: int) -> void:
	max_active_shadow_lights = clampi(limit, 1, 6)
	update_shadows_now()


func register_light(light: Light3D) -> void:
	if light == null or not is_instance_valid(light):
		return
	if not _candidates.has(light):
		_candidates.append(light)


func refresh_candidates() -> void:
	_candidates.clear()
	var root := get_parent()
	if root == null:
		return
	_collect_lights(root)
	update_shadows_now()


func _collect_lights(node: Node) -> void:
	if node is Light3D:
		var l := node as Light3D
		# Never manage the player's personal flashlight (which has its own dedicated slot).
		if not l.is_in_group("player_flashlight") and (l.shadow_enabled or l.has_meta("shadow_candidate")):
			l.set_meta("shadow_candidate", true)
			_candidates.append(l)
	for ch in node.get_children():
		_collect_lights(ch)


func _process(delta: float) -> void:
	_timer += delta
	if _timer < update_interval_sec:
		return
	_timer = 0.0
	update_shadows_now()


func update_shadows_now() -> void:
	var ref_pos := _get_viewer_position()
	var scored: Array[Dictionary] = []
	var max_d2 := max_shadow_distance_m * max_shadow_distance_m

	for i in range(_candidates.size() - 1, -1, -1):
		var l := _candidates[i]
		if l == null or not is_instance_valid(l):
			_candidates.remove_at(i)
			continue
		if not l.visible or l.light_energy <= 0.01:
			l.shadow_enabled = false
			continue
		var d2 := ref_pos.distance_squared_to(l.global_position)
		if d2 <= max_d2:
			scored.append({"light": l, "dist2": d2})
		else:
			l.shadow_enabled = false

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["dist2"]) < float(b["dist2"])
	)

	_active_count = 0
	for idx in range(scored.size()):
		var l: Light3D = scored[idx]["light"]
		var allow := idx < max_active_shadow_lights
		l.shadow_enabled = allow
		if allow:
			_active_count += 1


func get_active_shadow_count() -> int:
	return _active_count


func get_candidate_count() -> int:
	return _candidates.size()


func _get_viewer_position() -> Vector3:
	var tree := get_tree()
	if tree == null:
		return Vector3.ZERO
	var vp := get_viewport()
	if vp != null:
		var cam := vp.get_camera_3d()
		if cam != null and is_instance_valid(cam):
			return cam.global_position
	var players := tree.get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node3D:
		return (players[0] as Node3D).global_position
	return Vector3.ZERO
