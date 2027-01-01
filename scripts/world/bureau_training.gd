class_name BureauTraining
extends Node3D

## Case 00 — Bureau Field Training & Calibration Room (3-minute streamer-friendly onboarding).
## 2 interconnected bays (Training Bay + Darkroom Mockup) using verified Poly Haven AssetSlots,
## BoxOccluder3D walls, DynamicShadowManager (<=4 shadows), ReflectionProbes, UV/EMF/Photo targets,
## and unfinished_office_night HDRI. Zero box/cylinder furniture!

const CEILING_H := 2.9
const WALL_T := 0.16

var _powered_lights: Array[Light3D] = []
var interactables: Dictionary = {}
var asset_slots: Array[AssetSlot] = []
var reflection_probes: Array[ReflectionProbe] = []
var decals: Array[Decal] = []
var occluded_players: Dictionary = {}

@onready var _world_root: Node3D = Node3D.new()


func _ready() -> void:
	_world_root.name = "GeneratedBureauTraining"
	add_child(_world_root)
	_setup_env()
	_build_architecture()
	_build_probes_and_decals()
	_build_slots_and_clues()
	_build_lights()
	preload("res://scripts/world/field_stations.gd").install(_world_root, "training")
	WorldOptHelper.ensure_shadow_manager(_world_root, 4)

	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		gs.ensure_active_case()
		gs.power_changed.connect(_on_power_changed)
		_on_power_changed(bool(gs.case_state.power_on))
	else:
		_on_power_changed(false)


func _setup_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var proc := ProceduralSkyMaterial.new()
	proc.sky_top_color = Color(0.02, 0.03, 0.05)
	proc.sky_horizon_color = Color(0.04, 0.06, 0.09)
	sky.sky_material = proc
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.volumetric_fog_density = 0.012
	we.environment = env
	_world_root.add_child(we)


func _build_architecture() -> void:
	var arch := Node3D.new()
	arch.name = "Architecture"
	_world_root.add_child(arch)

	var mat_wall := PBRMaterialLoader.get_pbr_material("cracked_concrete_wall", Vector2(2.2, 1.4), Color(0.26, 0.28, 0.30))
	var mat_floor := PBRMaterialLoader.get_pbr_material("anti_slip_concrete", Vector2(3.0, 3.0), Color(0.20, 0.22, 0.24))
	var mat_ceil := PBRMaterialLoader.get_pbr_material("asbestos_sheet", Vector2(2.5, 2.5), Color(0.22, 0.22, 0.24))

	# Floor & Ceiling covering Training Bay (z[-2.5, 2.5], x[-3.5, 3.5]) & Darkroom (z[-6.5, -2.5], x[-3.5, 3.5])
	var floor_body := _add_slab(arch, "Floor_Training", Vector3(0.0, -0.08, -2.0), Vector3(7.2, 0.16, 9.2), mat_floor)
	WorldOptHelper.tag_surface(floor_body, "concrete")
	_add_slab(arch, "Ceiling_Training", Vector3(0.0, CEILING_H + 0.08, -2.0), Vector3(7.2, 0.16, 9.2), mat_ceil)

	# Outer walls with BoxOccluder3D
	_add_wall(arch,"Wall_S",Vector3(-1.6,1.45,2.5),Vector3(4.,2.9,WALL_T),mat_wall)
	_add_wall(arch,"Wall_S_R",Vector3(2.6,1.45,2.5),Vector3(2.,2.9,WALL_T),mat_wall)
	_add_wall(arch,"Wall_S_Header",Vector3(1,2.59,2.5),Vector3(1.2,.62,WALL_T),mat_wall)
	preload("res://scripts/world/field_annex.gd").attach(arch,"training",Vector3(1,0,2.5),PI,1.2)
	_add_wall(arch, "Wall_N", Vector3(0.0, CEILING_H * 0.5, -6.5), Vector3(7.2, CEILING_H, WALL_T), mat_wall)
	_add_wall(arch, "Wall_W", Vector3(-3.5, CEILING_H * 0.5, -2.0), Vector3(WALL_T, CEILING_H, 9.0), mat_wall)
	_add_wall(arch, "Wall_E", Vector3(3.5, CEILING_H * 0.5, -2.0), Vector3(WALL_T, CEILING_H, 9.0), mat_wall)
	# Partition between Training Bay & Darkroom with center doorway
	_add_wall(arch, "Wall_Mid_L", Vector3(-2.0, CEILING_H * 0.5, -2.5), Vector3(3.0, CEILING_H, WALL_T), mat_wall)
	_add_wall(arch, "Wall_Mid_R", Vector3(2.0, CEILING_H * 0.5, -2.5), Vector3(3.0, CEILING_H, WALL_T), mat_wall)
	_add_wall(arch, "DarkroomLintel", Vector3(0,2.59,-2.5),Vector3(1,.62,WALL_T),mat_wall)
	preload("res://scripts/world/wing_portal.gd").new().fit(arch,Vector3(0,0,-2.42),1.,Color("9b3128"),"00   KARANLIK ODA","00   DARKROOM")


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


