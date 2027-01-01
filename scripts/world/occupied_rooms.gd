extends "res://scripts/world/field_fittings.gd"
## Floor anchors are in building space. Fixed fittings have their own hulls.
const LOCKERS := preload("res://assets/original/shift_lockers.glb")
const SEAT := preload("res://assets/original/slat_seat.glb")
const LINEN := preload("res://assets/original/folded_linen.glb")
const WALL := preload("res://assets/original/fluted_wall.glb")
const GRILLE := preload("res://assets/original/intake_grille.glb")
const PUMP := preload("res://assets/original/circulation_pump.glb")
const BANK := preload("res://assets/original/breaker_bank.glb")
const DIAL := preload("res://assets/original/isolator_wheel.glb")
const SHOWER := preload("res://assets/original/karasu_shower.glb")
const BASIN := preload("res://assets/original/karasu_basin.glb")
const FILES := preload("res://assets/original/ward_files.glb")
const RAIL := preload("res://scripts/world/drawer_rails.gd")


func fit(site: String) -> void:
	var equipment := preload("res://scripts/world/shift_equipment.gd").new()
	add_child(equipment)
	equipment.build(site)
	match site:
		"complex":
			_baths()
			_home()
			_reception()
			_treatment()
			_power()
		"training": _studio()
		"ward": _night_shift()
		"relay": _service()


func _fixed(scene: PackedScene, x: float, z: float, yaw: float, size: Vector3) -> Node3D:
	var mount := _mount(Vector3(x,0,z),yaw)
	mount.name = scene.resource_path.get_file().get_basename().to_pascal_case()+"_"+str(get_child_count())
	mount.add_to_group("room_fitting")
	var model := scene.instantiate() as Node3D
	if scene==BASIN:
		model.position.y = .84
	mount.add_child(model)
	var solid := StaticBody3D.new()
	mount.add_child(solid)
	RAIL._box_shape(solid,Vector3.UP*size.y*.5,size)
	return mount


func _lockers(x: float, z: float, yaw: float, code: String) -> void:
	var row := _fixed(LOCKERS,x,z,yaw,Vector3(1.49,2.02,.57))
	for i in 3:
		var tag := _label(row,"%s-%02d"%[code,i+1],.033)
		tag.position = Vector3((i-1)*.48,1.828,.299)
		tag.modulate = Color.WHITE if i==1 else Color("201c19")
		tag.outline_size = 0


func _seat(x: float, z: float, yaw: float) -> void:
	_fixed(SEAT,x,z,yaw,Vector3(1.76,.467,.45))


func _divider(x: float, z: float, yaw: float) -> void:
	_fixed(WALL,x,z,yaw,Vector3(2.05,2.47,.12))


func _pump(x: float, z: float, yaw: float) -> void:
	_fixed(PUMP,x,z,yaw,Vector3(1.96,1.88,.92))


func _circuit(x: float, z: float, yaw: float, code: String, photo: String) -> void:
	var bank := _fixed(BANK,x,z,yaw,Vector3(1.23,2.46,.66))
	var switch := preload("res://scripts/world/line_switch.gd").new()
	switch.name = "Supply_"+code
	switch.kind = "search_prop"
	switch.target_id = code
	switch.position = Vector3(0,1.04,.497)
	RAIL._box_shape(switch,Vector3.ZERO,Vector3(.63,.62,.24))
	bank.add_child(switch)
	var wheel := DIAL.instantiate() as Node3D
	switch.add_child(wheel)
	var light := OmniLight3D.new()
	light.position = Vector3(0,1.72,1.16)
	light.light_color = Color("ffc071")
	light.omni_range = 3.6
	bank.add_child(light)
	var frame := Node3D.new()
	frame.position = Vector3(0,1.728,.41)
	bank.add_child(frame)
	var plate := _panel(frame,Vector2(.96,.49),Color("ddd4ae"),.001)
	var surface := plate.material_override as StandardMaterial3D
	surface.albedo_texture = load("res://assets/films/"+photo+".webp")
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var caption := _label(bank,"↻   /   "+code.to_upper(),.052)
	caption.position = Vector3(0,1.406,.368)
	switch.install(wheel,light,plate)


