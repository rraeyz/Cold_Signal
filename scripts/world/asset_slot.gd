@tool
class_name AssetSlot
extends Node3D

## Photorealistic CC0 asset slot with shared resource cache, real-world AABB
## ground-snap calibration (`data/asset_calibration.json`), visibility_range
## culling, and distance fade for stutter-free RTX 4050 / multi-room performance.
## Never constructs procedural box/cylinder furniture: if binaries are not yet
## downloaded (offline CI mode), displays a labeled dimension guide box only.

@export var placement_id := ""
@export var asset_id: String = ""
@export var expected_size_m: Vector3 = Vector3(0.8, 0.8, 0.8)
@export var generate_collision: bool = true
@export var fit_footprint := false
@export var cast_shadows: bool = true
@export var fit_scale_to_expected: bool = false
@export var visibility_end_m: float = 28.0
@export var enable_distance_fade: bool = true
@export var snap_bottom_to_zero: bool = true

var _collision: StaticBody3D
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
	_calibration_loaded = false
	_calibration_data.clear()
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
	if is_instance_valid(_collision):
		_collision.free()
		_collision = null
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
		# Poly Haven ships multiple variants in one scene. Filter the instance only.
		var pattern := {
			"brass_candleholders":"brass_candleholder_02",
			"vintage_suitcase":"vintage_suitcase_01_*",
			"office_notepads":"office_notepads_a4_stack",
			"binder_notebook":"binder_notebook_closed",
			"wine_bottles_01":"wine_bottles_01_bordeaux",
			"throw_pillows_01":"throw_pillows_01_pillow01",
		}.get(asset_id, "") as String
		if not pattern.is_empty() and instance.find_child(pattern, true, false) != null:
			for mesh in instance.find_children("*", "MeshInstance3D", true, false):
				if not String(mesh.name).match(pattern):
					mesh.free()
			var center := model_bounds(instance).get_center()
			instance.position -= Vector3(center.x, 0, center.z)
		_apply_calibration(_content_root)
		_configure_model_meshes(_content_root)
		if fit_scale_to_expected:
			_fit_to_expected_bounds(_content_root)
		var bounds := model_bounds(_content_root)
		# This set's imported pivot sits at the first spine. Place the full
		# row on its centreline after scaling, including mirrored shelves.
		if asset_id=="book_encyclopedia_set_01":
			var midpoint := bounds.get_center()
			_content_root.position -= Vector3(midpoint.x,0.,midpoint.z)
			bounds = model_bounds(_content_root)
		if not bounds.has_surface():
			push_error("Missing geometry: " + asset_id)
			return false
		if snap_bottom_to_zero:
			_content_root.position.y -= bounds.position.y
			bounds.position.y = 0.0
		if generate_collision:
			_add_collision_for_bounds(bounds)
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


static func model_path(aid: String) -> String:
	return "res://assets/models/%s/%s_1k.gltf" % [aid, aid]


func _try_load_model_node(aid: String) -> Node3D:
	# PCK exports remap glTF to imported scenes and have no physical source folder.
	var path := model_path(aid)
	if ResourceLoader.exists(path):
		var scene := ResourceLoader.load(path) as PackedScene
		if scene != null:
			return scene.instantiate() as Node3D
	if not OS.has_feature("editor"):
		return null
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


## Express every mesh in the slot's coordinates, including the imported root.
## Transform each box only once, after composing the entire ancestor chain.
static func model_bounds(root: Node3D) -> AABB:
	var bounds := AABB()
	var nodes: Array[Node] = [root]
	var poses: Array[Transform3D] = [Transform3D.IDENTITY]
	while not nodes.is_empty():
		var node: Node = nodes.pop_back()
		var pose: Transform3D = poses.pop_back()
		if node is Node3D:
			pose = pose * (node as Node3D).transform
		if node is MeshInstance3D and node.mesh != null:
			var box: AABB = pose * node.get_aabb()
			if box.has_surface():
				bounds = bounds.merge(box) if bounds.has_surface() else box
		for child in node.get_children():
			nodes.append(child)
			poses.append(pose)
	return bounds


func _fit_to_expected_bounds(root: Node3D) -> void:
	var box := model_bounds(root)
	if fit_footprint and box.has_volume():
		root.transform = root.transform.scaled(expected_size_m / box.size)
	elif box.size.y > 0.01 and expected_size_m.y > 0.01:
		root.scale *= clampf(expected_size_m.y / box.size.y, 0.25, 4.0)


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
	shape.position = box.get_center()
	body.add_child(shape)
	_collision = body
	add_child(body)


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
		_add_collision_for_bounds(AABB(Vector3(-0.5 * expected_size_m.x, 0, -0.5 * expected_size_m.z), expected_size_m))
