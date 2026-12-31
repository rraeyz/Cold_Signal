extends "res://scripts/world/field_fittings.gd"
## Visible glass is just inside the masonry. The original wall keeps its
## collision, acoustic isolation and room membership.
const HOUSE := preload("res://assets/films/house.webp")
const COURT := preload("res://assets/films/before.webp")
const TOWER := preload("res://assets/dossiers/case_03_relay.webp")
const WIRE := preload("res://assets/films/antenna.webp")
const BURNT := preload("res://assets/films/news.webp")
const THRESHOLD := preload("res://assets/films/threshold.webp")
const SCORCH := preload("res://assets/films/scorch.webp")
const UV_PHOTO := preload("res://assets/films/uv.webp")


func build(site: String, world: Node3D) -> void:
	match site:
		"complex":
			_glass(Vector3(-12,0,.111),0,HOUSE,1.06,true)
			_glass(Vector3(-14.887,0,-3.19),90,COURT,.8,true)
			_glass(Vector3(-5.47,0,-6.884),0,HOUSE,1.16,true)
			_glass(Vector3(14.886,0,6.94),-90,TOWER,.91)
			_glass(Vector3(11.83,0,-12.887),0,TOWER,1.43)
			_glass(Vector3(4.98,0,1.115),0,COURT,1.13)
			_glass(Vector3(-12.44,0,-12.887),0,BURNT,1.)
			_notice(Vector3(4.91,1.82,4.889),180,"04   /   14 XI 1978",BURNT,SCORCH,.85)
			_notice(Vector3(-11.86,1.82,-.115),180,"KAYA   /   4B",HOUSE,THRESHOLD,.91)
			_notice(Vector3(-4.4,1.74,12.88),180,"KS–78   /   09",WIRE,TOWER,1.)
			_notice(Vector3(-8.55,1.76,5.12),0,"B–17   /   03.14",COURT,WIRE,1.)
			_notice(Vector3(12.68,1.77,16.53),-90,"09   /   04",BURNT,WIRE,.84)
			_rack(Vector3(9.88,1.32,-4.88),0)
			_rack(Vector3(13.91,1.32,-8.88),0)
			_rack(Vector3(10.02,1.32,-8.88),0)
			_rack(Vector3(-14.88,1.42,6.65),90)
			_rack(Vector3(13.88,1.36,.117),0)
		"training":
			_glass(Vector3(-.976,0,2.381),180,HOUSE,.9)
			_notice(Vector3(2.22,1.65,-2.392),0,"01   /   365 nm",UV_PHOTO,THRESHOLD,.81)
			_notice(Vector3(3.389,1.65,-4.94),-90,"02   /   4B",HOUSE,THRESHOLD,.59)
			_notice(Vector3(-1.136,1.55,3.62),90,"03   /   IV",THRESHOLD,UV_PHOTO,.64)
		"ward":
			_glass(Vector3(7.089,0,6.55),-90,COURT,.91)
			_notice(Vector3(2.213,1.53,6.44),90,"B4   /   04.10",COURT,BURNT,.89)
			_notice(Vector3(-1.388,1.65,.89),90,"B4   /   1978",BURNT,SCORCH,.61)
			_notice(Vector3(2.137,1.77,-4.76),-90,"14 XI   /   04",COURT,SCORCH,.82)
			_notice(Vector3(2.54,1.76,-2.137),0,"04   /   03.14",BURNT,COURT,.65)
		"relay":
			_rack(Vector3(-2.19,1.42,-5.82),90,.78)
			_rack(Vector3(1.79,1.49,-3.18),-90,.81)
			_rack(Vector3(1.77,1.41,1.94),90,.75)
			_rack(Vector3(2.088,1.43,-12.73),-90,1.)
			_notice(Vector3(-4.28,1.86,2.19),90,"09   /   B–17",WIRE,TOWER,.81)
			_notice(Vector3(5.889,1.78,-4.67),-90,"KS–78   /   B–17",TOWER,WIRE,.78)
	_ground(world)


func _window_light(frame: Node3D, tint: String, strength: float) -> void:
	_lamp(frame.transform*Vector3(0,1.92,.93),tint,4.82)
	var bulb := get_child(-1) as OmniLight3D
	bulb.light_energy = strength
	bulb.omni_attenuation = 1.09


func _glass(pos: Vector3, yaw: float, photo: Texture2D, width: float, drapes := false) -> void:
	var frame := _mount(pos,yaw)
	frame.scale.x = width
	frame.add_child(preload("res://assets/original/fanlight.glb").instantiate())
	var glass := _panel(frame,Vector2(2.39,1.90),Color.WHITE,.017)
	glass.position.y = 1.725
	var rain := ShaderMaterial.new()
	rain.shader = preload("res://shaders/courtyard.gdshader")
	rain.set_shader_parameter("view_photo",photo)
	rain.set_shader_parameter("strength",2.12 if photo==HOUSE or photo==TOWER else .62)
	rain.set_shader_parameter("wash",Color("abcaff") if photo==HOUSE or photo==TOWER else Color("629ac2"))
	glass.material_override = rain
	if drapes:
		for side in [-1,1]:
			var fabric := preload("res://scripts/world/window_textiles.gd").panel(side,false)
			fabric.position = Vector3(side*.29,1.81,.259)
			fabric.scale.y = 1.08
			frame.add_child(fabric)
	_window_light(frame,"8cc5fc",1.83)
	var throw_length := 2.17 if drapes else 1.86
	var pool := _panel(frame,Vector2(3.14,throw_length),Color.WHITE,0.)
	pool.position = Vector3(0,.011,.19+throw_length*.5)
	pool.rotation.x = -PI*.5
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spill := ShaderMaterial.new()
	spill.shader = preload("res://shaders/window_spill.gdshader")
	spill.set_shader_parameter("grain",preload("res://assets/original/hydro_noise.png"))
	pool.material_override = spill


