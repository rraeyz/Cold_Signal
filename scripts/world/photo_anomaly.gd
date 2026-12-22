class_name PhotoAnomalySilhouette
extends MeshInstance3D

## Paranormal 2D billboard shadow silhouette visible ONLY on Render Layer 2 (`PhotoOnly`).
## Invisible to the player's normal eye camera (cull_mask omits Layer 2), captured exclusively
## by the Camera tool's SubViewport when photographing `clue_mirror_uv` or `clue_cursed_candle`.

@export var clue_id: String = ""
@export var silhouette_size: Vector2 = Vector2(0.75, 1.75)
@export var max_capture_distance: float = 5.5


func _ready() -> void:
	add_to_group("photo_anomalies")
	# Render Layer 2 ONLY (bit index 1 -> value 2).
	layers = 2
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var qm := QuadMesh.new()
	qm.size = silhouette_size
	mesh = qm

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.albedo_texture = _generate_silhouette_texture()
	mat.albedo_color = Color(0.06, 0.08, 0.12, 0.92)
	material_override = mat


func is_in_camera_frame(cam: Camera3D) -> bool:
	if cam == null:
		return false
	var dist := cam.global_position.distance_to(global_position)
	if dist > max_capture_distance or dist < 0.25:
		return false
	var forward := -cam.global_transform.basis.z.normalized()
	var to_target := (global_position - cam.global_position).normalized()
	return forward.dot(to_target) >= 0.72


static func _generate_silhouette_texture() -> ImageTexture:
	var w := 64
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(h):
		var ny := float(y) / float(h - 1)
		for x in range(w):
			var nx := (float(x) / float(w - 1) - 0.5) * 2.0
			var alpha := 0.0
			# Ethereal head oval (ny 0.08..0.28).
			var head_d := Vector2(nx / 0.28, (ny - 0.18) / 0.10).length()
			if head_d < 1.0:
				alpha = maxf(alpha, (1.0 - head_d * head_d) * 0.95)
			# Tall cloaked shoulders & torso (ny 0.27..0.95).
			if ny >= 0.26 and ny <= 0.96:
				var width_at_y := lerpf(0.62, 0.36, (ny - 0.26) / 0.70)
				var body_d := absf(nx) / width_at_y
				if body_d < 1.0:
					var edge := pow(1.0 - body_d, 0.75)
					var bottom_fade := clampf((0.96 - ny) * 6.0, 0.0, 1.0)
					alpha = maxf(alpha, edge * bottom_fade * 0.9)
			# Faint pale eye pinpoints (ny ~0.17).
			var left_eye := Vector2((nx + 0.09) / 0.04, (ny - 0.17) / 0.018).length()
			var right_eye := Vector2((nx - 0.09) / 0.04, (ny - 0.17) / 0.018).length()
			if left_eye < 1.0 or right_eye < 1.0:
				img.set_pixel(x, y, Color(0.75, 0.85, 1.0, 0.95))
			elif alpha > 0.02:
				img.set_pixel(x, y, Color(0.03, 0.04, 0.07, clampf(alpha, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)
