class_name KarasuWard4
extends Node3D

## Bonus Case 02 — "Karasu Sanatorium, Basement Wing B4 (1978 Echo)" 5-Room 3D World.
## Follows every photorealism red line:
## - ZERO procedural box/cylinder furniture (AssetSlot bound to verified Poly Haven 1K models only).
## - Institutional concrete/tile architecture with baseboards, door casings, hinged doors,
##   rainy basement window (`rain_window.gdshader`), foggy observation mirror (`mirror_fog.gdshader`),
##   CRT CCTV monitor (`crt_static.gdshader`), 5 box-projected ReflectionProbes, AmbientCG Leaking* decals,
##   Room_Bath Reverb Area3D on Hydrotherapy Room, Jolt Raycast Audio Occlusion,
##   shadow-budgeted lighting (<= 3 world shadow lights), and unbaked VoxelGI / LightmapGI skeletons.

const CEILING_H := 3.1
const WALL_T := 0.18
const ZONES := {
		"intake_corridor":Rect2(-1.5,-2.25,3,4.5),
		"observation_ward":Rect2(1.5,-2.25,4.5,4.5),
		"physician_office":Rect2(-2.25,-6.25,4.5,4),
		"archive_storage":Rect2(2.25,-6.25,4,4),
		"hydrotherapy":Rect2(-4,-2.25,2.5,3.2)
	}
const DOOR_W := 1.0
const DOOR_H := 2.2
const BASEBOARD_H := 0.12
const BASEBOARD_T := 0.025

var _office_cabinet: AssetSlot
var _powered_lights: Array[Light3D] = []
var _breaker_led_mat: StandardMaterial3D = null
var _tv_screen_mat: ShaderMaterial = null
var _tv_static_timer: float = 0.0
var _flicker_timer: float = 0.0

var interactables: Dictionary = {}
var asset_slots: Array[AssetSlot] = []
var reflection_probes: Array[ReflectionProbe] = []
var decals: Array[Decal] = []
var occluded_players: Dictionary = {}
var ambient_players: Array[AudioStreamPlayer] = []

@onready var _world_root: Node3D = Node3D.new()


func _ready() -> void:
	_world_root.name = "GeneratedKarasuWard4"
	add_child(_world_root)

	_setup_environment_and_gi()
	_build_five_wing_rooms()
	_build_doors_and_casings()
	_build_rain_windows()
	_build_breaker_box()
	_build_reflection_probes()
	_build_ambientcg_decals()
	_build_asset_slots()
	_build_ten_clues_and_anomalies()
	_build_lighting_shadow_budgeted()
	preload("res://scripts/world/field_stations.gd").install(_world_root, "ward")
	_build_hydro_reverb_and_audio()
	preload("res://scripts/world/room_light_layers.gd").bind_building(self,_world_root,ZONES,{
		"door_obs":["intake_corridor","observation_ward"],
		"door_hydro":["intake_corridor","hydrotherapy"],
		"door_office":["intake_corridor","physician_office"],
		"door_archive":["observation_ward","archive_storage"]
	})

	var atmo := AtmosphereFX.new()
	atmo.cold_spot_pos = Vector3(-3.35, 0.65, -0.65)
	atmo.center_pos = Vector3(1.0, 1.5, -1.8)
	_world_root.add_child(atmo)
	for source in ["Moon_Obs_E","Moon_Office_N"]:
		atmo.storm.register_window(_world_root.get_node("Lighting/"+source))
	var prints := AtmosphereFX.add_uv_footprint_trail(_world_root, [
		Vector3(0, .008, 0.8),
		Vector3(-0.09, .008, 0.24),
		Vector3(-0.4, .008, -0.31),
		Vector3(-0.94, .008, -0.72),
		Vector3(-1.53, .008, -0.8),
		Vector3(-2.12, .008, -0.8),
		Vector3(-2.63, .008, -0.74),
	])
	prints[-1].trace_id = "sole"
	prints[-1].glow_color = Color(.48,.92,.97)
	prints[-1].material_override.set_shader_parameter("glow_color",prints[-1].glow_color)

	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		gs.ensure_active_case()
		gs.power_changed.connect(_on_power_changed)
		gs.tension_event.connect(_on_tension_event)
		gs.surge_started.connect(_on_surge_started)
		_on_power_changed(gs.case_state.power_on)
	else:
		_on_power_changed(false)


func _process(delta: float) -> void:
	if _tv_static_timer > 0.0:
		_tv_static_timer = maxf(0.0, _tv_static_timer - delta)
		if _tv_screen_mat != null:
			var pwr := clampf(_tv_static_timer / 0.6, 0.0, 1.0) if _tv_static_timer > 0.0 else 0.0
			_tv_screen_mat.set_shader_parameter("static_power", pwr)

	if _flicker_timer > 0.0:
		_flicker_timer = maxf(0.0, _flicker_timer - delta)
		var gs := get_node_or_null("/root/GameSession")
		var powered: bool = gs != null and gs.case_state != null and bool(gs.case_state.power_on)
		for l in _powered_lights:
			if not powered:
				l.visible = false
			elif _flicker_timer <= 0.0:
				l.visible = true
				l.light_energy = float(l.get_meta("base_energy", 1.15))
			else:
				var f := randf_range(0.06, 1.2) if randf() > 0.25 else 0.0
				l.visible = f > 0.01
				l.light_energy = float(l.get_meta("base_energy", 1.15)) * f


func _setup_environment_and_gi() -> void:
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()

	var sky := Sky.new()
	var hdri_path := "res://assets/hdri/courtyard_night_1k.hdr"
	var hdri_tex: Texture2D = null
	if ResourceLoader.exists(hdri_path):
		var loaded := ResourceLoader.load(hdri_path)
		if loaded is Texture2D:
			hdri_tex = loaded as Texture2D
	else:
		var abs_hdri := ProjectSettings.globalize_path(hdri_path)
		if FileAccess.file_exists(abs_hdri):
			var img := Image.new()
			if img.load(abs_hdri) == OK:
				hdri_tex = ImageTexture.create_from_image(img)

	if hdri_tex != null:
		var psky := PanoramaSkyMaterial.new()
		psky.panorama = hdri_tex
		psky.energy_multiplier = 0.28
		sky.sky_material = psky
	else:
		var proc := ProceduralSkyMaterial.new()
		proc.sky_top_color = Color(0.012, 0.020, 0.036)
		proc.sky_horizon_color = Color(0.028, 0.045, 0.072)
		proc.ground_bottom_color = Color(0.008, 0.010, 0.014)
		proc.ground_horizon_color = Color(0.020, 0.028, 0.042)
		sky.sky_material = proc

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.28
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.02
	env.ssao_intensity = 1.75
	env.ssao_ao_channel_affect = 0.68
	env.volumetric_fog_density = 0.021
	env.volumetric_fog_anisotropy = 0.72
	env.volumetric_fog_albedo = Color(0.48, 0.62, 0.76)
	env.volumetric_fog_length = 24.0
	we.environment = env
	_world_root.add_child(we)

	var voxel_gi := VoxelGI.new()
	voxel_gi.name = "VoxelGI_Phase2Bake"
	voxel_gi.position = Vector3(1.1, 1.55, -2.1)
	voxel_gi.size = Vector3(12.0, 4.0, 10.5)
	voxel_gi.subdiv = VoxelGI.SUBDIV_128
	_world_root.add_child(voxel_gi)

	var lightmap_gi := LightmapGI.new()
	lightmap_gi.name = "LightmapGI_Phase2Bake"
	lightmap_gi.quality = LightmapGI.BAKE_QUALITY_HIGH
	lightmap_gi.bounces = 3
	lightmap_gi.interior = true
	_world_root.add_child(lightmap_gi)


