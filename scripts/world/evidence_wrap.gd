@tool
extends Node3D
## Two overlapping linen flaps. Baked once, unfolded in the vertex shader.
const ROWS := 28
const COLS := 24
var fabric: ShaderMaterial


func _ready() -> void:
	fabric = ShaderMaterial.new()
	fabric.shader = preload("res://shaders/parcel_linen.gdshader")
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for panel: int in [-1,0,1]:
		var start := (panel+1)*(ROWS+1)*(COLS+1)
		for j in ROWS+1:
			var v := float(j)/ROWS
			for i in COLS+1:
				var u := float(i)/COLS
				var x := lerpf(-.18,.18,u) if panel == 0 else panel*.18
				strip.set_uv(Vector2(u,v))
				strip.set_uv2(Vector2(panel,0))
				strip.set_normal(Vector3.UP)
				strip.add_vertex(Vector3(x,.004,lerpf(-.18,.205,v)))
				if i*j == 0:
					continue
				var end := start+j*(COLS+1)+i
				for k in [-COLS-2,-COLS-1,0,-COLS-2,0,-1]:
					strip.add_index(end+k)
	var cloth := MeshInstance3D.new()
	cloth.name = "Linen"
	cloth.mesh = strip.commit()
	cloth.custom_aabb = AABB(Vector3(-.47,0,-.22),Vector3(.94,.37,.46))
	cloth.material_override = fabric
	add_child(cloth)


func set_travel(fraction: float) -> void:
	fabric.set_shader_parameter("unfold",smoothstep(.25,1.,fraction))
