extends Node3D
## The old clinic entrance. All reliefs share one indexed surface per finish.
var _stone := SurfaceTool.new()
var _metal := SurfaceTool.new()
var _glass := SurfaceTool.new()
const INK := Color("13292c")
const COPPER := Color("c99357")
const JADE := Color("345655")
const BONE := Color("af9d7e")


func _ready() -> void:
	position = Vector3(0,0,2.33)
	for batch in [_stone,_metal,_glass]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glaze := ShaderMaterial.new()
	glaze.shader = preload("res://shaders/karasu_tile.gdshader")
	for side in [-1,1]:
		_tiles(Vector3(side*1.23,.76,.009),1.38,0,glaze)
		_tiles(Vector3(side*1.906,.76,.39),.78,-side*PI/2,glaze)
		_tiles(Vector3(side*1.906,.76,2.405),.87,-side*PI/2,glaze)
		for y in [.145,1.18,1.408]:
			_bar(_stone,Vector2(side*.54,y),Vector2(side*1.91,y),.042,.032,INK)
			_bar(_metal,Vector2(side*.54,y+.025),Vector2(side*1.91,y+.025),.007,.034,COPPER)
		for j in 4:
			var x: float = side*(.51+j*.033)
			_bar(_stone,Vector2(x,.01),Vector2(x,2.18),.035,.095-j*.014,INK if j%2==0 else JADE)
		for y in [.18,1.18,2.13]:
			_bar(_metal,Vector2(side*.485,y),Vector2(side*.64,y),.043,.102,COPPER)
		_bar(_metal,Vector2(side*.518,.22),Vector2(side*.518,2.11),.009,.098,COPPER)
	# Radial reeded transom set into the existing lintel.
	var center := Vector2(0,2.202)
	for i in 48:
		var a := PI*i/48.
		var b := PI*(i+1)/48.
		var u := Vector2(cos(a),sin(a)*.79)
		var v := Vector2(cos(b),sin(b)*.79)
		_triangle(_glass,Vector3(center.x,center.y,.023),_point(center+v*.58,.023),_point(center+u*.58,.023),Color("8fc5c0") if i%2==0 else Color("487c7c"))
		for r in [.22,.535,.586,.635]:
			_bar(_metal if r<.58 else _stone,center+u*r,center+v*r,.017 if r<.58 else .056,.06,COPPER if r<.58 else INK)
		if i%4==0:
			_bar(_metal,center,center+u*.57,.018,.064,COPPER)
	_bar(_stone,Vector2(-.66,2.19),Vector2(.66,2.19),.06,.104,INK)
	_bar(_metal,Vector2(-.68,2.22),Vector2(.68,2.22),.012,.112,COPPER)
	# Hand painted floor number, on the dry band of plaster.
	var number := Label3D.new()
	number.text = "04"
	number.font_size = 180
	number.pixel_size = .0025
	number.position = Vector3(-1.17,1.73,.008)
	number.outline_size = 0
	number.shaded = true
	number.modulate = INK
	add_child(number)
	_finish(_stone,0,.66)
	_finish(_metal,.55,.42)
	_finish(_glass,.05,.29,true)


func _tiles(pos: Vector3, span: float, yaw: float, mat: Material) -> void:
	var panel := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(span,1.3)
	panel.mesh = quad
	panel.position = pos
	panel.rotation.y = yaw
	panel.material_override = mat
	add_child(panel)


func _point(p: Vector2, depth: float) -> Vector3:
	return Vector3(p.x,p.y,depth)


func _triangle(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	batch.set_color(tint)
	batch.set_normal((c-a).cross(b-a).normalized())
	for p in [a,b,c]:
		batch.add_vertex(p)


func _bar(batch: SurfaceTool, a: Vector2, b: Vector2, width: float, z: float, tint: Color) -> void:
	var n := (b-a).normalized().orthogonal()*width*.5
	var path := [a+n,a-n,b-n,b+n]
	for i in 4:
		var p: Vector2 = path[i]
		var q: Vector2 = path[(i+1)%4]
		_triangle(batch,_point(p,z),_point(p,0),_point(q,z),tint)
		_triangle(batch,_point(q,z),_point(p,0),_point(q,0),tint)
	_triangle(batch,_point(path[0],z),_point(path[1],z),_point(path[2],z),tint)
	_triangle(batch,_point(path[0],z),_point(path[2],z),_point(path[3],z),tint)


func _finish(batch: SurfaceTool, metal: float, rough: float, lit := false) -> void:
	var material := PBRMaterialLoader.get_pbr_material("dirty_concrete",Vector2(.88,.88),Color.WHITE,.61,true,Color.WHITE,.38,true).duplicate() as StandardMaterial3D
	material.metallic_texture = null
	material.roughness_texture = null
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.metallic = metal
	material.roughness = rough
	if lit:
		material.emission_enabled = true
		material.emission = Color("395961")
	batch.index()
	var part := MeshInstance3D.new()
	part.mesh = batch.commit()
	part.material_override = material
	add_child(part)