func _build_five_wing_rooms() -> void:
	var arch := Node3D.new()
	arch.name = "Architecture"
	_world_root.add_child(arch)

	var mat_conc := PBRMaterialLoader.get_pbr_material("cracked_concrete_wall", Vector2(2.2, 1.5), Color(0.22, 0.24, 0.24))
	var mat_dirty_conc := PBRMaterialLoader.get_pbr_material("dirty_concrete", Vector2(2.6, 2.6), Color(0.20, 0.21, 0.21))
	var mat_plaster := PBRMaterialLoader.get_pbr_material("blue_plaster_weathered", Vector2(2.0, 1.5), Color(0.18, 0.24, 0.27))
	var mat_tiles := PBRMaterialLoader.get_pbr_material("dirty_tiles", Vector2(2.2, 1.8), Color(0.29, 0.34, 0.34), 0.44)
	var mat_floor_tiles := PBRMaterialLoader.get_pbr_material("blue_floor_tiles_01", Vector2(2.4, 2.4), Color(0.21, 0.27, 0.30), 0.42)
	var mat_office_floor := PBRMaterialLoader.get_pbr_material("old_wood_floor", Vector2(3.0, 3.0), Color(0.21, 0.16, 0.12))
	var mat_trim := PBRMaterialLoader.get_pbr_material("wood_floor_worn", Vector2(1.5, 1.5), Color(0.14, 0.11, 0.09), 0.75)

	# 1. Intake Corridor: x[-1.5, 1.5], z[-2.25, 2.25]
	_add_slab(arch, "Floor_Intake", Vector3(0.0, -0.05, 0.0), Vector3(3.0, 0.1, 4.5), mat_dirty_conc)
	_add_slab(arch, "Ceiling_Intake", Vector3(0.0, CEILING_H + 0.05, 0.0), Vector3(3.0, 0.1, 4.5), mat_dirty_conc)
	# 2. Observation Room 4: x[1.5, 6.0], z[-2.25, 2.25]
	_add_slab(arch, "Floor_Obs", Vector3(3.75, -0.05, 0.0), Vector3(4.5, 0.1, 4.5), mat_floor_tiles)
	_add_slab(arch, "Ceiling_Obs", Vector3(3.75, CEILING_H + 0.05, 0.0), Vector3(4.5, 0.1, 4.5), mat_dirty_conc)
	# 3. Chief Physician's Office: x[-2.25, 2.25], z[-6.25, -2.25]
	_add_slab(arch, "Floor_Office", Vector3(0.0, -0.05, -4.25), Vector3(4.5, 0.1, 4.0), mat_office_floor)
	_add_slab(arch, "Ceiling_Office", Vector3(0.0, CEILING_H + 0.05, -4.25), Vector3(4.5, 0.1, 4.0), mat_dirty_conc)
	# 4. Archive Storage: x[2.25, 6.25], z[-6.25, -2.25]
	_add_slab(arch, "Floor_Archive", Vector3(4.25, -0.05, -4.25), Vector3(4.0, 0.1, 4.0), mat_dirty_conc)
	_add_slab(arch, "Ceiling_Archive", Vector3(4.25, CEILING_H + 0.05, -4.25), Vector3(4.0, 0.1, 4.0), mat_dirty_conc)
	# 5. Hydrotherapy Room: x[-4.0, -1.5], z[-2.25, 0.95]
	_add_slab(arch, "Floor_Hydro", Vector3(-2.75, -0.05, -0.65), Vector3(2.5, 0.1, 3.2), mat_floor_tiles)
	_add_slab(arch, "Ceiling_Hydro", Vector3(-2.75, CEILING_H + 0.05, -0.65), Vector3(2.5, 0.1, 3.2), mat_dirty_conc)

	# Perimeter & partition walls with baseboards and doorway/window cutouts (non-overlapping corners).
	var half_w := WALL_T * 0.5
	_add_wall_x(arch, "Wall_Intake_S", -1.5 - half_w, 1.5, 2.25, mat_conc, mat_trim)
	_add_wall_x_with_door(arch,"Wall_Obs_S",2.25,1.5,6.+half_w,4.65,mat_plaster,mat_trim)
	preload("res://scripts/world/field_annex.gd").attach(arch,"ward",Vector3(4.65,0,2.25),PI,DOOR_W)
	_add_wall_z_with_window(arch, "Wall_Obs_E", 6.0, -2.25 + half_w, 2.25 - half_w, -0.75, 0.75, 1.15, 2.45, mat_plaster, mat_trim)

	_add_wall_z_with_door(arch, "Wall_Intake_Obs", 1.5, -2.25 + half_w, 2.25 - half_w, 0.0, mat_conc, mat_trim)
	_add_wall_z_with_door(arch, "Wall_Intake_Hydro", -1.5, -2.25 + half_w, 2.25 - half_w, -0.8, mat_conc, mat_trim)

	var ceramic := ShaderMaterial.new()
	ceramic.shader = preload("res://shaders/hydro_ceramic.gdshader")
	ceramic.set_shader_parameter("weather",preload("res://assets/original/hydro_noise.png"))
	var tray := ceramic.duplicate() as ShaderMaterial
	tray.set_shader_parameter("plinth",true)
	var station := preload("res://assets/original/karasu_hydro.glb").instantiate()
	station.name = "HydroStation"
	station.position = Vector3(-3.91,0,-.65)
	station.rotation.y = PI*.5
	arch.add_child(station)
	_add_wall_z(arch, "Wall_Hydro_W", -4.0, -2.25 + half_w, 0.95 - half_w, ceramic, mat_trim)
	_add_wall_x(arch, "Wall_Hydro_S", -4.0 - half_w, -1.5 - half_w, 0.95, mat_tiles, mat_trim)
	_add_wall_x(arch, "Wall_Hydro_N", -4.0 - half_w, -2.25, -2.25, mat_tiles, mat_trim)
	_add_wall_x_split(arch, "Wall_Office_Hydro_N", -2.25, -1.5, -2.25, mat_plaster, mat_tiles, mat_trim)

	_add_wall_x_with_door(arch, "Wall_Intake_Office", -2.25, -1.5, 1.5, 0.0, mat_conc, mat_trim)
	_add_wall_x(arch, "Wall_Office_SE", 1.5, 2.25, -2.25, mat_plaster, mat_trim)
	_add_wall_z(arch, "Wall_Office_W", -2.25, -6.25 + half_w, -2.25 - half_w, mat_plaster, mat_trim)
	_add_wall_x_with_window(arch, "Wall_Office_N", -6.25, -2.25 - half_w, 2.25, -0.75, 0.75, 1.15, 2.45, mat_plaster, mat_trim)
	_add_wall_z(arch, "Wall_Office_Archive", 2.25, -6.25 + half_w, -2.25 - half_w, mat_conc, mat_trim)

	_add_wall_x_with_door(arch, "Wall_Obs_Archive", -2.25, 2.25, 6.25 + half_w, 4.0, mat_conc, mat_trim)
	_add_wall_z(arch, "Wall_Archive_E", 6.25, -6.25 + half_w, -2.25 - half_w, mat_conc, mat_trim)
	_add_wall_x(arch, "Wall_Archive_N", 2.25, 6.25 + half_w, -6.25, mat_conc, mat_trim)

	# Architectural hydrotherapy scorched concrete plinth & observation foggy mirror glass.
	_add_slab(arch, "Hydro_Plinth", Vector3(-3.35, 0.36, -0.65), Vector3(0.70, 0.72, 1.10), tray)
	var mirror_glass := MeshInstance3D.new()
	mirror_glass.name = "ObsMirrorGlass"
	var m_quad := QuadMesh.new()
	m_quad.size = Vector2(0.58, 0.80)
	mirror_glass.mesh = m_quad
	mirror_glass.position = Vector3(3.75, 1.55, 2.13)
	mirror_glass.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	var m_mat := ShaderMaterial.new()
	m_mat.shader = load("res://shaders/mirror_fog.gdshader") as Shader
	mirror_glass.material_override = m_mat
	arch.add_child(mirror_glass)


