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
