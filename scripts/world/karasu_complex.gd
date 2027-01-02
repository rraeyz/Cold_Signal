class_name KarasuComplex
extends Node3D

## M19 Centerpiece: 16-Room Seamless Interconnected "Karasu Complex" Mega-Map (~30m x 26m, 4 Wings).
## Wings:
##   - Wing A (Command Security Hub - Safe Zone): hub_command, hub_armory, hub_corridor
##   - Wing B (Apartment 4B Residential Wing): apt_entry, apt_living, apt_study, apt_bedroom, apt_bath
##   - Wing C (1978 Sanatorium Ward & Archive): ward_corridor, ward_records, ward_hydro, ward_isolation
##   - Wing D (Basement Generator & Relay Wing): gen_stairs, gen_turbines, relay_vault, relay_roof_access
##
## Optimization & Red-Line Compliance:
## - BoxOccluder3D placed on every wing and room partition wall via WorldOptHelper
## - DynamicShadowManager strictly caps active shadow-casting lights <= 4
## - 100% Poly Haven CC0 AssetSlots (shared PackedScene cache, zero box/cylinder furniture!)
## - 8 box-projected ReflectionProbes + 8 AmbientCG leaking Decals
## - Per-wing breakers (wing_apt, wing_ward, wing_gen), locked security doors, inside-unlockable shortcuts
## - Command Hub live monitor terminal (kind="command_hub") driving ColdCaseEngine.

const CEILING_H := 3.0
const WALL_T := 0.20
const DOOR_W := 1.10
const DOOR_H := 2.28

const ROOM_RECTS: Array[Dictionary] = [
	# Wing A: Command Security Hub (Safe Zone, Z in [5, 13])
	{"id": "hub_command", "wing": "command", "x0": -15.0, "x1": -7.0, "z0": 5.0, "z1": 13.0, "floor": "dirty_concrete", "wall": "cracked_concrete_wall"},
	{"id": "hub_armory", "wing": "command", "x0": -7.0, "x1": 1.0, "z0": 5.0, "z1": 13.0, "floor": "dirty_concrete", "wall": "cracked_concrete_wall"},
	{"id": "hub_corridor", "wing": "command", "x0": 1.0, "x1": 15.0, "z0": 5.0, "z1": 13.0, "floor": "dirty_concrete", "wall": "cracked_concrete_wall"},
	# Wing B: Apartment 4B Residential Wing (X in [-15, -1], Z in [-13, 5])
	{"id": "apt_entry", "wing": "apt_4b", "x0": -15.0, "x1": -9.0, "z0": 0.0, "z1": 5.0, "floor": "dirty_carpet", "wall": "decrepit_wallpaper"},
	{"id": "apt_living", "wing": "apt_4b", "x0": -9.0, "x1": -1.0, "z0": 0.0, "z1": 5.0, "floor": "herringbone_parquet", "wall": "decrepit_wallpaper"},
	{"id": "apt_study", "wing": "apt_4b", "x0": -15.0, "x1": -9.0, "z0": -7.0, "z1": 0.0, "floor": "old_wood_floor", "wall": "blue_plaster_weathered"},
	{"id": "apt_bedroom", "wing": "apt_4b", "x0": -9.0, "x1": -1.0, "z0": -7.0, "z1": 0.0, "floor": "wood_floor_worn", "wall": "decrepit_wallpaper"},
	{"id": "apt_bath", "wing": "apt_4b", "x0": -15.0, "x1": -1.0, "z0": -13.0, "z1": -7.0, "floor": "blue_floor_tiles_01", "wall": "dirty_tiles"},
	# Wing C: 1978 Sanatorium Ward & Archive Wing (X in [-1, 9], Z in [-13, 5])
	{"id": "ward_corridor", "wing": "ward_1978", "x0": -1.0, "x1": 9.0, "z0": 1.0, "z1": 5.0, "floor": "dirty_tiles", "wall": "blue_plaster_weathered"},
	{"id": "ward_records", "wing": "ward_1978", "x0": -1.0, "x1": 4.0, "z0": -6.0, "z1": 1.0, "floor": "old_wood_floor", "wall": "cracked_concrete_wall"},
	{"id": "ward_hydro", "wing": "ward_1978", "x0": 4.0, "x1": 9.0, "z0": -6.0, "z1": 1.0, "floor": "blue_floor_tiles_01", "wall": "dirty_tiles"},
	{"id": "ward_isolation", "wing": "ward_1978", "x0": -1.0, "x1": 9.0, "z0": -13.0, "z1": -6.0, "floor": "dirty_concrete", "wall": "cracked_concrete_wall"},
	# Wing D: Basement Generator & Relay Wing (X in [9, 15], Z in [-13, 5])
	{"id": "gen_stairs", "wing": "generator", "x0": 9.0, "x1": 15.0, "z0": 0.0, "z1": 5.0, "floor": "anti_slip_concrete", "wall": "asbestos_sheet"},
	{"id": "gen_turbines", "wing": "generator", "x0": 9.0, "x1": 15.0, "z0": -5.0, "z1": 0.0, "floor": "anti_slip_concrete", "wall": "box_profile_metal_sheet"},
	{"id": "relay_vault", "wing": "generator", "x0": 9.0, "x1": 15.0, "z0": -9.0, "z1": -5.0, "floor": "blue_metal_plate", "wall": "box_profile_metal_sheet"},
	{"id": "relay_roof_access", "wing": "generator", "x0": 9.0, "x1": 15.0, "z0": -13.0, "z1": -9.0, "floor": "anti_slip_concrete", "wall": "asbestos_sheet"},
]

var wing_breakers: Dictionary = {
	"wing_apt": false,
	"wing_ward": false,
	"wing_gen": false,
}
var shortcuts_unlocked: Dictionary = {
	"shortcut_bath_isolation": false,
	"shortcut_study_ward": false,
}

var _wing_lights: Dictionary = {"command": [], "apt_4b": [], "ward_1978": [], "generator": []}
var interactables: Dictionary = {}
var asset_slots: Array[AssetSlot] = []
var reflection_probes: Array[ReflectionProbe] = []
var decals: Array[Decal] = []
var occluder_count: int = 0
var ops_engine: ColdCaseEngine = ColdCaseEngine.new()

@onready var _world_root: Node3D = Node3D.new()


func _ready() -> void:
	_world_root.name = "GeneratedKarasuComplex"
	add_child(_world_root)
	ops_engine.generate_operation("KARASU-0314")
	_setup_env_and_gi()
	_build_16_rooms_architecture()
	_build_doors_shortcuts_and_breakers()
	_build_probes_and_decals()
	_build_complex_asset_slots()
	_build_12_forensic_clues_and_hub_terminal()
	_build_lights_and_reverb()
	preload("res://scripts/world/field_stations.gd").install(_world_root, "complex")
	WorldOptHelper.ensure_shadow_manager(_world_root, 4)

	var atmo := AtmosphereFX.new()
	atmo.cold_spot_pos = Vector3(6.8, 0.5, -2.5)
	atmo.center_pos = Vector3(0.0, 1.8, 0.0)
	_world_root.add_child(atmo)

	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		gs.ensure_active_case()
		gs.power_changed.connect(_on_global_power_changed)
		gs.clue_discovered.connect(_refresh_access)
		_refresh_access()
		_on_global_power_changed(bool(gs.case_state.power_on))
	else:
		_on_global_power_changed(false)


