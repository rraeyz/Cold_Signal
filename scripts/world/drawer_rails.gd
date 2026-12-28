extends RefCounted
## Slot-local geometry keeps the front, bottom and evidence on one moving rail.
static func install(_commode: AssetSlot, ids: Array, interactables: Dictionary, evidence_row: int, mount: Callable) -> void:
	var shell := StaticBody3D.new()
	shell.name = "CabinetShell"
	_commode.add_child(shell)
	var bounds := AABB(Vector3(-0.525, 0, -0.26), _commode.expected_size_m)
	if _commode.loaded_real_asset:
		bounds = AssetSlot.model_bounds(_commode._content_root)
	var mid := bounds.get_center()
	var size := bounds.size
	for side in [-1, 1]:
		_box_shape(shell, mid + Vector3(side * (size.x * 0.5 - 0.02), 0, 0), Vector3(0.04, size.y, size.z))
	_box_shape(shell, Vector3(mid.x, mid.y, bounds.position.z + 0.01), Vector3(size.x, size.y, 0.02))
	_box_shape(shell, Vector3(mid.x, 0.07, mid.z), Vector3(size.x, 0.14, size.z))
	_box_shape(shell, Vector3(mid.x, bounds.end.y - 0.02, mid.z), Vector3(size.x, 0.04, size.z))
	for i in range(3):
		var rail := Node3D.new()
		rail.name = "Rail_%s" % ids[i]
		_commode.add_child(rail)
		var parts := _commode.find_children("GothicCommode_01_door0%d" % (i + 1), "MeshInstance3D", true, false)
		var box := AABB(Vector3(-0.44, 0.62 - 0.23 * i, -0.23), Vector3(0.88, 0.19, 0.48))
		if parts.size() == 1:
			var part := parts[0] as MeshInstance3D
			part.reparent(rail, true)
			box = part.transform * part.get_aabb()
		else:
			if _commode.loaded_real_asset:
				push_error("Unexpected commode part count: %d for %s" % [parts.size(), ids[i]])
				return
			var wood := PBRMaterialLoader.get_pbr_material("old_wood_floor")
			_add_trim_box(rail, Vector3(0, box.get_center().y, box.end.z - 0.012), Vector3(0.88, 0.19, 0.024), wood)
			_add_trim_box(rail, Vector3(0, box.position.y + 0.025, 0), Vector3(0.88, 0.014, 0.44), wood)
		var drawer := Interactable.new()
		drawer.kind = "drawer"
		drawer.target_id = ids[i]
		drawer.name = ids[i]
		drawer.slide_offset = Vector3.BACK * box.size.z * 0.68
		rail.add_child(drawer)
		drawer.collision_layer = 3
		var front := box.get_center()
		front.z = box.end.z - 0.028
		var face := _box_shape(drawer, front, Vector3(box.size.x, box.size.y, 0.056))
		_box_shape(drawer, box.get_center() - Vector3.UP * (box.size.y * 0.5 - 0.014), Vector3(box.size.x, 0.028, box.size.z))
		drawer.guard_motion(face, [shell.get_rid()])
		drawer.bind_pivot(rail)
		interactables[drawer.target_id] = drawer
		if i == evidence_row:
			mount.call(rail, drawer, box)


static func _box_shape(body: StaticBody3D, center: Vector3, size: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = center
	body.add_child(cs)
	return cs


static func _add_trim_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)


static func gate(progress: float, target: Interactable) -> void:
	if progress >= 0.65:
		target.collision_layer = 2
	elif progress < 0.55:
		target.collision_layer = 0
