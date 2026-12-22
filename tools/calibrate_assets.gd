extends SceneTree

## Headless AABB / Pivot / Ground-Snap Calibrator for Poly Haven CC0 Models.
## Run with: godot --headless --path . --script res://tools/calibrate_assets.gd
## Reads data/asset_manifest.json, inspects every downloaded .gltf/.glb under
## assets/models/<id>/, and writes data/asset_calibration.json with exact
## real-world AABB bounds and `ground_offset_y` (-min.y) so models never float or sink.

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var manifest_text := FileAccess.get_file_as_string("res://data/asset_manifest.json")
	var parsed: Variant = JSON.parse_string(manifest_text)
	if not (parsed is Dictionary):
		push_error("Failed to parse res://data/asset_manifest.json")
		quit(1)
		return

	var models: Array = (parsed as Dictionary).get("polyhaven_models", [])
	var calib_models: Dictionary = {}
	var calibrated_count: int = 0
	var fallback_count: int = 0

	for entry_v in models:
		var entry: Dictionary = entry_v
		var aid: String = str(entry.get("id", ""))
		var exp_arr: Array = entry.get("size_m", [0.8, 0.8, 0.8])
		var exp_size := Vector3(float(exp_arr[0]), float(exp_arr[1]), float(exp_arr[2]))

		var gltf_abs := _find_gltf_file(aid)
		if gltf_abs.is_empty():
			# Fallback entry based on manifest size (e.g. FBX-only asset like decorative_book_set_01)
			calib_models[aid] = {
				"source": "manifest_estimate",
				"aabb_min": [-exp_size.x * 0.5, 0.0, -exp_size.z * 0.5],
				"aabb_size": [_r(exp_size.x), _r(exp_size.y), _r(exp_size.z)],
				"ground_offset_y": 0.0,
				"center_xz": [0.0, 0.0],
				"recommended_scale": 1.0,
			}
			fallback_count += 1
			continue

		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var err := doc.append_from_file(gltf_abs, state)
		if err != OK:
			calib_models[aid] = {
				"source": "load_error_fallback",
				"aabb_min": [-exp_size.x * 0.5, 0.0, -exp_size.z * 0.5],
				"aabb_size": [_r(exp_size.x), _r(exp_size.y), _r(exp_size.z)],
				"ground_offset_y": 0.0,
				"center_xz": [0.0, 0.0],
				"recommended_scale": 1.0,
			}
			fallback_count += 1
			continue

		var scene_root := doc.generate_scene(state)
		if not (scene_root is Node3D):
			if scene_root != null:
				scene_root.free()
			fallback_count += 1
			continue

		var bounds := _compute_transformed_aabb(scene_root as Node3D)
		scene_root.free()

		var ground_off := -bounds.position.y
		var cx := bounds.position.x + bounds.size.x * 0.5
		var cz := bounds.position.z + bounds.size.z * 0.5

		# Keep natural Poly Haven metric scale (1.0) unless wildly out-of-range (>3x or <0.25x)
		var rec_scale := 1.0
		if bounds.size.y > 0.02 and exp_size.y > 0.02:
			var ratio := exp_size.y / bounds.size.y
			if ratio < 0.35 or ratio > 2.8:
				rec_scale = clampf(ratio, 0.25, 3.0)

		calib_models[aid] = {
			"source": "gltf_measured",
			"aabb_min": [_r(bounds.position.x), _r(bounds.position.y), _r(bounds.position.z)],
			"aabb_size": [_r(bounds.size.x), _r(bounds.size.y), _r(bounds.size.z)],
			"ground_offset_y": _r(ground_off),
			"center_xz": [_r(cx), _r(cz)],
			"recommended_scale": _r(rec_scale),
		}
		calibrated_count += 1

	var output := {
		"schema_version": 1,
		"generator": "tools/calibrate_assets.gd",
		"total_models": models.size(),
		"gltf_measured": calibrated_count,
		"fallback_estimated": fallback_count,
		"models": calib_models,
	}

	var out_file := FileAccess.open("res://data/asset_calibration.json", FileAccess.WRITE)
	if out_file == null:
		push_error("Cannot write res://data/asset_calibration.json")
		quit(1)
		return
	out_file.store_string(JSON.stringify(output, "  ", true) + "\n")
	out_file.close()

	print("[CALIBRATE] Done: %d measured from glTF, %d fallback estimates (total %d)." % [
		calibrated_count, fallback_count, models.size()
	])
	quit(0)


func _find_gltf_file(aid: String) -> String:
	var dir_abs := ProjectSettings.globalize_path("res://assets/models/%s" % aid)
	if not DirAccess.dir_exists_absolute(dir_abs):
		return ""
	var da := DirAccess.open(dir_abs)
	if da == null:
		return ""
	da.list_dir_begin()
	var fname := da.get_next()
	var glb_fallback := ""
	while not fname.is_empty():
		if not da.current_is_dir():
			var low := fname.to_lower()
			if low.ends_with(".gltf"):
				da.list_dir_end()
				return dir_abs.path_join(fname)
			if low.ends_with(".glb"):
				glb_fallback = dir_abs.path_join(fname)
		fname = da.get_next()
	da.list_dir_end()
	return glb_fallback


func _compute_transformed_aabb(root: Node3D) -> AABB:
	var has_bounds := false
	var acc := AABB(Vector3.ZERO, Vector3(0.5, 0.5, 0.5))
	var stack: Array[Dictionary] = [{"node": root, "xf": Transform3D.IDENTITY}]
	while not stack.is_empty():
		var item: Dictionary = stack.pop_back()
		var node: Node = item["node"]
		var xf: Transform3D = item["xf"]
		if node is Node3D and node != root:
			xf = xf * (node as Node3D).transform
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			var local_box := mi.get_aabb()
			if local_box.size.length_squared() > 0.000001:
				var world_box := xf * local_box
				if not has_bounds:
					acc = world_box
					has_bounds = true
				else:
					acc = acc.merge(world_box)
		for ch in node.get_children():
			stack.append({"node": ch, "xf": xf})
	return acc


func _r(val: float) -> float:
	return snappedf(val, 0.0001)