func _add_slab(parent: Node3D, node_name: String, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)


func _add_wall_x(parent: Node3D, node_name: String, x0: float, x1: float, z: float, mat_wall: Material, mat_trim: Material) -> void:
	var length := absf(x1 - x0)
	if length < 0.02:
		return
	var cx := (x0 + x1) * 0.5
	var wall_center := Vector3(cx, CEILING_H * 0.5, z)
	var wall_size := Vector3(length, CEILING_H, WALL_T)
	_add_slab(parent, node_name, wall_center, wall_size, mat_wall)
	WorldOptHelper.add_wall_occluder(parent, wall_center, wall_size, "%s_Occ" % node_name)
	_add_baseboard(parent, "%s_BB_N" % node_name, Vector3(cx, BASEBOARD_H * 0.5, z - WALL_T * 0.5 - BASEBOARD_T * 0.5), Vector3(length, BASEBOARD_H, BASEBOARD_T), mat_trim)
	_add_baseboard(parent, "%s_BB_S" % node_name, Vector3(cx, BASEBOARD_H * 0.5, z + WALL_T * 0.5 + BASEBOARD_T * 0.5), Vector3(length, BASEBOARD_H, BASEBOARD_T), mat_trim)


func _add_wall_x_split(parent: Node3D, node_name: String, x0: float, x1: float, z: float, mat_north: Material, mat_south: Material, mat_trim: Material) -> void:
	var length := absf(x1 - x0)
	if length < 0.02:
		return
	var cx := (x0 + x1) * 0.5
	var skin_t := WALL_T * 0.5
	_add_slab(parent, "%s_N" % node_name, Vector3(cx, CEILING_H * 0.5, z - skin_t * 0.5), Vector3(length, CEILING_H, skin_t), mat_north)
	_add_slab(parent, "%s_S" % node_name, Vector3(cx, CEILING_H * 0.5, z + skin_t * 0.5), Vector3(length, CEILING_H, skin_t), mat_south)
	WorldOptHelper.add_wall_occluder(parent, Vector3(cx, CEILING_H * 0.5, z), Vector3(length, CEILING_H, WALL_T), "%s_Occ" % node_name)
	_add_baseboard(parent, "%s_BB_N" % node_name, Vector3(cx, BASEBOARD_H * 0.5, z - WALL_T * 0.5 - BASEBOARD_T * 0.5), Vector3(length, BASEBOARD_H, BASEBOARD_T), mat_trim)
	_add_baseboard(parent, "%s_BB_S" % node_name, Vector3(cx, BASEBOARD_H * 0.5, z + WALL_T * 0.5 + BASEBOARD_T * 0.5), Vector3(length, BASEBOARD_H, BASEBOARD_T), mat_trim)


func _add_wall_z(parent: Node3D, node_name: String, x: float, z0: float, z1: float, mat_wall: Material, mat_trim: Material) -> void:
	var length := absf(z1 - z0)
	if length < 0.02:
		return
	var cz := (z0 + z1) * 0.5
	var wall_center := Vector3(x, CEILING_H * 0.5, cz)
	var wall_size := Vector3(WALL_T, CEILING_H, length)
	_add_slab(parent, node_name, wall_center, wall_size, mat_wall)
	WorldOptHelper.add_wall_occluder(parent, wall_center, wall_size, "%s_Occ" % node_name)
	_add_baseboard(parent, "%s_BB_W" % node_name, Vector3(x - WALL_T * 0.5 - BASEBOARD_T * 0.5, BASEBOARD_H * 0.5, cz), Vector3(BASEBOARD_T, BASEBOARD_H, length), mat_trim)
	_add_baseboard(parent, "%s_BB_E" % node_name, Vector3(x + WALL_T * 0.5 + BASEBOARD_T * 0.5, BASEBOARD_H * 0.5, cz), Vector3(BASEBOARD_T, BASEBOARD_H, length), mat_trim)


func _add_wall_x_with_door(parent: Node3D, node_name: String, z: float, x0: float, x1: float, door_cx: float, mat_wall: Material, mat_trim: Material) -> void:
	_add_wall_x(parent, "%s_L" % node_name, x0, door_cx - DOOR_W * 0.5, z, mat_wall, mat_trim)
	_add_wall_x(parent, "%s_R" % node_name, door_cx + DOOR_W * 0.5, x1, z, mat_wall, mat_trim)
	var hh := CEILING_H - DOOR_H
	_add_slab(parent, "%s_H" % node_name, Vector3(door_cx, DOOR_H + hh * 0.5, z), Vector3(DOOR_W, hh, WALL_T), mat_wall)


func _add_wall_z_with_door(parent: Node3D, node_name: String, x: float, z0: float, z1: float, door_cz: float, mat_wall: Material, mat_trim: Material) -> void:
	_add_wall_z(parent, "%s_L" % node_name, x, z0, door_cz - DOOR_W * 0.5, mat_wall, mat_trim)
	_add_wall_z(parent, "%s_R" % node_name, x, door_cz + DOOR_W * 0.5, z1, mat_wall, mat_trim)
	var hh := CEILING_H - DOOR_H
	_add_slab(parent, "%s_H" % node_name, Vector3(x, DOOR_H + hh * 0.5, door_cz), Vector3(WALL_T, hh, DOOR_W), mat_wall)


func _add_wall_x_with_window(parent: Node3D, node_name: String, z: float, x0: float, x1: float, wx0: float, wx1: float, wy0: float, wy1: float, mat_wall: Material, mat_trim: Material) -> void:
	_add_wall_x(parent, "%s_L" % node_name, x0, wx0, z, mat_wall, mat_trim)
	_add_wall_x(parent, "%s_R" % node_name, wx1, x1, z, mat_wall, mat_trim)
	var w_len := wx1 - wx0
	var w_cx := (wx0 + wx1) * 0.5
	_add_slab(parent, "%s_Sill" % node_name, Vector3(w_cx, wy0 * 0.5, z), Vector3(w_len, wy0, WALL_T), mat_wall)
	_add_slab(parent, "%s_Top" % node_name, Vector3(w_cx, wy1 + (CEILING_H - wy1) * 0.5, z), Vector3(w_len, CEILING_H - wy1, WALL_T), mat_wall)


func _add_wall_z_with_window(parent: Node3D, node_name: String, x: float, z0: float, z1: float, wz0: float, wz1: float, wy0: float, wy1: float, mat_wall: Material, mat_trim: Material) -> void:
	_add_wall_z(parent, "%s_L" % node_name, x, z0, wz0, mat_wall, mat_trim)
	_add_wall_z(parent, "%s_R" % node_name, x, wz1, z1, mat_wall, mat_trim)
	var w_len := wz1 - wz0
	var w_cz := (wz0 + wz1) * 0.5
	_add_slab(parent, "%s_Sill" % node_name, Vector3(x, wy0 * 0.5, w_cz), Vector3(WALL_T, wy0, w_len), mat_wall)
	_add_slab(parent, "%s_Top" % node_name, Vector3(x, wy1 + (CEILING_H - wy1) * 0.5, w_cz), Vector3(WALL_T, CEILING_H - wy1, w_len), mat_wall)


