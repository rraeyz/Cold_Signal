class_name KarasuRelay
extends Node3D

## Case 03 Finale — "Karasu Relay Tower (Signal Source)" 5-Room Industrial 3D World.
## Integrates all verified industrial/sanatorium Poly Haven CC0 models, 4 industrial PBR textures,
## rooftop_night HDRI, 4 AmbientCG leaking decals, BoxOccluder3D wall culling, DynamicShadowManager
## (<=4 active shadow lights), 5 box-projected ReflectionProbes, AtmosphereFX, UV footprints,
## and Jolt Raycast 3D Audio Occlusion. Zero box/cylinder furniture!

const CEILING_H := 3.2
const WALL_T := 0.18
const DOOR_W := 1.04
const DOOR_H := 2.25

var _powered_lights: Array[Light3D] = []
var interactables: Dictionary = {}
var asset_slots: Array[AssetSlot] = []
var reflection_probes: Array[ReflectionProbe] = []
var decals: Array[Decal] = []
var occluded_players: Dictionary = {}

@onready var _world_root: Node3D = Node3D.new()


func _ready() -> void:
	_world_root.name = "GeneratedKarasuRelay"
	add_child(_world_root)
	_setup_env_and_gi()
	_build_five_industrial_rooms()
	_build_doors_and_breaker()
	_build_probes_and_decals()
	_build_industrial_asset_slots()
	_install_station()
	_build_ten_clues_and_anomalies()
	_build_lights_and_audio()
	preload("res://scripts/world/field_stations.gd").install(_world_root, "relay")
	var zones := {}
	for room in get_blueprint_rooms():
		zones[room.id] = room.rect
	preload("res://scripts/world/room_light_layers.gd").bind_building(self,_world_root,zones,{
		"door_archive_vault":["generator_bay","archive_vault"],
		"door_relay_ctrl":["generator_bay","relay_control"],
		"door_stairwell":["generator_bay","antenna_stairwell"],
		"door_transmitter":["relay_control","transmitter_deck"]
	})

	var atmo := AtmosphereFX.new()
	atmo.cold_spot_pos = Vector3(3.8, 0.55, -5.0)
	atmo.center_pos = Vector3(1.0, 1.6, -2.2)
	_world_root.add_child(atmo)
	for source in ["EastBeam","NorthBeam"]:
		atmo.storm.register_window(_world_root.get_node("Architecture/"+source))
	AtmosphereFX.add_uv_footprint_trail(_world_root, [
		Vector3(0.1, .008, 0.67),
		Vector3(0.73, .008, 0.4),
		Vector3(1.28, .008, 0.08),
		Vector3(1.96, .008, 0),
		Vector3(2.58, .008, -0.17),
		Vector3(3.18, .008, -0.47),
		Vector3(3.65, .008, -0.94),
		Vector3(3.8, .008, -1.58),
		Vector3(3.8, .008, -2.22),
		Vector3(3.78, .008, -2.87),
	])

	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		gs.ensure_active_case()
		gs.power_changed.connect(_on_power_changed)
		_on_power_changed(bool(gs.case_state.power_on))
	else:
		_on_power_changed(false)


func _setup_env_and_gi() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var hdri_path := "res://assets/hdri/rooftop_night_1k.hdr"
	var hdri_tex: Texture2D = null
	if ResourceLoader.exists(hdri_path):
		var loaded := ResourceLoader.load(hdri_path)
		if loaded is Texture2D:
			hdri_tex = loaded as Texture2D
	if hdri_tex != null:
		var ps := PanoramaSkyMaterial.new()
		ps.panorama = hdri_tex
		ps.energy_multiplier = 0.35
		sky.sky_material = ps
	else:
		var proc := ProceduralSkyMaterial.new()
		proc.sky_top_color = Color(0.01, 0.018, 0.036)
		proc.sky_horizon_color = Color(0.03, 0.048, 0.082)
		sky.sky_material = proc
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("91b6d9")
	env.ambient_light_energy = 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.volumetric_fog_density = 0.020
	env.volumetric_fog_anisotropy = 0.72
	we.environment = env
	_world_root.add_child(we)

	var vgi := VoxelGI.new()
	vgi.name = "VoxelGI_Phase2Bake"
	vgi.position = Vector3(1.0, 1.6, -2.0)
	vgi.size = Vector3(13.0, 4.2, 11.0)
	_world_root.add_child(vgi)

	var lgi := LightmapGI.new()
	lgi.name = "LightmapGI_Phase2Bake"
	lgi.interior = true
	_world_root.add_child(lgi)


