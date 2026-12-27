extends RefCounted

const COLS := 56
const ROWS := 24

static func panel(side: int, bedroom: bool) -> MeshInstance3D:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in ROWS+1:
		var v := float(row)/ROWS
		for col in COLS+1:
			var u := float(col)/COLS
			var tie := exp(-25.0*(v-.58)*(v-.58))
			var phase := u*TAU*5.5 + .37*sin(9*u+v*4) + v*v*sin(u*15+side)
			var folds := cos(phase)+.27*cos(phase*2+.9)
			var width := .59+.14*v if bedroom else .6-.35*tie+.12*v
			var x := side*(1.03-u*width+.045*sin(v*5.3+side))
			var y := -v*(2.35 if bedroom else 2.29)+.024*v*sin(phase+.25)+.054*v*u
			var z := folds*(.055-.03*tie)+v*.04+.058*sin(v*PI*2)*u
			mesh.set_uv(Vector2(u,v))
			mesh.set_color(Color.WHITE*(.66+.27*folds))
			mesh.add_vertex(Vector3(x,y,z))
			if row*col>0:
				var i := row*(COLS+1)+col
				for offset in [-COLS-2,-COLS-1,0,-COLS-2,0,-1]:
					mesh.add_index(i+offset)
	mesh.generate_normals()
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://shaders/pleated_linen.gdshader")
	fabric.set_shader_parameter("thread",Color("cac1a4") if bedroom else Color("853a2d"))
	fabric.set_shader_parameter("sheer",.75 if bedroom else .11)
	var curtain := MeshInstance3D.new()
	curtain.mesh = mesh.commit()
	curtain.material_override = fabric
	curtain.position = Vector3(0,.85,.21)
	return curtain
