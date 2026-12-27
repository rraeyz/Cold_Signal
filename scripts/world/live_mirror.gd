class_name LiveMirror
extends MeshInstance3D

## Real-time distance-culled Planar Reflection Mirror for horror interiors.
## Mounts inside ornate_mirror_01; uses a shared World3D SubViewport that only renders
## when in view from the front within 6.5m. Headless runs allocate
## no reflection viewport.

@export var mirror_size: Vector2 = Vector2(0.58, 0.80):
	set(value):
		mirror_size = value
		if _vp != null:
			_vp.size = projection_size()
@export var max_active_distance: float = 6.5
@export var resolution: Vector2i = Vector2i(384, 512)

var _vp: SubViewport = null
var _cam: Camera3D = null
var _mat: ShaderMaterial = null
var _is_headless: bool = false


func _ready() -> void:
	add_to_group("live_mirrors")
	var qm := QuadMesh.new()
	qm.size = mirror_size
	mesh = qm
	# Put mirror surface on visual layer 5 (bit 16) so the mirror camera excludes it (zero recursion).
	layers = 16
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/mirror_fog.gdshader") as Shader
	_mat.set_shader_parameter("fog_amount", 0.34)
	_mat.set_shader_parameter("haunt_intensity", 0.0)
	material_override = _mat

	_is_headless = DisplayServer.get_name().to_lower().contains("headless")
	if _is_headless:
		_mat.set_shader_parameter("use_live_reflection", 0.0)
		return

	_vp = SubViewport.new()
	_vp.name = "MirrorReflectionVP"
	_vp.size = projection_size()
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.world_3d = get_world_3d()
	add_child(_vp)

	_cam = Camera3D.new()
	_cam.name = "MirrorReflectionCam"
	_cam.fov = 62.0
	_cam.near = 0.08
	_cam.far = 22.0
	# Sees World (Layer 1) + UVOnly (Layer 3), excludes Layer 2 (PhotoOnly) & Layer 5 (Mirror itself).
	_cam.cull_mask = 1 | 4
	_vp.add_child(_cam)

	_mat.set_shader_parameter("reflection_tex", _vp.get_texture())
	_mat.set_shader_parameter("use_live_reflection", 1.0)


func _process(_delta: float) -> void:
	if _is_headless or _vp == null or _cam == null:
		return

	var main_cam := get_viewport().get_camera_3d()
	if main_cam == null:
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return

	var mirror_pos := global_position
	var mirror_n := global_transform.basis.z.normalized()
	var to_cam := main_cam.global_position - mirror_pos
	var dist := to_cam.length()
	var side := to_cam.dot(mirror_n)

	# Cull mirror rendering whenever player is far away or behind the bathroom wall.
	if dist > max_active_distance or side <= 0.05 or not is_visible_in_tree() or not _in_view(main_cam):
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return

	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	_project_eye(main_cam.global_position)

	# Drive tension-reactive paranormal mirror haunt intensity.
	var haunt := 0.0
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and gs.case_state != null:
		var t: float = float(gs.case_state.tension)
		if bool(gs.case_state.surge_active):
			haunt = 0.92
		elif t > 55.0:
			haunt = clampf((t - 55.0) / 40.0, 0.0, 0.72)
	_mat.set_shader_parameter("haunt_intensity", haunt)

func projection_size() -> Vector2i:
	return Vector2i(roundi(resolution.y * mirror_size.aspect()), resolution.y)


func _in_view(eye: Camera3D) -> bool:
	var bounds := mesh.get_aabb()
	for plane in eye.get_frustum():
		var outside := true
		for i in 8:
			if not plane.is_point_over(to_global(bounds.get_endpoint(i))):
				outside = false
				break
		if outside:
			return false
	return true


func _project_eye(eye: Vector3) -> void:
	# The virtual eye looks through a fixed opening, independent of head rotation.
	# The near plane clips out the wall and the mirror backing behind the glass.
	var pose := global_transform.orthonormalized()
	var offset := pose.affine_inverse() * eye
	_cam.global_transform = Transform3D(Basis(-pose.basis.x,pose.basis.y,-pose.basis.z),
		pose * Vector3(offset.x,offset.y,-offset.z))
	var near_z := offset.z + .004
	var scale_factor := near_z / offset.z
	_cam.set_frustum(mirror_size.y * scale_factor,
		Vector2(offset.x,-offset.y) * scale_factor,near_z,22.)
