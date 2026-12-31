extends "res://scripts/world/field_fittings.gd"

const NOISE := preload("res://assets/original/hydro_noise.png")
const RUN := preload("res://assets/original/service_runs.glb")
const STRIP := preload("res://assets/original/ward_strip.glb")
const CAGE := preload("res://assets/original/ward_lantern.glb")
const RAIL := preload("res://assets/original/ward_rail.glb")
const WINDOW := preload("res://assets/original/ward_window.glb")
var curtains: Array[ShaderMaterial] = []
var session: Node


func fit(root: Node3D, site: String) -> void:
	session = get_node("/root/GameSession")
	var arch := root.get_node("Architecture16Rooms" if site=="complex" else "Architecture")
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://shaders/period_finish.gdshader")
	finish.set_shader_parameter("building",["complex","ward","relay","training"].find(site))
	finish.set_shader_parameter("weather",NOISE)
	finish.set_shader_parameter("plaster",PBRMaterialLoader.get_pbr_material("cracked_concrete_wall").albedo_texture)
	finish.set_shader_parameter("paper",PBRMaterialLoader.get_pbr_material("decrepit_wallpaper").albedo_texture)
	_clad(arch,finish)
	_clad(arch.get_node("FieldAnnex"),finish)
	match site:
		"complex":
			_isolation(root.get_parent())
			_apartment()
			_dispatch()
		"ward":
			_runs(Vector3(0,2.91,-2.15),0,2.84)
			_lantern(Vector3(-1.01,2.06,-2.15),0)
			_strip(Vector3(3.36,2.89,-.82),0)
			_runs(Vector3(4.22,2.91,-6.15),0,3.72)
			_lantern(Vector3(5.63,1.98,-6.15),0)
			_lantern(Vector3(-2.95,1.99,.85),180)
		"relay":
			_runs(Vector3(.77,2.98,-1.8),0,10.12)
			_runs(Vector3(3.97,2.98,2.7),180,3.83)
			_lantern(Vector3(-.99,2.03,-1.8),0)
			_lantern(Vector3(4.89,1.99,-1.8),0)
			_strip(Vector3(3.89,2.99,.86),90)
			_lantern(Vector3(.96,2.15,-6.59),0)
		"training":
			_lantern(Vector3(-.92,2.11,-2.4),0)
			_strip(Vector3(-1.43,2.69,-.83),90)
			_runs(Vector3(0,2.71,-6.4),0,6.78)
			_lantern(Vector3(-2.84,2.14,-6.4),0)


func _clad(parent: Node, finish: ShaderMaterial) -> void:
	# Only the structural slabs. Preserve the tiled burn, props and walkable stairs.
	for body in parent.get_children():
		if not body is StaticBody3D or not body.get_child_count():
			continue
		var slab := body.get_child(0) as MeshInstance3D
		if not slab or not slab.mesh is BoxMesh or not slab.material_override is StandardMaterial3D:
			continue
		var size: Vector3 = slab.mesh.size
		if size.y>.27 and minf(size.x,size.z)<=.22:
			slab.material_override = finish
		elif size.y<=.22 and minf(size.x,size.z)>1.:
			if body.position.y>2.8:
				slab.material_override = PBRMaterialLoader.get_pbr_material("dirty_concrete",Vector2(.41,.41),Color("695e54"),.9,true,Color("a6a092"),.52,true)
			elif body.position.y<0.:
				if str(body.name) in ["Floor_Office","Floor_apt_living","Floor_apt_entry","Floor_apt_study","Floor_apt_bedroom"]:
					slab.material_override = PBRMaterialLoader.get_pbr_material("old_wood_floor",Vector2(.41,.41),Color("694125"),.67,true,Color("d9b98f"),.66,true)
				else:
					slab.material_override = finish