func _add_baseboard(parent: Node3D, node_name: String, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _build_doors_and_casings() -> void:
	var doors_root := Node3D.new()
	doors_root.name = "Doors"
	_world_root.add_child(doors_root)
	var mat_casing := PBRMaterialLoader.get_pbr_material("dirty_concrete", Vector2(1.0, 1.0), Color(0.16, 0.17, 0.18), 0.72)
	var mat_leaf := PBRMaterialLoader.get_pbr_material("wood_floor_worn", Vector2(1.0, 2.0), Color(0.18, 0.21, 0.20), 0.65)

	_create_hinged_door(doors_root, "door_obs", Vector3(1.5, 0.0, 0.0), true, -88.0, mat_casing, mat_leaf)
	_create_hinged_door(doors_root, "door_hydro", Vector3(-1.5, 0.0, -0.8), true, 88.0, mat_casing, mat_leaf)
	_create_hinged_door(doors_root, "door_office", Vector3(0.0, 0.0, -2.25), false, -88.0, mat_casing, mat_leaf)
	_create_hinged_door(doors_root, "door_archive", Vector3(4.0, 0.0, -2.25), false, 88.0, mat_casing, mat_leaf)


func _create_hinged_door(parent: Node3D, door_id: String, center: Vector3, aligned_z: bool, open_deg: float, mat_casing: Material, mat_leaf: Material) -> void:
	var frame := Node3D.new()
	frame.name = "DoorFrame_%s" % door_id
	frame.position = center
	parent.add_child(frame)

	var jamb_w := 0.06
	var jamb_d := WALL_T + 0.05
	for side in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		if aligned_z:
			bm.size = Vector3(jamb_d, DOOR_H, jamb_w)
			mi.position = Vector3(0.0, DOOR_H * 0.5, side * (DOOR_W * 0.5 - jamb_w * 0.5))
		else:
			bm.size = Vector3(jamb_w, DOOR_H, jamb_d)
			mi.position = Vector3(side * (DOOR_W * 0.5 - jamb_w * 0.5), DOOR_H * 0.5, 0.0)
		mi.mesh = bm
		mi.material_override = mat_casing
		frame.add_child(mi)

	var pivot := Node3D.new()
	var leaf_w := DOOR_W - 0.08
	var leaf_h := DOOR_H - 0.04
	pivot.position = Vector3(0.0, 0.0, -leaf_w * 0.5) if aligned_z else Vector3(-leaf_w * 0.5, 0.0, 0.0)
	frame.add_child(pivot)

	var inter := Interactable.new()
	inter.name = "DoorLeaf_%s" % door_id
	inter.kind = "door"
	inter.target_id = door_id
	inter.open_angle_deg = open_deg
	inter.position = Vector3(0.0, leaf_h * 0.5, leaf_w * 0.5) if aligned_z else Vector3(leaf_w * 0.5, leaf_h * 0.5, 0.0)
	pivot.add_child(inter)
	inter.collision_layer = 1 | 2
	inter.bind_pivot(pivot)

	var leaf_sz := Vector3(0.055, leaf_h, leaf_w) if aligned_z else Vector3(leaf_w, leaf_h, 0.055)
	var lmi := MeshInstance3D.new()
	var lbm := BoxMesh.new()
	lbm.size = leaf_sz
	lmi.mesh = lbm
	lmi.material_override = mat_leaf
	inter.add_child(lmi)
	preload("res://scripts/world/isolation_search.gd").hardware(inter,Vector3.ZERO,aligned_z,.055)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = leaf_sz
	cs.shape = bs
	inter.add_child(cs)
	interactables[door_id] = inter


func _build_rain_windows() -> void:
	var win_root := Node3D.new()
	win_root.name = "RainWindows"
	_world_root.add_child(win_root)
	var mat_rain := ShaderMaterial.new()
	mat_rain.shader = load("res://shaders/rain_window.gdshader") as Shader
	mat_rain.set_shader_parameter("ward_yard", true)

	for cfg in [
		{"name": "Win_Obs_E", "pos": Vector3(5.96, 1.80, 0.0), "rot": Vector3(0, -90, 0)},
		{"name": "Win_Office_N", "pos": Vector3(0.0, 1.80, -6.20), "rot": Vector3(0, 0, 0)},
	]:
		var pane := MeshInstance3D.new()
		pane.name = str(cfg["name"])
		var qm := QuadMesh.new()
		qm.size = Vector2(1.48, 1.28)
		pane.mesh = qm
		pane.position = cfg["pos"] as Vector3
		pane.rotation_degrees = cfg["rot"] as Vector3
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pane.material_override = mat_rain
		win_root.add_child(pane)
		var sash := preload("res://assets/original/karasu_sash.glb").instantiate()
		sash.name = "SecuritySash"
		pane.add_child(sash)


func _build_breaker_box() -> void:
	var box_inter := Interactable.new()
	box_inter.name = "BreakerBox_K2"
	box_inter.kind = "breaker"
	box_inter.target_id = "breaker_main"
	box_inter.position = Vector3(-1.38, 1.52, 1.05)
	_world_root.add_child(box_inter)

	var mat_metal := PBRMaterialLoader.get_pbr_material("dirty_concrete", Vector2(1.0, 1.0), Color(0.18, 0.21, 0.22), 0.5)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 0.46, 0.34)
	mi.mesh = bm
	mi.material_override = mat_metal
	box_inter.add_child(mi)

	var led := MeshInstance3D.new()
	var lbm := BoxMesh.new()
	lbm.size = Vector3(0.02, 0.04, 0.04)
	led.mesh = lbm
	led.position = Vector3(0.065, 0.14, 0.08)
	_breaker_led_mat = StandardMaterial3D.new()
	_breaker_led_mat.albedo_color = Color(0.95, 0.15, 0.12)
	_breaker_led_mat.emission_enabled = true
	_breaker_led_mat.emission = Color(0.95, 0.15, 0.12)
	_breaker_led_mat.emission_energy_multiplier = 2.4
	led.material_override = _breaker_led_mat
	box_inter.add_child(led)

	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.18, 0.50, 0.40)
	cs.shape = bs
	box_inter.add_child(cs)
	interactables["breaker_main"] = box_inter


func _build_reflection_probes() -> void:
	var root_rp := Node3D.new()
	root_rp.name = "ReflectionProbes"
	_world_root.add_child(root_rp)
	for d in [
		{"name": "RP_Intake", "pos": Vector3(0.0, 1.5, 0.0), "size": Vector3(3.3, 3.3, 4.8)},
		{"name": "RP_Obs", "pos": Vector3(3.75, 1.5, 0.0), "size": Vector3(4.8, 3.3, 4.8)},
		{"name": "RP_Office", "pos": Vector3(0.0, 1.5, -4.25), "size": Vector3(4.8, 3.3, 4.3)},
		{"name": "RP_Archive", "pos": Vector3(4.25, 1.5, -4.25), "size": Vector3(4.3, 3.3, 4.3)},
		{"name": "RP_Hydro", "pos": Vector3(-2.75, 1.5, -0.65), "size": Vector3(2.8, 3.3, 3.5)},
	]:
		var rp := ReflectionProbe.new()
		rp.name = str(d["name"])
		rp.position = d["pos"] as Vector3
		rp.size = d["size"] as Vector3
		rp.box_projection = true
		rp.interior = true
		rp.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
		rp.blend_distance = 0.65
		rp.enable_shadows = false
		root_rp.add_child(rp)
		reflection_probes.append(rp)


