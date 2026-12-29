extends RefCounted
## Keep world visibility (bit 0) independent from the six local light receivers.
## UV, mirror and photograph-only meshes retain their original camera masks.
const BITS := {"landing":32,"hallway":64,"study":128,"bathroom":256,"living_room":512,"bedroom":1024}


static func bind(apt: Node3D, root: Node3D, rooms: Dictionary) -> void:
	var interiors := root.get_node("Rooms")
	var inv := apt.global_transform.affine_inverse()
	for mesh: GeometryInstance3D in root.find_children("*","GeometryInstance3D",true,false):
		if mesh.layers != 1 or not (mesh is MeshInstance3D or mesh is MultiMeshInstance3D):
			continue
		var mask := 0
		var ancestor: Node = mesh
		while ancestor != root:
			if ancestor.get_parent() == interiors:
				mask = BITS.get(String(ancestor.name),0)
				break
			if ancestor.has_meta("portal_id"):
				for room: RoomDefinition in rooms.values():
					if room.doors.has(ancestor.get_meta("portal_id")):
						mask |= BITS[room.room_id]
				break
			ancestor = ancestor.get_parent()
		if mask == 0:
			# Architecture outside the room scenes may bound two or more rooms.
			var bounds: AABB = (inv*mesh.global_transform)*mesh.get_aabb()
			var rect := Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
			for room: RoomDefinition in rooms.values():
				if room.footprint.intersects(rect,true):
					mask |= BITS[room.room_id]
		mesh.layers |= mask
	for lamp: Light3D in root.find_children("*","Light3D",true,false):
		if lamp is DirectionalLight3D:
			continue
		var source := str(lamp.get_meta("source_room",apt.get_room_id_at(lamp.global_position)))
		if not BITS.has(source):
			continue
		lamp.set_meta("source_room",source)
		lamp.set_meta("local_receivers",BITS[source])
		lamp.set_meta("original_receivers",lamp.light_cull_mask)
		lamp.light_cull_mask = lamp.get_meta("original_receivers") if lamp.shadow_enabled else BITS[source]


# Partition the two procedural Karasu buildings. Local receivers are additive
# to layer 1. In particular, a film-only figure must never acquire these bits.
static func bind_building(world: Node3D, root: Node3D, zones: Dictionary, links: Dictionary) -> void:
	var bits := {}
	for room in zones:
		bits[room] = 1 << (5+bits.size())
	var inv := world.global_transform.affine_inverse()
	for mesh: GeometryInstance3D in root.find_children("*","GeometryInstance3D",true,false):
		if mesh.layers != 1 or not (mesh is MeshInstance3D or mesh is MultiMeshInstance3D):
			continue
		var mask := 0
		var owner_node: Node = mesh
		while owner_node != root:
			if owner_node is Interactable and links.has(owner_node.target_id):
				for room in links[owner_node.target_id]:
					mask |= bits[room]
				break
			owner_node = owner_node.get_parent()
		if not mask:
			var bounds: AABB = (inv*mesh.global_transform)*mesh.get_aabb()
			var rect := Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)
			for room in zones:
				# A floor stopping precisely at a partition isn't in the next room.
				var zone: Rect2 = zones[room]
				if zone.grow(-.006).intersects(rect):
					mask |= bits[room]
			if not mask:
				# Exterior frames and the aerial belong to the adjacent interior.
				mask = bits[world.get_room_id_at(bounds.get_center())]
		mesh.layers |= mask
	for lamp: Light3D in root.find_children("*","Light3D",true,false):
		if lamp is DirectionalLight3D:
			continue
		var room: String = world.get_room_id_at(world.to_local(lamp.global_position))
		lamp.set_meta("source_room",room)
		lamp.set_meta("local_receivers",bits[room])
		lamp.set_meta("original_receivers",lamp.light_cull_mask)
		if not lamp.shadow_enabled:
			lamp.light_cull_mask = bits[room]
	var manager := WorldOptHelper.ensure_shadow_manager(root,3)
	manager.priority_at = _building_priority.bind(world,links)


static func _building_priority(viewer: Vector3, lamp: Light3D, world: Node3D, links: Dictionary) -> int:
	var current: String = world.get_room_id_at(world.to_local(viewer))
	var source: String = lamp.get_meta("source_room","")
	if current==source:
		return 0
	for id in links:
		if current in links[id] and source in links[id] and world.interactables[id].travel>.25:
			return 1
	return 2