func _build_five_industrial_rooms() -> void:
	var arch := Node3D.new()
	arch.name = "Architecture"
	_world_root.add_child(arch)

	var mat_metal := PBRMaterialLoader.get_pbr_material("blue_metal_plate", Vector2(0.53, 0.53), Color(0.20, 0.24, 0.28))
	var mat_clad := PBRMaterialLoader.get_pbr_material("box_profile_metal_sheet", Vector2(0.42, 0.42), Color(0.24, 0.25, 0.27),.69,true,Color("ada5a1"),.75,true)
	var mat_ceil := PBRMaterialLoader.get_pbr_material("asbestos_sheet", Vector2(0.43, 0.43), Color(0.20, 0.20, 0.22))
	var mat_floor := PBRMaterialLoader.get_pbr_material("anti_slip_concrete", Vector2(0.41, 0.41), Color(0.18, 0.20, 0.22),.84,true,Color("999693"),.62,true)

	# Floors with acoustic surface tags
	var f1 := _add_slab(arch, "Floor_Generator", Vector3(0.0, -0.08, 0.45), Vector3(3.3, 0.16, 4.7), mat_floor)
	WorldOptHelper.tag_surface(f1, "concrete")
	var f2 := _add_slab(arch, "Floor_RelayControl", Vector3(3.825, -0.08, 0.45), Vector3(4.35, 0.16, 4.7), mat_metal)
	WorldOptHelper.tag_surface(f2, "metal")
	var f3 := _add_slab(arch, "Floor_Stairwell", Vector3(-3.025, -0.08, 0.45), Vector3(2.75, 0.16, 4.7), mat_floor)
	WorldOptHelper.tag_surface(f3, "concrete")
	var f4 := _add_slab(arch, "Floor_ArchiveVault", Vector3(-0.2, -0.08, -4.3), Vector3(4.2, 0.16, 4.8), mat_floor)
	WorldOptHelper.tag_surface(f4, "concrete")
	var f5 := _add_slab(arch, "Floor_TransmitterDeck", Vector3(4.0, -0.08, -4.3), Vector3(4.2, 0.16, 4.8), mat_metal)
	WorldOptHelper.tag_surface(f5, "metal")

	for floor_body: StaticBody3D in [f1,f2,f3,f4,f5]:
		var span: Vector3 = floor_body.get_child(0).mesh.size
		var center := floor_body.position
		center.y = CEILING_H+.08
		_add_slab(arch,"Ceiling_"+floor_body.name,center,span,mat_ceil)

	# Perimeter & partition walls with BoxOccluder3D
	_add_wall(arch,"SouthWest",Vector3(-4.38,1.6,2.8),Vector3(.84,3.2,.18),mat_clad)
	_add_wall(arch,"SouthEast",Vector3(2.18,1.6,2.8),Vector3(8.44,3.2,.18),mat_clad)
	_build_access_stair(arch,mat_clad,mat_metal,mat_ceil)
	# Leave real openings in the wall collision and occlusion meshes.
	_add_wall(arch,"NorthLeft",Vector3(-1.55,1.6,-6.7),Vector3(1.9,3.2,.18),mat_clad)
	_add_wall(arch,"NorthPost",Vector3(1.57,1.6,-6.7),Vector3(1.94,3.2,.18),mat_clad)
	_add_wall(arch,"NorthLintel",Vector3(0,2.74,-6.7),Vector3(1.2,.92,.18),mat_clad)
	preload("res://scripts/world/field_annex.gd").attach(arch,"relay",Vector3(0,0,-6.7),0.,1.2)
	_add_wall(arch,"NorthRight",Vector3(5.77,1.6,-6.7),Vector3(.66,3.2,.18),mat_clad)
	_add_wall(arch,"NorthApron",Vector3(3.99,.56,-6.7),Vector3(2.9,1.12,.18),mat_clad)
	_add_wall(arch,"NorthHeader",Vector3(3.99,2.8,-6.7),Vector3(2.9,.8,.18),mat_clad)
	_add_wall(arch,"EastLeft",Vector3(6,1.6,-6.25),Vector3(.18,3.2,1.1),mat_metal)
	_add_wall(arch,"EastRight",Vector3(6,1.6,-.72),Vector3(.18,3.2,7.04),mat_metal)
	_add_wall(arch,"EastApron",Vector3(6,.56,-4.97),Vector3(.18,1.12,1.46),mat_metal)
	_add_wall(arch,"EastHeader",Vector3(6,2.8,-4.97),Vector3(.18,.8,1.46),mat_metal)
	_add_wall(arch, "Wall_W", Vector3(-4.4, CEILING_H * 0.5, 0.0), Vector3(WALL_T, CEILING_H, 5.6), mat_clad)
	_add_wall(arch, "Wall_Arch_W", Vector3(-2.3, CEILING_H * 0.5, -4.3), Vector3(WALL_T, CEILING_H, 4.8), mat_metal)

	# Partition Generator <-> Relay Control (x = 1.65) with doorway at z = 0.0
	_add_wall(arch, "Part_Gen_Ctrl_S", Vector3(1.65, CEILING_H * 0.5, 1.65), Vector3(WALL_T, CEILING_H, 2.2), mat_metal)
	_add_wall(arch, "Part_Gen_Ctrl_N", Vector3(1.65, CEILING_H * 0.5, -1.25), Vector3(WALL_T, CEILING_H, 1.4), mat_metal)
	# Partition Generator <-> Stairwell (x = -1.65) with doorway at z = 0.0
	_add_wall(arch, "Part_Gen_Stair_S", Vector3(-1.65, CEILING_H * 0.5, 1.65), Vector3(WALL_T, CEILING_H, 2.2), mat_metal)
	_add_wall(arch, "Part_Gen_Stair_N", Vector3(-1.65, CEILING_H * 0.5, -1.25), Vector3(WALL_T, CEILING_H, 1.4), mat_metal)
	# Horizontal partition z = -1.9 with doorways into Archive Vault (x=0.0) & Transmitter Deck (x=3.8)
	_add_wall(arch, "Part_Mid_L", Vector3(-2.475, CEILING_H * 0.5, -1.9), Vector3(3.85, CEILING_H, WALL_T), mat_clad)
	_add_wall(arch, "Part_Mid_C", Vector3(1.9, CEILING_H * 0.5, -1.9), Vector3(2.7, CEILING_H, WALL_T), mat_clad)
	_add_wall(arch, "Part_Mid_R", Vector3(5.175, CEILING_H * 0.5, -1.9), Vector3(1.65, CEILING_H, WALL_T), mat_clad)
	# Partition Archive <-> Transmitter (x = 1.9, z[-6.7, -1.9])
	_add_wall(arch, "Part_Arch_Trans", Vector3(1.9, CEILING_H * 0.5, -4.3), Vector3(WALL_T, CEILING_H, 4.8), mat_metal)

	var wet := ShaderMaterial.new()
	wet.shader = preload("res://shaders/relay_rain_window.gdshader")
	for index in 3:
		var pane := MeshInstance3D.new()
		pane.name = "RelaySash"+str(index)
		var glass := QuadMesh.new()
		glass.size = Vector2(1.48,1.30)
		pane.mesh = glass
		pane.material_override = wet
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pane.position = Vector3(3.265+index*1.45,1.76,-6.66)
		if index == 2:
			pane.position = Vector3(5.96,1.76,-4.97)
			pane.rotation.y = -PI*.5
		arch.add_child(pane)
		if index == 2:
			pane.add_child(preload("res://assets/original/relay_port.glb").instantiate())
			_engrave(pane,Vector3(0,.59,.143),"09    •    ANTEN",.00073)
			(pane.get_child(1) as Label3D).modulate = Color("ffdfa8")
		else:
			pane.add_child(preload("res://assets/original/karasu_sash.glb").instantiate())
		var barrier := StaticBody3D.new()
		barrier.name = "Glazing"
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.48,1.30,.035)
		cs.shape = shape
		barrier.add_child(cs)
		pane.add_child(barrier)
	var mast := preload("res://assets/original/relay_mast.glb").instantiate()
	mast.name = "Aerial09"
	mast.position = Vector3(8.36,1.76,-4.88)
	mast.rotation.y = -PI*.5
	arch.add_child(mast)
	var marker := OmniLight3D.new()
	marker.name = "AerialPilot"
	marker.position = Vector3(7.84,2.38,-5.53)
	marker.light_color = Color("ff3419")
	marker.omni_range = 2.7
	marker.light_energy = 3.6
	arch.add_child(marker)
	for east in [true,false]:
		var shaft := SpotLight3D.new()
		shaft.name = "EastBeam" if east else "NorthBeam"
		shaft.position = Vector3(7.1,2.37,-4.99) if east else Vector3(3.92,2.6,-7.87)
		shaft.spot_angle = 42
		shaft.spot_range = 8
		shaft.light_energy = 2.8
		shaft.light_color = Color("90baff")
		shaft.shadow_enabled = true
		shaft.shadow_bias = .025
		arch.add_child(shaft)
		shaft.look_at(Vector3(3.8,.68,-4.8) if east else Vector3(3.57,.58,-3.85))