func _build_ambientcg_decals() -> void:
	var d_root := Node3D.new()
	d_root.name = "MoistureDecals"
	_world_root.add_child(d_root)
	var spots := [
		{"id": "Leaking013A", "pos": Vector3(-3.88, 1.45, -0.20), "rot": Vector3(0, 0, -90), "size": Vector3(1.5, 0.35, 1.2)},
		{"id": "Leaking012A", "pos": Vector3(-1.38, 1.95, 1.50), "rot": Vector3(0, 0, -90), "size": Vector3(1.3, 0.35, 1.1)},
		{"id": "Leaking006", "pos": Vector3(5.88, 0.72, 0.0), "rot": Vector3(0, 0, 90), "size": Vector3(1.2, 0.35, 1.4)},
		{"id": "Leaking016A", "pos": Vector3(0.25, 3.05, -4.25), "rot": Vector3(180, 0, 0), "size": Vector3(1.4, 0.35, 1.4)},
		{"id": "Leaking019A", "pos": Vector3(4.25, 1.50, -6.12), "rot": Vector3(-90, 0, 0), "size": Vector3(1.5, 0.35, 1.3)},
	]
	for i in range(spots.size()):
		var p: Dictionary = spots[i]
		var dec := Decal.new()
		dec.name = "Decal_%s_%d" % [str(p["id"]), i]
		dec.position = p["pos"] as Vector3
		dec.rotation_degrees = p["rot"] as Vector3
		dec.size = p["size"] as Vector3
		dec.modulate = Color(0.84, 0.84, 0.84, 0.82)
		PBRMaterialLoader.apply_ambientcg_decal(dec, str(p["id"]))
		d_root.add_child(dec)
		decals.append(dec)


