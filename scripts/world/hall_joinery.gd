extends Node3D
## Local to the hall. Group the relief by finish instead of a node per batten.
var batches := {}
var paper := ShaderMaterial.new()
var walnut := PBRMaterialLoader.get_pbr_material("old_wood_floor", Vector2(.61,.61),
	Color("483028"), .64, true, Color("9c7663"), .54, true)
var lacquer := PBRMaterialLoader.get_pbr_material("wood_floor_worn", Vector2(.58,.58),
	Color("193733"), .62, true, Color("496d62"), .36, true)
var brass := StandardMaterial3D.new()


func _ready() -> void:
	var plaster := PBRMaterialLoader.get_pbr_material("cracked_concrete_wall")
	paper.shader = preload("res://shaders/hall_paper.gdshader")
	if plaster.albedo_texture:
		paper.set_shader_parameter("plaster",plaster.albedo_texture)
		paper.set_shader_parameter("relief",plaster.normal_texture)
		paper.set_shader_parameter("wear",plaster.roughness_texture)
	brass.albedo_color = Color("a37943")
	brass.roughness = .46
	brass.metallic = .51
	_layout()
	for material: Material in batches:
		var transforms: Array = batches[material]
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = BoxMesh.new()
		instances.instance_count = transforms.size()
		for i in transforms.size():
			instances.set_instance_transform(i, transforms[i])
		var part := MultiMeshInstance3D.new()
		part.multimesh = instances
		part.material_override = material
		add_child(part)
	batches.clear()


func _layout() -> void:
	# Stop at the four jambs, leaving the breaker face and the salt undisturbed.
	for side in [-1,1]:
		var x: float = 1.167*side
		var center := -1. if side < 0 else 0.
		_run(Vector3(x,0,-2.17),Vector3(x,0,center-.49))
		_run(Vector3(x,0,center+.49),Vector3(x,0,2.17))
		for z in [-2.167,2.167]:
			_run(Vector3(side*.49,0,z),Vector3(side*1.17,0,z))
		_box(Vector3(side*1.135,2.67,0),Vector3(.075,.11,4.34),walnut)
		_box(Vector3(side*1.098,2.63,0),Vector3(.012,.011,4.34),brass)
	for z in [-1.,.8]:
		_arch(z)


func _box(at: Vector3, size: Vector3, mat: Material, angle := 0.) -> void:
	var pose := Transform3D(Basis(Vector3.BACK,angle) * Basis.from_scale(size),at)
	batches.get_or_add(mat,[]).append(pose)


func _run(a: Vector3, b: Vector3) -> void:
	var span := a.distance_to(b)
	var count := maxi(1,roundi(span/.44))
	var side := (b-a).abs().normalized()
	var depth := Vector3(side.z,0,side.x)
	var mid := (a+b)*.5
	# Paper just the inward face. The shared wall still receives the other room's finish.
	var panel := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(span,1.79)
	panel.mesh = sheet
	panel.material_override = paper
	panel.position = mid + Vector3.UP*1.82
	panel.rotation.y = -signf(mid.x)*PI/2 if side.z > 0. else (PI if mid.z>0. else 0.)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panel)
	_box(mid+Vector3.UP*.52,side*span+depth*.016+Vector3.UP*.82,lacquer)
	for h in [.165,.854,.93]:
		_box(mid+Vector3.UP*h,side*span+depth*.047+Vector3.UP*.045,walnut)
	_box(mid+Vector3.UP*.90,side*span+depth*.038+Vector3.UP*.009,brass)
	for i in count+1:
		var edge := a.lerp(b,float(i)/count)
		_box(edge+Vector3.UP*.51,side*.033+depth*.039+Vector3.UP*.65,walnut)
		if i == count:
			break
		var center := a.lerp(b,(i+.5)/count)
		_box(center+Vector3.UP*.51,side*(span/count-.095)+depth*.026+Vector3.UP*.568,lacquer)


func _arch(z: float) -> void:
	# Segmented curved ribs resting on the original ceiling timbers.
	for side in [-1,1]:
		for i in 16:
			var angle := (i+.5)*PI/32.
			var pos := Vector3(side*(.596+.525*cos(angle)),2.1+.525*sin(angle),z)
			_box(pos,Vector3(.065,.056,.116),walnut,side*angle)
			_box(pos+Vector3.BACK*.06,Vector3(.013,.055,.007),brass,side*angle)
		_box(Vector3(side*1.115,2.098,z),Vector3(.105,.063,.165),walnut)
		_box(Vector3(side*1.115,2.114,z),Vector3(.113,.012,.174),brass)