func _add_slab(parent: Node3D, n: String, pos: Vector3, sz: Vector3, mat: Material) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = n
	b.position = pos
	b.collision_layer = 1
	b.collision_mask = 0
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	b.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	cs.shape = sh
	b.add_child(cs)
	parent.add_child(b)
	return b


func _add_wall(parent: Node3D, n: String, pos: Vector3, sz: Vector3, mat: Material) -> void:
	_add_slab(parent, n, pos, sz, mat)
	WorldOptHelper.add_wall_occluder(parent, pos, sz, "%s_Occ" % n)


func _build_doors_and_breaker() -> void:
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color("435658")
	frame.metallic = .46
	frame.roughness = .52
	var lamp := StandardMaterial3D.new()
	lamp.emission_enabled = true
	lamp.emission = Color("ff8c3d")
	lamp.emission_energy_multiplier = 3.0
	var names := {"door_relay_ctrl":"09   KUMANDA","door_stairwell":"07   ANTEN","door_archive_vault":"08   ARŞİV","door_transmitter":"10   VERİCİ"}
	for cfg in [
		{"id": "door_relay_ctrl", "pos": Vector3(1.65, 0.0, 0.52), "rot": 90.0},
		{"id": "door_stairwell", "pos": Vector3(-1.65, 0.0, 0.52), "rot": 90.0},
		{"id": "door_archive_vault", "pos": Vector3(-0.52, 0.0, -1.9), "rot": 0.0},
		{"id": "door_transmitter", "pos": Vector3(3.28, 0.0, -1.9), "rot": 0.0},
	]:
		var pivot := Node3D.new()
		pivot.name = "Pivot_%s" % cfg["id"]
		pivot.position = cfg["pos"]
		pivot.rotation_degrees = Vector3(0.0, float(cfg["rot"]), 0.0)
		_world_root.add_child(pivot)

		var inter := Interactable.new()
		inter.name = "Inter_%s" % cfg["id"]
		inter.kind = "door"
		inter.target_id = cfg["id"]
		inter.position = Vector3(DOOR_W * 0.5, DOOR_H * 0.5, 0.0)
		var leaf := preload("res://assets/original/relay_leaf.glb").instantiate()
		inter.add_child(leaf)
		var wheel := leaf.find_child("Handwheel",true,false) as Node3D
		if wheel != null:
			inter.handles.append(wheel)
		if cfg.id == "door_relay_ctrl":
			inter.open_angle_deg = -88
		var portal := Node3D.new()
		portal.name = "Portal_"+cfg.id
		portal.transform = pivot.transform.translated_local(inter.position)
		_world_root.add_child(portal)
		var rise := CEILING_H - DOOR_H
		_add_slab(portal,"Lintel",Vector3(0,(DOOR_H+rise)*.5,0),Vector3(1.1,rise,WALL_T),frame)
		for sign_x in [-1,1]:
			_add_slab(portal,"Jamb",Vector3(.566*sign_x,0,0),Vector3(.032,DOOR_H,.245),frame)
		for face in [-1,1]:
			var label := Label3D.new()
			label.position = Vector3(0,.533,.049*face)
			label.rotation.y = PI if face<0 else 0.0
			label.font_size = 46
			label.pixel_size = .00158
			label.outline_size = 0
			label.modulate = Color("e4d6ac")
			label.shaded = true
			label.text = names[cfg.id]
			inter.add_child(label)
			_add_slab(portal,"LampSeat",Vector3(0,1.255,.103*face),Vector3(.54,.109,.06),frame)
			_add_slab(portal,"Diffuser",Vector3(0,1.255,.139*face),Vector3(.445,.048,.018),lamp)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(DOOR_W-.055, DOOR_H-.022, 0.056)
		cs.position.x = .012
		cs.shape = sh
		inter.add_child(cs)
		pivot.add_child(inter)
		inter.collision_layer = 1 | 2
		inter.bind_pivot(pivot)
		inter.guard_motion(cs)
		interactables[cfg["id"]] = inter

	interactables["breaker_main"] = _add_inter("breaker", "breaker_main", Vector3(-1.45, 1.45, 1.8), Vector3(0.45, 0.60, 0.30))