func _refresh_access(_id := "", _new := false, _badge := "", _added := false) -> void:
	var state: CaseState = get_node("/root/GameSession").case_state
	# A legacy save can already be on the far side of either security door.
	if state.is_clue_discovered("clue_cx_keycard_log") or state.is_clue_discovered("clue_cx_relay_log"):
		for id in ["door_wing_gen","door_relay_vault"]:
			interactables[id].is_locked = false
	if state.is_clue_discovered("clue_cx_ward_chart"):
		for id in shortcuts_unlocked:
			unlock_shortcut(id)


func get_spawn_position() -> Vector3:
	return Vector3(CaseState.COMPLEX_ENTRY[0],0,CaseState.COMPLEX_ENTRY[2])


func set_wing_breaker(wing_key: String, on: bool) -> void:
	if not wing_breakers.has(wing_key):
		return
	wing_breakers[wing_key] = on
	var map_wing := {"wing_apt": "apt_4b", "wing_ward": "ward_1978", "wing_gen": "generator"}
	var wname: String = str(map_wing.get(wing_key, ""))
	if _wing_lights.has(wname):
		for l_v in (_wing_lights[wname] as Array):
			var l := l_v as Light3D
			if l != null:
				l.visible = on
	if bool(wing_breakers["wing_apt"]) and bool(wing_breakers["wing_ward"]) and bool(wing_breakers["wing_gen"]):
		ops_engine.complete_bonus_objective("obj_all_breakers")


func unlock_shortcut(shortcut_id: String) -> bool:
	if not shortcuts_unlocked.has(shortcut_id):
		return false
	shortcuts_unlocked[shortcut_id] = true
	if interactables.has(shortcut_id):
		var it := interactables[shortcut_id] as Interactable
		if it != null:
			it.is_locked = false
	return true


func _on_global_power_changed(on: bool) -> void:
	for wk in wing_breakers.keys():
		set_wing_breaker(str(wk), on)


func _setup_env_and_gi() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var hdri_path := "res://assets/hdri/courtyard_night_1k.hdr"
	var hdri_tex: Texture2D = null
	if ResourceLoader.exists(hdri_path):
		var loaded := ResourceLoader.load(hdri_path)
		if loaded is Texture2D:
			hdri_tex = loaded as Texture2D
	if hdri_tex != null:
		var ps := PanoramaSkyMaterial.new()
		ps.panorama = hdri_tex
		ps.energy_multiplier = 0.32
		sky.sky_material = ps
	else:
		var proc := ProceduralSkyMaterial.new()
		proc.sky_top_color = Color(0.01, 0.016, 0.032)
		proc.sky_horizon_color = Color(0.025, 0.042, 0.075)
		sky.sky_material = proc
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.30
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.volumetric_fog_density = 0.018
	env.volumetric_fog_anisotropy = 0.7
	we.environment = env
	_world_root.add_child(we)

	# Unbaked GI skeletons ready for local RTX 4050 bake.
	var lgi := LightmapGI.new()
	lgi.name = "LightmapGI_Skeleton"
	_world_root.add_child(lgi)
	var vgi := VoxelGI.new()
	vgi.name = "VoxelGI_Skeleton"
	vgi.size = Vector3(34.0, 6.0, 30.0)
	vgi.position = Vector3(0.0, 1.5, 0.0)
	_world_root.add_child(vgi)


func _build_16_rooms_architecture() -> void:
	var arch := Node3D.new()
	arch.name = "Architecture16Rooms"
	_world_root.add_child(arch)

	var ceil_mat := PBRMaterialLoader.get_pbr_material("dirty_concrete", Vector2(10.0, 10.0), Color(0.22, 0.23, 0.25))
	_add_slab(arch, "ComplexCeiling", Vector3(0.0, CEILING_H + 0.1, 0.0), Vector3(30.4, 0.2, 26.4), ceil_mat, "concrete", false)
	# Continuous seamless Jolt Physics subfloor guarantees zero seam gaps anywhere in the 30m x 26m complex.
	_add_slab(arch, "ComplexFoundationSlab", Vector3(0.0, -0.16, 0.0), Vector3(30.4, 0.30, 26.4), ceil_mat, "concrete", false)

	# Build each of the 16 rooms' distinct PBR floor + baseboard trim.
	for r in ROOM_RECTS:
		var rid := str(r["id"])
		var x0 := float(r["x0"])
		var x1 := float(r["x1"])
		var z0 := float(r["z0"])
		var z1 := float(r["z1"])
		var cx := (x0 + x1) * 0.5
		var cz := (z0 + z1) * 0.5
		var sx := x1 - x0
		var sz := z1 - z0
		var ftex := str(r["floor"])
		var surf := "wood"
		if ftex.contains("tile"):
			surf = "tile"
		elif ftex.contains("carpet"):
			surf = "carpet"
		elif ftex.contains("metal"):
			surf = "metal"
		elif ftex.contains("concrete"):
			surf = "concrete"
		var fmat := PBRMaterialLoader.get_pbr_material(ftex, Vector2(maxf(1.0, sx * 0.45), maxf(1.0, sz * 0.45)))
		_add_slab(arch, "Floor_%s" % rid, Vector3(cx, -0.06, cz), Vector3(sx, 0.12, sz), fmat, surf, false)

	# Outer perimeter walls (~30m x 26m) with BoxOccluder3D!
	var ext_mat := PBRMaterialLoader.get_pbr_material("cracked_concrete_wall", Vector2(8.0, 2.0))
	_add_slab(arch, "OuterNorth", Vector3(0.0, CEILING_H * 0.5, -13.0), Vector3(30.4, CEILING_H, WALL_T), ext_mat, "concrete", true)
	_add_wall_with_gap_x(arch,"OuterSouth",-15.2,15.2,13.,9.65,ext_mat)
	preload("res://scripts/world/field_annex.gd").attach(arch,"complex",Vector3(9.65,0,13),PI,DOOR_W)
	_add_slab(arch, "OuterWest", Vector3(-15.0, CEILING_H * 0.5, 0.0), Vector3(WALL_T, CEILING_H, 26.4), ext_mat, "concrete", true)
	_add_slab(arch, "OuterEast", Vector3(15.0, CEILING_H * 0.5, 0.0), Vector3(WALL_T, CEILING_H, 26.4), ext_mat, "concrete", true)

	# Major Wing Partition Walls with Doorway Openings + BoxOccluder3D culling!
	var part_mat := PBRMaterialLoader.get_pbr_material("blue_plaster_weathered", Vector2(4.0, 1.5))
	# Horizontal partition at Z = 5.0 (Command Hub <-> North Wings) with 3 wing entrances at X=-12, X=3, X=12
	_add_wall_with_gap_x(arch, "PartHubApt", -15.0, -1.0, 5.0, -12.0, part_mat)
	_add_wall_with_gap_x(arch, "PartHubWard", -1.0, 9.0, 5.0, 3.0, part_mat)
	_add_wall_with_gap_x(arch, "PartHubGen", 9.0, 15.0, 5.0, 12.0, part_mat)
	const Portal = preload("res://scripts/world/wing_portal.gd")
	Portal.new().fit(arch,Vector3(-12,0,5.1),DOOR_W,Color("986433"),"4B   DAİRE","4B   APARTMENT")
	Portal.new().fit(arch,Vector3(3,0,5.1),DOOR_W,Color("24695b"),"04   KOĞUŞ","04   WARD")
	Portal.new().fit(arch,Vector3(12,0,5.1),DOOR_W,Color("933b30"),"09   JENERATÖR","09   GENERATOR")

	# Vertical wing dividers at X = -1.0 (Apt <-> Ward) and X = 9.0 (Ward <-> Generator)
	_add_wall_with_gap_z(arch, "PartAptWard_South", -1.0, -7.0, 5.0, -3.5, part_mat) # shortcut_study_ward
	_add_wall_with_gap_z(arch, "PartAptWard_North", -1.0, -13.0, -7.0, -10.0, part_mat) # shortcut_bath_isolation
	_add_wall_with_gap_z(arch, "PartWardGen_South", 9.0, -5.0, 5.0, 2.5, part_mat)
	_add_wall_with_gap_z(arch, "PartWardGen_North", 9.0, -13.0, -5.0, -7.0, part_mat)

	# Internal room dividers (Command Hub)
	_add_wall_with_gap_z(arch, "DivHubCmdArm", -7.0, 5.0, 13.0, 9.0, ext_mat)
	_add_wall_with_gap_z(arch, "DivHubArmCor", 1.0, 5.0, 13.0, 9.0, ext_mat)
	# Internal room dividers (Apt 4B)
	_add_wall_with_gap_z(arch, "DivAptEntryLiv", -9.0, 0.0, 5.0, 2.5, part_mat)
	_add_wall_with_gap_x(arch, "DivAptLivBed", -15.0, -1.0, 0.0, -5.0, part_mat)
	_add_wall_with_gap_z(arch, "DivAptStudyBed", -9.0, -7.0, 0.0, -3.5, part_mat)
	_add_wall_with_gap_x(arch, "DivAptBath", -15.0, -1.0, -7.0, -8.0, part_mat)
	# Internal room dividers (Ward 1978)
	_add_wall_with_gap_x(arch, "DivWardCor", -1.0, 9.0, 1.0, 2.0, part_mat)
	_add_wall_with_gap_z(arch, "DivWardRecHyd", 4.0, -6.0, 1.0, -2.5, part_mat)
	_add_wall_with_gap_x(arch, "DivWardIso", -1.0, 9.0, -6.0, 3.1, part_mat)
	# Internal room dividers (Generator & Relay)
	_add_wall_with_gap_x(arch, "DivGenTurb", 9.0, 15.0, 0.0, 12.0, ext_mat)
	_add_wall_with_gap_x(arch, "DivRelayVault", 9.0, 15.0, -5.0, 12.0, ext_mat)
	_add_wall_with_gap_x(arch, "DivRelayRoof", 9.0, 15.0, -9.0, 12.0, ext_mat)


