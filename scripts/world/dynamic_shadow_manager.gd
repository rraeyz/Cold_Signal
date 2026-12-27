class_name DynamicShadowManager
extends Node

## Performance safeguard: strictly caps active `shadow_enabled=true` world lights
## to `max_active_shadow_lights` (default 4, dynamically lowered by GraphicsManager)
## Room priority is optional. Hold challengers for half a second before swapping.

@export var max_active_shadow_lights: int = 4
@export var update_interval_sec: float = 0.25
@export var max_shadow_distance_m: float = 16.0

var _candidates: Array[Light3D] = []
var priority_at: Callable
var _scene_limit := 4
var _pending: Array[int] = []
var _held := 0.0
var _timer: float = 0.0
var _active_count: int = 0


func _ready() -> void:
	_scene_limit = max_active_shadow_lights
	add_to_group("dynamic_shadow_manager")
	call_deferred("refresh_candidates")


func set_budget(limit: int) -> void:
	max_active_shadow_lights = clampi(limit, 1, _scene_limit)
	update_shadows_now()


func register_light(light: Light3D) -> void:
	if not is_instance_valid(light) or light.is_in_group("player_flashlight"):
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
	var elapsed := _timer
	_timer = 0.0
	update_shadows_now(elapsed)


func update_shadows_now(elapsed := 0.0) -> void:
	var ref_pos := _get_viewer_position()
	var scored: Array[Dictionary] = []
	var max_d2 := max_shadow_distance_m * max_shadow_distance_m

	for i in range(_candidates.size() - 1, -1, -1):
		var l := _candidates[i]
		if l == null or not is_instance_valid(l):
			_candidates.remove_at(i)
			continue
		if not l.visible or l.light_energy <= 0.01:
			_set_shadow(l,false)
			continue
		var d2 := ref_pos.distance_squared_to(l.global_position)
		if d2 <= max_d2:
			var tier := int(priority_at.call(ref_pos, l)) if priority_at.is_valid() else 0
			var cost := tier * (max_shadow_distance_m + 1.0) + sqrt(d2)
			scored.append({"light": l, "cost": cost - (0.35 if l.shadow_enabled else 0.0)})
		else:
			_set_shadow(l,false)

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cost < b.cost)
	var desired: Array[int] = []
	var current: Array[int] = []
	for item in scored:
		var light: Light3D = item.light
		var id := light.get_instance_id()
		if desired.size() < max_active_shadow_lights:
			desired.append(id)
		if light.shadow_enabled:
			current.append(id)
	desired.sort()
	current.sort()
	# Empty slots and budget cuts take effect immediately. Only swaps are delayed.
	if desired != _pending:
		_pending = desired
		_held = 0.0
	else:
		_held += elapsed
	var keep := current.size() == desired.size() and _held < 0.5
	var selected := current if keep else desired
	for item in scored:
		var light: Light3D = item.light
		_set_shadow(light,selected.has(light.get_instance_id()))
	_active_count = selected.size()


func _set_shadow(light: Light3D, enabled: bool) -> void:
	if light.shadow_enabled == enabled:
		return
	light.shadow_enabled = enabled
	# Only a real shadow map can safely project through an open doorway.
	if light.has_meta("local_receivers"):
		light.light_cull_mask = light.get_meta("original_receivers" if enabled else "local_receivers")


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