func _build_probes_and_decals() -> void:
	for cfg in [
		{"name": "Probe_GenBay", "pos": Vector3(0.0, 1.6, 0.5), "sz": Vector3(3.5, 3.2, 4.6)},
		{"name": "Probe_RelayCtrl", "pos": Vector3(3.8, 1.6, 0.5), "sz": Vector3(4.5, 3.2, 4.6)},
		{"name": "Probe_Stairwell", "pos": Vector3(-3.0, 1.6, 0.0), "sz": Vector3(3.0, 3.2, 4.2)},
		{"name": "Probe_Archive", "pos": Vector3(-0.2, 1.6, -4.4), "sz": Vector3(4.4, 3.2, 4.8)},
		{"name": "Probe_Transmitter", "pos": Vector3(4.0, 1.6, -4.4), "sz": Vector3(4.4, 3.2, 4.8)},
	]:
		var rp := ReflectionProbe.new()
		rp.cull_mask &= ~2
		rp.name = cfg["name"]
		rp.position = cfg["pos"]
		rp.size = cfg["sz"]
		rp.box_projection = true
		rp.interior = true
		_world_root.add_child(rp)
		reflection_probes.append(rp)

	for dcfg in [
		{"id": "Leaking014A", "pos": Vector3(0.0, 1.4, 2.68)},
		{"id": "Leaking015A", "pos": Vector3(-2.18, 1.4, -4.4)},
		{"id": "Leaking017A", "pos": Vector3(5.88, 1.3, 0.4)},
		{"id": "Leaking018A", "pos": Vector3(4.0, 1.3, -6.58)},
	]:
		var d := Decal.new()
		d.name = "Decal_%s" % dcfg["id"]
		d.position = dcfg["pos"]
		d.size = Vector3(1.3, 0.4, 1.7)
		PBRMaterialLoader.apply_ambientcg_decal(d, str(dcfg["id"]))
		_world_root.add_child(d)
		decals.append(d)


func _build_industrial_asset_slots() -> void:
	# Places EVERY single new verified Poly Haven CC0 industrial/sanatorium/detective model cleanly!
	_place_slot("portable_generator", Vector3(0.4, 0.0, 1.4), Vector3(0.85, 0.68, 0.62))
	_place_slot("power_box_01", Vector3(-1.48, 1.25, 1.8), Vector3(0.42, 0.56, 0.22), false, 90.0)
	_place_slot("utility_box_01", Vector3(-1.2, 0.0, 2.3), Vector3(0.58, 0.86, 0.32))
	_place_slot("Barrel_01", Vector3(1.1, 0.0, 2.1), Vector3(0.62, 0.92, 0.62))
	_place_slot("metal_jerrycan", Vector3(0.45, 0.0, 2.2), Vector3(0.36, 0.48, 0.18), false)
	_place_slot("modular_electric_cables", Vector3(0.0, 0.02, 0.0), Vector3(1.40, 0.18, 0.45), false)
	_place_slot("modular_pipes", Vector3(.9, 2.52, -1.0), Vector3(1.60, 0.30, 0.30), false)
	_place_slot("korean_fire_extinguisher_01", Vector3(-1.35, 0.0, 0.7), Vector3(0.20, 0.56, 0.20), false)
	_place_slot("fire_alarm", Vector3(-1.55, 1.65, -1.1), Vector3(0.22, 0.28, 0.10), false, 90.0)
	_place_slot("metal_office_desk",Vector3(3.8,0,1.57),Vector3(2.0,.7875,.947),true,180)
	_place_slot("metal_stool_01",Vector3(3.49,0,.62),Vector3(0.42, 0.64, 0.42),true,0)
	_place_slot("cassette_player",Vector3(4.582,.7875,1.49),Vector3(0.32, 0.14, 0.20),false,175)
	_place_slot("vintage_radio_transceiver",Vector3(4.15,.7875,1.55),Vector3(0.42, 0.24, 0.28),false,180)
	_place_slot("wall_clock", Vector3(5.85, 2.1, 0.5), Vector3(0.34, 0.34, 0.06), false, -90.0)
	_place_slot("security_camera_01", Vector3(5.6, 2.75, 2.4), Vector3(0.18, 0.22, 0.36), false, -135.0)
	_place_slot("hanging_industrial_lamp", Vector3(3.8, 2.59, 0.5), Vector3(0.42, 0.48, 0.42), false)
	_place_slot("pull_chain_light_socket", Vector3(0.0, 2.95, 0.5), Vector3(0.12, 0.22, 0.12), false)
	_place_slot("ceiling_fan",Vector3(-.15,2.61,-5.865),Vector3(1.10, 0.36, 1.10),false,0)
	_place_slot("korean_public_payphone_01",Vector3(-4.15,1.04,.4),Vector3(0.44, 0.82, 0.34),false,90)
	_place_slot("clipboard",Vector3(-2.61,.78,-1.26),Vector3(0.24, 0.03, 0.32),false,0)
	_place_slot("office_notepads",Vector3(-.653,.78,-4.51),Vector3(0.28, 0.06, 0.22),false,0)
	_place_slot("industrial_storage_cart",Vector3(-1.72,0,-3.2),Vector3(0.95, 0.92, 0.56),true,90)
	_place_slot("filmstrip_projector_8mm",Vector3(-.11,.78,-4.51),Vector3(0.34, 0.36, 0.22),false,90)
	_place_slot("mantel_clock_01",Vector3(.453,.78,-4.59),Vector3(0.36, 0.24, 0.14),false,0)
	_place_slot("wheelchair_01",Vector3(-1.5,0,-5.48),Vector3(0.68, 0.94, 1.02),true,15)
	_place_slot("old_bed_frame",Vector3(1.163,0,-5.38),Vector3(1.02, 0.96, 2.05),true,0)
	_place_slot("vintage_microscope",Vector3(4.725,.78,-3.38),Vector3(0.22, 0.38, 0.24),false,12)
	_place_slot("medical_tape",Vector3(4.941,.78,-3.39),Vector3(0.10, 0.06, 0.10),false,0)
	_place_slot("vintage_oil_lamp",Vector3(5.39,.78,-3.36),Vector3(0.18, 0.34, 0.18),false,0)
	_place_slot("street_lamp_01", Vector3(3.9, 0.0, -9.2), Vector3(0.65, 3.80, 0.65), false)
	# Extra M24 industrial density & steel ceiling trusses across Relay Station 09
	var r_anim := WorldAnimator.new()
	r_anim.name = "WorldAnimator"
	_world_root.add_child(r_anim)
	var steel_mat := PBRMaterialLoader.get_pbr_material("blue_metal_plate", Vector2(2.0, 1.0), Color(0.14, 0.17, 0.21))
	for bz in [-5.0, -1.8, 1.2]:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(10.0, 0.18, 0.20)
		b.mesh = bm
		b.position = Vector3(0.8, 3.05, bz)
		b.material_override = steel_mat
		_world_root.add_child(b)
	_place_slot("steel_frame_shelves_01",Vector3(5.55,0,1.74),Vector3(0.95, 1.75, 0.42),true,-90)
	_place_slot("steel_frame_shelves_02",Vector3(-3.93,0,-1.28),Vector3(0.95, 1.75, 0.42),true,90)
	_place_slot("classic_laptop",Vector3(3.49,.7875,1.48),Vector3(0.36, 0.24, 0.28),false,174)
	_place_slot("desk_lamp_arm_01",Vector3(2.996,.7875,1.69),Vector3(0.24, 0.52, 0.34),false,130)
	_place_slot("metal_tool_chest", Vector3(1.1, 0.0, -1.2), Vector3(0.65, 0.48, 0.36), true, 0.0)
	var crate := _place_slot("old_military_crate",Vector3(-1.15,0,-1.31),Vector3(.62,.40,.42),true,6)
	var top := _center_crate(crate,.74)
	_center_crate(_place_slot("wooden_crate_01",Vector3(-1.15,top,-1.31),Vector3(.45,.34,.38),false,-4),.51)
	_place_slot("industrial_wall_lamp", Vector3(-1.52, 2.25, 0.4), Vector3(0.18, 0.24, 0.20), false, 90.0)
	_place_slot("industrial_wall_lamp", Vector3(5.85, 2.25, 1.6), Vector3(0.18, 0.24, 0.20), false, -90.0)
	_place_slot("vintage_video_camera",Vector3(4.312,.78,-3.42),Vector3(0.24, 0.26, 0.34),false,174)
	var rl_lamp := _place_slot("hanging_industrial_lamp", Vector3(0.0, 2.59, -4.4), Vector3(0.40, 0.42, 0.40), false)
	r_anim.register_swaying_lamp(rl_lamp, 1.5)
	var tc_r := _place_slot("metal_trash_can",Vector3(4.79,0,2.37),Vector3(0.30, 0.40, 0.30),false,0)
	tc_r.scale *= .42


