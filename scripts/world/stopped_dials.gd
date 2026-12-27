extends RefCounted
## The glTF hands have different rest rotations. Measure the tip in dial
## space before rotating around the pin, leaving translation and depth intact.
const CLOCKS := {
	"living_room.clock": ["vintage_grandfather_clock_01_HourHand","vintage_grandfather_clock_01_MinuteHand"],
	"bedroom.nightstand.alarm": ["houd_hand","minute_hand"],
}
const READING := [97.0,84.0]


static func set_time(slots: Dictionary) -> void:
	for id in CLOCKS:
		var slot: AssetSlot = slots[id]
		if not slot.loaded_real_asset:
			continue
		_restore_glass(slot)
		for i in 2:
			var hand := slot.find_child(CLOCKS[id][i],true,false) as MeshInstance3D
			if hand == null:
				push_error("Missing hand in " + id)
				continue
			var angle := direction(slot,hand)
			var parent_basis := slot.global_basis.inverse()*hand.get_parent_node_3d().global_basis
			var axis := (parent_basis.inverse()*Vector3.BACK).normalized()
			hand.basis = Basis(axis,angle-deg_to_rad(READING[i]))*hand.basis


static func direction(slot: Node3D, hand: MeshInstance3D) -> float:
	var orientation := slot.global_basis.inverse()*hand.global_basis
	var tip := Vector2.ZERO
	for surface in hand.mesh.get_surface_count():
		var vertices: PackedVector3Array = hand.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for vertex in vertices:
			var point := orientation*vertex
			if point.x*point.x+point.y*point.y > tip.length_squared():
				tip = Vector2(point.x,point.y)
	return atan2(tip.x,tip.y)


static func _restore_glass(slot: AssetSlot) -> void:
	# The downloaded glass maps can be opaque JPEGs. Preserve the authored
	# surface detail and override coverage only on this instance.
	for node in slot.find_children("*","MeshInstance3D",true,false):
		var part := node as MeshInstance3D
		for i in part.mesh.get_surface_count():
			var source := part.get_active_material(i) as StandardMaterial3D
			if source == null or not source.resource_name.to_lower().ends_with("_glass"):
				continue
			var glass := source.duplicate() as StandardMaterial3D
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.albedo_color = Color(.89,.93,.95,.085)
			glass.metallic = 0
			glass.metallic_specular = .14
			glass.roughness_texture = null
			glass.roughness = .39
			part.set_surface_override_material(i,glass)