func _fixture(scene: PackedScene, pos: Vector3, yaw: float) -> Node3D:
	var mount := _mount(pos,yaw)
	var model := scene.instantiate()
	mount.add_child(model)
	if scene==CAGE or scene==STRIP:
		for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			for idx in part.mesh.get_surface_count():
				var mat := part.mesh.surface_get_material(idx) as StandardMaterial3D
				if mat and (mat.resource_name.begins_with("Pilot") or mat.resource_name.begins_with("Luminous")):
					var glow := mat.duplicate() as StandardMaterial3D
					glow.emission_enabled = true
					glow.emission = Color("ffae4e" if scene==CAGE else "b4ffed")
					glow.emission_energy_multiplier = 2.1
					part.set_surface_override_material(idx,glow)
	return mount


func _lantern(pos: Vector3, yaw: float) -> void:
	var mount := _fixture(CAGE,pos,yaw)
	_pool(pos+mount.basis.z*.34,"ffaf5e",2.74,1.36)


func _strip(pos: Vector3, yaw: float) -> void:
	_fixture(STRIP,pos,yaw)
	_pool(pos+Vector3.DOWN*.53,"b0f8e8",4.8,1.78)


func _pool(pos: Vector3, tint: String, radius: float, energy: float) -> void:
	_lamp(pos,tint,radius)
	var bulb := get_child(-1) as OmniLight3D
	bulb.light_energy = energy
	bulb.omni_attenuation = 1.08


func _runs(pos: Vector3, yaw: float, length: float) -> void:
	var count := ceili(length/1.83)
	var step := length/count
	var axis := Vector3.RIGHT.rotated(Vector3.UP,deg_to_rad(yaw))
	for i in count:
		_fixture(RUN,pos+axis*((i+.5)*step-length*.5),yaw).scale.x = step


func _window(x: float) -> void:
	var pos := Vector3(x,0,-12.89)
	var pane := _fixture(WINDOW,pos,0)
	var glass := _panel(pane,Vector2(3.19,1.77),Color.WHITE,.081)
	glass.position.y = 1.78
	var rain := ShaderMaterial.new()
	rain.shader = preload("res://shaders/relay_rain_window.gdshader")
	glass.material_override = rain
	_pool(pos+Vector3(0,1.88,.83),"80c8ff",4.34,2.74)


func _isolation(world: Node3D) -> void:
	_runs(Vector3(1.5,2.826,-5.90),0,4.8)
	_lantern(Vector3(2.17,2.208,-5.89),0)
	_strip(Vector3(3.81,2.79,-8.18),0)
	_window(4.)
	_runs(Vector3(4,2.83,-12.9),0,9.8)
	_lantern(Vector3(5.99,1.98,-12.89),0)
	_pool(Vector3(5.39,1.21,-10.67),"ffad52",2.53,1.13)
	_curtain(Vector3(2.39,2.49,-10.54),90,1.)
	_curtain(Vector3(6.78,2.49,-9.01),0,1.)
	_strip(Vector3(1.8,2.79,2.98),0)
	_lantern(Vector3(5.51,2.04,-5.89),0)
	session.clue_discovered.connect(_reveal)
	var search := preload("res://scripts/world/isolation_search.gd").new()
	search.name = "IsolationSearch"
	add_child(search)
	search.install(world,curtains[1])


func _curtain(at: Vector3, yaw: float, side: float) -> void:
	var arm := _fixture(RAIL,at,yaw)
	var drape := _panel(arm,Vector2(2.52,2.09),Color.WHITE,0.)
	drape.position.y = -1.103
	drape.extra_cull_margin = .25
	drape.mesh.subdivide_width = 108
	drape.mesh.subdivide_depth = 12
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://shaders/ward_fabric.gdshader")
	cloth.set_shader_parameter("weather",NOISE)
	cloth.set_shader_parameter("toward",side)
	cloth.set_shader_parameter("drift",0. if session.settings.get("steady_lights",false) else 1.)
	var open: bool = curtains.is_empty() and session.case_state!=null and session.case_state.is_clue_discovered("clue_cx_ward_chart")
	cloth.set_shader_parameter("gather",1. if open else 0.)
	curtains.append(cloth)
	drape.material_override = cloth


func _reveal(id: String, fresh: bool, _badge: String, _added: bool) -> void:
	if id!="clue_cx_ward_chart" or not fresh:
		return
	var cloth := curtains[0]
	if session.settings.get("steady_lights",false):
		cloth.set_shader_parameter("gather",1.)
	else:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(cloth,"shader_parameter/gather",1.,1.46)


