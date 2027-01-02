extends Node3D
## Both sides of a contact sheet are independently legible. A developed image
## and the technician's pencil note share the same inspection transform.
const ART := preload("res://scripts/ui/dossier_art.gd")
const ARCHIVE := {
	"clue_tut_brief":"uv","clue_tut_camera":"uv","clue_tut_uv":"uv",
	"clue_cx_hydro_scorch":"scorch","clue_cx_roof_antenna":"antenna",
	"clue_cx_salt_threshold":"threshold","clue_burnt_clipping":"news",
	"clue_k2_quarantine_line":"threshold","clue_salt_line":"threshold"
}
var heading: Label3D
var reverse: Label3D
var serial: Label3D


func _plane(at: Vector3, extent: Vector2, tint: Color, image: Texture2D = null, back := false) -> void:
	var panel := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = extent
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = image
	mat.roughness = .89
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	panel.mesh = mesh
	panel.position = at
	if back:
		panel.rotation.y = PI
	add_child(panel)


func _label(y: float, height: int, back := false) -> Label3D:
	var line := Label3D.new()
	line.font = preload("res://assets/fonts/LiberationMono-Bold.ttf")
	line.font_size = height
	line.pixel_size = .0008
	line.position = Vector3(0,y,-.002 if back else .002)
	line.outline_size = 0
	line.modulate = Color("38322a") if back else Color("682f23")
	line.double_sided = false
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.width = 450.
	if back:
		line.rotation.y = PI
	add_child(line)
	return line


func mount(id: String, case_id: String) -> void:
	var image: Texture2D = ART.texture(case_id)
	if ARCHIVE.has(id):
		image = load("res://assets/films/"+str(ARCHIVE[id])+".webp")
	_plane(Vector3.ZERO,Vector2(.42,.54),Color("d2bf96"))
	_plane(Vector3(0,0,-.0006),Vector2(.42,.54),Color("bead8b"),null,true)
	_plane(Vector3(0,.03,.0008),Vector2(.38,.276),Color("f9eada"),image)
	_plane(Vector3(0,.184,.0008),Vector2(.38,.004),Color("783629"))
	_plane(Vector3(0,-.13,.0008),Vector2(.38,.002),Color("783629"))
	for n in 10:
		_plane(Vector3(0,.172-.042*n,-.001),Vector2(.378,.0013),Color("8d8871"),null,true)
	heading = _label(.219,22)
	serial = _label(-.19,25)
	reverse = _label(.0,23,true)