func _mount_machine(scene: PackedScene, id: String, anchor: Vector3, size: Vector3) -> StaticBody3D:
	var mount := StaticBody3D.new()
	mount.name = id
	mount.position = anchor
	mount.add_child(scene.instantiate())
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.position.y = size.y*.5
	mount.add_child(collision)
	_world_root.add_child(mount)
	return mount


func _install_station() -> void:
	var bench := preload("res://assets/original/relay_bench.glb")
	_mount_machine(bench,"ReelBench",Vector3(-.13,0,-4.5),Vector3(1.65,.78,.72))
	_mount_machine(bench,"Bench09",Vector3(4.83,0,-3.4),Vector3(1.65,.78,.72))
	_mount_machine(bench,"PhoneBench",Vector3(-2.708,0,-1.31),Vector3(1.65,.78,.72))
	var receiver := _mount_machine(preload("res://assets/original/relay_resonator.glb"),"KS78",Vector3(3.8,0,-5.12),Vector3(1.30,1.83,.72))
	preload("res://scripts/world/relay_evidence.gd").mark_coil(receiver)
	for spot in [Vector3(3.8,2.13,-4.36), Vector3(-.17,1.86,-3.99),Vector3(-3.65,2.23,.39),Vector3(3.03,1.43,1.38)]:
		var lamp := OmniLight3D.new()
		lamp.position = spot
		lamp.light_color = Color("ffb875") if spot.x>0 else Color("a0d7dd")
		lamp.light_energy = 1.12
		lamp.omni_range = 1.94
		lamp.omni_attenuation = 1.22
		_world_root.add_child(lamp)


func _center_crate(slot: AssetSlot, width: float) -> float:
	# Imported crates can contain offset geometry. Fit the rotated footprint,
	# moving the collision and the visible surface together.
	var bounds := AssetSlot.model_bounds(slot)
	bounds.position -= slot.position
	var ratio := minf(1.0,width/maxf(bounds.size.x,bounds.size.z))
	slot.scale *= ratio
	var center := bounds.get_center()*ratio
	slot.position -= Vector3(center.x,0,center.z)
	return bounds.end.y*ratio


func get_spawn_position() -> Vector3:
	return Vector3(CaseState.RELAY_ENTRY[0],CaseState.RELAY_ENTRY[1],CaseState.RELAY_ENTRY[2])


