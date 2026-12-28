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
		_set_reading(slot,CLOCKS[id])


static func _set_reading(slot: AssetSlot,hands: Array) -> void:
	_restore_glass(slot)
	for i in 2:
		var hand := slot.find_child(hands[i],true,false) as MeshInstance3D
		if hand == null:
			push_error("Missing hand in " + slot.asset_id)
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

# The fire warped the top bell and the bow. The face and the glass remain intact.
static func ward_clock(slot: AssetSlot) -> void:
	if not slot.loaded_real_asset:
		return
	_set_reading(slot,CLOCKS["bedroom.nightstand.alarm"])
	var body := slot.find_child("alarm_clock_01",true,false) as MeshInstance3D
	if body == null:
		return
	var local := slot.global_transform.affine_inverse()*body.global_transform
	var inverse := local.affine_inverse()
	var warped := ArrayMesh.new()
	for i in body.mesh.get_surface_count():
		var arrays := body.mesh.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors := PackedColorArray()
		for j in points.size():
			var p := local*points[j]
			var heat := smoothstep(.11,.168,p.y)*smoothstep(-.05,.036,p.x)
			p.y -= .022*heat
			p.x += .011*heat
			p.z -= .018*heat
			points[j] = inverse*p
			colors.append(Color.WHITE.lerp(Color(.21,.105,.055),heat))
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_COLOR] = colors
		warped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var material := body.get_active_material(i).duplicate() as StandardMaterial3D
		material.vertex_color_use_as_albedo = true
		warped.surface_set_material(i,material)
	body.mesh = warped