func _build_asset_slots() -> void:
	var props := Node3D.new()
	props.name = "AssetSlots"
	_world_root.add_child(props)

	var anim := WorldAnimator.new()
	anim.name = "WorldAnimator"
	_world_root.add_child(anim)

	# Architectural ceiling concrete beams & institutional dado rails across Ward 4!
	var beam_mat := PBRMaterialLoader.get_pbr_material("dirty_concrete", Vector2(2.0, 1.0), Color(0.18, 0.20, 0.22))
	for bz in [-1.0, 0.8, -3.2, -5.0]:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(7.4, 0.16, 0.18)
		b.mesh = bm
		b.position = Vector3(1.8, 3.00, bz)
		b.material_override = beam_mat
		props.add_child(b)

	# Real Live Planar Reflection Mirror in Observation Room 4!
	var ward_mirror := LiveMirror.new()
	ward_mirror.name = "Ward4MirrorGlass"
	ward_mirror.mirror_size = Vector2(0.58, 0.80)
	ward_mirror.position = Vector3(3.75, 1.52, 2.08)
	ward_mirror.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	props.add_child(ward_mirror)

	# Intake Corridor (Densely dressed sanatorium reception)
	_spawn_slot(props, "ClassicConsole_01", Vector3(1.05, 0.0, 1.15), -90.0, Vector3(1.10, 0.80, 0.40), true)
	_spawn_slot(props, "medical_box", Vector3(1.05, 0.80, 1.25), -90.0, Vector3(0.32, 0.22, 0.18), false)
	_order = _spawn_slot(props, "clipboard", Vector3(1.02, 0.80, 0.85), -70.0, Vector3(0.24, 0.03, 0.32), false)
	_spawn_slot(props, "wheelchair_01", Vector3(-0.79, 0.0, 0.68), 35.0, Vector3(0.68, 0.94, 1.02), true)
	_spawn_slot(props, "korean_fire_extinguisher_01", Vector3(1.08, 0.0, -1.65), 0.0, Vector3(0.20, 0.56, 0.20), false)
	_spawn_slot(props, "fire_alarm", Vector3(-1.12, 1.62, 1.25), 90.0, Vector3(0.16, 0.22, 0.10), false)
	_spawn_slot(props, "industrial_wall_lamp", Vector3(-1.12, 2.10, -0.35), 90.0, Vector3(0.18, 0.24, 0.20), false)
	_spawn_slot(props, "metal_toolbox", Vector3(-1.05, 0.0, 1.65), 25.0, Vector3(0.45, 0.24, 0.22), true)
	var h_lamp1 := _spawn_slot(props, "hanging_industrial_lamp", Vector3(0.0, 2.72, 0.0), 0.0, Vector3(0.38, 0.38, 0.38), false)
	anim.register_swaying_lamp(h_lamp1, 1.3)

	# Observation Room 4
	var cot := StaticBody3D.new()
	cot.name = "IsolationCot"
	cot.position = Vector3(4.72,0,-.78)
	props.add_child(cot)
	cot.add_child(preload("res://assets/original/karasu_cot.glb").instantiate())
	for bounds in [
		[Vector3(0,.522,0),Vector3(2.04,.50,.98)],
		[Vector3(-1.01,.86,0),Vector3(.08,.22,.94)],
		[Vector3(1.01,.96,0),Vector3(.06,.42,.94)],
		[Vector3(.86,1.37,.49),Vector3(.09,1.26,.18)]
	]:
		var hit := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = bounds[1]
		hit.shape = shape
		hit.position = bounds[0]
		cot.add_child(hit)
	_spawn_slot(props, "ClassicNightstand_01", Vector3(5.35, 0.0, 1.25), -90.0, Vector3(0.55, 0.62, 0.45), true)
	var clock := _spawn_slot(props, "alarm_clock_01", Vector3(5.35, 0.62, 1.25), -90.0, Vector3(0.14, 0.16, 0.09), false)
	clock.name = "WardClock"
	preload("res://scripts/world/stopped_dials.gd").ward_clock(clock)
	_spawn_slot(props, "vintage_oil_lamp", Vector3(5.35, 0.62, 1.02), -90.0, Vector3(0.15, 0.26, 0.15), false)
	_spawn_slot(props, "Television_01", Vector3(2.35, 0.80, 1.65), 160.0, Vector3(0.68, 0.55, 0.48), true)
	_spawn_slot(props, "ClassicConsole_01", Vector3(2.35, 0.0, 1.65), 180.0, Vector3(1.10, 0.80, 0.40), true)
	_spawn_slot(props, "ornate_mirror_01", Vector3(3.75, 1.10, 2.14), 180.0, Vector3(0.65, 0.90, 0.06), false)
	var rock_w := _spawn_slot(props, "Rockingchair_01", Vector3(2.13, 0.0, -1.48), 18.0, Vector3(0.72, 1.02, 0.82), true)
	anim.register_rocking_chair(rock_w)
	_spawn_slot(props, "potted_plant_01", Vector3(5.48, 0.0, -1.79), -35.0, Vector3(0.45, 0.78, 0.45), false)
	_spawn_slot(props, "modern_ceiling_lamp_01", Vector3(3.75, 2.86, 0.0), 0.0, Vector3(0.38, 0.22, 0.38), false)

	# CRT CCTV static overlay on Observation Room TV.
	var tv_quad := MeshInstance3D.new()
	tv_quad.name = "CCTVStaticOverlay"
	var tqm := QuadMesh.new()
	tqm.size = Vector2(0.44, 0.34)
	tv_quad.mesh = tqm
	tv_quad.position = Vector3(2.43, 1.07, 1.40)
	tv_quad.rotation_degrees = Vector3(0.0, 160.0, 0.0)
	_tv_screen_mat = ShaderMaterial.new()
	_tv_screen_mat.shader = load("res://shaders/crt_static.gdshader") as Shader
	_tv_screen_mat.set_shader_parameter("static_power", 0.0)
	tv_quad.material_override = _tv_screen_mat
	props.add_child(tv_quad)

	# Chief Physician's Office (Packed detective/clinical office)
	_spawn_slot(props, "WoodenTable_01", Vector3(-0.35, 0.0, -4.85), 0.0, Vector3(1.45, 0.76, 0.80), true)
	_spawn_slot(props, "dining_chair_02", Vector3(-0.35, 0.0, -4.02), 180.0, Vector3(0.50, 0.90, 0.52), true)
	_office_cabinet = _spawn_slot(props, "GothicCommode_01", Vector3(1.83, 0.0, -4.35), -90.0, Vector3(1.05, 0.88, 0.52), false)
	_spawn_slot(props, "vintage_microscope", Vector3(1.72, 0.88, -4.55), -90.0, Vector3(0.22, 0.38, 0.24), false)
	_spawn_slot(props, "wooden_bookshelf_worn", Vector3(-1.91, 0.0, -4.20), 90.0, Vector3(1.05, 1.95, 0.38), true)
	_spawn_slot(props, "book_encyclopedia_set_01", Vector3(-1.89, 0.634, -4.05), 90.0, Vector3(0.48, 0.237, 0.22), false)
	_spawn_slot(props, "book_encyclopedia_set_01", Vector3(-1.89, 0.909, -4.20), 90.0, Vector3(0.48, 0.237, 0.22), false)
	_spawn_slot(props, "book_encyclopedia_set_01", Vector3(-1.89, 1.207, -4.35), 90.0, Vector3(0.48, 0.237, 0.22), false)
	_spawn_slot(props, "desk_lamp_arm_01", Vector3(-0.88, 0.76, -5.05), 30.0, Vector3(0.24, 0.52, 0.34), false)
	_spawn_slot(props, "vintage_radio_transceiver", Vector3(0.15, 0.76, -4.95), -15.0, Vector3(0.42, 0.24, 0.28), false)
	_spawn_slot(props, "binder_notebook", Vector3(-0.35, 0.76, -4.68), 10.0, Vector3(0.24, 0.05, 0.30), false)
	_spawn_slot(props, "office_notepads", Vector3(-0.62, 0.76, -4.65), -12.0, Vector3(0.24, 0.06, 0.20), false)
	_spawn_slot(props, "fancy_picture_frame_01", Vector3(2.12, 1.72, -4.35), -90.0, Vector3(0.58, 0.72, 0.04), false)
	_spawn_slot(props, "potted_plant_02", Vector3(-1.62, 0.0, -2.75), 40.0, Vector3(0.42, 0.65, 0.42), false)
	_spawn_slot(props, "modern_ceiling_lamp_01", Vector3(0.0, 2.86, -4.25), 0.0, Vector3(0.38, 0.22, 0.38), false)

	# Archive Storage (Packed shelving, crates, microfilm table)
	_spawn_slot(props, "steel_frame_shelves_01", Vector3(2.98, 0.0, -5.84), 0.0, Vector3(0.95, 1.70, 0.38), true)
	_spawn_slot(props, "steel_frame_shelves_02", Vector3(5.65, 0.0, -5.25), -90.0, Vector3(0.95, 1.70, 0.38), true)
	_spawn_slot(props, "GothicCabinet_01", Vector3(5.78, 0.0, -3.55), -90.0, Vector3(1.15, 1.95, 0.55), true)
	_spawn_slot(props, "cardboard_box_01", Vector3(3.85, 0.0, -5.55), 14.0, Vector3(0.48, 0.38, 0.42), true)
	_spawn_slot(props, "old_military_crate", Vector3(4.65, 0.0, -5.45), -20.0, Vector3(0.62, 0.40, 0.42), true)
	_spawn_slot(props, "WoodenTable_01", Vector3(4.25, 0.0, -3.75), 0.0, Vector3(1.60, 0.76, 0.82), true)
	_spawn_slot(props, "WoodenChair_01", Vector3(3.11, 0.0, -3.75), 80.0, Vector3(0.50, 0.88, 0.52), true)
	_spawn_slot(props, "filmstrip_projector_8mm", Vector3(3.88, 0.76, -3.95), 18.0, Vector3(0.34, 0.36, 0.22), false)
	_spawn_slot(props, "portable_cassette_player", Vector3(4.63, 0.76, -3.95), -15.0, Vector3(0.24, 0.14, 0.18), false)
	_spawn_slot(props, "modern_ceiling_lamp_01", Vector3(4.25, 2.86, -4.25), 0.0, Vector3(0.38, 0.22, 0.38), false)

	# Hydrotherapy Room
	_spawn_slot(props, "Shelf_01", Vector3(-2.75, 0.0, 0.65), 180.0, Vector3(0.95, 1.70, 0.38), true)
	_spawn_slot(props, "medical_box", Vector3(-2.75, 0.942, 0.522), 180.0, Vector3(0.32, 0.21, 0.18), false)
	_spawn_slot(props, "industrial_wall_lamp", Vector3(-3.81, 2.31, -0.65), 90.0, Vector3(0.18, 0.24, 0.20), false)
	_spawn_slot(props, "wooden_crate_01", Vector3(-2.02, 0.0, -1.75), 16.0, Vector3(0.42, 0.32, 0.36), true)
	_spawn_slot(props, "brass_candleholders", Vector3(-3.35, 0.728, -0.65), 35.0, Vector3(0.28, 0.30, 0.14), false)
	_spawn_slot(props, "modern_ceiling_lamp_01", Vector3(-2.75, 2.86, -0.65), 0.0, Vector3(0.38, 0.22, 0.38), false)


func _spawn_slot(parent: Node3D, aid: String, pos: Vector3, yaw_deg: float, sz: Vector3, collide: bool) -> AssetSlot:
	var slot := AssetSlot.new()
	slot.name = "Slot_%s_%d" % [aid, asset_slots.size()]
	slot.asset_id = aid
	slot.expected_size_m = sz
	if aid in ["book_encyclopedia_set_01","WoodenTable_01","GothicCommode_01","ClassicConsole_01","ClassicNightstand_01",
			"GothicCabinet_01","wooden_bookshelf_worn","old_military_crate","wooden_crate_01",
			"steel_frame_shelves_01","steel_frame_shelves_02","WoodenChair_01","medical_box"]:
		slot.fit_footprint = true
		slot.fit_scale_to_expected = true
	elif aid in ["hanging_industrial_lamp","potted_plant_01","potted_plant_02","wheelchair_01",
			"desk_lamp_arm_01","vintage_oil_lamp","portable_cassette_player","vintage_radio_transceiver"] :
		slot.fit_scale_to_expected = true
	slot.generate_collision = collide
	slot.position = pos
	slot.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	parent.add_child(slot)
	asset_slots.append(slot)
	return slot


var _order: AssetSlot