func _rug(x: float, z: float, size: Vector2, yaw: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/kilim.gdshader")
	mat.set_shader_parameter("fibers",preload("res://assets/original/hydro_noise.png"))
	var frame := _mount(Vector3(x,.009,z),yaw)
	frame.rotation.x = -PI*.5
	_panel(frame,size,Color.WHITE,0.).material_override = mat


func _files(x: float, z: float, yaw: float) -> void:
	_prop("wooden_bookshelf_worn",Vector3(x,0,z),Vector3(1.32,2.04,.48),yaw)
	var mount := _mount(Vector3(x,0,z),yaw)
	for h in [.052,.19,.325,.466,.619,.806]:
		var stack := FILES.instantiate() as Node3D
		stack.position = Vector3(.18*sin(h*21.),h*2.04,.01)
		mount.add_child(stack)


func _baths() -> void:
	# A 2.1 m cross aisle runs in front of two 4 m screens.
	for x in [-9.84,-6.18]:
		for z in [-11.84,-9.83]:
			_divider(x,z,90)
	for z in [-11.97,-10.62,-9.27]:
		_fixed(SHOWER,-14.44,z,90,Vector3(1.07,2.05,.84))
	_fixed(BASIN,-8,-12.5,0,Vector3(.88,.84,.59))
	_prop("industrial_caged_sconce",Vector3(-14.74,2.28,-10.66),Vector3(.32,.34,.2),90,false)
	_prop("metal_stool_01",Vector3(-11.71,0,-10.21),Vector3(.45,.55,.45),17)
	_prop("medical_tape",Vector3(-12.12,.88,-11.17),Vector3(.11,.066,.12),-22,false)
	_prop("metal_trash_can",Vector3(-9.23,0,-12.2),Vector3(.36,.52,.36),0)
	_prop("industrial_wall_lamp",Vector3(-9.68,1.83,-10.42),Vector3(.32,.39,.2),90,false)
	_prop("industrial_wall_lamp",Vector3(-6.34,1.83,-10.42),Vector3(.32,.39,.2),-90,false)
	for x in [-4.89,-3.35,-1.81]:
		_lockers(x,-7.46,180,"B"+str(roundi(-x)))
	_seat(-6.57,-10.22,-90)
	_mount(Vector3(-6.57,.468,-10.68),-86).add_child(LINEN.instantiate())
	_prop("medical_box",Vector3(-6.57,.468,-9.8),Vector3(.38,.2,.28),-98,false)
	_seat(-9.43,-10.22,90)
	_mount(Vector3(-9.43,.468,-9.79),90).add_child(LINEN.instantiate())
	_prop("vintage_suitcase",Vector3(-9.43,.468,-10.55),Vector3(.64,.21,.33),89,false)
	_seat(-4.26,-10.86,0)
	_prop("vintage_suitcase",Vector3(-4.65,.468,-10.85),Vector3(.69,.24,.35),-6,false)
	_prop("binder_notebook",Vector3(-3.78,.468,-10.92),Vector3(.21,.04,.29),15,false)
	_prop("medical_box",Vector3(-2.19,0,-12.48),Vector3(.51,.24,.38),17)
	_lamp(Vector3(-8,1.84,-10.45),"a0eae0",3.9)
	_lamp(Vector3(-3.55,2.13,-8.57),"ffba6b",3.8)


func _home() -> void:
	# Entrance and study. The hall runner leads from the salt to the study.
	_rug(-11.94,2.59,Vector2(2.85,1.52),90)
	_prop("GothicCabinet_01",Vector3(-9.57,0,.97),Vector3(1.31,2.11,.64),-90)
	_prop("ornate_mirror_01",Vector3(-14.78,1.03,1.25),Vector3(.85,1.15,.12),90,false)
	_prop("standing_picture_frame_01",Vector3(-13.9,.801,1.59),Vector3(.23,.26,.14),74,false)
	_prop("hanging_picture_frame_02",Vector3(-14.78,1.26,3.52),Vector3(.83,.68,.081),90,false)
	_prop("Chandelier_01",Vector3(-11.82,2.13,2.41),Vector3(.87,.73,.86),0,false)
	_lamp(Vector3(-13.41,1.33,1.16),"ffc071",3.76)
	_lamp(Vector3(-11.77,2.05,2.48),"ffcb82",4.31)
	_files(-13.38,-6.54,0)
	_files(-11.94,-6.54,0)
	_rug(-12.2,-3.3,Vector2(3.52,2.9),4)
	_prop("ArmChair_01",Vector3(-10.26,0,-5.87),Vector3(.91,1.03,.89),-34)
	_prop("side_table_01",Vector3(-9.65,0,-4.91),Vector3(.61,.68,.54),-5)
	_prop("vintage_oil_lamp",Vector3(-9.64,.68,-4.94),Vector3(.2,.39,.21),7,false)
	_prop("GothicCommode_01",Vector3(-14.34,0,-1.3),Vector3(1.69,.88,.65),90)
	_prop("vintage_radio_transceiver",Vector3(-14.31,.88,-1.45),Vector3(.64,.39,.38),81,false)
	_prop("potted_plant_02",Vector3(-10.13,0,-.73),Vector3(.59,1.32,.58),0)
	_lamp(Vector3(-9.99,1.37,-4.83),"ffad56",3.83)
	_lamp(Vector3(-13.34,2.32,-5.38),"adbbd2",3.45)
	# Keep the relic clear on all sides. A writing vanity faces the wardrobe.
	_rug(-5.25,-3.71,Vector2(3.69,3.58),0)
	for i in 3:
		var x := -4.06 + .18 * (i%2)
		_fixed(preload("res://assets/original/walnut_leaf.glb"),x,-.57-.56*i,70 if i==1 else 110,Vector3(.535,1.96,.068))
	_rug(-2.76,-2.06,Vector2(2.02,1.41),90)
	_prop("GothicCommode_01",Vector3(-2.86,0,-.61),Vector3(1.71,.88,.65),180)
	_prop("ornate_mirror_01",Vector3(-2.85,1.01,-.21),Vector3(.89,1.21,.14),180,false)
	_prop("brass_vase_01",Vector3(-2.27,.88,-.52),Vector3(.21,.35,.24),12,false)
	_prop("standing_picture_frame_02",Vector3(-3.48,.88,-.54),Vector3(.24,.22,.14),156,false)
	_prop("dining_chair_02",Vector3(-3.11,0,-1.48),Vector3(.54,.92,.56),-24)
	_prop("vintage_suitcase",Vector3(-1.59,0,-1.49),Vector3(.85,.26,.5),68)
	_prop("potted_plant_01",Vector3(-1.68,0,-6.47),Vector3(.54,1.3,.56),22)
	_prop("standing_picture_frame_01",Vector3(-3.52,.62,-5.32),Vector3(.18,.21,.13),-26,false)
	_prop("Rockingchair_01",Vector3(-7.91,0,-1.04),Vector3(.83,1.19,.94),123)
	_prop("side_table_01",Vector3(-6.92,0,-.68),Vector3(.59,.7,.54),-7)
	_prop("book_encyclopedia_set_01",Vector3(-6.91,.7,-.7),Vector3(.4,.25,.24),174,false)
	_prop("Chandelier_01",Vector3(-5.49,2.17,-2.69),Vector3(.84,.72,.84),0,false)
	_lamp(Vector3(-5.42,2.18,-2.79),"ffbd79",4.44)
	_lamp(Vector3(-2.76,1.84,-1.58),"eab274",3.4)


func _reception() -> void:
	# Paired intake windows look onto the central lane. The east end is open.
	for i in 2:
		var grille := _fixed(GRILLE,5.68+2.06*i,7.34,0,Vector3(2.06,2.48,.56))
		var tag := _label(grille,["01    /    4B","02    /    B4"][i],.105)
		tag.position = Vector3(0,2.25,.104)
	_fixed(WALL,4.66,6.31,90,Vector3(1.55,2.47,.12))
	_prop("office_notepads",Vector3(5.22,1.07,7.49),Vector3(.41,.044,.21),2,false)
	_prop("binder_notebook",Vector3(7.41,1.07,7.49),Vector3(.28,.048,.21),-3,false)
	_prop("vintage_oil_lamp",Vector3(8.44,1.07,7.48),Vector3(.18,.34,.18),6,false)
	_prop("wall_clock",Vector3(8.99,1.84,5.22),Vector3(.62,.62,.14),0,false)
	_lamp(Vector3(8.38,1.47,7.69),"ffae52",3.51)
	_seat(14.19,7.4,-90)
	_seat(14.19,10.84,-90)
	_prop("vintage_suitcase",Vector3(14.17,.468,10.48),Vector3(.59,.23,.36),-86,false)
	_prop("potted_plant_01",Vector3(14.28,0,5.88),Vector3(.83,1.58,.83),0)
	_prop("steel_frame_shelves_01",Vector3(6.47,0,12.48),Vector3(1.77,2.09,.54),180)
	_prop("steel_frame_shelves_02",Vector3(2.39,0,12.51),Vector3(1.6,2.12,.56),180)
	_lockers(1.57,6.62,90,"A")
	_lockers(-1.21,5.58,0,"K")
	_lockers(-2.78,5.58,0,"M")
	_prop("steel_frame_shelves_02",Vector3(.48,0,7.23),Vector3(1.53,2.14,.58),-90)
	_seat(-1.94,7.15,0)
	_prop("metal_toolbox",Vector3(-1.48,.468,7.14),Vector3(.56,.28,.31),-7,false)
	_prop("metal_jerrycan",Vector3(-3.43,0,6.29),Vector3(.39,.51,.23),-26)
	_lamp(Vector3(-2.44,2.25,6.36),"b3d9d7",4.15)
	_lamp(Vector3(5.5,1.89,11.68),"ffce84",4.72)
	_lamp(Vector3(12.77,2.07,7.28),"9dcad4",4.36)
	_prop("wall_clock",Vector3(-9.14,1.81,5.21),Vector3(.55,.55,.12),0,false)
	_prop("wall_clock",Vector3(12.57,1.93,17.41),Vector3(.57,.57,.14),-90,false)


func _treatment() -> void:
	_seat(4.67,4.44,180)
	_mount(Vector3(4.21,.468,4.44),178).add_child(LINEN.instantiate())
	_prop("medical_box",Vector3(5.08,.468,4.44),Vector3(.44,.21,.31),180,false)
	_prop("metal_trash_can",Vector3(5.93,0,4.54),Vector3(.43,.63,.43),0)
	_lockers(-.48,2.16,90,"04")
	_prop("industrial_storage_cart",Vector3(5.34,0,1.63),Vector3(1.17,.96,.68),-9)
	_lamp(Vector3(5.37,2.23,2.81),"9bdbcc",4.21)
	_fixed(BASIN,5.15,-5.52,0,Vector3(.89,.84,.65))
	_pump(6.89,-5.34,0)
	_fixed(SHOWER,8.38,-.04,-90,Vector3(1.07,2.05,.84))
	_prop("metal_stool_01",Vector3(7.41,0,-.46),Vector3(.44,.56,.44),16)
	_prop("medical_box",Vector3(7.41,.56,-.46),Vector3(.26,.17,.21),9,false)
	_prop("industrial_wall_lamp",Vector3(6.82,2.21,-2.92),Vector3(.31,.39,.21),0,false)
	_prop("modular_pipes",Vector3(8.81,1.83,-2.42),Vector3(2.48,.52,.16),-90,false)
	_prop("steel_frame_shelves_01",Vector3(5.03,0,.49),Vector3(1.49,1.91,.58),180)
	_lamp(Vector3(6.85,1.92,-1.82),"a1d5e7",3.85)
	_lamp(Vector3(6.36,2.2,-4.54),"ffbe7e",3.09)
	_prop("medical_box",Vector3(.38,0,-11.84),Vector3(.45,.26,.31),9)
	_lockers(.16,-12.5,0,"04")
	_prop("metal_stool_01",Vector3(8.22,0,-11.69),Vector3(.48,.59,.48),9)
	_prop("vintage_oil_lamp",Vector3(8.22,.59,-11.69),Vector3(.19,.35,.19),0,false)
	_prop("wall_clock",Vector3(7.68,1.74,-12.78),Vector3(.56,.56,.12),0,false)
	_lamp(Vector3(8.09,1.05,-11.59),"ffa052",2.75)
	_prop("industrial_caged_sconce",Vector3(-.78,1.84,-1.11),Vector3(.27,.42,.2),90,false)
	_lamp(Vector3(-.37,1.86,-.91),"ffb867",2.71)


func _power() -> void:
	_circuit(14.43,1.49,-90,"ks78","scorch")
	_prop("steel_frame_shelves_02",Vector3(10.14,0,.49),Vector3(1.57,2.07,.58),0)
	_prop("metal_toolbox",Vector3(14.19,.84,3.91),Vector3(.55,.29,.34),-84,false)
	_prop("modular_electric_cables",Vector3(13.85,0,2.64),Vector3(.89,.09,.81),0,false)
	_prop("metal_jerrycan",Vector3(13.48,0,4.28),Vector3(.42,.55,.26),-21)
	_prop("korean_fire_extinguisher_01",Vector3(10.11,0,4.59),Vector3(.32,.69,.31),-27)
	_prop("utility_box_01",Vector3(14.76,1.24,3.68),Vector3(.85,.68,.16),-90,false)
	_lamp(Vector3(13.28,2.41,2.53),"97cbd6",4.62)
	_pump(14.29,-3.83,-90)
	_prop("power_box_01",Vector3(9.25,1.17,-2.88),Vector3(.85,.87,.19),90,false)
	_prop("metal_toolbox",Vector3(13.94,0,-.59),Vector3(.67,.33,.42),-11)
	_prop("modular_pipes",Vector3(9.22,2.21,-2.63),Vector3(3.75,.47,.18),90,false)
	_lamp(Vector3(13.26,2.23,-3.48),"f09d55",3.74)
	_lockers(9.57,-7.39,90,"09")
	_prop("power_box_01",Vector3(14.71,1.13,-7.83),Vector3(.84,.86,.17),-90,false)
	_lamp(Vector3(10.44,2.05,-6.75),"8bbbda",3.18)
	_prop("steel_frame_shelves_01",Vector3(14.43,0,-10.26),Vector3(1.48,1.88,.56),-90)
	_prop("old_military_crate",Vector3(10.38,0,-12.04),Vector3(1.29,.57,.78),-8)
	_prop("vintage_radio_transceiver",Vector3(10.24,.57,-12.07),Vector3(.71,.41,.42),-6,false)
	_prop("metal_toolbox",Vector3(13.91,0,-11.81),Vector3(.72,.34,.38),-52)
	_prop("utility_box_01",Vector3(9.24,1.07,-10.92),Vector3(1.06,.91,.18),90,false)
	_prop("modular_pipes",Vector3(9.24,2.14,-11.12),Vector3(3.36,.59,.16),90,false)
	_lamp(Vector3(10.36,1.94,-11.85),"86c9fd",3.76)


func _studio() -> void:
	_rug(.07,-.38,Vector2(3.36,2.13),90)
	_lockers(-2.27,2.05,180,"UV")
	_prop("Camera_01",Vector3(-2.84,.19,1.3),Vector3(.22,.16,.19),-28,false)
	_prop("vintage_suitcase",Vector3(-2.8,0,1.3),Vector3(.64,.19,.32),-6,false)
	_prop("wall_clock",Vector3(2.42,1.79,2.29),Vector3(.56,.56,.14),180,false)
	_lamp(Vector3(-1.85,2.1,1.24),"ffce8c",3.14)
	_circuit(-1.36,-5.98,0,"uv","uv")
	_fixed(BASIN,1.18,-6.,0,Vector3(.84,.84,.6))
	_prop("modular_pipes",Vector3(1.37,1.92,-6.27),Vector3(1.55,.52,.15),0,false)
	_prop("steel_frame_shelves_02",Vector3(2.99,0,-3.63),Vector3(1.39,2.02,.54),-90)
	_prop("metal_stool_01",Vector3(2.01,0,-5.79),Vector3(.42,.57,.42),18)
	_lamp(Vector3(.82,1.85,-5.68),"f85132",2.82)
	_prop("industrial_caged_sconce",Vector3(1.18,1.35,-6.28),Vector3(.29,.41,.19),0,false)
	_prop("vintage_video_camera",Vector3(2.69,.8,5.3),Vector3(.24,.23,.27),-98,false)
	_prop("wall_clock",Vector3(3.06,1.76,3.66),Vector3(.45,.45,.13),-90,false)


func _night_shift() -> void:
	_rug(.02,-4.09,Vector2(2.6,1.59),0)
	_prop("industrial_caged_sconce",Vector3(5.76,1.79,1.36),Vector3(.29,.37,.19),-90,false)
	_lamp(Vector3(5.34,1.23,1.27),"ffab56",2.46)
	_prop("medical_box",Vector3(2.24,0,-.65),Vector3(.39,.22,.31),14)
	_prop("wall_clock",Vector3(-1.21,1.94,-6.04),Vector3(.49,.49,.14),0,false)
	_lamp(Vector3(-1.19,1.97,-4.92),"ffb46a",2.92)
	# An overnight change of shift between the two beds.
	_circuit(2.6,3.27,90,"b4","before")
	_prop("ClassicNightstand_01",Vector3(5.47,0,5.47),Vector3(.54,.63,.45),-90)
	_prop("vintage_oil_lamp",Vector3(5.43,.63,5.57),Vector3(.18,.36,.18),-12,false)
	_prop("binder_notebook",Vector3(5.51,.63,5.35),Vector3(.18,.036,.21),74,false)
	_prop("medical_box",Vector3(5.87,0,7.71),Vector3(.45,.23,.29),12)
	_prop("modular_pipes",Vector3(2.34,2.2,6.6),Vector3(2.93,.41,.14),90,false)
	_lamp(Vector3(5.65,1.18,5.5),"ffb45e",2.64)


func _service() -> void:
	_prop("modular_pipes",Vector3(-4.23,2.12,1.97),Vector3(3.14,.54,.17),90,false)
	_prop("industrial_caged_sconce",Vector3(-1.85,2.11,2.16),Vector3(.28,.42,.19),-90,false)
	_lamp(Vector3(-2.27,2.15,2.21),"ffac63",2.88)
	_prop("wall_clock",Vector3(1.69,1.73,-4.79),Vector3(.52,.52,.13),-90,false)
	_prop("modular_pipes",Vector3(1.67,2.32,-4.47),Vector3(3.61,.49,.16),-90,false)
	_prop("power_box_01",Vector3(-2.04,1.38,-4.32),Vector3(.73,.84,.21),90,false)
	_prop("vintage_suitcase",Vector3(1.29,0,-3.63),Vector3(.68,.24,.47),-23)
	_lamp(Vector3(-1.47,1.91,-4.23),"c0cece",2.97)
	_prop("utility_box_01",Vector3(2.19,1.16,-5.58),Vector3(.92,.91,.23),90,false)
	_prop("old_military_crate",Vector3(2.65,0,-5.81),Vector3(.99,.54,.68),-8)
	_prop("metal_toolbox",Vector3(2.68,.54,-5.78),Vector3(.59,.28,.32),-13,false)
	_prop("metal_jerrycan",Vector3(5.49,0,-5.71),Vector3(.41,.52,.27),-14)
	_prop("metal_stool_01",Vector3(5.42,0,-4.63),Vector3(.43,.61,.43),35)
	_lamp(Vector3(4.93,1.56,-4.51),"ffb361",3.19)
	_circuit(-1.69,-9.83,90,"b17","antenna")
	_prop("modular_pipes",Vector3(1.97,1.79,-12.72),Vector3(1.94,.48,.19),-90,false)
	_prop("metal_jerrycan",Vector3(1.46,0,-12.51),Vector3(.37,.52,.22),-16)