func _build_probes_and_decals() -> void:
	for cfg in [
		{"name": "Probe_TrainingBay", "pos": Vector3(0.0, 1.45, 0.0), "sz": Vector3(7.0, 2.9, 5.0)},
		{"name": "Probe_DarkroomSim", "pos": Vector3(0.0, 1.45, -4.5), "sz": Vector3(7.0, 2.9, 4.0)},
	]:
		var rp := ReflectionProbe.new()
		rp.name = cfg["name"]
		rp.position = cfg["pos"]
		rp.size = cfg["sz"]
		rp.box_projection = true
		rp.interior = true
		_world_root.add_child(rp)
		reflection_probes.append(rp)

	var d := Decal.new()
	d.name = "Decal_TrainingStain"
	d.position = Vector3(-3.38, 1.1, 0.4)
	d.rotation_degrees = Vector3(0.0, 90.0, -90.0)
	d.size = Vector3(1.2, 0.4, 1.6)
	PBRMaterialLoader.apply_ambientcg_decal(d, "Leaking014A")
	_world_root.add_child(d)
	decals.append(d)


func _build_slots_and_clues() -> void:
	var t_anim := WorldAnimator.new()
	t_anim.name = "WorldAnimator"
	_world_root.add_child(t_anim)

	var steel_mat := PBRMaterialLoader.get_pbr_material("blue_metal_plate", Vector2(2.0, 1.0), Color(0.14, 0.17, 0.21))
	for bz in [-4.5, -1.2, 1.4]:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(6.8, 0.16, 0.18)
		b.mesh = bm
		b.position = Vector3(0.0, 2.74, bz)
		b.material_override = steel_mat
		_world_root.add_child(b)

	# Real Live Planar Reflection Mirror in Darkroom calibration bay!
	var tut_mirror := LiveMirror.new()
	tut_mirror.name = "TrainingMirrorGlass"
	tut_mirror.mirror_size = Vector2(0.58, 0.80)
	tut_mirror.position = Vector3(0.0, 1.48, -6.24)
	tut_mirror.rotation_degrees = Vector3(0.0, 0.0, 0.0)
	_world_root.add_child(tut_mirror)

	_place_slot("metal_office_desk", Vector3(-1.4, 0.0, 0.2), Vector3(1.5, 0.78, 0.78))
	_place_slot("modern_arm_chair_01", Vector3(-1.48, 0.0, 1.1), Vector3(0.68, 0.88, 0.68), true, 180.0)
	_place_slot("classic_laptop", Vector3(-1.54, 0.789, -0.055), Vector3(0.36, 0.24, 0.28), false, 10.0)
	_place_slot("desk_lamp_arm_01", Vector3(-2.1, 0.789, 0.03), Vector3(0.24, 0.52, 0.34), false, 45.0)
	_place_slot("Camera_01", Vector3(-1.85, 0.789, 0.42), Vector3(0.16, 0.12, 0.14), false, -25.0)
	_place_slot("clipboard", Vector3(-1.52, 0.789, 0.39), Vector3(0.24, 0.03, 0.32), false)
	_place_slot("office_notepads", Vector3(-1.17, 0.789, 0.42), Vector3(0.28, 0.06, 0.22), false)
	_place_slot("vintage_radio_transceiver", Vector3(-0.85, 0.789, -0.02), Vector3(0.42, 0.24, 0.28), false)
	_place_slot("steel_frame_shelves_01", Vector3(-3.0, 0.0, -1.2), Vector3(0.95, 1.75, 0.42), true, 90.0)
	_place_slot("steel_frame_shelves_02", Vector3(2.9, 0.0, -1.2), Vector3(0.95, 1.75, 0.42), true, -90.0)
	_place_slot("metal_tool_chest", Vector3(2.8, 0.0, 1.8), Vector3(0.65, 0.48, 0.36), true, -90.0)
	_place_slot("old_military_crate", Vector3(-2.95, 0.0, 0.26), Vector3(0.62, 0.40, 0.42), true, 22.0)
	_place_slot("korean_fire_extinguisher_01", Vector3(3.1, 0.0, 0.1), Vector3(0.20, 0.56, 0.20), false)
	_place_slot("fire_alarm", Vector3(-3.36, 1.62, 0.6), Vector3(0.16, 0.22, 0.10), false, 90.0)
	_place_slot("industrial_wall_lamp", Vector3(-3.36, 2.08, -0.4), Vector3(0.18, 0.24, 0.20), false, 90.0)
	_place_slot("modular_pipes", Vector3(-3.32, 2.24, -3.5), Vector3(0.22, 0.22, 3.0), false, 90.0)
	_place_slot("power_box_01", Vector3(3.32, 1.25, 0.8), Vector3(0.42, 0.56, 0.22), false, -90.0)
	_place_slot("ornate_mirror_01", Vector3(0.0, 1.35, -6.32), Vector3(0.65, 0.90, 0.06), false)
	_place_slot("wooden_crate_01", Vector3(-2.4, 0.0, -5.6), Vector3(0.46, 0.34, 0.38), true, 15.0)
	_place_slot("old_military_crate",Vector3(1.91,0,-4.6),Vector3(.68,.61,.49))
	_place_slot("brass_candleholders",Vector3(1.91,.613,-4.6),Vector3(.34,.43,.2),false, -70.)
	var t_lamp := _place_slot("hanging_industrial_lamp", Vector3(0.0, 2.35, 0.0), Vector3(0.42, 0.55, 0.42), false)
	t_anim.register_swaying_lamp(t_lamp, 1.2)
	var t_lamp2 := _place_slot("hanging_industrial_lamp", Vector3(0.0, 2.35, -4.5), Vector3(0.42, 0.55, 0.42), false)
	t_anim.register_swaying_lamp(t_lamp2, 1.4)

	# Breaker interactable
	var brk := _add_inter("breaker", "breaker_main", Vector3(3.25, 1.45, 0.8), Vector3(0.45, 0.60, 0.30))
	interactables["breaker_main"] = brk

	# 5 Calibration Clues
	interactables["clue_tut_brief"] = _add_inter("clue", "clue_tut_brief", Vector3(-1.52, 0.82, 0.39), Vector3(0.29, 0.14, 0.34))
	interactables["clue_tut_uv"] = _add_inter("clue", "clue_tut_uv", Vector3(1.5, 1.2, -2.35), Vector3(0.6, 0.5, 0.25))
	interactables["clue_tut_camera"] = _add_inter("clue", "clue_tut_camera", Vector3(0.0, 1.45, -6.25), Vector3(0.75, 0.95, 0.25))
	interactables["clue_tut_emf"] = _add_inter("clue", "clue_tut_emf", Vector3(1.91, .83, -4.6), Vector3(0.5, 0.5, 0.5), true)
	interactables["clue_tut_radio"] = _add_inter("radio", "clue_tut_radio", Vector3(-0.9, 0.90, 0.1), Vector3(0.5, 0.35, 0.4))

	var uv := UVRevealSurface.new()
	uv.clue_id = "clue_tut_uv"
	uv.pattern_kind = "ks78_stamp"
	uv.position = Vector3(1.5, 1.25, -2.38)
	_world_root.add_child(uv)

	var sil := PhotoAnomalySilhouette.new()
	sil.clue_id = "clue_tut_camera"
	sil.position = Vector3(0.0, 1.45, -6.12)
	_world_root.add_child(sil)

	var emf := EMFSource.new()
	emf.clue_id = "clue_tut_emf"
	emf.position = Vector3(1.91, .83, -4.6)
	_world_root.add_child(emf)