func _build_ten_clues_and_anomalies() -> void:
	var origin := Vector3(1.04,1.56,-1.807)
	var panel := _mount_machine(preload("res://assets/original/relay_panel.glb"),"Feeder",origin,Vector3(.84,1.20,.128))
	(panel.get_child(1) as CollisionShape3D).position = Vector3(0,0,.064)
	for side in [-1,1]:
		var id: String = CaseState.ORDER if side<0 else "clue_k3_generator_log"
		var x: float = side*.18
		_engrave(panel,Vector3(x,.467,.171),"A   /   1979" if side<0 else "B   /   104.7",.00065)
		_engrave(panel,Vector3(x,-.209,.138),"404    •    SEVK\n09.XI.26    N. ARSLAN" if side<0 else "B    /    03.14\nAKIM     •     2.7 A",.00043)
		interactables[id] = _add_inter("clue",id,origin+Vector3(x,-.303,.155),Vector3(.295,.385,.046))
	var glow := OmniLight3D.new()
	glow.position = Vector3(-.11,.04,.78)
	glow.light_color = Color("ffd49e")
	glow.light_energy = .75
	glow.omni_range = 1.57
	panel.add_child(glow)
	_install_dispatch()
	interactables["clue_k3_relay_tape"] = _add_inter("radio", "clue_k3_relay_tape", Vector3(4.1, 0.95, 1.5), Vector3(0.55, 0.35, 0.45))
	_install_safe()
	interactables["clue_k3_projector_reel"] = _add_inter("clue", "clue_k3_projector_reel", Vector3(-.11,.96,-4.51),Vector3(.56,.38,.35), true)
	interactables["clue_k3_false_transfer"] = _add_inter("clue", "clue_k3_false_transfer", Vector3(-.65,.85,-4.51),Vector3(.26,.16,.32))
	interactables["clue_k3_mirror_cctv"] = _add_inter("clue", "clue_k3_mirror_cctv", Vector3(5.86,1.76,-4.97),Vector3(.10,1.25,1.42))
	interactables["clue_k3_burned_badge"] = _add_inter("clue", "clue_k3_burned_badge", Vector3(-3.83,3.14,6.37), Vector3(.16,.31,.27), true)
	interactables["clue_k3_copper_coil"] = _add_inter("clue", "clue_k3_copper_coil", Vector3(3.8,1.21,-4.74),Vector3(.91,1.05,.19), true)

	for ucfg in [
		{"cid": "clue_k3_generator_log", "pos": origin+Vector3(.18,-.31,.15), "kind": "ward_warning"},
		{"cid": "clue_k3_mirror_cctv", "pos": Vector3(5.895,1.68,-4.97), "kind": "relay_warning"},
		{"cid": "clue_k3_copper_coil", "pos": Vector3(3.8, .38, -4.714), "kind": "ks78_stamp"},
	]:
		var uv := UVRevealSurface.new()
		uv.clue_id = ucfg["cid"]
		uv.pattern_kind = ucfg["kind"]
		uv.position = ucfg["pos"]
		if uv.pattern_kind == "relay_warning":
			uv.rotation.y = -PI*.5
			uv.surface_size = Vector2(.84,.395)
		if uv.clue_id == "clue_k3_generator_log":
			uv.surface_size = Vector2(.256,.128)
		_world_root.add_child(uv)

	for pcfg in [
		{"cid": "clue_k3_mirror_cctv", "pos": Vector3(6.24,1.66,-5.13)},
		{"cid": "clue_k3_copper_coil", "pos": Vector3(3.8,1.24,-4.68)},
	]:
		var sil := PhotoAnomalySilhouette.new()
		sil.clue_id = pcfg["cid"]
		sil.position = pcfg["pos"]
		if sil.clue_id == "clue_k3_mirror_cctv":
			sil.silhouette_size = Vector2(.58,1.12)
			sil.through_glass = _world_root.get_node("Architecture/RelaySash2/Glazing")
		_world_root.add_child(sil)
		if sil.clue_id == "clue_k3_mirror_cctv":
			# Keep the physics-aware framing checks, replace the stock quad.
			sil.mesh = null
			sil.material_override = null
			var echo := preload("res://assets/original/relay_afterimage.glb").instantiate()
			sil.add_child(echo)
			echo.rotation.y = -PI*.5
			var film := ShaderMaterial.new()
			film.shader = preload("res://shaders/relay_afterimage.gdshader")
			for part: MeshInstance3D in echo.find_children("*","MeshInstance3D",true,false):
				part.layers = 2
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				part.material_override = film

	var emf := EMFSource.new()
	emf.clue_id = "clue_k3_copper_coil"
	emf.position = Vector3(3.8,1.05,-4.72)
	_world_root.add_child(emf)


func _build_lights_and_audio() -> void:
	# Battery circuits survive a mains failure.
	for source in [Vector3(0,2.29,-1.54),Vector3(-1.26,2.15,1.71),Vector3(3.8,2.3,-2.21)]:
		var light := OmniLight3D.new()
		light.position = source
		light.light_color = Color("ff7135") if source.x >= 0 else Color("78dbf8")
		light.light_energy = 1.35
		light.omni_range = 2.85
		light.omni_attenuation = 1.45
		_world_root.add_child(light)
	for cfg in [
		{"pos": Vector3(0.0, 2.7, 0.5), "shadow": true},
		{"pos": Vector3(3.8, 2.7, 0.5), "shadow": true},
		{"pos": Vector3(4.0, 2.7, -4.4), "shadow": true},
		{"pos": Vector3(-0.2, 2.7, -4.4), "shadow": false},
		{"pos": Vector3(-3.0, 2.7, 0.0), "shadow": false},
	]:
		var l := OmniLight3D.new()
		l.position = cfg["pos"]
		l.light_color = Color("c1e4ee") if l.position.x > 2.0 else Color("ffd6ab")
		l.light_energy = 1.35
		l.omni_range = 4.1
		l.shadow_enabled = bool(cfg["shadow"])
		l.set_meta("base_energy", 1.35)
		_world_root.add_child(l)
		_powered_lights.append(l)

	var occ := OccludedAudioPlayer3D.new()
	occ.audio_id = "sfx_radio_1047"
	occ.base_bus = &"Room_Dry"
	occ.position = Vector3(4.1, 0.95, 1.5)
	_world_root.add_child(occ)
	occluded_players["sfx_radio_1047"] = occ


