class_name AssetSlot
extends Node3D

## Photorealistic CC0 asset slot with shared resource cache, real-world AABB
## ground-snap calibration (`data/asset_calibration.json`), visibility_range
## culling, and distance fade for stutter-free RTX 4050 / multi-room performance.
## Never constructs procedural box/cylinder furniture: if binaries are not yet
## downloaded (offline CI mode), displays a labeled dimension guide box only.

@export var asset_id: String = ""
@export var expected_size_m: Vector3 = Vector3(0.8, 0.8, 0.8)
@export var generate_collision: bool = true
@export var cast_shadows: bool = true
@export var fit_scale_to_expected: bool = false
@export var visibility_end_m: float = 28.0
@export var enable_distance_fade: bool = true
@export var snap_bottom_to_zero: bool = true

var loaded_real_asset: bool = false
var _content_root: Node3D = null

# Shared static caches across all AssetSlot instances (RefCounted PackedScene = zero leak on exit).
static var _template_cache: Dictionary = {} # asset_id -> PackedScene
static var _missing_cache: Dictionary = {} # asset_id -> true if verified missing on disk
static var _calibration_loaded: bool = false
static var _calibration_data: Dictionary = {} # asset_id -> calib Dict
static var _guide_material_shared: StandardMaterial3D = null


static func clear_shared_cache() -> void:
	_template_cache.clear()
	_missing_cache.clear()
	_guide_material_shared = null


static func get_cache_stats() -> Dictionary:
	return {
		"cached_templates": _template_cache.size(),
		"missing_checked": _missing_cache.size(),
		"calibrated_entries": _calibration_data.size(),
	}


static func _ensure_calibration_loaded() -> void:
	if _calibration_loaded:
		return
	_calibration_loaded = true
	if not FileAccess.file_exists("res://data/asset_calibration.json"):
		return
	var txt := FileAccess.get_file_as_string("res://data/asset_calibration.json")
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		var models_v: Variant = (parsed as Dictionary).get("models", {})
		if models_v is Dictionary:
			_calibration_data = models_v as Dictionary


func _ready() -> void:
	load_asset()


func load_asset() -> bool:
	_ensure_calibration_loaded()
	if _content_root != null and is_instance_valid(_content_root):
		_content_root.queue_free()
		_content_root = null

	loaded_real_asset = false
	if asset_id.is_empty():
		return false

	var instance := _acquire_model_instance(asset_id)
	if instance != null:
		_content_root = instance
		add_child(_content_root)
		_apply_calibration(_content_root)
		_configure_model_meshes(_content_root)
		if fit_scale_to_expected:
			_fit_to_expected_bounds(_content_root)
		if generate_collision:
			_add_collision_for_bounds(_compute_aabb(_content_root))
		loaded_real_asset = true
		return true

	# Offline CI fallback ONLY: translucent labeled guide box matching real-world dimensions.
	_build_ci_guide_box()
	return false


func _acquire_model_instance(aid: String) -> Node3D:
	if _missing_cache.has(aid):
		return null

	if _template_cache.has(aid):
		var cached_ps: Variant = _template_cache[aid]
		if cached_ps is PackedScene:
			var inst := (cached_ps as PackedScene).instantiate()
			if inst is Node3D:
				return inst as Node3D

	var loaded := _try_load_model_node(aid)
	if loaded == null:
		_missing_cache[aid] = true
		return null

	# Pack into RefCounted PackedScene for fast, zero-leak reuse across rooms/maps.
	_set_owner_recursive(loaded, loaded)
	var ps := PackedScene.new()
	if ps.pack(loaded) == OK:
		_template_cache[aid] = ps
	return loaded


static func _set_owner_recursive(node: Node, owner_root: Node) -> void:
	for ch in node.get_children():
		ch.owner = owner_root
		_set_owner_recursive(ch, owner_root)


