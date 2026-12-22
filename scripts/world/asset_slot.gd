class_name AssetSlot
extends Node3D

## Photorealistic CC0 asset slot.
## Loads verified Poly Haven 1K glTF (or FBX fallback) models from `assets/models/<asset_id>/`.
## Never constructs procedural box/cylinder furniture: if binaries are not yet downloaded
## (offline CI mode), displays a labeled dimension guide wireframe box only.

@export var asset_id: String = ""
@export var expected_size_m: Vector3 = Vector3(0.8, 0.8, 0.8)
@export var generate_collision: bool = true
@export var cast_shadows: bool = true
@export var fit_scale_to_expected: bool = false

var loaded_real_asset: bool = false
var _content_root: Node3D = null


func _ready() -> void:
	load_asset()


func load_asset() -> bool:
	if _content_root != null and is_instance_valid(_content_root):
		_content_root.queue_free()
		_content_root = null

	loaded_real_asset = false
	if asset_id.is_empty():
		return false

	var instance := _try_load_model_node(asset_id)
	if instance != null:
		_content_root = instance
		add_child(_content_root)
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

	# Prefer glTF/GLB first, then FBX.
	candidates.sort_custom(func(a: String, b: String) -> bool:
		var wa := 0 if a.to_lower().ends_with(".gltf") else (1 if a.to_lower().ends_with(".glb") else 2)
		var wb := 0 if b.to_lower().ends_with(".gltf") else (1 if b.to_lower().ends_with(".glb") else 2)
		return wa < wb
	)

	for fname in candidates:
		var res_path := "%s/%s" % [base_res, fname]
		var abs_path := base_abs.path_join(fname)

		# 1. Imported PackedScene (after `godot --import`).
		if ResourceLoader.exists(res_path):
			var packed := ResourceLoader.load(res_path)
			if packed is PackedScene:
				var inst := (packed as PackedScene).instantiate()
				if inst is Node3D:
					return inst as Node3D

		# 2. Runtime direct glTF load (works even before `godot --import`!).
		if fname.to_lower().ends_with(".gltf") or fname.to_lower().ends_with(".glb"):
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			var err := doc.append_from_file(abs_path, state)
			if err == OK:
				var gen := doc.generate_scene(state)
				if gen is Node3D:
					return gen as Node3D

	return null


func _configure_model_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = 1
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

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.28, 0.36, 0.44, 0.26)
	mat.roughness = 0.9
	mi.material_override = mat
	root.add_child(mi)

	var lbl := Label3D.new()
	lbl.text = "[AssetSlot: %s]\n%.2fm x %.2fm x %.2fm" % [asset_id, expected_size_m.x, expected_size_m.y, expected_size_m.z]
	lbl.position = Vector3(0.0, expected_size_m.y + 0.12, 0.0)
	lbl.pixel_size = 0.0022
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(0.75, 0.85, 0.95, 0.85)
	root.add_child(lbl)

	if generate_collision:
		_add_collision_for_bounds(AABB(Vector3.ZERO, expected_size_m))
