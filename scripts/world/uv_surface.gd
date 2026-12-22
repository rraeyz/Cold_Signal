class_name UVRevealSurface
extends MeshInstance3D

## Spatial mesh surface driven by `shaders/uv_reveal.gdshader`.
## Completely invisible under normal lighting and fluoresces exclusively
## when illuminated by the player's 365nm UV flashlight cone.

@export var clue_id: String = ""
@export_enum("mirror_text", "ks78_stamp", "salt_line") var pattern_kind: String = "mirror_text"
@export var surface_size: Vector2 = Vector2(0.55, 0.28)
@export var glow_color: Color = Color(0.72, 0.45, 1.0, 1.0)

var _shader_mat: ShaderMaterial = null


func _ready() -> void:
	add_to_group("uv_reveal_surfaces")
	layers = 1 | 4 # World + UVOnly
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var qm := QuadMesh.new()
	qm.size = surface_size
	mesh = qm

	var shader := load("res://shaders/uv_reveal.gdshader") as Shader
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = shader
	_shader_mat.set_shader_parameter("glow_color", glow_color)
	_shader_mat.set_shader_parameter("reveal_texture", _build_pattern_mask(pattern_kind))
	_shader_mat.set_shader_parameter("uv_light_active", 0.0)
	material_override = _shader_mat


func update_uv_light(pos: Vector3, dir: Vector3, active: bool, cone_cos: float, light_range: float) -> void:
	if _shader_mat == null:
		return
	_shader_mat.set_shader_parameter("uv_light_pos", pos)
	_shader_mat.set_shader_parameter("uv_light_dir", dir)
	_shader_mat.set_shader_parameter("uv_light_active", 1.0 if active else 0.0)
	_shader_mat.set_shader_parameter("uv_cone_cos", cone_cos)
	_shader_mat.set_shader_parameter("uv_range", light_range)


func is_hit_by_uv(pos: Vector3, dir: Vector3, active: bool, cone_cos: float, light_range: float) -> bool:
	if not active:
		return false
	var to_self := global_position - pos
	var dist := to_self.length()
	if dist > light_range or dist < 0.01:
		return false
	return dir.normalized().dot(to_self / dist) >= cone_cos


static func _build_pattern_mask(kind: String) -> ImageTexture:
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	match kind:
		"salt_line":
			# Irregular broken mineral threshold streak split in the center.
			var rng := RandomNumberGenerator.new()
			rng.seed = 40314
			for x in range(12, w - 12):
				# Gap dragged inward in the middle (x: 108..148).
				if x > 108 and x < 148:
					if rng.randf() > 0.14:
						continue
				var cy := int(64.0 + sin(float(x) * 0.08) * 6.0)
				for dy in range(-12, 13):
					var falloff := 1.0 - absf(float(dy)) / 13.0
					if rng.randf() < falloff * 0.85:
						img.set_pixel(x, clampi(cy + dy, 0, h - 1), Color(1, 1, 1, falloff))
		"ks78_stamp":
			_draw_bitmap_string(img, "KS-78", 48, 42, 6)
		_:
			_draw_bitmap_string(img, "104.7", 56, 20, 5)
			_draw_bitmap_string(img, "03:14", 56, 68, 5)

	return ImageTexture.create_from_image(img)


static func _draw_bitmap_string(img: Image, text: String, start_x: int, start_y: int, scale: int) -> void:
	var glyphs := {
		"0": ["111", "101", "101", "101", "111"],
		"1": ["010", "110", "010", "010", "111"],
		"3": ["111", "001", "111", "001", "111"],
		"4": ["101", "101", "111", "001", "001"],
		"7": ["111", "001", "010", "010", "010"],
		"8": ["111", "101", "111", "101", "111"],
		"K": ["101", "101", "110", "101", "101"],
		"S": ["111", "100", "111", "001", "111"],
		"-": ["000", "000", "111", "000", "000"],
		".": ["000", "000", "000", "000", "010"],
		":": ["000", "010", "000", "010", "000"],
	}
	var cx := start_x
	for i in range(text.length()):
		var ch := text.substr(i, 1)
		if glyphs.has(ch):
			var rows: Array = glyphs[ch]
			for r in range(rows.size()):
				var row_str: String = rows[r]
				for c in range(row_str.length()):
					if row_str.substr(c, 1) == "1":
						for sy in range(scale):
							for sx in range(scale):
								var px := cx + c * scale + sx
								var py := start_y + r * scale + sy
								if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
									img.set_pixel(px, py, Color(1, 1, 1, 1))
		cx += 4 * scale