func _build_ten_clues_and_anomalies() -> void:
	var clues_root := Node3D.new()
	clues_root.name = "CluesAndAnomalies"
	_world_root.add_child(clues_root)

	# 1. Evac Order (Intake console)
	var seal := _add_clue_trigger(clues_root, "clue_k2_evac_order", Vector3(1.02, 0.85, 0.92), Vector3(0.35, 0.14, 0.35), true, "clue")

	var rest := _order.transform
	seal.handling.connect(func(amount: float) -> void:
		var pull := smoothstep(0.,1.,amount)
		_order.position = rest.origin + Vector3(-.075,.14,.05)*pull
		_order.basis = Basis(Vector3.RIGHT,-.44*pull)*rest.basis
	)
	# 2. Quarantine Line (Intake corridor UV threshold)
	_add_clue_trigger(clues_root, "clue_k2_quarantine_line", Vector3(-0.75, 0.08, -0.80), Vector3(0.55, 0.24, 1.10), false, "clue")
	var uv_salt := UVRevealSurface.new()
	uv_salt.name = "UV_K2Quarantine"
	uv_salt.clue_id = "clue_k2_quarantine_line"
	uv_salt.pattern_kind = "ash"
	uv_salt.trace_id = "barrier"
	uv_salt.surface_size = preload("res://scripts/world/salt_trace.gd").SIZE
	var spill := Node3D.new()
	spill.name = "AshBarrier"
	spill.rotation.y = PI*.5
	spill.position = Vector3(-.75,.001,-.8)
	clues_root.add_child(spill)
	preload("res://scripts/world/salt_trace.gd").scatter(spill,true)
	uv_salt.glow_color = Color(0.55, 0.82, 1.0, 0.95)
	uv_salt.position = Vector3(-0.75, 0.015, -0.80)
	uv_salt.rotation_degrees = Vector3(-90.0, 90.0, 0.0)
	clues_root.add_child(uv_salt)

	# 3. Melted Clock (Observation Room 4)
	_add_clue_trigger(clues_root, "clue_k2_melted_clock", Vector3(5.35, 0.72, 1.25), Vector3(0.30, 0.28, 0.30), true, "clue")

	# 4. Observation Mirror (UV warning + PhotoOnly silhouette)
	_add_clue_trigger(clues_root, "clue_k2_obs_mirror", Vector3(3.75, 1.55, 2.02), Vector3(0.66, 0.85, 0.25), false, "clue")
	var uv_mirror := UVRevealSurface.new()
	uv_mirror.name = "UV_K2Mirror"
	uv_mirror.clue_id = "clue_k2_obs_mirror"
	uv_mirror.pattern_kind = "ward_warning"
	uv_mirror.surface_size = Vector2(0.54, 0.32)
	uv_mirror.position = Vector3(3.75, 1.55, 2.11)
	uv_mirror.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	clues_root.add_child(uv_mirror)

	var sil_obs := PhotoAnomalySilhouette.new()
	sil_obs.name = "PhotoOnly_K2ObsSilhouette"
	sil_obs.clue_id = "clue_k2_obs_mirror"
	sil_obs.position = Vector3(3.75, 1.15, 1.85)
	clues_root.add_child(sil_obs)

	# 5. Dr. Alkan's Notes (Office desk — 3D inspect)
	_add_clue_trigger(clues_root, "clue_k2_doctor_notes", Vector3(-0.35, 0.82, -4.68), Vector3(0.32, 0.16, 0.34), true, "clue")

	# 6. 1978 Ward 4 Broadcast (Office desk — Analog Radio Tuner!)
	_add_clue_trigger(clues_root, "clue_k2_ward_broadcast", Vector3(0.15, 0.88, -4.95), Vector3(0.48, 0.32, 0.36), false, "radio")

	# 7. Interactive Office Commode Drawer (`drawer_desk`) + gated `clue_k2_inventory_ledger`!
	preload("res://scripts/world/drawer_rails.gd").install(_office_cabinet,
		["drawer_desk","drawer_centre","drawer_base"],interactables,0,_mount_ledger)

	# 8. Fire Report & 9. Salvage Manifest (Archive Storage table)
	_archive_file(clues_root,"clue_k2_fire_report",3.92,-.08,preload("res://assets/original/ward_fire.png"))
	_archive_file(clues_root,"clue_k2_salvage_manifest",4.58,.10,preload("res://assets/original/ward_sale.png"))

	# 10. Hydrotherapy Scorch Alcove (EMF 5 + UV sigil + PhotoOnly silhouette!)
	_add_clue_trigger(clues_root, "clue_k2_ritual_altar", Vector3(-3.35, 0.88, -0.65), Vector3(0.55, 0.45, 0.55), true, "clue")

	var emf_altar := EMFSource.new()
	emf_altar.name = "EMF_K2RitualAltar"
	emf_altar.clue_id = "clue_k2_ritual_altar"
	emf_altar.max_level = 5
	emf_altar.peak_radius_m = 1.5
	emf_altar.detect_radius_m = 4.6
	emf_altar.position = Vector3(-3.35, 0.85, -0.65)
	clues_root.add_child(emf_altar)

	var uv_sigil := UVRevealSurface.new()
	uv_sigil.name = "UV_K2RitualSigil"
	uv_sigil.clue_id = "clue_k2_ritual_altar"
	uv_sigil.pattern_kind = "ritual_sigil"
	uv_sigil.surface_size = Vector2(0.58, 0.42)
	uv_sigil.position = Vector3(-3.35, 0.73, -0.65)
	uv_sigil.rotation_degrees = Vector3(-90.0, 90.0, 0.0)
	clues_root.add_child(uv_sigil)

	var sil_altar := PhotoAnomalySilhouette.new()
	sil_altar.name = "PhotoOnly_K2AltarSilhouette"
	sil_altar.clue_id = "clue_k2_ritual_altar"
	sil_altar.position = Vector3(-3.10, 1.15, -0.65)
	clues_root.add_child(sil_altar)


func _archive_file(parent: Node3D, id: String, x: float, yaw: float, print_texture: Texture2D) -> void:
	var file := _add_clue_trigger(parent,id,Vector3(x,.79,-3.585),Vector3(.245,.06,.315),false,"clue")
	file.rotation.y = yaw
	var jacket := ShaderMaterial.new()
	jacket.shader = preload("res://shaders/karasu_file.gdshader")
	jacket.set_shader_parameter("cover",print_texture)
	var surface := QuadMesh.new()
	surface.size = Vector2(.228,.304)
	surface.subdivide_width = 36
	surface.subdivide_depth = 18
	surface.material = jacket
	var cover := MeshInstance3D.new()
	cover.mesh = surface
	cover.rotation.x = -PI*.5
	cover.position.y = -.027
	file.add_child(cover)


func _add_clue_trigger(parent: Node3D, clue_id: String, pos: Vector3, sz: Vector3, is_3d_inspect: bool, kind_name: String) -> Interactable:
	var inter := Interactable.new()
	inter.name = "Clue_%s" % clue_id
	inter.kind = kind_name
	inter.target_id = clue_id
	inter.inspect_3d = is_3d_inspect
	inter.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	inter.add_child(cs)
	parent.add_child(inter)
	interactables[clue_id] = inter
	return inter