func _try_load_model_node(aid: String) -> Node3D:
	var base_res := "res://assets/models/%s" % aid
	var base_abs := ProjectSettings.globalize_path(base_res)
	if not DirAccess.dir_exists_absolute(base_abs):
		return null

	var candidates: Array[String] = []
	var da := DirAccess.open(base_abs)
	if da != null:
		da.list_dir_begin()
		var fname := da.get_next()
		while not fname.is_empty():
			if not da.current_is_dir():
				var low := fname.to_lower()
				if low.ends_with(".gltf") or low.ends_with(".glb") or low.ends_with(".fbx"):
					candidates.append(fname)
			fname = da.get_next()
		da.list_dir_end()

	candidates.sort_custom(func(a: String, b: String) -> bool:
		var wa := 0 if a.to_lower().ends_with(".gltf") else (1 if a.to_lower().ends_with(".glb") else 2)
		var wb := 0 if b.to_lower().ends_with(".gltf") else (1 if b.to_lower().ends_with(".glb") else 2)
		return wa < wb
	)

	for fname in candidates:
		var res_path := "%s/%s" % [base_res, fname]
		var abs_path := base_abs.path_join(fname)

		if ResourceLoader.exists(res_path):
			var packed := ResourceLoader.load(res_path)
			if packed is PackedScene:
				var inst := (packed as PackedScene).instantiate()
				if inst is Node3D:
					return inst as Node3D

		if fname.to_lower().ends_with(".gltf") or fname.to_lower().ends_with(".glb"):
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			var err := doc.append_from_file(abs_path, state)
			if err == OK:
				var gen := doc.generate_scene(state)
				if gen is Node3D:
					return gen as Node3D

	return null


func _apply_calibration(root: Node3D) -> void:
	if not _calibration_data.has(asset_id):
		return
	var cal: Dictionary = _calibration_data[asset_id]
	var rec_scale := float(cal.get("recommended_scale", 1.0))
	if absf(rec_scale - 1.0) > 0.01:
		root.scale *= Vector3.ONE * rec_scale
	if snap_bottom_to_zero:
		var ground_off := float(cal.get("ground_offset_y", 0.0)) * rec_scale
		if absf(ground_off) > 0.002 and absf(ground_off) < 2.5:
			root.position.y += ground_off


func _configure_model_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = 1
		if visibility_end_m > 0.0:
			mi.visibility_range_end = visibility_end_m
			mi.visibility_range_end_margin = 3.0
			if enable_distance_fade:
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for child in node.get_children():
		_configure_model_meshes(child)


func _compute_aabb(root: Node3D) -> AABB:
	var has_bounds := false
	var bounds := AABB(Vector3.ZERO, expected_size_m)
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			var local_box := mi.get_aabb()
			if not has_bounds:
				bounds = local_box
				has_bounds = true
			else:
				bounds = bounds.merge(local_box)
		for ch in cur.get_children():
			stack.append(ch)
	return bounds


func _fit_to_expected_bounds(root: Node3D) -> void:
	var box := _compute_aabb(root)
	if box.size.y > 0.01 and expected_size_m.y > 0.01:
		var factor := expected_size_m.y / box.size.y
		root.scale = Vector3.ONE * clampf(factor, 0.25, 4.0)


func _add_collision_for_bounds(box: AABB) -> void:
	var sz := box.size
	if sz.x < 0.05 or sz.y < 0.05 or sz.z < 0.05:
		sz = expected_size_m
	var body := StaticBody3D.new()
	body.name = "SlotCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = sz
	shape.shape = col
	shape.position = Vector3(0.0, sz.y * 0.5, 0.0)
	body.add_child(shape)
	_content_root.add_child(body)


func _build_ci_guide_box() -> void:
	var root := Node3D.new()
	root.name = "CIGuidePlaceholder"
	add_child(root)
	_content_root = root

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = expected_size_m
	mi.mesh = bm
	mi.position = Vector3(0.0, expected_size_m.y * 0.5, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if visibility_end_m > 0.0:
		mi.visibility_range_end = visibility_end_m

	if _guide_material_shared == null:
		_guide_material_shared = StandardMaterial3D.new()
		_guide_material_shared.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_guide_material_shared.albedo_color = Color(0.28, 0.36, 0.44, 0.26)
		_guide_material_shared.roughness = 0.9
	mi.material_override = _guide_material_shared
	root.add_child(mi)

	var lbl := Label3D.new()
	lbl.text = "[AssetSlot: %s]\n%.2fm x %.2fm x %.2fm" % [asset_id, expected_size_m.x, expected_size_m.y, expected_size_m.z]
	lbl.position = Vector3(0.0, expected_size_m.y + 0.12, 0.0)
	lbl.pixel_size = 0.0022
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(0.75, 0.85, 0.95, 0.85)
	if visibility_end_m > 0.0:
		lbl.visibility_range_end = minf(visibility_end_m, 14.0)
	root.add_child(lbl)

	if generate_collision:
		_add_collision_for_bounds(AABB(Vector3.ZERO, expected_size_m))