func _place_slot(aid: String, pos: Vector3, sz: Vector3, col: bool = true, yaw_deg: float = 0.0) -> AssetSlot:
	var s := AssetSlot.new()
	s.asset_id = aid
	s.fit_footprint = aid in ["steel_frame_shelves_01", "steel_frame_shelves_02", "old_military_crate"]
	s.fit_scale_to_expected = s.fit_footprint or aid in ["classic_laptop", "vintage_radio_transceiver",
			"hanging_industrial_lamp","desk_lamp_arm_01","brass_candleholders"]
	s.expected_size_m = sz
	s.generate_collision = col
	s.position = pos
	s.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	_world_root.add_child(s)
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


func _build_lights() -> void:
	for cfg in [
		{"pos": Vector3(0.0, 2.55, 0.0), "energy": 1.6, "shadow": true},
		{"pos": Vector3(0.0, 2.55, -4.5), "energy": 1.2, "shadow": true},
	]:
		var l := OmniLight3D.new()
		l.position = cfg["pos"]
		l.light_color = Color("#ffbe76")
		l.light_energy = float(cfg["energy"])
		l.omni_range = 7.5
		l.shadow_enabled = bool(cfg["shadow"])
		l.set_meta("base_energy", float(cfg["energy"]))
		_world_root.add_child(l)
		_powered_lights.append(l)


func _on_power_changed(on: bool) -> void:
	for l in _powered_lights:
		l.visible = on


func get_room_id_at(pos: Vector3) -> String:
	return "darkroom_sim" if pos.z < -2.5 else "training_bay"


func get_ambient_temperature_c(pos: Vector3) -> float:
	var d := pos.distance_to(Vector3(1.91, .83, -4.6))
	return 17.5 - clampf(1.0 - d / 3.5, 0.0, 1.0) * 18.0


func get_blueprint_rooms() -> Array[Dictionary]:
	return [
		{"id": "training_bay", "label": "TRAINING", "rect": Rect2(-3.5, -2.5, 7.0, 5.0)},
		{"id": "darkroom_sim", "label": "DARKROOM", "rect": Rect2(-3.5, -6.5, 7.0, 4.0)},
	]