func _rack(pos: Vector3, yaw: float, size := 1.) -> void:
	var cabinet := _mount(pos,yaw)
	cabinet.scale = Vector3.ONE*size
	cabinet.add_child(preload("res://assets/original/patchbay.glb").instantiate())
	for i in 2:
		var face := _panel(cabinet,Vector2(.547,.208),Color.WHITE,.112)
		face.position += Vector3(.12,.79-i*.315,0)
		var scope := ShaderMaterial.new()
		scope.shader = preload("res://shaders/line_monitor.gdshader")
		scope.set_shader_parameter("channel",float(i))
		face.material_override = scope
	_lamp(pos+cabinet.basis.z*.58+Vector3.UP*.48,"7bedd4",2.21)


func _notice(pos: Vector3, yaw: float, code: String, a: Texture2D, b: Texture2D, size: float) -> void:
	var frame := _mount(pos,yaw)
	frame.scale = Vector3.ONE*size
	frame.add_child(preload("res://assets/original/bulletin.glb").instantiate())
	var header := _label(frame,code,.093)
	header.position = Vector3(0,.484,.078)
	for i in 2:
		var printout := Node3D.new()
		frame.add_child(printout)
		printout.position = Vector3(-.44+.87*i,.085,.076)
		printout.rotation.z = -.055 if i else .073
		_panel(printout,Vector2(.811,.523),Color("efd8ae"),0.)
		var pic := _panel(printout,Vector2(.764,.426),Color.WHITE,.004)
		pic.position.y = .018
		var mat := pic.material_override as StandardMaterial3D
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("d9bea3")
		mat.albedo_texture = a if i==0 else b
		mat.emission_enabled = true
		mat.emission_texture = mat.albedo_texture
		mat.emission = Color("594632")
		var strip := _panel(printout,Vector2(.158,.057),Color("c3a470"),.008)
		strip.position.y = .251
		strip.rotation.z = -.09
	for j in 9:
		var ticket := _panel(frame,Vector2(.183,.255),Color("d5bb8e") if j!=4 else Color("a54227"),.08)
		ticket.position += Vector3((j-4)*.208,-.407+.018*sin(j*8.),0.)
		ticket.rotation.z = .078*sin(j*13.)
		var serial := _label(ticket,"%02d"%[j+1],.052)
		serial.position.y = .046
		for k in 4:
			_panel(ticket,Vector2(.133-k*.011,.009),Color("584635"),.004).position.y = -.018-.022*k
	_lamp(pos+frame.basis.z*.51+frame.basis.y*.39,"ffca7a",2.49)


func _ground(world: Node3D) -> void:
	# Single batch for static floor furniture. Ignore loose papers, moving
	# drawers, wall fittings and the raised staircase.
	var patches: Array[Transform3D] = []
	for slot: AssetSlot in world.find_children("*","AssetSlot",true,false):
		if not slot.loaded_real_asset or not slot.generate_collision:
			continue
		var bounds := AssetSlot.model_bounds(slot._content_root)
		var t := global_transform.affine_inverse()*slot.global_transform
		if slot.asset_id=="GothicBed_01":
			var quilt := preload("res://assets/original/karasu_blanket.glb").instantiate() as Node3D
			quilt.scale = bounds.size / Vector3(1.75,1.5,2.15)
			var wool := ShaderMaterial.new()
			wool.shader = preload("res://shaders/karasu_wool.gdshader")
			for part: MeshInstance3D in quilt.find_children("*","MeshInstance3D",true,false):
				part.material_override = wool
			slot.add_child(quilt)
		var center := t*Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
		if absf(center.y)>.025 or bounds.size.y<.16:
			continue
		center.y = .014
		var scale_x := minf(3.4,bounds.size.x+.49)
		var scale_z := minf(3.4,bounds.size.z+.49)
		patches.append(Transform3D(t.basis.scaled_local(Vector3(scale_x,1,scale_z)),center))
	if patches.is_empty():
		return
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = MultiMesh.new()
	batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var ground := PlaneMesh.new()
	ground.size = Vector2.ONE
	batch.multimesh.mesh = ground
	batch.multimesh.instance_count = patches.size()
	for i in patches.size():
		batch.multimesh.set_instance_transform(i,patches[i])
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/foot_shadow.gdshader")
	batch.material_override = mat
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