func _place_slot(aid: String, pos: Vector3, sz: Vector3, col: bool = true, yaw_deg: float = 0.0) -> AssetSlot:
	var s := AssetSlot.new()
	s.asset_id = aid
	s.name = aid
	s.expected_size_m = sz
	s.generate_collision = col
	s.position = pos
	s.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	_world_root.add_child(s,true)
	# Preserve proportions, but cap the oversize source collections and
	# attach tabletop assets to their measured centre, not the artist pivot.
	var caps := {"steel_frame_shelves_01":1.96,"hanging_industrial_lamp":.53,"industrial_storage_cart":.86,
		"classic_laptop":.33,"vintage_radio_transceiver":.325,"desk_lamp_arm_01":.53,
		"vintage_oil_lamp":.49,"metal_stool_01":.65,"ceiling_fan":.41}
	if aid in caps or aid in ["cassette_player","filmstrip_projector_8mm","vintage_video_camera","korean_public_payphone_01","metal_trash_can","metal_office_desk"]:
		var box := AssetSlot.model_bounds(s)
		var scale_factor := minf(1.,float(caps.get(aid,box.size.y))/maxf(.001,box.size.y))
		var off := box.get_center()-pos
		s.scale *= scale_factor
		s.position -= Vector3(off.x,0,off.z)*scale_factor
	asset_slots.append(s)
	return s


func _add_inter(kind_name: String, tid: String, pos: Vector3, sz: Vector3, insp3d: bool = false) -> Interactable:
	var inter := Interactable.new()
	inter.name = "Inter_%s" % tid
	inter.kind = kind_name
	inter.target_id = tid
	inter.inspect_3d = insp3d
	inter.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	inter.add_child(cs)
	_world_root.add_child(inter)
	return inter


func _on_power_changed(on: bool) -> void:
	for l in _powered_lights:
		l.visible = on



func get_room_id_at(pos: Vector3) -> String:
	if pos.z < -1.9:
		return "transmitter_deck" if pos.x >= 1.9 else "archive_vault"
	if pos.x < -1.65:
		return "antenna_stairwell"
	return "relay_control" if pos.x >= 1.65 else "generator_bay"


func get_ambient_temperature_c(pos: Vector3) -> float:
	var base := 11.2
	var d := pos.distance_to(Vector3(3.8, 0.25, -5.0))
	if d < 4.5:
		var t := clampf(1.0 - d / 4.5, 0.0, 1.0)
		base -= t * t * 15.0
	return base


func get_blueprint_rooms() -> Array[Dictionary]:
	return [
		{"id": "antenna_stairwell", "label": "STAIRS", "rect": Rect2(-4.4, -1.9, 2.75, 9.05)},
		{"id": "generator_bay", "label": "GEN BAY", "rect": Rect2(-1.65, -1.9, 3.3, 4.7)},
		{"id": "relay_control", "label": "CONTROL", "rect": Rect2(1.65, -1.9, 4.35, 4.7)},
		{"id": "archive_vault", "label": "ARCHIVE", "rect": Rect2(-2.3, -6.7, 4.2, 4.8)},
		{"id": "transmitter_deck", "label": "TRANSMIT", "rect": Rect2(1.9, -6.7, 4.1, 4.8)},
	]


func _engrave(parent: Node3D, pos: Vector3, caption: String, scale_px: float) -> void:
	var label := Label3D.new()
	label.text = caption
	label.position = pos
	label.font_size = 48
	label.pixel_size = scale_px
	label.outline_size = 0
	label.modulate = Color("191610")
	parent.add_child(label)


func _install_safe() -> void:
	var origin := Vector3(5.14,1.26,-1.807)
	var safe := _mount_machine(preload("res://assets/original/relay_safe.glb"),"Archive09",origin,Vector3(.88,1.08,.26))
	(safe.get_child(1) as CollisionShape3D).position = Vector3(0,-.25,.13)
	var pivot := Node3D.new()
	safe.add_child(pivot)
	var hatch := Interactable.new()
	hatch.kind = "drawer"
	hatch.name = "SecurityHatch"
	hatch.target_id = "drawer_relay"
	hatch.slide_offset = Vector3.DOWN*.48
	hatch.is_locked = not get_node("/root/GameSession").case_state.relay_unlocked()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(.765,.454,.174)
	cs.shape = shape
	cs.position.z = .493
	hatch.add_child(cs)
	pivot.add_child(hatch)
	hatch.collision_layer = 3
	hatch.guard_motion(cs)
	safe.find_child("Shutter",true,false).reparent(hatch,false)
	_engrave(safe,Vector3(0,.25,.426),"K A R A S U     •     R – 09",.00074)
	_engrave(hatch,Vector3(-.143,.093,.489),"GİRİŞ / AKTARMA\nYALNIZ NUMARALAR",.00055)
	for i in 12:
		_engrave(hatch,Vector3(.102+.072*(i%3),.116-.077*floori(i/3.0),.527),"123456789×0✓"[i],.0008)
	_engrave(safe,Vector3(0,.034,.274),"09.XI.2026\nKS–78 / 01    GÖVDE\nKS–78 / 02    BOBİN\nN. ARSLAN",.00048)
	interactables[hatch.target_id] = hatch
	var id := "clue_k3_safe_manifest"
	var sheet := _add_inter("clue",id,origin+Vector3(0,0,.31),Vector3(.30,.382,.084))
	interactables[id] = sheet
	hatch.travel_changed.connect(func(fraction: float) -> void:
		sheet.collision_layer = 2 if fraction >= CaseState.RELAY_CLEARANCE else 0
	)
	hatch.bind_pivot(pivot)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0,.47,.86)
	lamp.light_color = Color("ffdfa8")
	lamp.light_energy = 1.25
	lamp.omni_range = 1.68
	safe.add_child(lamp)


