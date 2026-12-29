extends Node3D
## Fixed steel jambs sit outside the clear opening. No new collision or light.
var _poses: Array[Transform3D] = []
var _colors: Array[Color] = []
var _title := Label3D.new()
var _captions: Array[String] = []


func fit(parent: Node3D, origin: Vector3, width: float, paint: Color, tr_name: String, en_name: String) -> void:
	name = "WingPortal"
	parent.add_child(self, true)
	add_to_group("wing_portals")
	position = origin
	var steel := Color("28383b")
	var trim := Color("ccb58a")
	var half := width * .5
	for side in [-1.,1.]:
		var x: float = side * (half+.068)
		_piece(Vector3(x,1.14,.034),Vector3(.13,2.28,.068),steel)
		_piece(Vector3(x,1.14,.074),Vector3(.084,2.28,.016),paint)
		_piece(Vector3(x,.17,.086),Vector3(.125,.34,.022),steel)
		for i in 4:
			_piece(Vector3(x,.48+i*.075,.087),Vector3(.082,.027,.015),trim)
		for y in [.14,1.18,2.14]:
			_piece(Vector3(x,y,.099),Vector3(.022,.022,.014),trim)
	_piece(Vector3(0,2.46,.053),Vector3(width+.32,.36,.106),steel)
	_piece(Vector3(0,2.46,.111),Vector3(width+.26,.305,.016),paint)
	for y in [2.335,2.585]:
		_piece(Vector3(0,y,.123),Vector3(width+.21,.009,.008),trim)
	_piece(Vector3(0,2.66,.096),Vector3(width+.39,.044,.19),steel)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = BoxMesh.new()
	batch.instance_count = _poses.size()
	for i in _poses.size():
		batch.set_instance_transform(i,_poses[i])
		batch.set_instance_color(i,_colors[i])
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.roughness = .51
	skin.metallic = .26
	var shell := MultiMeshInstance3D.new()
	shell.multimesh = batch
	shell.material_override = skin
	add_child(shell)
	_title.position = Vector3(0,2.46,.132)
	_title.font_size = 84
	_title.pixel_size = .00142
	_title.outline_size = 0
	_title.modulate = Color("ffdfa8")
	add_child(_title)
	_captions = [tr_name,en_name]
	var lang := get_node("/root/I18n")
	lang.locale_changed.connect(_translate)
	_translate(lang.get_locale())


func _translate(locale: String) -> void:
	_title.text = _captions[1 if locale=="en" else 0]


func _piece(center: Vector3, size: Vector3, tint: Color) -> void:
	_poses.append(Transform3D(Basis.from_scale(size),center))
	_colors.append(tint)
