extends RefCounted
## Isolate the connected curved glass island of the locked Television_01.
## Keep every casing triangle and the original material. Never edit the cache.
const CENTER := Vector3(-.065,.26,.192)


static func install(slot: AssetSlot) -> ShaderMaterial:
	if not slot.loaded_real_asset:
		return null
	var body := slot.find_child("Television_01",true,false) as MeshInstance3D
	if not body:
		for mesh in slot.find_children("*","MeshInstance3D",true,false):
			body = mesh
			break
	if not body or body.mesh.get_surface_count() != 1:
		return null
	var arrays := body.mesh.surface_get_arrays(0)
	var coords: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var triangles: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var seed := -1
	var distance := .075
	var neighbors := {}
	for i in coords.size():
		var d := coords[i].distance_to(CENTER)
		if d < distance:
			distance = d
			seed = i
	if seed < 0:
		return null
	for t in range(0,triangles.size(),3):
		for offset in 3:
			var a := triangles[t+offset]
			neighbors.get_or_add(a,[]).append(triangles[t+(offset+1)%3])
	var stack := [seed]
	var island := {}
	var bounds := AABB(coords[seed],Vector3.ZERO)
	while not stack.is_empty():
		var i: int = stack.pop_back()
		if island.has(i):
			continue
		island[i] = island.size()
		bounds = bounds.expand(coords[i])
		stack.append_array(neighbors.get(i,[]))
	if not bounds.size.is_equal_approx(bounds.size.clamp(Vector3(.37,.27,.018),Vector3(.4,.30,.03))):
		return null
	var casing := PackedInt32Array()
	var panel := PackedInt32Array()
	for i in triangles:
		if island.has(i):
			panel.append(island[i])
		else:
			casing.append(i)
	var result := ArrayMesh.new()
	arrays[Mesh.ARRAY_INDEX] = casing
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	result.surface_set_material(0,body.get_active_material(0))
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in island:
		var uv := (coords[i]-bounds.position)/bounds.size
		glass.set_uv(Vector2(uv.x,1.-uv.y))
		glass.set_normal(arrays[Mesh.ARRAY_NORMAL][i])
		glass.add_vertex(coords[i])
	for i in panel:
		glass.add_index(i)
	var crt := ShaderMaterial.new()
	crt.shader = preload("res://shaders/crt_static.gdshader")
	crt.set_shader_parameter("static_power",0.)
	glass.set_material(crt)
	glass.commit(result)
	body.mesh = result
	return crt
