extends RefCounted
## Extract the front pane of the locked ornate_mirror_01 without editing the shared mesh.
const PANE_Z := .007418


static func fit(slot: AssetSlot, mirror: LiveMirror) -> bool:
	if not slot.loaded_real_asset:
		return false
	for node in slot.find_children("*","MeshInstance3D",true,false):
		if node == mirror or node.mesh == null or node.mesh.get_surface_count() != 1:
			continue
		var body := node as MeshInstance3D
		var arrays := body.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		var glass := PackedVector3Array()
		var local := mirror.get_parent_node_3d().global_transform.affine_inverse() * body.global_transform
		for i in range(0,indices.size(),3):
			var a := vertices[indices[i]]
			var b := vertices[indices[i+1]]
			var c := vertices[indices[i+2]]
			if maxf(absf(a.z-PANE_Z), maxf(absf(b.z-PANE_Z),absf(c.z-PANE_Z))) < .00003:
				glass.append(local*a)
				glass.append(local*b)
				glass.append(local*c)
			else:
				kept.append(indices[i])
				kept.append(indices[i+1])
				kept.append(indices[i+2])
		if glass.size() != 240:
			continue
		var bounds := AABB(glass[0],Vector3.ZERO)
		for v in glass:
			bounds = bounds.expand(v)
		if absf(bounds.size.x-.415) > .002 or absf(bounds.size.y-.663) > .002:
			continue
		var frame := ArrayMesh.new()
		arrays[Mesh.ARRAY_INDEX] = kept
		frame.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		frame.surface_set_material(0,body.get_active_material(0))
		body.mesh = frame
		var pane := SurfaceTool.new()
		pane.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in glass:
			var t := v - bounds.position
			pane.set_uv(Vector2(t.x/bounds.size.x,1.-t.y/bounds.size.y))
			pane.set_normal(Vector3.BACK)
			pane.add_vertex(v-bounds.get_center())
		mirror.position = bounds.get_center()
		mirror.mirror_size = Vector2(bounds.size.x,bounds.size.y)
		mirror.mesh = pane.commit()
		return true
	return false
