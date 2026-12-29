@tool
class_name PBRMaterialLoader
extends RefCounted

## Loads Poly Haven 1K PBR textures (Diffuse, nor_gl, arm) and AmbientCG 1K
## moisture/leak decals at runtime from `assets/textures/`, with clean fallback
## materials when gitignored binaries are not yet fetched (e.g., offline CI).

static var _material_cache: Dictionary = {}
static var _decal_cache: Dictionary = {}


static func clear_cache() -> void:
	_material_cache.clear()
	_decal_cache.clear()


static func get_pbr_material(
	texture_id: String,
	uv_scale: Vector2 = Vector2(2.0, 2.0),
	fallback_albedo: Color = Color(0.22, 0.22, 0.24),
	fallback_roughness: float = 0.85,
	triplanar: bool = true,
	texture_tint: Color = Color.WHITE,
	normal_strength: float = 1.0,
	world_space: bool = false
) -> StandardMaterial3D:
	var cache_key := [texture_id, uv_scale, triplanar, fallback_albedo, fallback_roughness, texture_tint, normal_strength, world_space]
	if _material_cache.has(cache_key):
		return _material_cache[cache_key] as StandardMaterial3D

	var mat := StandardMaterial3D.new()
	mat.roughness = fallback_roughness
	mat.albedo_color = fallback_albedo
	mat.uv1_triplanar = triplanar
	mat.uv1_world_triplanar = triplanar and world_space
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
		mat.albedo_color = texture_tint
		mat.albedo_texture = diff_tex
	if nor_tex != null:
		mat.normal_enabled = true
		mat.normal_texture = nor_tex
		mat.normal_scale = normal_strength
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

	var base := "res://assets/textures/decals/%s/%s_1K-PNG_" % [decal_id, decal_id]
	var albedo_tex := _load_first_texture([base + "Decal.png"])
	var normal_tex := _load_first_texture([base + "NormalGL.png"])
	if albedo_tex == null and OS.has_feature("editor"):
		var raw := _load_first_texture([base + "Color.png"])
		if raw != null:
			var mask := _load_first_texture([base + "Opacity.png"])
			var source := raw.get_image()
			if source != null:
				var alpha := mask.get_image() if mask != null else null
				albedo_tex = ImageTexture.create_from_image(pack_decal(source, alpha))
	var is_real := albedo_tex != null and normal_tex != null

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


static func pack_decal(source: Image, mask: Image) -> Image:
	# Several ambientCG leaks are white-backed roughness stains, not RGBA cutouts.
	# Map their white background to full transparency and keep the wall underneath.
	source.convert(Image.FORMAT_RGBA8)
	if mask != null:
		if mask.get_size() != source.get_size():
			mask.resize(source.get_width(), source.get_height())
		mask.convert(Image.FORMAT_L8)
	var rgba := source.get_data()
	var opacity := mask.get_data() if mask != null else PackedByteArray()
	for pixel in source.get_width() * source.get_height():
		var offset := pixel * 4
		if mask != null:
			rgba[offset + 3] = opacity[pixel]
		else:
			rgba[offset + 3] = mini(165, (255 - rgba[offset]) * 4)
			rgba[offset] = 60
			rgba[offset + 1] = 47
			rgba[offset + 2] = 32
	return Image.create_from_data(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8, rgba)