func _build_lighting_shadow_budgeted() -> void:
	var lights := Node3D.new()
	lights.name = "Lighting"
	_world_root.add_child(lights)

	# 2 cold moonlight spots + 1 main interior shadow light = 3 world shadow lights (+ 1 flashlight = 4 max!).
	_add_spot(lights, "Moon_Obs_E", Vector3(6.65, 2.30, 0.0), Vector3(3.4, 0.6, 0.0), true)
	_add_spot(lights, "Moon_Office_N", Vector3(0.0, 2.30, -6.85), Vector3(-0.3, 0.7, -4.4), true)

	_add_lamp(lights, "Lamp_Intake", Vector3(0.0, 2.75, 0.0), 1.15, 6.0, false, Color("#d4e4d8"))
	_add_lamp(lights, "Lamp_Obs", Vector3(3.75, 2.75, 0.0), 1.30, 7.0, true, Color("#dce8df"))
	_add_lamp(lights, "Lamp_Office", Vector3(0.0, 2.75, -4.25), 1.25, 6.5, false, Color("#ffbe76"))
	_add_lamp(lights, "Lamp_Archive", Vector3(4.25, 2.75, -4.25), 1.10, 6.0, false, Color("#ffbe76"))
	_add_lamp(lights, "Lamp_Hydro", Vector3(-2.75, 2.75, -0.65), 1.15, 5.5, false, Color("#c8e2e6"))


func _add_spot(parent: Node3D, l_name: String, pos: Vector3, target: Vector3, shadows: bool) -> void:
	var s := SpotLight3D.new()
	s.name = l_name
	s.position = pos
	s.light_color = Color("#7fb3ff")
	s.light_energy = 2.3
	s.spot_range = 11.0
	s.spot_angle = 44.0
	s.shadow_enabled = shadows
	s.shadow_bias = 0.03
	parent.add_child(s)
	s.look_at(target, Vector3.UP)


func _add_lamp(parent: Node3D, l_name: String, pos: Vector3, energy: float, rng: float, shadows: bool, col: Color) -> void:
	var l := OmniLight3D.new()
	l.name = l_name
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.55
	l.shadow_enabled = shadows
	l.set_meta("base_energy", energy)
	parent.add_child(l)
	_powered_lights.append(l)


func _build_hydro_reverb_and_audio() -> void:
	var ar := Node3D.new()
	ar.name = "AcousticsAndAudio"
	_world_root.add_child(ar)

	var hydro_zone := Area3D.new()
	hydro_zone.name = "ReverbZone_Hydrotherapy"
	hydro_zone.position = Vector3(-2.75, 1.5, -0.65)
	hydro_zone.collision_layer = 8
	hydro_zone.collision_mask = 4
	hydro_zone.audio_bus_override = true
	hydro_zone.audio_bus_name = &"Room_Bath"
	var zcs := CollisionShape3D.new()
	var zbs := BoxShape3D.new()
	zbs.size = Vector3(2.4, 3.0, 3.1)
	zcs.shape = zbs
	hydro_zone.add_child(zcs)
	ar.add_child(hydro_zone)

	_add_occ(ar, "sfx_bath_drip", &"Room_Bath", Vector3(-3.35, 0.95, -0.65), true)
	_add_occ(ar, "sfx_bath_whisper", &"Room_Bath", Vector3(-3.35, 1.45, -0.65), false)
	_add_occ(ar, "sfx_radio_1047", &"Room_Dry", Vector3(0.15, 0.92, -4.95), false)
	_add_occ(ar, "sfx_tv_static", &"Room_Dry", Vector3(2.35, 1.05, 1.65), false)
	_add_occ(ar, "sfx_door_slam", &"Room_Dry", Vector3(1.5, 1.15, 0.0), false)
	_add_occ(ar, "sfx_breaker_switch", &"Room_Dry", Vector3(-1.38, 1.52, 1.05), false)


func _add_occ(parent: Node3D, aid: String, bus_name: StringName, pos: Vector3, auto: bool) -> void:
	var p := OccludedAudioPlayer3D.new()
	p.name = "OccAudio_%s" % aid
	p.audio_id = aid
	p.base_bus = bus_name
	p.autoplay_if_available = auto
	p.position = pos
	parent.add_child(p)
	occluded_players[aid] = p


func _on_power_changed(power_on: bool) -> void:
	for l in _powered_lights:
		l.visible = power_on
		l.light_energy = float(l.get_meta("base_energy", 1.15))
	if _breaker_led_mat != null:
		var col := Color(0.18, 0.92, 0.35) if power_on else Color(0.95, 0.15, 0.12)
		_breaker_led_mat.albedo_color = col
		_breaker_led_mat.emission = col


func _mount_ledger(rail: Node3D, drawer: Interactable, bounds: AABB) -> void:
	var socket := Marker3D.new()
	socket.name = "CarbonCopy"
	socket.position = Vector3(0,bounds.position.y+bounds.size.y*.18,bounds.end.z-bounds.size.z*.36)
	rail.add_child(socket)
	var cover := MeshInstance3D.new()
	var page := QuadMesh.new()
	page.size = Vector2(.242,.179)
	page.subdivide_width = 18
	page.subdivide_depth = 16
	var paper := ShaderMaterial.new()
	paper.shader = preload("res://shaders/karasu_file.gdshader")
	paper.set_shader_parameter("cover",preload("res://assets/original/ward_carbon.png"))
	page.material = paper
	cover.mesh = page
	cover.rotation.x = -PI*.5
	socket.add_child(cover)
	var target := _add_clue_trigger(socket,"clue_k2_inventory_ledger",Vector3.UP*.009,Vector3(.245,.022,.18),false,"clue")
	target.collision_layer = 0
	var rails := preload("res://scripts/world/drawer_rails.gd")
	drawer.travel_changed.connect(rails.gate.bind(target))
	rails.gate(drawer.travel,target)


func _on_tension_event(event_name: String) -> void:
	match event_name:
		"lamp_flicker":
			_flicker_timer = 2.4
		"tv_static_4s":
			_tv_static_timer = 4.0
			if occluded_players.has("sfx_tv_static"):
				(occluded_players["sfx_tv_static"] as OccludedAudioPlayer3D).play_safe()
		"bath_whisper":
			if occluded_players.has("sfx_bath_whisper"):
				(occluded_players["sfx_bath_whisper"] as OccludedAudioPlayer3D).play_safe()
		"door_slam":
			if has_node("/root/GameSession"):
				get_node("/root/GameSession").dispatch({"type": "set_door_open", "door_id": "door_hydro", "open": false})


func _on_surge_started() -> void:
	_flicker_timer = 0.0
	_on_power_changed(false)
	_tv_static_timer = 4.0


func play_radio_tape_audio() -> void:
	if occluded_players.has("sfx_radio_1047"):
		(occluded_players["sfx_radio_1047"] as OccludedAudioPlayer3D).play_safe()


func get_room_id_at(pos: Vector3) -> String:
	if pos.z < -2.25:
		return "archive_storage" if pos.x >= 2.25 else "physician_office"
	if pos.x < -1.5:
		return "hydrotherapy"
	return "observation_ward" if pos.x >= 1.5 else "intake_corridor"


func get_ambient_temperature_c(pos: Vector3) -> float:
	var base_temp := 13.5 # Colder abandoned basement sanatorium!
	var altar_pos := Vector3(-3.35, 0.85, -0.65)
	var d := pos.distance_to(altar_pos)
	if d < 4.5:
		var t := clampf(1.0 - (d / 4.5), 0.0, 1.0)
		base_temp -= t * t * 16.5 # Drops to -3.0 C at Hydrotherapy scorch alcove!
	return base_temp


func get_shadow_casting_world_light_count() -> int:
	var count := 0
	var stack: Array[Node] = [_world_root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is Light3D and (cur as Light3D).shadow_enabled:
			count += 1
		for ch in cur.get_children():
			stack.append(ch)
	return count


func get_blueprint_rooms() -> Array[Dictionary]:
	var rooms: Array[Dictionary] = []
	for id in ZONES:
		rooms.append({"id":id,"rect":ZONES[id]})
	return rooms
