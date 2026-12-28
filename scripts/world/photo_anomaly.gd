class_name PhotoAnomalySilhouette
extends MeshInstance3D

## Paranormal 2D billboard shadow silhouette visible ONLY on Render Layer 2 (`PhotoOnly`).
## Invisible to the player's normal eye camera (cull_mask omits Layer 2), captured exclusively
## by the Camera tool's SubViewport when photographing `clue_mirror_uv` or `clue_cursed_candle`.

@export var clue_id: String = ""
@export var silhouette_size: Vector2 = Vector2(0.75, 1.75)
@export var max_capture_distance: float = 5.5


# A transparent pane still stops bodies and handheld interactions.
var through_glass: StaticBody3D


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
	return frame_score(cam) > 0.0


func frame_score(cam: Camera3D) -> float:
	if cam == null or not is_visible_in_tree() or not (cam.cull_mask & layers):
		return 0.0
	var origin := cam.global_position
	var distance := origin.distance_to(global_position)
	if distance > max_capture_distance or distance < 0.25:
		return 0.0
	var view := cam.get_viewport().get_visible_rect().size
	if view.x <= 0 or view.y <= 0 or cam.is_position_behind(global_position):
		return 0.0
	var right := Vector3.UP.cross(origin - global_position).normalized()
	var visible_samples := 0
	for offset: Vector2 in [Vector2.ZERO, Vector2(0, 0.31), Vector2(0, -0.31), Vector2(-0.18, 0), Vector2(0.18, 0)]:
		var point := global_position + right * silhouette_size.x * offset.x + Vector3.UP * silhouette_size.y * offset.y
		if not cam.is_position_in_frustum(point):
			continue
		var ray := PhysicsRayQueryParameters3D.create(origin, point, 1)
		if is_instance_valid(through_glass):
			ray.exclude = [through_glass.get_rid()]
		ray.hit_from_inside = true
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			visible_samples += 1
	if visible_samples < 2:
		return 0.0
	var center := cam.unproject_position(global_position) / view - Vector2.ONE * 0.5
	var centrality := clampf(1.0 - center.length() * 1.6, 0.0, 1.0)
	var height := silhouette_size.y / (2.0 * distance * tan(deg_to_rad(cam.fov * 0.5)))
	return visible_samples * 0.2 * (centrality * 0.45 + minf(height, 1.0) * 0.55)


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