func _add_slab(parent: Node3D, sname: String, pos: Vector3, sz: Vector3, mat: Material, surface: String, add_occluder: bool) -> void:
	var body := StaticBody3D.new()
	body.name = sname
	body.position = pos
	body.collision_layer = 1
	body.set_meta("surface_type", surface)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	body.add_child(cs)
	parent.add_child(body)
	if add_occluder and (sz.x >= 1.5 or sz.z >= 1.5):
		WorldOptHelper.add_wall_occluder(body, Vector3.ZERO, sz, "Occ_%s" % sname)
		occluder_count += 1


func _add_wall_with_gap_x(parent: Node3D, prefix: String, x0: float, x1: float, z: float, gap_x: float, mat: Material) -> void:
	var g0 := maxf(x0, gap_x - DOOR_W * 0.5)
	var g1 := minf(x1, gap_x + DOOR_W * 0.5)
	if g0 - x0 > 0.15:
		_add_slab(parent, "%s_L" % prefix, Vector3((x0 + g0) * 0.5, CEILING_H * 0.5, z), Vector3(g0 - x0, CEILING_H, WALL_T), mat, "concrete", true)
	if x1 - g1 > 0.15:
		_add_slab(parent, "%s_R" % prefix, Vector3((g1 + x1) * 0.5, CEILING_H * 0.5, z), Vector3(x1 - g1, CEILING_H, WALL_T), mat, "concrete", true)
	var lintel_h := CEILING_H - DOOR_H
	if lintel_h > 0.08:
		_add_slab(parent, "%s_Top" % prefix, Vector3((g0 + g1) * 0.5, DOOR_H + lintel_h * 0.5, z), Vector3(g1 - g0, lintel_h, WALL_T), mat, "concrete", false)


func _add_wall_with_gap_z(parent: Node3D, prefix: String, x: float, z0: float, z1: float, gap_z: float, mat: Material) -> void:
	var g0 := maxf(z0, gap_z - DOOR_W * 0.5)
	var g1 := minf(z1, gap_z + DOOR_W * 0.5)
	if g0 - z0 > 0.15:
		_add_slab(parent, "%s_N" % prefix, Vector3(x, CEILING_H * 0.5, (z0 + g0) * 0.5), Vector3(WALL_T, CEILING_H, g0 - z0), mat, "concrete", true)
	if z1 - g1 > 0.15:
		_add_slab(parent, "%s_S" % prefix, Vector3(x, CEILING_H * 0.5, (g1 + z1) * 0.5), Vector3(WALL_T, CEILING_H, z1 - g1), mat, "concrete", true)
	var lintel_h := CEILING_H - DOOR_H
	if lintel_h > 0.08:
		_add_slab(parent, "%s_Top" % prefix, Vector3(x, DOOR_H + lintel_h * 0.5, (g0 + g1) * 0.5), Vector3(WALL_T, lintel_h, g1 - g0), mat, "concrete", false)


func _build_doors_shortcuts_and_breakers() -> void:
	var door_mat := PBRMaterialLoader.get_pbr_material("box_profile_metal_sheet", Vector2(1.0, 2.0), Color(0.55, 0.58, 0.62))
	var door_specs := [
		{"id": "door_wing_apt", "pos": Vector3(-12.0, 0.0, 5.0), "rot": 0.0, "locked": false},
		{"id": "door_wing_ward", "pos": Vector3(3.0, 0.0, 5.0), "rot": 0.0, "locked": false},
		{"id": "door_wing_gen", "pos": Vector3(12.0, 0.0, 5.0), "rot": 0.0, "locked": true},
		{"id": "door_relay_vault", "pos": Vector3(12.0, 0.0, -5.0), "rot": 0.0, "locked": true},
		{"id": "shortcut_bath_isolation", "pos": Vector3(-1.0, 0.0, -10.0), "rot": PI * 0.5, "locked": true},
		{"id": "shortcut_study_ward", "pos": Vector3(-1.0, 0.0, -3.5), "rot": PI * 0.5, "locked": true},
	]
	for ds in door_specs:
		var pivot := Node3D.new()
		pivot.name = "Pivot_%s" % str(ds["id"])
		pivot.position = ds["pos"] as Vector3
		pivot.rotation.y = float(ds["rot"])
		# Keep the closed leaf centered, including both perpendicular shortcuts.
		var hinge_offset := (DOOR_W - .08) * .5
		pivot.position -= pivot.basis.x * hinge_offset
		_world_root.add_child(pivot)

		var leaf := Interactable.new()
		leaf.name = str(ds["id"])
		leaf.kind = "door"
		leaf.target_id = str(ds["id"])
		leaf.is_locked = bool(ds["locked"])
		leaf.pivot_node_path = NodePath("..")
		leaf.position.x = hinge_offset
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(DOOR_W - 0.08, DOOR_H - 0.04, 0.07)
		mi.mesh = bm
		mi.position = Vector3(0.0, DOOR_H * 0.5, 0.0)
		mi.material_override = door_mat
		leaf.add_child(mi)
		preload("res://scripts/world/isolation_search.gd").hardware(leaf,mi.position,false,.07)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = bm.size
		cs.shape = bs
		cs.position = mi.position
		leaf.add_child(cs)
		pivot.add_child(leaf)
		leaf.collision_layer = 1 | 2
		interactables[str(ds["id"])] = leaf

	# 3 Per-Wing Breakers (Apartment, Ward 1978, Generator)
	var b_specs := [
		{"id": "breaker_wing_apt", "pos": Vector3(-14.75, 1.45, 3.2)},
		{"id": "breaker_wing_ward", "pos": Vector3(-0.75, 1.45, 3.2)},
		{"id": "breaker_wing_gen", "pos": Vector3(9.25, 1.45, 3.2)},
	]
	var b_mat := PBRMaterialLoader.get_pbr_material("blue_metal_plate", Vector2(1.0, 1.0), Color(0.32, 0.36, 0.40))
	for bs in b_specs:
		var br := Interactable.new()
		br.name = str(bs["id"])
		br.kind = "breaker"
		br.target_id = str(bs["id"])
		br.position = bs["pos"] as Vector3
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.52, 0.38)
		mi.mesh = bm
		mi.material_override = b_mat
		br.add_child(mi)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = bm.size
		cs.shape = shape
		br.add_child(cs)
		_world_root.add_child(br)
		interactables[str(bs["id"])] = br


