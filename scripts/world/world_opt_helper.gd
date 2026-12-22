class_name WorldOptHelper
extends RefCounted

## Shared optimization helpers for all Cold Signal 3D maps:
## - Adds lightweight `OccluderInstance3D` (`BoxOccluder3D`) panels inside solid walls
##   so rooms behind walls are GPU-occluded cleanly (massive FPS win in 16-room Complex).
## - Ensures a `DynamicShadowManager` node is attached to every world root.
## - Tags floor meshes with acoustic surface metadata (`carpet`, `wood`, `tile`, `concrete`, `metal`).


static func add_wall_occluder(parent: Node3D, center: Vector3, size: Vector3, occluder_name: String = "WallOccluder") -> OccluderInstance3D:
	# Skip tiny trim pieces; occluders pay off most on wall segments >= 1.2m wide.
	if maxf(size.x, size.z) < 1.0 or size.y < 1.2:
		return null
	var occ := OccluderInstance3D.new()
	occ.name = occluder_name
	var box := BoxOccluder3D.new()
	# Slightly inset to avoid accidental z-fighting/over-occlusion at wall seams.
	box.size = Vector3(maxf(0.08, size.x - 0.04), maxf(0.5, size.y - 0.06), maxf(0.08, size.z - 0.04))
	occ.occluder = box
	occ.position = center
	parent.add_child(occ)
	return occ


static func ensure_shadow_manager(world_root: Node3D, max_shadows: int = 4) -> DynamicShadowManager:
	var existing := world_root.get_node_or_null("DynamicShadowManager")
	if existing is DynamicShadowManager:
		(existing as DynamicShadowManager).max_active_shadow_lights = max_shadows
		return existing as DynamicShadowManager
	var mgr := DynamicShadowManager.new()
	mgr.name = "DynamicShadowManager"
	mgr.max_active_shadow_lights = max_shadows
	world_root.add_child(mgr)
	return mgr


static func tag_surface(body: Node, surface_type: String) -> void:
	if body != null:
		body.set_meta("surface_type", surface_type)


static func detect_surface_from_texture(tex_id: String) -> String:
	var low := tex_id.to_lower()
	if "carpet" in low:
		return "carpet"
	if "wood" in low or "parquet" in low:
		return "wood"
	if "tile" in low:
		return "tile"
	if "metal" in low:
		return "metal"
	return "concrete"
