extends RefCounted
## Use the same artifacts and markings in the scene and the rotating viewer.

static func label(parent: Node3D, pos: Vector3, words: String, size: float, color: Color, back := false) -> Label3D:
	var plate := Label3D.new()
	plate.text = words
	plate.position = pos
	plate.pixel_size = size
	plate.font_size = 48
	plate.modulate = color
	plate.outline_size = 0
	if back:
		plate.rotation.y = PI
	parent.add_child(plate)
	return plate


static func badge() -> Node3D:
	var item := preload("res://assets/original/relay_pass.glb").instantiate() as Node3D
	label(item,Vector3(0,.051,.004),"B Ü R O",.00018,Color("ffe5aa"))
	label(item,Vector3(0,.01,.004),"N. ARSLAN\n\nDENETİM\n09   /   R",.00026,Color("191817"))
	label(item,Vector3(0,0,-.005),"KARASU\n•\nPERSONEL\n\nB – 17",.000225,Color("dbcc9c"),true)
	return item


static func mark_coil(parent: Node3D) -> void:
	label(parent,Vector3(0,1.816,.06),"KS – 78   /   02",.00113,Color("f4df9e"))


static func mount_preview(pivot: Node3D, id: String) -> void:
	if id=="clue_k3_burned_badge":
		var pass_card := badge()
		pass_card.scale = Vector3.ONE*2.65
		pivot.add_child(pass_card)
	else:
		var receiver := preload("res://assets/original/relay_resonator.glb").instantiate() as Node3D
		mark_coil(receiver)
		receiver.scale = Vector3.ONE*.22
		receiver.position.y = -.205
		pivot.add_child(receiver)