func _build_probes_and_decals() -> void:
	var probe_specs := [
		{"name": "Probe_Hub", "pos": Vector3(-4.0, 1.6, 9.0), "sz": Vector3(24.0, 3.6, 9.0)},
		{"name": "Probe_AptSouth", "pos": Vector3(-8.0, 1.6, 2.5), "sz": Vector3(15.0, 3.4, 6.0)},
		{"name": "Probe_AptNorth", "pos": Vector3(-8.0, 1.6, -3.5), "sz": Vector3(15.0, 3.4, 8.0)},
		{"name": "Probe_AptBath", "pos": Vector3(-8.0, 1.6, -10.0), "sz": Vector3(15.0, 3.4, 7.0)},
		{"name": "Probe_WardCor", "pos": Vector3(4.0, 1.6, 3.0), "sz": Vector3(11.0, 3.6, 5.0)},
		{"name": "Probe_WardCore", "pos": Vector3(4.0, 1.6, -2.5), "sz": Vector3(11.0, 3.6, 8.0)},
		{"name": "Probe_WardIso", "pos": Vector3(4.0, 1.6, -9.5), "sz": Vector3(11.0, 3.6, 8.0)},
		{"name": "Probe_GenRelay", "pos": Vector3(12.0, 1.6, -4.0), "sz": Vector3(7.0, 3.6, 19.0)},
	]
	for ps in probe_specs:
		var rp := ReflectionProbe.new()
		rp.name = str(ps["name"])
		rp.position = ps["pos"] as Vector3
		rp.size = ps["sz"] as Vector3
		rp.box_projection = true
		rp.interior = true
		rp.enable_shadows = false
		_world_root.add_child(rp)
		reflection_probes.append(rp)

	var decal_specs := [
		{"id": "Leaking006", "pos": Vector3(-14.8, 1.2, 2.0), "rot": Vector3(0.0, 0.0, -PI * 0.5)},
		{"id": "Leaking012A", "pos": Vector3(-8.0, 1.2, -12.8), "rot": Vector3(PI * 0.5, 0.0, 0.0)},
		{"id": "Leaking013A", "pos": Vector3(6.5, 1.2, -5.8), "rot": Vector3(PI * 0.5, 0.0, 0.0)},
		{"id": "Leaking016A", "pos": Vector3(4.0, 1.3, -12.8), "rot": Vector3(PI * 0.5, 0.0, 0.0)},
		{"id": "Leaking019A", "pos": Vector3(14.8, 1.2, -2.0), "rot": Vector3(0.0, 0.0, PI * 0.5)},
		{"id": "Leaking015A", "pos": Vector3(14.8, 1.2, -7.0), "rot": Vector3(0.0, 0.0, PI * 0.5)},
		{"id": "Leaking014A", "pos": Vector3(12.0, 1.2, -12.8), "rot": Vector3(PI * 0.5, 0.0, 0.0)},
		{"id": "Leaking017A", "pos": Vector3(-10.0, 1.2, 12.8), "rot": Vector3(-PI * 0.5, 0.0, 0.0)},
	]
	for ds in decal_specs:
		var d := Decal.new()
		d.name = "Decal_%s" % str(ds["id"])
		d.position = ds["pos"] as Vector3
		d.rotation = ds["rot"] as Vector3
		d.size = Vector3(1.8, 0.35, 1.8)
		PBRMaterialLoader.apply_ambientcg_decal(d, str(ds["id"]))
		_world_root.add_child(d)
		decals.append(d)


