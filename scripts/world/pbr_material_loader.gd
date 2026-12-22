class_name PBRMaterialLoader
extends RefCounted

## Loads Poly Haven 1K PBR textures (Diffuse, nor_gl, arm) and AmbientCG 1K
## moisture/leak decals at runtime from `assets/textures/`, with clean fallback
## materials when gitignored binaries are not yet fetched (e.g., offline CI).

static var _material_cache: Dictionary = {}
static var _decal_cache: Dictionary = {}


static func get_pbr_material(
	texture_id: String,
	uv_scale: Vector2 = Vector2(2.0, 2.0),
	fallback_albedo: Color = Color(0.22, 0.22, 0.24),
	fallback_roughness: float = 0.85,
	triplanar: bool = true
) -> StandardMaterial3D:
	var cache_key := "%s_%s_%s" % [texture_id, str(uv_scale), str(triplanar)]
	if _material_cache.has(cache_key):
		return _material_cache[cache_key] as StandardMaterial3D

	var mat := StandardMaterial3D.new()
	mat.roughness = fallback_roughness
	mat.albedo_color = fallback_albedo
	mat.uv1_triplanar = triplanar
	mat.uv1_scale = Vector3(uv_scale.x, uv_scale.y, uv_scale.x)

	var base_dir := "res://assets/textures/%s" % texture_id
	var diff_tex := _load_first_texture([
		"%s/%s_diff_1k.jpg" % [base_dir, texture_id],
		"%s/%s_diff_1k.png" % [base_dir, texture_id],
	])
	var nor_tex := _load_first_texture([
		"%s/%s_nor_gl_1k.png" % [base_dir, texture_id],
		"%s/%s_nor_gl_1k.jpg" % [base_dir, texture_id],
	])
	var arm_tex := _load_first_texture([
		"%s/%s_arm_1k.jpg" % [base_dir, texture_id],
		"%s/%s_arm_1k.png" % [base_dir, texture_id],
	])

	if diff_tex != null:
		mat.albedo_color = Color.WHITE
		mat.albedo_texture = diff_tex
	if nor_tex != null:
		mat.normal_enabled = true
		mat.normal_texture = nor_tex
		mat.normal_scale = 1.0
	if arm_tex != null:
		# Poly Haven ARM packing: R = AO, G = Roughness, B = Metallic.
		mat.ao_enabled = true
		mat.ao_texture = arm_tex
		mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.ao_light_affect = 0.65

		mat.roughness = 1.0
		mat.roughness_texture = arm_tex
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN

		mat.metallic = 1.0
		mat.metallic_texture = arm_tex
		mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE

	_material_cache[cache_key] = mat
	return mat


static func apply_ambientcg_decal(decal: Decal, decal_id: String) -> bool:
	## Loads AmbientCG Leaking* 1K maps onto a Godot Decal node.
	## Returns true if real textures were loaded, false if running with safe fallback.
	if decal == null:
		return false

	if _decal_cache.has(decal_id):
		var cached: Dictionary = _decal_cache[decal_id]
		if cached.get("albedo") != null:
			decal.texture_albedo = cached["albedo"]
		if cached.get("normal") != null:
			decal.texture_normal = cached["normal"]
		return bool(cached.get("real", false))

	var dir_abs := ProjectSettings.globalize_path("res://assets/textures/decals/%s" % decal_id)
	var color_path := ""
	var opacity_path := ""
	var normal_path := ""

	if DirAccess.dir_exists_absolute(dir_abs):
		var da := DirAccess.open(dir_abs)
		if da != null:
			da.list_dir_begin()
			var fname := da.get_next()
			while not fname.is_empty():
				if not da.current_is_dir() and (fname.ends_with(".png") or fname.ends_with(".jpg")):
					var lower := fname.to_lower()
					if lower.find("_color.") >= 0:
						color_path = dir_abs.path_join(fname)
					elif lower.find("_opacity.") >= 0:
						opacity_path = dir_abs.path_join(fname)
					elif lower.find("_normalgl.") >= 0:
						normal_path = dir_abs.path_join(fname)
				fname = da.get_next()
			da.list_dir_end()

	var albedo_tex: Texture2D = null
	var normal_tex: Texture2D = null
	var is_real := false

	if not color_path.is_empty():
		var color_img := Image.new()
		if color_img.load(color_path) == OK:
			color_img.convert(Image.FORMAT_RGBA8)
			if not opacity_path.is_empty():
				var op_img := Image.new()
				if op_img.load(opacity_path) == OK:
					if op_img.get_size() != color_img.get_size():
						op_img.resize(color_img.get_width(), color_img.get_height())
					for y in range(color_img.get_height()):
						for x in range(color_img.get_width()):
							var c := color_img.get_pixel(x, y)
							c.a = op_img.get_pixel(x, y).r
							color_img.set_pixel(x, y, c)
			albedo_tex = ImageTexture.create_from_image(color_img)
			is_real = true

	if not normal_path.is_empty():
		var nor_img := Image.new()
		if nor_img.load(normal_path) == OK:
			normal_tex = ImageTexture.create_from_image(nor_img)

	if albedo_tex == null:
		# Subtle damp stain procedural alpha fallback only when binary assets aren't fetched.
		var fb_img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in range(32):
			for x in range(32):
				var dx := (float(x) / 31.0 - 0.5) * 2.0
				var dy := (float(y) / 31.0 - 0.5) * 2.0
				var r := clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0)
				fb_img.set_pixel(x, y, Color(0.16, 0.14, 0.11, r * r * 0.45))
		albedo_tex = ImageTexture.create_from_image(fb_img)

	_decal_cache[decal_id] = {"albedo": albedo_tex, "normal": normal_tex, "real": is_real}
	decal.texture_albedo = albedo_tex
	if normal_tex != null:
		decal.texture_normal = normal_tex
	return is_real


static func _load_first_texture(res_paths: Array[String]) -> Texture2D:
	for res_path in res_paths:
		if ResourceLoader.exists(res_path):
			var loaded := ResourceLoader.load(res_path)
			if loaded is Texture2D:
				return loaded as Texture2D
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.new()
			if img.load(abs_path) == OK:
				return ImageTexture.create_from_image(img)
	return null