func _apartment() -> void:
	_sitting_room()
	_pool(Vector3(-4.4,2.04,2.39),"ffbf76",5.7,2.35)
	_pool(Vector3(-2.47,1.63,1.12),"85bdf1",3.6,1.4)
	_pool(Vector3(-3.13,1.26,-5.22),"ffb669",4.18,1.95)
	_pool(Vector3(-13.05,1.52,-3.52),"ffbd75",3.75,1.84)
	_window(-4.28)
	_runs(Vector3(-8,2.83,-12.89),0,3.47)
	for x in [-9.16,-6.84]:
		_lantern(Vector3(x,1.73,-12.885),0)
	_strip(Vector3(1.33,2.79,-3.68),90)


func _dispatch() -> void:
	_strip(Vector3(-12.51,2.79,-10.48),0)
	_runs(Vector3(-14.87,2.82,-10.),90,5.7)
	_strip(Vector3(12.17,2.79,2.52),90)
	_strip(Vector3(6.32,2.79,2.85),0)
	_lantern(Vector3(-2.55,2.08,-7.12),180)
	_lantern(Vector3(6.46,2.13,12.87),180)
	_runs(Vector3(8.,2.83,5.1),0,13.8)
	_strip(Vector3(4.63,2.79,8.65),90)
	_strip(Vector3(10.13,2.79,8.65),90)
	_lantern(Vector3(14.88,1.98,9),-90)
	_strip(Vector3(-4.71,2.79,8.84),0)
	_strip(Vector3(-10.39,2.79,8.18),0)
	for z in [0,-5,-9]:
		_runs(Vector3(12,2.83,z+.1),0,5.8)
		_lantern(Vector3(10.95,2.07,z+.1),0)
	_strip(Vector3(12,2.79,-11.25),0)


func _sitting_room() -> void:
	var rug := _mount(Vector3(-5.12,.006,2.36),-4)
	rug.rotation.x = -PI*.5
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/kilim.gdshader")
	mat.set_shader_parameter("fibers",NOISE)
	_panel(rug,Vector2(3.6,2.44),Color.WHITE,0.).material_override = mat
	_prop("potted_plant_01",Vector3(-1.68,0,.76),Vector3(.65,1.29,.65),-23)
	_prop("side_table_01",Vector3(-3.09,0,3.94),Vector3(.67,.72,.62),14)
	_prop("standing_picture_frame_01",Vector3(-3.08,.72,3.97),Vector3(.27,.27,.14),-142,false)
	_prop("binder_notebook",Vector3(-5.47,.524,2.01),Vector3(.24,.04,.29),17,false)
	_prop("wooden_bookshelf_worn",Vector3(-8.53,0,4.01),Vector3(1.24,2.08,.48),90)
	var archive := preload("res://assets/original/ward_files.glb")
	for h in [.052,.19,.325,.466,.619,.806]:
		var stack := archive.instantiate() as Node3D
		stack.position = Vector3(-8.52,h*2.08,4.02+.21*sin(h*21.))
		stack.rotation.y = PI*.5
		add_child(stack)
	# Boarded interior window with drapes, looking back at the earlier apartment.
	var alcove := _mount(Vector3(-1.11,1.71,2.41),-90)
	_panel(alcove,Vector2(2.18,1.68),Color("351c0d"),0.)
	_panel(alcove,Vector2(2.07,1.57),Color("947145"),.012)
	var image := _panel(alcove,Vector2(1.98,1.49),Color.WHITE,.018)
	var scene := image.material_override as StandardMaterial3D
	scene.albedo_texture = ART.texture("case_01_4b")
	scene.emission_enabled = true
	scene.emission_texture = scene.albedo_texture
	scene.emission = Color("657c91")
	for side in [-1,1]:
		var cloth := preload("res://scripts/world/window_textiles.gd").panel(side,false)
		alcove.add_child(cloth)
	_panel(alcove,Vector2(.043,1.53),Color("341e15"),.025)
	_panel(alcove,Vector2(2.04,.041),Color("341e15"),.026).position.y = .342