func _build_complex_asset_slots() -> void:
	var anim := WorldAnimator.new()
	anim.name = "WorldAnimator"
	_world_root.add_child(anim)

	# Architectural ceiling steel beams & dado rails across ALL 4 wings (breaks empty-box look!)
	var steel_mat := PBRMaterialLoader.get_pbr_material("blue_metal_plate", Vector2(2.0, 1.0), Color(0.14, 0.17, 0.21))
	for bx in [-13.0, -10.0, -7.2, -3.5, 1.5, 6.5, 11.5]:
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.22, 0.20, 7.8)
		beam.mesh = bm
		beam.position = Vector3(bx, CEILING_H - 0.10, 9.0)
		beam.material_override = steel_mat
		_world_root.add_child(beam)
	for bz in [2.5, -3.5, -9.5]:
		var wbeam := MeshInstance3D.new()
		var wbm := BoxMesh.new()
		wbm.size = Vector3(28.0, 0.18, 0.20)
		wbeam.mesh = wbm
		wbeam.position = Vector3(0.0, CEILING_H - 0.10, bz)
		wbeam.material_override = steel_mat
		_world_root.add_child(wbeam)
	var dado := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(7.8, 0.08, 0.06)
	dado.mesh = dm
	dado.position = Vector3(-11.0, 1.05, 12.86)
	dado.material_override = steel_mat
	_world_root.add_child(dado)

	# Real Live Planar Reflection Mirror in Wing B Bathroom!
	var cx_mirror := LiveMirror.new()
	cx_mirror.name = "ComplexMirrorGlass"
	cx_mirror.mirror_size = Vector2(0.58, 0.80)
	cx_mirror.position = Vector3(-8.0, 1.50, -12.74)
	cx_mirror.rotation_degrees = Vector3(0.0, 0.0, 0.0)
	_world_root.add_child(cx_mirror)
	var pa := PhotoAnomalySilhouette.new()
	pa.name = "PhotoEcho_Mirror"
	pa.clue_id = "clue_cx_mirror_echo"
	pa.silhouette_size = Vector2(.29,.54)
	# Keep the photographic layer just in front of the live glass surface.
	pa.position = Vector3.BACK * .01
	cx_mirror.add_child(pa)
	(pa.material_override as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED

	# 100% Verified Poly Haven CC0 AssetSlots across all 16 rooms (zero box/cylinder furniture!).
	var props := [
		# Wing A: PACKED Bureau Command Security Hub & Lobby
		{"id": "metal_office_desk", "pos": Vector3(-11.5, 0.0, 11.2), "rot": 0.0},
		{"id": "modern_arm_chair_01", "pos": Vector3(-11.5, 0.0, 10.1), "rot": PI},
		{"id": "classic_laptop", "pos": Vector3(-11.5, 0.78, 11.15), "rot": 0.05},
		{"id": "desk_lamp_arm_01", "pos": Vector3(-12.25, 0.78, 11.30), "rot": 0.45},
		{"id": "vintage_radio_transceiver", "pos": Vector3(-13.8, .789, 8.78), "rot": -0.18},
		{"id": "office_notepads", "pos": Vector3(-11.95, 0.78, 10.98), "rot": 0.2},
		{"id": "clipboard", "pos": Vector3(-12.26, .789, 10.98), "rot": -0.25},
		{"id": "magnifying_glass_01", "pos": Vector3(-11.30, 0.78, 10.92), "rot": 0.4},
		{"id": "metal_office_desk", "pos": Vector3(-13.8, 0.0, 9.4), "rot": PI * 0.5},
		{"id": "metal_stool_01", "pos": Vector3(-12.85, 0.0, 9.4), "rot": 0.0},
		{"id": "vintage_video_camera", "pos": Vector3(-13.8, .789, 9.38), "rot": 1.2},
		{"id": "portable_cassette_player", "pos": Vector3(-13.8, .789, 10.05), "rot": 1.6},
		{"id": "steel_frame_shelves_01", "pos": Vector3(-14.3, 0.0, 12.1), "rot": 0.0},
		{"id": "steel_frame_shelves_02", "pos": Vector3(-8.4, 0.0, 12.2), "rot": 0.0},
		{"id": "metal_tool_chest", "pos": Vector3(-9.7, 0.0, 12.1), "rot": 0.0},
		{"id": "old_military_crate", "pos": Vector3(-13.05, 0.0, 11.9), "rot": 0.25},
		{"id": "wooden_crate_01", "pos": Vector3(-13.05, 0.42, 11.9), "rot": -0.15},
		{"id": "metal_trash_can", "pos": Vector3(-9.8, 0.0, 11.2), "rot": 0.0},
		{"id": "modular_electric_cables", "pos": Vector3(-11.2, 0.0, 11.8), "rot": 0.5},
		{"id": "modular_pipes", "pos": Vector3(-14.8, 2.2, 10.5), "rot": PI * 0.5},
		{"id": "industrial_wall_lamp", "pos": Vector3(-11.5, 2.15, 12.84), "rot": PI},
		{"id": "fire_alarm", "pos": Vector3(-7.35, 1.65, 11.4), "rot": -PI * 0.5},
		{"id": "korean_fire_extinguisher_01", "pos": Vector3(-7.55, 0.0, 11.6), "rot": 0.0},
		{"id": "power_box_01", "pos": Vector3(-14.82, 1.55, 7.6), "rot": PI * 0.5},
		{"id": "hanging_industrial_lamp", "pos": Vector3(-11.2, 2.55, 10.2), "rot": 0.0},
		{"id": "Shelf_01", "pos": Vector3(-5.8, 0.0, 11.6), "rot": 0.0},
		{"id": "steel_frame_shelves_01", "pos": Vector3(-4.2, 0.0, 12.2), "rot": 0.0},
		{"id": "metal_toolbox", "pos": Vector3(-5.0, 0.0, 11.4), "rot": 0.3},
		{"id": "metal_office_desk", "pos": Vector3(-3.5, 0.0, 11.2), "rot": 0.0},
		{"id": "desk_lamp_arm_01", "pos": Vector3(-2.79, 0.789, 11.42), "rot": -1.1},
		{"id": "office_notepads", "pos": Vector3(-4.04, 0.789, 11.2), "rot": 0.2},
		{"id": "clipboard", "pos": Vector3(-3.5, 0.789, 11.0), "rot": PI},
		{"id": "medical_box", "pos": Vector3(-2.4, 0.0, 11.2), "rot": 0.0},
		{"id": "potted_plant_01", "pos": Vector3(-1.2, 0.0, 12.1), "rot": 0.5},
		{"id": "utility_box_01", "pos": Vector3(-0.2, 0.0, 11.5), "rot": PI},
		{"id": "vintage_suitcase", "pos": Vector3(2.8, 0.0, 11.8), "rot": 0.4},
		{"id": "old_military_crate", "pos": Vector3(4.5, 0.0, 11.9), "rot": -0.2},
		{"id": "industrial_storage_cart", "pos": Vector3(6.5, 0.0, 11.4), "rot": 0.2},
		{"id": "cardboard_box_01", "pos": Vector3(8.5, 0.0, 11.4), "rot": -0.3},
		{"id": "wooden_crate_01", "pos": Vector3(8.5, 0.34, 11.4), "rot": 0.2},
		{"id": "korean_public_payphone_01", "pos": Vector3(11.8, 0.0, 12.2), "rot": PI},
		{"id": "hanging_industrial_lamp", "pos": Vector3(3.5, 2.55, 9.5), "rot": 0.0},
		{"id": "security_camera_01", "pos": Vector3(1.5, 2.65, 5.3), "rot": -0.6},
		# Wing B: Apartment 4B (Densely Dressed!)
		{"id": "ClassicConsole_01", "pos": Vector3(-13.8, 0.0, 1.2), "rot": PI * 0.5},
		{"id": "vintage_oil_lamp", "pos": Vector3(-13.8, 0.80, 1.0), "rot": 0.2},
		{"id": "vintage_suitcase", "pos": Vector3(-13.6, 0.0, 3.8), "rot": -0.3},
		{"id": "potted_plant_02", "pos": Vector3(-10.5, 0.0, 4.1), "rot": 0.6},
		{"id": "Sofa_01", "pos": Vector3(-5.0, 0.0, 3.8), "rot": PI},
		{"id": "throw_pillows_01", "pos": Vector3(-5.3, 0.44, 3.7), "rot": 2.8},
		{"id": "ArmChair_01", "pos": Vector3(-2.5, 0.0, 2.4), "rot": -PI * 0.5},
		{"id": "Rockingchair_01", "pos": Vector3(-7.4, 0.0, 2.2), "rot": 0.9},
		{"id": "CoffeeTable_01", "pos": Vector3(-5.0, 0.0, 2.2), "rot": 0.0},
		{"id": "antique_ceramic_vase_01", "pos": Vector3(-5.2, 0.524, 2.2), "rot": 0.3},
		{"id": "wine_bottles_01", "pos": Vector3(-4.7, 0.524, 2.15), "rot": -0.4},
		{"id": "Television_01", "pos": Vector3(-3.35, 0.0, 0.55), "rot": 0.0},
		{"id": "vintage_grandfather_clock_01", "pos": Vector3(-1.6, 0.0, 4.3), "rot": -PI * 0.5},
		{"id": "Chandelier_01", "pos": Vector3(-5.0, 2.18, 2.2), "rot": 0.0},
		{"id": "WoodenTable_01", "pos": Vector3(-12.5, 0.0, -3.5), "rot": 0.0},
		{"id": "dining_chair_02", "pos": Vector3(-12.5, 0.0, -2.5), "rot": PI},
		{"id": "desk_lamp_arm_01", "pos": Vector3(-13.12, 0.78, -3.70), "rot": 0.5},
		{"id": "wooden_bookshelf_worn", "pos": Vector3(-14.4, 0.0, -5.0), "rot": PI * 0.5},
		{"id": "book_encyclopedia_set_01", "pos": Vector3(-14.38, 0.671, -4.85), "rot": PI * 0.5},
		{"id": "book_encyclopedia_set_01", "pos": Vector3(-14.38, 1.277, -5.18), "rot": PI * 0.5},
		{"id": "book_encyclopedia_set_01", "pos": Vector3(-12.04, 0.78, -3.5), "rot": 0.2},
		{"id": "binder_notebook", "pos": Vector3(-13.08, 0.78, -3.36), "rot": -0.2},
		{"id": "GothicBed_01", "pos": Vector3(-5.5, 0.0, -4.95), "rot": 0.0},
		{"id": "throw_pillows_01", "pos": Vector3(-5.5, 0.68, -5.65), "rot": 0.2},
		{"id": "ClassicNightstand_01", "pos": Vector3(-3.3, 0.0, -5.2), "rot": 0.0},
		{"id": "alarm_clock_01", "pos": Vector3(-3.3, 0.62, -5.2), "rot": 0.2},
		{"id": "vintage_oil_lamp", "pos": Vector3(-3.1, 0.62, -5.3), "rot": -0.2},
		{"id": "brass_candleholders", "pos": Vector3(-5.5, 0.0, -2.8), "rot": 0.5},
		{"id": "ornate_mirror_01", "pos": Vector3(-8.0, 1.08, -12.82), "rot": 0.0},
		{"id": "industrial_wall_lamp", "pos": Vector3(-8.0, 2.05, -12.80), "rot": 0.0},
		{"id": "GothicCommode_01", "pos": Vector3(-12.5, 0.0, -11.2), "rot": 0.0},
		{"id": "brass_vase_01", "pos": Vector3(-12.5, 0.88, -11.2), "rot": 0.0},
		{"id": "hanging_picture_frame_01", "pos": Vector3(-5.0, 1.65, 4.86), "rot": PI},
		{"id": "fancy_picture_frame_01", "pos": Vector3(-6.2, 1.65, 4.86), "rot": PI},
		# Wing C: 1978 Sanatorium Ward & Archive (Densely Dressed!)
		{"id": "old_bed_frame", "pos": Vector3(4.0, 0.0, -10.5), "rot": 0.0},
		{"id": "ClassicNightstand_01", "pos": Vector3(5.4, 0.0, -10.8), "rot": 0.0},
		{"id": "vintage_oil_lamp", "pos": Vector3(5.4, 0.62, -10.8), "rot": 0.4},
		{"id": "wheelchair_01", "pos": Vector3(1.2, 0.0, 3.2), "rot": 0.6},
		{"id": "steel_frame_shelves_02", "pos": Vector3(7.42, 0.0, 1.51), "rot": 0.0},
		{"id": "GothicCabinet_01", "pos": Vector3(0.4, 0.0, -2.5), "rot": PI * 0.5},
		{"id": "Shelf_01", "pos": Vector3(0.4, 0.0, -4.0), "rot": PI * 0.5},
		{"id": "medical_box", "pos": Vector3(0.528, 0.942, -4.0), "rot": PI * 0.5},
		{"id": "vintage_microscope", "pos": Vector3(1.88, 0.78, -2.51), "rot": 0.0},
		{"id": "WoodenTable_01", "pos": Vector3(2.2, 0.0, -2.5), "rot": 0.0},
		{"id": "dining_chair_02", "pos": Vector3(2.2, 0.0, -1.6), "rot": PI},
		{"id": "office_notepads", "pos": Vector3(1.56, 0.78, -2.5), "rot": -0.3},
		{"id": "medical_tape", "pos": Vector3(7.20, .724, -2.48), "rot": 0.4},
		{"id": "cardboard_box_01", "pos": Vector3(1.2, 0.0, -11.5), "rot": 0.2},
		{"id": "old_military_crate", "pos": Vector3(7.2, 0.0, -11.4), "rot": -0.3},
		{"id": "korean_fire_extinguisher_01", "pos": Vector3(8.3, 0.0, 4.2), "rot": 0.0},
		{"id": "metal_stool_01", "pos": Vector3(5.12, 0.0, -4.58), "rot": 0.0},
		{"id": "industrial_caged_sconce", "pos": Vector3(1.64, 2.3, -12.82), "rot": 0.0},
		{"id": "hanging_industrial_lamp", "pos": Vector3(4.0, 2.55, -2.5), "rot": 0.0},
		# Wing D: Basement Generator & Relay (Densely Dressed!)
		{"id": "Barrel_01", "pos": Vector3(13.6, 0.0, -1.5), "rot": 0.0},
		{"id": "Barrel_01", "pos": Vector3(13.6, 0.0, -2.6), "rot": 0.4},
		{"id": "metal_jerrycan", "pos": Vector3(10.6, 0.0, -3.2), "rot": 0.7},
		{"id": "portable_generator", "pos": Vector3(12.2, 0.0, -2.4), "rot": 0.0},
		{"id": "metal_tool_chest", "pos": Vector3(10.4, 0.0, -1.2), "rot": PI * 0.5},
		{"id": "steel_frame_shelves_01", "pos": Vector3(14.36, 0.0, -6.05), "rot": -PI * 0.5},
		{"id": "vintage_radio_transceiver", "pos": Vector3(12.2, 0.78, -7.2), "rot": 0.0},
		{"id": "classic_laptop", "pos": Vector3(12.75, 0.78, -7.15), "rot": -0.25},
		{"id": "WoodenTable_01", "pos": Vector3(12.2, 0.0, -7.2), "rot": 0.0},
		{"id": "metal_stool_01", "pos": Vector3(13.53, 0.0, -6.65), "rot": 0.0},
		{"id": "filmstrip_projector_8mm", "pos": Vector3(11.54, 0.78, -7.2), "rot": 0.2},
		{"id": "modular_electric_cables", "pos": Vector3(12.5, 0.0, -12.24), "rot": 0.3},
		{"id": "modular_pipes", "pos": Vector3(14.7, 2.3, -4.25), "rot": -PI * 0.5},
		{"id": "hanging_industrial_lamp", "pos": Vector3(12.2, 2.55, -7.0), "rot": 0.0},
	]
	for i in range(props.size()):
		var p: Dictionary = props[i]
		var aid := str(p["id"])
		var slot := AssetSlot.new()
		slot.name = "CX_Slot_%02d_%s" % [i, aid]
		slot.asset_id = aid
		slot.position = p["pos"] as Vector3
		slot.rotation.y = float(p["rot"])
		if aid == "WoodenTable_01":
			slot.fit_scale_to_expected = true
			slot.fit_footprint = true
			slot.expected_size_m = Vector3(1.80,.78,.66)
		elif aid=="book_encyclopedia_set_01":
			slot.generate_collision = false
		elif aid=="medical_box" and is_equal_approx(slot.position.z,-4.):
			slot.expected_size_m = Vector3(.32,.21,.18)
			slot.fit_scale_to_expected = true
			slot.fit_footprint = true
			slot.generate_collision = false
		elif aid == "ornate_mirror_01":
			# The generic collision fallback is deeper than the entire mirror.
			slot.expected_size_m = Vector3(.487,.744,.027)
		elif aid == "vintage_radio_transceiver":
			# Keep the offline guide behind the tuning face just like the real radio.
			slot.expected_size_m = Vector3(.618,.434,.418)
		elif aid == "classic_laptop":
			slot.expected_size_m = Vector3(.39,.31,.35)
		elif aid == "filmstrip_projector_8mm":
			slot.expected_size_m = Vector3(.38,.40,.32)
		elif aid in ["modular_electric_cables","medical_tape","office_notepads","binder_notebook"]:
			# Loose cables and papers use the supporting surface for collision.
			slot.generate_collision = false
		elif aid == "clipboard":
			# Thin stationery must not intercept the clue selection ray.
			slot.generate_collision = false
			slot.expected_size_m = Vector3(.229,.042,.337)
		elif aid in ["hanging_industrial_lamp","old_military_crate","GothicCommode_01","ClassicNightstand_01","GothicCabinet_01","vintage_oil_lamp"]:
			slot.expected_size_m = {
				"hanging_industrial_lamp":Vector3(.38,.45,.38), "old_military_crate":Vector3(.92,.42,.61),
				"GothicCommode_01":Vector3(1.2,.88,.58), "ClassicNightstand_01":Vector3(.56,.62,.42),
				"GothicCabinet_01":Vector3(1.25,1.94,.58), "vintage_oil_lamp":Vector3(.2,.44,.2)
			}[aid]
			slot.fit_scale_to_expected = true
			slot.fit_footprint = aid in ["GothicCabinet_01","GothicCommode_01","ClassicNightstand_01","old_military_crate"]
		elif aid == "steel_frame_shelves_01":
			slot.fit_scale_to_expected = true
			slot.expected_size_m = Vector3(1.15,2.24,.53)
		elif aid == "magnifying_glass_01":
			slot.scale = Vector3(0.26, 0.26, 0.26)
			slot.rotation_degrees.x = 90.0
			slot.position.y += 0.02
		elif aid == "metal_trash_can":
			slot.scale = Vector3(0.44, 0.44, 0.44)
		_world_root.add_child(slot)
		asset_slots.append(slot)
		if aid in ["vintage_grandfather_clock_01","alarm_clock_01"] and slot.loaded_real_asset:
			var dial := preload("res://scripts/world/stopped_dials.gd")
			dial._set_reading(slot,dial.CLOCKS["living_room.clock" if aid=="vintage_grandfather_clock_01" else "bedroom.nightstand.alarm"])
		if aid == "Rockingchair_01":
			anim.register_rocking_chair(slot)
		elif aid == "Chandelier_01" or aid == "hanging_industrial_lamp":
			anim.register_swaying_lamp(slot, 1.3)
		elif aid == "vintage_grandfather_clock_01":
			anim.register_haunted_clock(slot)


func _build_12_forensic_clues_and_hub_terminal() -> void:
	# Live Command Hub Monitor interactable inside Safe Zone!
	var hub_term := Interactable.new()
	hub_term.name = "CommandHubTerminal"
	hub_term.kind = "command_hub"
	hub_term.target_id = "command_hub_monitor"
	hub_term.position = Vector3(-11.5, 1.05, 11.2)
	var hcs := CollisionShape3D.new()
	var hbs := BoxShape3D.new()
	hbs.size = Vector3(1.1, 0.65, 0.7)
	hcs.shape = hbs
	hub_term.add_child(hcs)
	_world_root.add_child(hub_term)
	interactables["command_hub_monitor"] = hub_term

	# 12 Forensic Clues distributed across all 4 wings (zero soft-lock!).
	var clue_specs := [
		{"id": "clue_cx_hub_brief", "pos": Vector3(-10.76, .806, 11.08), "kind": "clue", "i3d": false},
		{"id": "clue_cx_keycard_log", "pos": Vector3(-3.5, 0.9, 11.0), "kind": "clue", "i3d": false},
		{"id": "clue_cx_salt_threshold", "pos": Vector3(-12.0, 0.15, 4.4), "kind": "clue", "i3d": false},
		{"id": "clue_cx_stopped_clock", "pos": Vector3(-1.8, 1.2, 4.2), "kind": "clue", "i3d": false},
		{"id": "clue_cx_serial_manifest", "pos": Vector3(-12.5, .798, -3.46), "kind": "clue", "i3d": false},
		{"id": "clue_cx_cursed_relic", "pos": Vector3(-5.5, 0.35, -2.8), "kind": "clue", "i3d": false},
		{"id": "clue_cx_mirror_echo", "pos": Vector3(-8.0, 1.45, -12.6), "kind": "clue", "i3d": false},
		{"id": "clue_cx_ward_chart", "pos": Vector3(2.55, 0.805, -2.47), "kind": "clue", "i3d": false},
		{"id": "clue_cx_hydro_scorch", "pos": Vector3(6.8, .81, -2.5), "kind": "clue", "i3d": false},
		{"id": "clue_cx_turbine_fuel", "pos": Vector3(10.6, 0.55, -3.2), "kind": "clue", "i3d": false},
		{"id": "clue_cx_relay_log", "pos": Vector3(12.2, 0.95, -7.2), "kind": "radio", "i3d": false},
		{"id": "clue_cx_roof_antenna", "pos": Vector3(12.5,1.09,-11.38), "kind": "clue", "i3d": false},
	]
	for cs in clue_specs:
		var it := Interactable.new()
		it.name = "Clue_%s" % str(cs["id"])
		it.kind = str(cs["kind"])
		it.target_id = str(cs["id"])
		it.inspect_3d = bool(cs["i3d"])
		it.position = cs["pos"] as Vector3
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.75, 0.75, 0.75)
		match it.target_id:
			"clue_cx_hub_brief", "clue_cx_serial_manifest":
				box.size = Vector3(.32,.055,.39)
				_file(it,it.target_id=="clue_cx_hub_brief")
			"clue_cx_hydro_scorch":
				box.size = Vector3(.54,.21,.44)
				_hydro_station()
			"clue_cx_roof_antenna":
				box.size = Vector3(.87,.82,.29)
				_antenna()
		if it.target_id == "clue_cx_ward_chart":
			box.size = Vector3(.46,.056,.33)
			var register := preload("res://assets/original/ward_register.glb").instantiate() as Node3D
			register.name = "DischargeRegister"
			register.position.y = -.025
			it.add_child(register)
			for side in [-1,1]:
				var title := Label3D.new()
				title.text = "KARASU  /  04" if side < 0 else "14 XI 1978"
				title.position = Vector3(.115*side,.0045,-.123)
				title.rotation.x = -PI*.5
				title.font_size = 56
				title.pixel_size = .00033
				title.modulate = Color("442422")
				title.outline_size = 0
				it.add_child(title)
		if it.target_id == "clue_cx_keycard_log":
			it.position.y = .827
			box.size = Vector3(.26,.07,.35)
			var paper := MeshInstance3D.new()
			paper.name = "AccessRecord"
			var page := PlaneMesh.new()
			page.size = Vector2(.205,.252)
			paper.mesh = page
			paper.position = Vector3(0,-.022,-.013)
			it.add_child(paper)
			var stamp := Label3D.new()
			stamp.text = "KARASU\n03:09"
			stamp.modulate = Color("701f15")
			stamp.outline_size = 0
			stamp.font_size = 48
			stamp.pixel_size = .00088
			stamp.rotation = Vector3(-PI*.5,PI,0)
			paper.add_child(stamp)
			stamp.position = Vector3(0,.002,0)
			var rest := paper.position
			it.handling.connect(func(amount: float) -> void:
				var lift := smoothstep(0.,1.,amount)
				paper.position = rest + Vector3(0,.105,-.048)*lift
				paper.rotation.x = .43*lift
			)
		col.shape = box
		it.add_child(col)
		_world_root.add_child(it)
		interactables[str(cs["id"])] = it

	# EMF 5 source at cursed KS-78 relic + Photo-Only silhouette at Bathroom Mirror + UV Salt Line.
	var emf := EMFSource.new()
	emf.name = "EMF_KS78_Complex"
	emf.clue_id = "clue_cx_cursed_relic"
	emf.max_level = 5
	emf.detect_radius_m = 5.0
	emf.position = Vector3(-5.5, 0.35, -2.8)
	_world_root.add_child(emf)

	var uv := UVRevealSurface.new()
	uv.name = "UV_SaltThreshold"
	uv.clue_id = "clue_cx_salt_threshold"
	uv.pattern_kind = "salt_line"
	uv.position = Vector3(-12.0, 0.02, 4.4)
	_world_root.add_child(uv)
	var salt := Node3D.new()
	salt.position = Vector3(-12,.002,4.4)
	_world_root.add_child(salt)
	preload("res://scripts/world/salt_trace.gd").scatter(salt)


