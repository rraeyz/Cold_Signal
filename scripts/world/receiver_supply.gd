class_name ReceiverSupply
extends Node3D
## Desk-mounted mains block. Dimensions in metres, local Y points out of the socket.

var plug := Node3D.new()
var lead := MeshInstance3D.new()
var lamp := StandardMaterial3D.new()
var rubber := StandardMaterial3D.new()
var _movement: Tween
var _connected := true


func _material(color: Color, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = .44
	mat.metallic = metal
	return mat


func _part(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.position = at
	instance.mesh = mesh
	instance.material_override = mat
	instance.visibility_range_end = 6.0
	parent.add_child(instance)
	return instance


func _disc(parent: Node3D, at: Vector3, radius: float, height: float, mat: StandardMaterial3D) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 24
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return _part(parent, mesh, at, mat)


func _block(parent: Node3D, at: Vector3, extent: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = extent
	return _part(parent, box, at, mat)


func _ready() -> void:
	var ivory := _material(Color("ab9574"))
	var brass := _material(Color("b78f51"), .8)
	rubber = _material(Color("211f20"))
	lamp = _material(Color("6a2b17"))
	lamp.emission = Color("ff792a")
	lamp.emission_energy_multiplier = 2.4
	_block(self, Vector3(0,.016,0),Vector3(.155,.032,.084),ivory)
	_block(self, Vector3(0,.01,0),Vector3(.156,.002,.085),rubber)
	_disc(self, Vector3(.05,.033,0),.007,.004,lamp)
	_disc(self, Vector3(0,.033,0),.032,.004,rubber)
	_disc(self, Vector3(0,.035,0),.029,.003,ivory)
	plug.name = "Plug"
	add_child(plug)
	for side in [-1,1]:
		_disc(self,Vector3(.0095*side,.037,0),.0035,.001,rubber)
		_disc(plug,Vector3(.0095*side,-.009,0),.0024,.018,brass)
	_disc(plug,Vector3(0,.014,0),.024,.028,rubber)
	for i in 3:
		_disc(plug,Vector3(0,.012+i*.005,0),.025,.002,rubber)
	_disc(plug,Vector3(0,.032,0),.009,.009,rubber)
	lead.material_override = rubber
	lead.visibility_range_end = 6.0
	add_child(lead)
	_pose(0.0)


func sync(connected: bool, power: bool, immediate := false) -> void:
	lamp.emission_enabled = power
	if _connected == connected and not immediate:
		return
	_connected = connected
	if _movement:
		_movement.kill()
	var target := 0.0 if connected else 1.0
	if immediate:
		_pose(target)
	else:
		_movement = create_tween()
		_movement.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_movement.tween_method(_pose, _travel, target, .46)


var _travel := 0.0


func _pose(t: float) -> void:
	_travel = t
	var slide := smoothstep(.25, .85, t)
	plug.position = Vector3(-.098*slide,.038 + .084*sin(t*PI) - .014*slide,.091*slide)
	plug.rotation.x = -slide * PI * .5
	var tip := plug.transform * Vector3(0,.036,0)
	var curve := Curve3D.new()
	curve.add_point(tip,Vector3.ZERO,plug.basis.y*.055)
	curve.add_point(Vector3(-.110,.01,-.027),Vector3(0,0,.06),Vector3(0,0,-.055))
	curve.add_point(Vector3(-.095,.015,-.145),Vector3(-.027,0,.025))
	# One continuous cable mesh with a parallel-transported cross section.
	var tube := ImmediateMesh.new()
	tube.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var axis := Vector3.RIGHT
	var previous := PackedVector3Array()
	var normals := PackedVector3Array()
	for i in 25:
		var offset := curve.get_baked_length() * i / 24.0
		var center := curve.sample_baked(offset)
		var tangent := (curve.sample_baked(offset+.001) - curve.sample_baked(offset-.001)).normalized()
		axis = axis.slide(tangent).normalized()
		var ring := PackedVector3Array()
		var dirs := PackedVector3Array()
		for j in 9:
			var n := axis.rotated(tangent,TAU*j/8.0)
			ring.append(center+n*.0035)
			dirs.append(n)
			if i > 0 and j > 0:
				for k in [0,2,1,1,2,3]:
					var a: int = j - 1 + k % 2
					tube.surface_set_normal(normals[a] if k < 2 else dirs[a])
					tube.surface_add_vertex(previous[a] if k < 2 else ring[a])
		previous = ring
		normals = dirs
	tube.surface_end()
	lead.mesh = tube