func _install_dispatch() -> void:
	var printer := _mount_machine(preload("res://assets/original/relay_printer.glb"),"Counterfoil",Vector3(-4.304,1.48,.87),Vector3(.263,.33,.13))
	printer.rotation.y = PI*.5
	(printer.get_child(1) as CollisionShape3D).position = Vector3(0,0,.065)
	_engrave(printer,Vector3(0,.078,.146),"KARASU   /   PTT\n03.13",.00045)
	var slip := MeshInstance3D.new()
	slip.name = "PaperFeed"
	var paper := QuadMesh.new()
	paper.size = Vector2(.173,.21)
	slip.mesh = paper
	var stock := StandardMaterial3D.new()
	stock.albedo_color = Color("ece0bc")
	slip.material_override = stock
	slip.position = Vector3(0,-.136,.179)
	printer.add_child(slip)
	_engrave(slip,Vector3(0,0,.003),"14 XI 26\n03.13\n\nB–17   >   R–09",.00036)
	interactables[CaseState.SLIP] = _add_inter("clue",CaseState.SLIP,Vector3(-4.12,1.35,.87),Vector3(.074,.403,.26))
	interactables[CaseState.SLIP].handling.connect(func(amount: float) -> void:
		var feed := floorf(amount*12.)/12.
		slip.position.y = -.136-.105*feed
		slip.rotation.x = -.24*feed
	)
	var board := _mount_machine(preload("res://assets/original/relay_dispatch.glb"),"RoofRoutes",Vector3(5.9,1.55,-.29),Vector3(1.11,.82,.11))
	board.rotation.y = -PI*.5
	(board.get_child(1) as CollisionShape3D).position = Vector3(0,0,.055)
	_engrave(board,Vector3(0,.303,.108),"09    /    ÇATI    •    ACİL SEVK",.00122)
	for side in [-1,1]:
		var x: float = side*.254
		_engrave(board,Vector3(x,-.114,.108),"A   /   SU DEPOSU" if side<0 else "B–17   /   SERVİS",.00092)
		var key := preload("res://scripts/world/relay_call_key.gd").new()
		key.kind = "dispatch"
		key.entrance = "tank" if side<0 else "adjacent"
		key.target_id = "dispatch_"+key.entrance
		key.position = Vector3(x,-.254,.195)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(.357,.248,.072)
		cs.shape = shape
		key.add_child(cs)
		key.lamp = StandardMaterial3D.new()
		key.lamp.emission_enabled = true
		var lens := MeshInstance3D.new()
		var bulb := SphereMesh.new()
		bulb.radius = .019
		bulb.height = .038
		lens.mesh = bulb
		lens.material_override = key.lamp
		lens.position = Vector3(side*.419,-.285,.174)
		board.add_child(lens)
		board.add_child(key)
		interactables[key.target_id] = key
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("b8d6ff")
	lamp.position = Vector3(0,.45,.69)
	lamp.light_energy = .21
	lamp.omni_range = 1.46
	board.add_child(lamp)


func _build_access_stair(arch: Node3D, wall: Material, deck: Material, roof: Material) -> void:
	const ART := preload("res://scripts/world/relay_evidence.gd")
	var stairs := preload("res://assets/original/relay_stair.glb").instantiate() as Node3D
	stairs.position = Vector3(-3,0,2.8)
	arch.add_child(stairs)
	for part: MeshInstance3D in stairs.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var surface := part.mesh.surface_get_material(i)
			if surface.resource_name.begins_with("Frosted"):
				var diffuser := surface.duplicate() as StandardMaterial3D
				diffuser.emission_enabled = true
				diffuser.emission = Color("ffeecb")
				diffuser.emission_energy_multiplier = 3.
				part.set_surface_override_material(i,diffuser)
	# Continuous walk surface under eleven detailed nosings, flush at both ends.
	var run := Vector3(0,1.87,2.97)
	var ramp := StaticBody3D.new()
	ramp.name = "SteelFlight"
	ramp.rotation.x = -atan2(run.y,run.z)
	ramp.position = stairs.position+run*.5-ramp.basis.y*.09
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.93,.18,run.length())
	cs.shape = shape
	ramp.add_child(cs)
	arch.add_child(ramp)
	WorldOptHelper.tag_surface(ramp,"metal")
	var landing := _add_slab(arch,"Landing09",Vector3(-3,1.79,6.46),Vector3(1.94,.16,1.38),deck)
	WorldOptHelper.tag_surface(landing,"metal")
	_add_wall(arch,"FlightWest",Vector3(-4.05,2.41,4.98),Vector3(.18,4.82,4.54),wall)
	_add_wall(arch,"FlightEast",Vector3(-1.95,2.41,4.98),Vector3(.18,4.82,4.54),wall)
	_add_wall(arch,"RoofEnd",Vector3(-3,2.41,7.15),Vector3(1.94,4.82,.18),wall)
	_add_wall(arch,"StairHead",Vector3(-3,4.01,2.8),Vector3(1.94,1.62,.18),wall)
	_add_slab(arch,"RoofHood",Vector3(-3,4.89,4.98),Vector3(2.28,.16,4.54),roof)
	for side in [-1,1]:
		var guard := CollisionShape3D.new()
		var rail := BoxShape3D.new()
		rail.size = Vector3(.148,3.43,3.48)
		guard.shape = rail
		guard.position = Vector3(side*.893,-.1,-2.15)
		landing.add_child(guard)
	var door := preload("res://assets/original/relay_leaf.glb").instantiate() as Node3D
	door.name = "SealedRoof"
	door.position = Vector3(-3,2.99,7.015)
	door.rotation.y = PI
	arch.add_child(door)
	ART.label(door,Vector3(0,.533,.05),"R–09   /   ÇATI",.00137,Color("f5d298"))
	var seal := ART.label(door,Vector3(0,-.31,.232),"MÜHÜRLÜ",.00106,Color("ffe9c8"))
	seal.name = "Seal"
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("121616")
	dark.roughness = .92
	_add_slab(arch,"SealBar",Vector3(-3,2.68,6.91),Vector3(1.30,.122,.112),dark)

	var reader := _add_slab(arch,"BadgeReader",Vector3(-3.925,3.25,6.37),Vector3(.085,.48,.24),dark)
	var badge := ART.badge()
	badge.rotation.y = PI*.5
	badge.position = Vector3(.06,-.109,0)
	reader.add_child(badge)
	var scan := ART.label(reader,Vector3(.046,.096,0),"14 XI 2026\nN. ARSLAN",.00036,Color("f4cf73"))
	scan.rotation.y = PI*.5
	for position in [Vector3(-3.61,2.39,3.42),Vector3(-2.39,3.93,6.26)]:
		var light := OmniLight3D.new()
		light.position = position
		light.light_color = Color("93cced") if position.z<5 else Color("ff7844")
		light.light_energy = 1.58
		light.omni_range = 3.6
		arch.add_child(light)