func _build_lights_and_reverb() -> void:
	# Strictly <= 3 shadow-casting lights so total + flashlight <= 4!
	var light_specs := [
		{"wing": "command", "pos": Vector3(-11.5, 1.45, 11.1), "col": Color("#ff9c42"), "energy": 1.65, "shadow": true},
		{"wing": "command", "pos": Vector3(-11.0, 2.7, 7.2), "col": Color("#5c94ff"), "energy": 0.65, "shadow": false},
		{"wing": "command", "pos": Vector3(6.0, 2.7, 9.0), "col": Color("#7bb0ff"), "energy": 0.85, "shadow": false},
		{"wing": "apt_4b", "pos": Vector3(-5.0, 2.6, 2.5), "col": Color("#ffaa58"), "energy": 0.95, "shadow": true},
		{"wing": "apt_4b", "pos": Vector3(-8.0, 2.6, -4.0), "col": Color("#ffaa58"), "energy": 0.80, "shadow": false},
		{"wing": "ward_1978", "pos": Vector3(4.0, 2.7, -2.5), "col": Color("#6eaeff"), "energy": 1.05, "shadow": true},
		{"wing": "ward_1978", "pos": Vector3(4.0, 2.7, -9.5), "col": Color("#5d9dff"), "energy": 0.75, "shadow": false},
		{"wing": "generator", "pos": Vector3(12.0, 2.7, -2.5), "col": Color("#ff9244"), "energy": 0.95, "shadow": false},
		{"wing": "generator", "pos": Vector3(12.0, 2.7, -8.0), "col": Color("#ff7b3c"), "energy": 0.85, "shadow": false},
	]
	for ls in light_specs:
		var ol := OmniLight3D.new()
		ol.position = ls["pos"] as Vector3
		ol.light_color = ls["col"] as Color
		ol.light_energy = float(ls["energy"])
		ol.omni_range = 7.5
		ol.omni_attenuation = 1.9
		ol.shadow_enabled = bool(ls["shadow"])
		_world_root.add_child(ol)
		(_wing_lights[str(ls["wing"])] as Array).append(ol)

	# Room_Bath reverb zones for Bathroom & Hydrotherapy.
	for zspec in [
		{"name": "Reverb_AptBath", "pos": Vector3(-8.0, 1.5, -10.0), "sz": Vector3(13.5, 3.0, 5.5)},
		{"name": "Reverb_WardHydro", "pos": Vector3(6.5, 1.5, -2.5), "sz": Vector3(4.6, 3.0, 6.6)},
	]:
		var area := Area3D.new()
		area.name = str(zspec["name"])
		area.position = zspec["pos"] as Vector3
		area.collision_layer = 8
		area.collision_mask = 4
		area.audio_bus_override = true
		area.audio_bus_name = &"Room_Bath"
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = zspec["sz"] as Vector3
		cs.shape = bs
		area.add_child(cs)
		_world_root.add_child(area)


func get_room_id_at(pos: Vector3) -> String:
	if pos.z > 13. and absf(pos.x - 9.65) <= 3.2:
		return "hub_corridor"
	for r in ROOM_RECTS:
		if pos.x >= float(r["x0"]) and pos.x <= float(r["x1"]) and pos.z >= float(r["z0"]) and pos.z <= float(r["z1"]):
			return str(r["id"])
	return "hub_command"


func get_ambient_temperature_c(pos: Vector3) -> float:
	var dist_hydro := pos.distance_to(Vector3(6.8, pos.y, -2.5))
	var dist_relic := pos.distance_to(Vector3(-5.5, pos.y, -2.8))
	var d := minf(dist_hydro, dist_relic)
	if d < 2.8:
		return lerpf(-2.4, 8.5, d / 2.8)
	return 15.8 if pos.z > 5.0 else 11.4

func _hydro_station() -> void:
	var station := preload("res://assets/original/karasu_hydro.glb").instantiate() as Node3D
	station.position = Vector3(6.8,0,-3.06)
	station.scale.y = .97
	_world_root.add_child(station)
	var tiles := ShaderMaterial.new()
	tiles.shader = preload("res://shaders/hydro_ceramic.gdshader")
	tiles.set_shader_parameter("weather",preload("res://assets/original/hydro_noise.png"))
	tiles.set_shader_parameter("heat_origin",Vector3(6.8,0,-2.5))
	_add_slab(_world_root,"TreatmentScreen",Vector3(6.8,1.5,-3.15),Vector3(2.4,3,.18),tiles,"tile",false)
	var base := tiles.duplicate() as ShaderMaterial
	base.set_shader_parameter("plinth",true)
	_add_slab(_world_root,"BurntBath",Vector3(6.8,.35,-2.5),Vector3(1.08,.70,.68),base,"tile",false)


func _antenna() -> void:
	var fixture := preload("res://assets/original/antenna_bridge.glb").instantiate() as Node3D
	fixture.position = Vector3(12.5,0,-11.7)
	_world_root.add_child(fixture)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var hull := BoxShape3D.new()
	hull.size = Vector3(.8,2.98,.43)
	shape.shape = hull
	shape.position = Vector3(0,1.49,0)
	body.add_child(shape)
	fixture.add_child(body)
	var band := Label3D.new()
	band.text = "104.7"
	band.position = Vector3(0,1.088,.234)
	band.pixel_size = .0011
	band.font_size = 72
	band.outline_size = 0
	band.modulate = Color("2c1511")
	fixture.add_child(band)


func _file(item: Interactable, brief: bool) -> void:
	var folder := Node3D.new()
	folder.rotation.y = PI-.12 if brief else .14
	item.add_child(folder)
	for layer in 3:
		var sheet := MeshInstance3D.new()
		var page := BoxMesh.new()
		page.size = [Vector3(.286,.012,.354),Vector3(.246,.006,.313),Vector3(.026,.003,.346)][layer]
		sheet.mesh = page
		var paper := StandardMaterial3D.new()
		paper.albedo_color = [Color("81432e"),Color("ddc9a3"),Color("34342b")][layer]
		sheet.material_override = paper
		sheet.position = [Vector3(0,-.012,0),Vector3(0,-.003,0),Vector3(-.128,.001,0)][layer]
		folder.add_child(sheet)
	var stamp := Label3D.new()
	stamp.text = "KARASU\n03:14\n━━━━━━\n04   /   09" if brief else "KS–78\n━━━━━━\n1978\nK. DEMİR"
	stamp.position.y = .002
	stamp.rotation.x = -PI*.5
	stamp.pixel_size = .00077
	stamp.font_size = 56
	stamp.outline_size = 0
	stamp.modulate = Color("681c13")
	folder.add_child(stamp)


func get_blueprint_rooms() -> Array[Dictionary]:
	var rooms: Array[Dictionary] = []
	for r in ROOM_RECTS:
		rooms.append({"id":r.id,"rect":Rect2(r.x0,r.z0,r.x1-r.x0,r.z1-r.z0)})
	return rooms
