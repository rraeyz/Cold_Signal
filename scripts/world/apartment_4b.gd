class_name Apartment4B
extends Node3D

## Pilot Case 1 — "Apartment 4B (03:14)" 5-Room 3D World Builder.
##
## Strict Photorealism Rules:
## - ZERO box/cylinder/sphere furniture! Every prop & furniture item is an `AssetSlot`
##   bound to a verified Poly Haven 1K glTF/FBX model from `data/asset_manifest.json`.
## - Architectural shell ONLY (walls, floors, ceilings, baseboards, door casings,
##   hinged doors, window frames/glass, breaker box, mirror glass, bathroom sink counter),
##   all textured via `PBRMaterialLoader` using Poly Haven 1K Diffuse/nor_gl/ARM maps.
## - 1 box-projected ReflectionProbe per room (5 total), AmbientCG Leaking* Decals,
##   rain_window + uv_reveal shaders, Room_Bath Reverb Area3D, Raycast Audio Occlusion,
##   shadow-budgeted lighting (max 3 world shadow lights + 1 player flashlight = 4),
##   and unbaked VoxelGI / LightmapGI skeletons for Phase 2 local RTX bake.

const CEILING_H := 2.8
const WALL_T := 0.16
const DOOR_W := 0.96
const DOOR_H := 2.15
const BASEBOARD_H := 0.11
const BASEBOARD_T := 0.025

var _powered_lights: Array[Light3D] = []
var _breaker_led_mat: StandardMaterial3D = null
var _tv_screen_mat: ShaderMaterial = null
var _tv_static_timer: float = 0.0
var _circuit := preload("res://scripts/world/lighting_controller.gd").new()

var interactables: Dictionary = {}        # target_id -> Interactable
var asset_slots: Array[AssetSlot] = []
var reflection_probes: Array[ReflectionProbe] = []
var decals: Array[Decal] = []
var occluded_players: Dictionary = {}     # audio_id -> OccludedAudioPlayer3D
var ambient_players: Array[AudioStreamPlayer] = []
var animator: WorldAnimator = null
var live_mirror: LiveMirror = null
var storm: StormLightning = null

const CANDLE_BASE := Vector3(4.55, 0.0, -3.45)
var _commode: AssetSlot

@onready var _world_root: Node3D = Node3D.new()


func _ready() -> void:
	_world_root.name = "GeneratedApartment"
	add_child(_world_root)

	animator = WorldAnimator.new()
	animator.name = "WorldAnimator"
	_world_root.add_child(animator)

	storm = StormLightning.new()
	storm.name = "StormLightning"
	_world_root.add_child(storm)

	_setup_environment_and_gi()
	_build_five_rooms_architecture()
	_build_doors_and_casings()
	_build_rain_windows()
	_build_breaker_box()
	_build_reflection_probes()
	_build_ambientcg_decals()
	_build_furniture_and_props_asset_slots()
	_build_ten_clues_and_anomalies()
	_build_lighting_shadow_budgeted()
	_build_bathroom_reverb_zone_and_audio()
	WorldOptHelper.ensure_shadow_manager(_world_root, 3).priority_at = _shadow_priority

	var atmo := AtmosphereFX.new()
	atmo.cold_spot_pos = CANDLE_BASE + Vector3(0.00, 0.55, 0.00)
	atmo.center_pos = Vector3(1.5, 1.4, -1.8)
	_world_root.add_child(atmo)
	AtmosphereFX.add_uv_footprint_trail(_world_root, [
		Vector3(-0.35, 0.015, 0.65),
		Vector3(-0.85, 0.015, 0.05),
		Vector3(-1.55, 0.015, -0.45),
		Vector3(-2.35, 0.015, -0.75),
	], "clue_salt_line")

	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		gs.ensure_active_case()
		gs.power_changed.connect(_on_power_changed)
		gs.tension_event.connect(_on_tension_event)
		gs.surge_started.connect(_on_surge_started)
		_init_power(gs.case_state.power_on)
	else:
		_init_power(false)


func _process(delta: float) -> void:
	if _tv_static_timer > 0.0:
		_tv_static_timer = maxf(0.0, _tv_static_timer - delta)
		if _tv_screen_mat != null:
			var pwr := clampf(_tv_static_timer / 0.6, 0.0, 1.0) if _tv_static_timer > 0.0 else 0.0
			_tv_screen_mat.set_shader_parameter("static_power", pwr)

	var session := get_node_or_null("/root/GameSession")
	_circuit.advance(delta, session != null and session.settings.get("steady_lights", false))



# ==============================================================================
# 1. ENVIRONMENT, NIGHT HDRI, VOLUMETRIC FOG, VOXELGI & LIGHTMAPGI SKELETON
# ==============================================================================

func _setup_environment_and_gi() -> void:
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()

	# Night HDRI sky (loads Poly Haven 1K .hdr if fetched; dark night sky fallback otherwise).
	var sky := Sky.new()
	var hdri_path := "res://assets/hdri/cobblestone_street_night_1k.hdr"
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
		psky.energy_multiplier = 0.35
		sky.sky_material = psky
	else:
		var proc := ProceduralSkyMaterial.new()
		proc.sky_top_color = Color(0.015, 0.024, 0.045)
		proc.sky_horizon_color = Color(0.035, 0.052, 0.085)
		proc.ground_bottom_color = Color(0.01, 0.012, 0.018)
		proc.ground_horizon_color = Color(0.025, 0.035, 0.055)
		sky.sky_material = proc

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.16
	env.ambient_light_sky_contribution = 0.65

	# AgX Tonemapping + SSAO + SSIL + SSR + Volumetric Fog.
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_radius = 0.85
	env.ssao_intensity = 1.65
	env.ssao_ao_channel_affect = 0.65
	env.ssao_light_affect = 0.35
	env.ssil_radius = 3.5
	env.ssil_intensity = 0.85
	env.ssr_max_steps = 48
	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_bloom = 0.12

	env.volumetric_fog_density = 0.018
	env.volumetric_fog_anisotropy = 0.7
	env.volumetric_fog_albedo = Color(0.55, 0.68, 0.85)
	env.volumetric_fog_length = 22.0
	env.volumetric_fog_gi_inject = 0.8

	we.environment = env
	_world_root.add_child(we)

	# Unbaked GI skeletons properly bounded for Phase 2 local RTX 4050 bake.
	var voxel_gi := VoxelGI.new()
	voxel_gi.name = "VoxelGI_Phase2Bake"
	voxel_gi.position = Vector3(1.25, 1.4, -2.0)
	voxel_gi.size = Vector3(11.0, 3.6, 9.5)
	voxel_gi.subdiv = VoxelGI.SUBDIV_128
	_world_root.add_child(voxel_gi)

	var lightmap_gi := LightmapGI.new()
	lightmap_gi.name = "LightmapGI_Phase2Bake"
	lightmap_gi.quality = LightmapGI.BAKE_QUALITY_HIGH
	lightmap_gi.bounces = 3
	lightmap_gi.interior = true
	_world_root.add_child(lightmap_gi)


# ==============================================================================
# 2. FIVE ROOMS ARCHITECTURAL SHELL + BASEBOARDS
# ==============================================================================

func _build_five_rooms_architecture() -> void:
	var arch := Node3D.new()
	arch.name = "Architecture"
	_world_root.add_child(arch)

	var mat_hall_wall := PBRMaterialLoader.get_pbr_material("cracked_concrete_wall", Vector2(0.55, 0.55), Color(0.24, 0.24, 0.25), 0.85, true, Color("#c1cbbd"), 0.6, true)
	var mat_hall_floor := PBRMaterialLoader.get_pbr_material("dirty_carpet", Vector2(2.5, 2.5), Color(0.22, 0.18, 0.16))
	var mat_living_wall := PBRMaterialLoader.get_pbr_material("decrepit_wallpaper", Vector2(0.72, 0.72), Color(0.29, 0.27, 0.24), 0.85, true, Color("#dfc99b"), 0.6, true)
	var mat_living_floor := PBRMaterialLoader.get_pbr_material("herringbone_parquet", Vector2(0.52, 0.52), Color(0.25, 0.19, 0.14), 0.85, true, Color("#d5b795"), 0.6, true)
	var mat_study_wall := PBRMaterialLoader.get_pbr_material("blue_plaster_weathered", Vector2(0.52, 0.52), Color(0.20, 0.25, 0.30), 0.85, true, Color("#b5d6cc"), 0.6, true)
	var mat_study_floor := PBRMaterialLoader.get_pbr_material("old_wood_floor", Vector2(0.52, 0.52), Color(0.24, 0.18, 0.13), 0.85, true, Color("#d4b78f"), 0.6, true)
	var mat_bed_floor := PBRMaterialLoader.get_pbr_material("wood_floor_worn", Vector2(3.0, 3.0), Color(0.22, 0.17, 0.13))
	var mat_bath_wall := PBRMaterialLoader.get_pbr_material("dirty_tiles", Vector2(0.68, 0.68), Color(0.32, 0.35, 0.36), 0.45, true, Color("#c7d7df"), 0.6, true)
	var mat_bath_floor := PBRMaterialLoader.get_pbr_material("blue_floor_tiles_01", Vector2(2.2, 2.2), Color(0.24, 0.30, 0.34), 0.42)
	var mat_ceiling := PBRMaterialLoader.get_pbr_material("dirty_concrete", Vector2(2.5, 2.5), Color(0.26, 0.26, 0.27))
	var mat_trim := PBRMaterialLoader.get_pbr_material("wood_floor_worn", Vector2(0.85, 0.85), Color(0.16, 0.12, 0.09), 0.72, true, Color("#b7997a"), 0.6, true)

	# Floors & Ceilings for all 5 rooms:
	# Hallway: x[-1.25, 1.25], z[-2.25, 2.25] (2.5 x 4.5m)
	_add_slab(arch, "Floor_Hallway", Vector3(0.0, -0.05, 0.0), Vector3(2.5, 0.1, 4.5), mat_hall_floor)
	_add_slab(arch, "Ceiling_Hallway", Vector3(0.0, CEILING_H + 0.05, 0.0), Vector3(2.5, 0.1, 4.5), mat_ceiling)

	# Living Room: x[1.25, 6.25], z[-2.25, 2.25] (5.0 x 4.5m)
	_add_slab(arch, "Floor_Living", Vector3(3.75, -0.05, 0.0), Vector3(5.0, 0.1, 4.5), mat_living_floor)
	_add_slab(arch, "Ceiling_Living", Vector3(3.75, CEILING_H + 0.05, 0.0), Vector3(5.0, 0.1, 4.5), mat_ceiling)

	# Study: x[-2.0, 2.0], z[-5.75, -2.25] (4.0 x 3.5m)
	_add_slab(arch, "Floor_Study", Vector3(0.0, -0.05, -4.0), Vector3(4.0, 0.1, 3.5), mat_study_floor)
	_add_slab(arch, "Ceiling_Study", Vector3(0.0, CEILING_H + 0.05, -4.0), Vector3(4.0, 0.1, 3.5), mat_ceiling)

	# Bedroom: x[2.0, 6.0], z[-6.25, -2.25] (4.0 x 4.0m)
	_add_slab(arch, "Floor_Bedroom", Vector3(4.0, -0.05, -4.25), Vector3(4.0, 0.1, 4.0), mat_bed_floor)
	_add_slab(arch, "Ceiling_Bedroom", Vector3(4.0, CEILING_H + 0.05, -4.25), Vector3(4.0, 0.1, 4.0), mat_ceiling)

	# Bathroom: x[-3.75, -1.25], z[-2.25, 0.75] (2.5 x 3.0m)
	_add_slab(arch, "Floor_Bathroom", Vector3(-2.5, -0.05, -0.75), Vector3(2.5, 0.1, 3.0), mat_bath_floor)
	_add_slab(arch, "Ceiling_Bathroom", Vector3(-2.5, CEILING_H + 0.05, -0.75), Vector3(2.5, 0.1, 3.0), mat_ceiling)

	# --- EXTERIOR & INTERIOR WALLS (with doorway/window cutouts & baseboards) ---
	# South Hallway wall (z = 2.25, x[-1.25, 1.25]) with walkable Front Entry Door `door_entry_4b` at x = 0.0!
	_add_wall_x_with_door(arch, "Wall_Hall_S", 2.25, -1.25, 1.25, 0.0, mat_hall_wall, mat_trim)
	# South Living Room exterior wall (z = 2.25, x[1.25, 6.25]).
	_add_wall_x(arch, "Wall_Living_S", 1.25, 6.25, 2.25, mat_living_wall, mat_trim)

	# --- 4TH-FLOOR APARTMENT BUILDING ENTRY LANDING (Player starts OUTSIDE Apartment 4B!) ---
	# Landing footprint: x[-2.0, 2.0], z[2.25, 5.25] (4.0 x 3.0m weathered stairwell landing)
	var mat_landing_floor := PBRMaterialLoader.get_pbr_material("dirty_concrete", Vector2(2.4, 2.0), Color(0.24, 0.25, 0.27), 0.88)
	var mat_landing_wall := PBRMaterialLoader.get_pbr_material("cracked_concrete_wall", Vector2(0.48, 0.48), Color(0.32, 0.34, 0.36), 0.90, true, Color("#e5ddc8"))
	_add_slab(arch, "Floor_Landing", Vector3(0.0, -0.05, 3.75), Vector3(4.0, 0.1, 3.0), mat_landing_floor)
	_add_slab(arch, "Ceiling_Landing", Vector3(0.0, CEILING_H + 0.05, 3.75), Vector3(4.0, 0.1, 3.0), mat_ceiling)
	_add_wall_x(arch, "Wall_Landing_NW", -2.0, -1.25, 2.25, mat_landing_wall, mat_trim)
	_add_wall_x(arch, "Wall_Landing_NE", 1.25, 2.0, 2.25, mat_landing_wall, mat_trim)
	_add_wall_x(arch, "Wall_Landing_S", -2.0, 2.0, 5.25, mat_landing_wall, mat_trim)
	_add_wall_z_with_window(arch, "Wall_Landing_W", -2.0, 2.25, 5.25, 3.15, 4.35, 1.0, 2.25, mat_landing_wall, mat_trim)
	_add_wall_z(arch, "Wall_Landing_E", 2.0, 2.25, 5.25, mat_landing_wall, mat_trim)
	# Stairwell iron safety guardrail along East landing alcove (visual depth)
	var rail_mat := PBRMaterialLoader.get_pbr_material("blue_metal_plate", Vector2(1.5, 1.0), Color(0.14, 0.16, 0.19), 0.55)
	_add_trim_box(arch, Vector3(1.52, 0.96, 4.35), Vector3(0.05, 0.05, 1.45), rail_mat)
	for rz in [3.68, 4.12, 4.56, 5.02]:
		_add_trim_box(arch, Vector3(1.52, 0.48, rz), Vector3(0.04, 0.96, 0.04), rail_mat)
	# Overhead concrete lintel beam & crime-scene yellow police tape across Door 4B threshold!
	_add_trim_box(arch, Vector3(0.0, 2.68, 3.65), Vector3(3.9, 0.18, 0.20), mat_landing_wall)
	var tape_pivot := Node3D.new()
	tape_pivot.name = "PoliceTapePivot"
	tape_pivot.position = Vector3(0.0, 1.28, 2.38)
	arch.add_child(tape_pivot)
	var tape_mi := MeshInstance3D.new()
	var tape_bm := BoxMesh.new()
	tape_bm.size = Vector3(1.12, 0.065, 0.008)
	tape_mi.mesh = tape_bm
	tape_mi.rotation_degrees = Vector3(0.0, 0.0, -5.5)
	var tape_mat := StandardMaterial3D.new()
	tape_mat.albedo_color = Color(0.96, 0.78, 0.08)
	tape_mat.roughness = 0.55
	tape_mi.material_override = tape_mat
	tape_pivot.add_child(tape_mi)
	var tape_lbl := Label3D.new()
	tape_lbl.text = "POLICE LINE — DO NOT CROSS — 4B"
	tape_lbl.pixel_size = 0.0022
	tape_lbl.modulate = Color(0.06, 0.06, 0.06)
	tape_lbl.position = Vector3(0.0, 0.0, 0.006)
	tape_lbl.rotation_degrees = Vector3(0.0, 0.0, -5.5)
	tape_pivot.add_child(tape_lbl)
	if animator != null:
		animator.register_draft_sway(tape_pivot, 1.8)

	# Weathered welcome doormat outside Door 4B & apartment directory board on West landing wall
	var mat_doormat := PBRMaterialLoader.get_pbr_material("dirty_carpet", Vector2(1.2, 0.8), Color(0.22, 0.16, 0.12), 0.96)
	_add_trim_box(arch, Vector3(0.0, 0.012, 2.72), Vector3(0.84, 0.02, 0.48), mat_doormat)
	var board_frame := MeshInstance3D.new()
	var bfbm := BoxMesh.new()
	bfbm.size = Vector3(0.56, 0.44, 0.04)
	board_frame.mesh = bfbm
	board_frame.position = Vector3(1.12, 1.56, 2.34)
	board_frame.material_override = mat_trim
	arch.add_child(board_frame)
	var dir_lbl := Label3D.new()
	dir_lbl.text = "KARASU APT. — 4. KAT\n4A: BOŞ / VACANT\n4B: M. KAYA"
	dir_lbl.font_size = 24
	dir_lbl.pixel_size = 0.0022
	dir_lbl.modulate = Color(0.92, 0.88, 0.76)
	dir_lbl.position = Vector3(1.12, 1.56, 2.365)
	arch.add_child(dir_lbl)

	# East Living Room exterior wall (x = 6.25, z[-2.25, 2.25]) with window opening z[-0.7, 0.7].
	_add_wall_z_with_window(arch, "Wall_Living_E", 6.25, -2.25, 2.25, -0.75, 0.75, 0.9, 2.25, mat_living_wall, mat_trim)

	# Partition Hallway <-> Living Room (x = 1.25, z[-2.25, 2.25]) with door_living at z = 0.0.
	_add_wall_z_with_door(arch, "Wall_Hall_Living", 1.25, -2.25, 2.25, 0.0, mat_hall_wall, mat_trim)

	# Partition Hallway <-> Bathroom (x = -1.25, z[-2.25, 2.25]) with door_bathroom at z = -1.0.
	_add_wall_z_with_door(arch, "Wall_Hall_Bath", -1.25, -2.25, 2.25, -1.0, mat_hall_wall, mat_trim)

	# Bathroom exterior walls: West (x = -3.75, z[-2.25, 0.75]), South (z = 0.75, x[-3.75, -1.25]), North (z = -2.25, x[-3.75, -1.25]).
	_add_wall_z(arch, "Wall_Bath_W", -3.75, -2.25, 0.75, mat_bath_wall, mat_trim)
	_add_wall_x(arch, "Wall_Bath_S", -3.75, -1.25, 0.75, mat_bath_wall, mat_trim)
	_add_wall_x(arch, "Wall_Bath_N", -3.75, -1.25, -2.25, mat_bath_wall, mat_trim)

	# Partition Hallway <-> Study (z = -2.25, x[-1.25, 1.25]) with door_study at x = 0.0.
	_add_wall_x_with_door(arch, "Wall_Hall_Study", -2.25, -1.25, 1.25, 0.0, mat_hall_wall, mat_trim)
	# Study short south stub x[-2.0, -1.25] and x[1.25, 2.0] at z = -2.25.
	_add_wall_x(arch, "Wall_Study_SW", -2.0, -1.25, -2.25, mat_study_wall, mat_trim)
	_add_wall_x(arch, "Wall_Study_SE", 1.25, 2.0, -2.25, mat_study_wall, mat_trim)

	# Study West exterior wall (x = -2.0, z[-5.75, -2.25]).
	_add_wall_z(arch, "Wall_Study_W", -2.0, -5.75, -2.25, mat_study_wall, mat_trim)
	# Study North exterior wall (z = -5.75, x[-2.0, 2.0]) with window opening x[-0.75, 0.75].
	_add_wall_x_with_window(arch, "Wall_Study_N", -5.75, -2.0, 2.0, -0.75, 0.75, 0.9, 2.25, mat_study_wall, mat_trim)

	# Partition Study <-> Bedroom (x = 2.0, z[-6.25, -2.25]).
	_add_wall_z(arch, "Wall_Study_Bed", 2.0, -6.25, -2.25, mat_study_wall, mat_trim)

	# Partition Living Room <-> Bedroom (z = -2.25, x[2.0, 6.25]) with door_bedroom at x = 3.75.
	_add_wall_x_with_door(arch, "Wall_Living_Bed", -2.25, 2.0, 6.25, 3.75, mat_living_wall, mat_trim)

	# Bedroom East exterior wall (x = 6.0, z[-6.25, -2.25]) & North exterior wall (z = -6.25, x[2.0, 6.0]) with window.
	_add_wall_z(arch, "Wall_Bed_E", 6.0, -6.25, -2.25, mat_study_wall, mat_trim)
	_add_wall_x_with_window(arch, "Wall_Bed_N", -6.25, 2.0, 6.0, 3.25, 4.75, 0.9, 2.25, mat_study_wall, mat_trim)

	# Architectural bathroom sink counter & vanity backsplash (structural tiled counter, not furniture).
	_add_slab(arch, "Bath_SinkCounter", Vector3(-3.35, 0.42, -0.75), Vector3(0.56, 0.84, 1.15), mat_bath_wall)
	# REAL Live Planar Reflection Mirror mounted flush inside ornate_mirror_01 on West bathroom wall!
	live_mirror = LiveMirror.new()
	live_mirror.name = "BathroomMirrorGlass"
	live_mirror.mirror_size = Vector2(0.42, 0.62)
	live_mirror.position = Vector3(-3.595, 1.38, -0.75)
	live_mirror.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	arch.add_child(live_mirror)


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
	# Baseboards on both sides to break artificial sharp wall-floor seams.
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
	var d0 := door_cx - DOOR_W * 0.5
	var d1 := door_cx + DOOR_W * 0.5
	_add_wall_x(parent, "%s_L" % node_name, x0, d0, z, mat_wall, mat_trim)
	_add_wall_x(parent, "%s_R" % node_name, d1, x1, z, mat_wall, mat_trim)
	var header_h := CEILING_H - DOOR_H
	_add_slab(parent, "%s_Header" % node_name, Vector3(door_cx, DOOR_H + header_h * 0.5, z), Vector3(DOOR_W, header_h, WALL_T), mat_wall)


func _add_wall_z_with_door(parent: Node3D, node_name: String, x: float, z0: float, z1: float, door_cz: float, mat_wall: Material, mat_trim: Material) -> void:
	var d0 := door_cz - DOOR_W * 0.5
	var d1 := door_cz + DOOR_W * 0.5
	_add_wall_z(parent, "%s_L" % node_name, x, z0, d0, mat_wall, mat_trim)
	_add_wall_z(parent, "%s_R" % node_name, x, d1, z1, mat_wall, mat_trim)
	var header_h := CEILING_H - DOOR_H
	_add_slab(parent, "%s_Header" % node_name, Vector3(x, DOOR_H + header_h * 0.5, door_cz), Vector3(WALL_T, header_h, DOOR_W), mat_wall)


func _add_wall_x_with_window(parent: Node3D, node_name: String, z: float, x0: float, x1: float, wx0: float, wx1: float, wy0: float, wy1: float, mat_wall: Material, mat_trim: Material) -> void:
	_add_wall_x(parent, "%s_L" % node_name, x0, wx0, z, mat_wall, mat_trim)
	_add_wall_x(parent, "%s_R" % node_name, wx1, x1, z, mat_wall, mat_trim)
	var w_len := wx1 - wx0
	var w_cx := (wx0 + wx1) * 0.5
	_add_slab(parent, "%s_SillWall" % node_name, Vector3(w_cx, wy0 * 0.5, z), Vector3(w_len, wy0, WALL_T), mat_wall)
	_add_slab(parent, "%s_TopWall" % node_name, Vector3(w_cx, wy1 + (CEILING_H - wy1) * 0.5, z), Vector3(w_len, CEILING_H - wy1, WALL_T), mat_wall)
	_add_baseboard(parent, "%s_BB" % node_name, Vector3(w_cx, BASEBOARD_H * 0.5, z + WALL_T * 0.5 + BASEBOARD_T * 0.5), Vector3(w_len, BASEBOARD_H, BASEBOARD_T), mat_trim)


func _add_wall_z_with_window(parent: Node3D, node_name: String, x: float, z0: float, z1: float, wz0: float, wz1: float, wy0: float, wy1: float, mat_wall: Material, mat_trim: Material) -> void:
	_add_wall_z(parent, "%s_L" % node_name, x, z0, wz0, mat_wall, mat_trim)
	_add_wall_z(parent, "%s_R" % node_name, x, wz1, z1, mat_wall, mat_trim)
	var w_len := wz1 - wz0
	var w_cz := (wz0 + wz1) * 0.5
	_add_slab(parent, "%s_SillWall" % node_name, Vector3(x, wy0 * 0.5, w_cz), Vector3(WALL_T, wy0, w_len), mat_wall)
	_add_slab(parent, "%s_TopWall" % node_name, Vector3(x, wy1 + (CEILING_H - wy1) * 0.5, w_cz), Vector3(WALL_T, CEILING_H - wy1, w_len), mat_wall)
	_add_baseboard(parent, "%s_BB" % node_name, Vector3(x - WALL_T * 0.5 - BASEBOARD_T * 0.5, BASEBOARD_H * 0.5, w_cz), Vector3(BASEBOARD_T, BASEBOARD_H, w_len), mat_trim)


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


# ==============================================================================
# 3. HINGED DOORS & DOOR CASINGS (BLOCK LAYER 1 FOR AUDIO OCCLUSION!)
# ==============================================================================

func _build_doors_and_casings() -> void:
	var doors_root := Node3D.new()
	doors_root.name = "Doors"
	_world_root.add_child(doors_root)

	var mat_casing := PBRMaterialLoader.get_pbr_material("wood_floor_worn", Vector2(0.85, 0.85), Color(0.15, 0.11, 0.08), 0.72, true, Color("#a38362"))
	var mat_leaf := PBRMaterialLoader.get_pbr_material("old_wood_floor", Vector2(0.75, 0.55), Color(0.22, 0.16, 0.11), 0.68, true, Color("#ab8058"))

	_create_hinged_door(doors_root, "door_entry_4b", Vector3(0.0, 0.0, 2.25), false, -88.0, mat_casing, mat_leaf)
	if interactables.has("door_entry_4b"):
		var entry_leaf := interactables["door_entry_4b"] as Interactable
		var plaque := MeshInstance3D.new()
		var pbm := BoxMesh.new()
		pbm.size = Vector3(0.18, 0.10, 0.014)
		plaque.mesh = pbm
		plaque.position = Vector3(0.0, 0.66, 0.036)
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.84, 0.68, 0.32)
		pmat.metallic = 0.85
		pmat.roughness = 0.28
		plaque.material_override = pmat
		entry_leaf.add_child(plaque)
		var pl_lbl := Label3D.new()
		pl_lbl.text = "4B"
		pl_lbl.font_size = 52
		pl_lbl.pixel_size = 0.0022
		pl_lbl.modulate = Color(0.10, 0.08, 0.04)
		pl_lbl.position = Vector3(0.0, 0.66, 0.045)
		entry_leaf.add_child(pl_lbl)
	_create_hinged_door(doors_root, "door_living", Vector3(1.25, 0.0, 0.0), true, 88.0, mat_casing, mat_leaf)
	_create_hinged_door(doors_root, "door_bathroom", Vector3(-1.25, 0.0, -1.0), true, -88.0, mat_casing, mat_leaf)
	_create_hinged_door(doors_root, "door_study", Vector3(0.0, 0.0, -2.25), false, 88.0, mat_casing, mat_leaf)
	_create_hinged_door(doors_root, "door_bedroom", Vector3(3.75, 0.0, -2.25), false, 88.0, mat_casing, mat_leaf)


func _create_hinged_door(parent: Node3D, door_id: String, center: Vector3, aligned_z: bool, open_deg: float, mat_casing: Material, mat_leaf: Material) -> void:
	var frame := Node3D.new()
	frame.name = "DoorFrame_%s" % door_id
	frame.position = center
	parent.add_child(frame)

	_add_door_casing_mesh(frame, mat_casing, aligned_z)

	# Hinge pivot at one jamb edge.
	var pivot := Node3D.new()
	pivot.name = "HingePivot"
	var leaf_w := DOOR_W - 0.08
	var leaf_h := DOOR_H - 0.04
	var leaf_t := 0.055
	if aligned_z:
		pivot.position = Vector3(0.0, 0.0, -leaf_w * 0.5)
	else:
		pivot.position = Vector3(-leaf_w * 0.5, 0.0, 0.0)
	frame.add_child(pivot)

	# Door leaf body: Layer 1 (World - blocks player & Raycast Audio Occlusion!) + Layer 2 (Interactables).
	var inter := Interactable.new()
	inter.name = "DoorLeaf_%s" % door_id
	inter.kind = "door"
	inter.target_id = door_id
	inter.open_angle_deg = open_deg
	if aligned_z:
		inter.position = Vector3(0.0, leaf_h * 0.5, leaf_w * 0.5)
	else:
		inter.position = Vector3(leaf_w * 0.5, leaf_h * 0.5, 0.0)
	pivot.add_child(inter)
	# Override layers after adding to tree so door blocks BOTH layer 1 (World/Occlusion) and layer 2 (Interactables).
	inter.collision_layer = 1 | 2
	inter.bind_pivot(pivot)

	var leaf_sz := Vector3(leaf_t, leaf_h, leaf_w) if aligned_z else Vector3(leaf_w, leaf_h, leaf_t)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = leaf_sz
	mi.mesh = bm
	mi.material_override = mat_leaf
	inter.add_child(mi)

	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = leaf_sz
	cs.shape = bs
	inter.add_child(cs)
	inter.guard_motion(cs)
	inter.handle_axis = Vector3.LEFT if aligned_z else Vector3.BACK

	# Realistic metallic brass door handle & keyhole lock plate on BOTH faces of every door!
	var brass_mat := StandardMaterial3D.new()
	brass_mat.albedo_color = Color(0.76, 0.62, 0.30)
	brass_mat.metallic = 0.88
	brass_mat.roughness = 0.28
	for side_s in [-1.0, 1.0]:
		var plate := MeshInstance3D.new()
		var pbm := BoxMesh.new()
		var lever := MeshInstance3D.new()
		var lbm := BoxMesh.new()
		if aligned_z:
			pbm.size = Vector3(0.012, 0.18, 0.045)
			plate.position = Vector3(side_s * (leaf_t * 0.5 + 0.006), -0.06, leaf_w * 0.36)
			lbm.size = Vector3(0.055, 0.022, 0.11)
			lever.position = Vector3(side_s * (leaf_t * 0.5 + 0.032), -0.02, leaf_w * 0.32)
		else:
			pbm.size = Vector3(0.045, 0.18, 0.012)
			plate.position = Vector3(leaf_w * 0.36, -0.06, side_s * (leaf_t * 0.5 + 0.006))
			lbm.size = Vector3(0.11, 0.022, 0.055)
			lever.position = Vector3(leaf_w * 0.32, -0.02, side_s * (leaf_t * 0.5 + 0.032))
		plate.mesh = pbm
		plate.material_override = brass_mat
		inter.add_child(plate)
		lever.mesh = lbm
		lever.material_override = brass_mat
		var spindle := Node3D.new()
		spindle.position = plate.position + Vector3.UP * 0.04
		inter.add_child(spindle)
		lever.position -= spindle.position
		spindle.add_child(lever)
		inter.handles.append(spindle)
		# Inset frame mouldings cast real grazing shadows on both faces.
		var normal := Vector3.RIGHT if aligned_z else Vector3.BACK
		var across := Vector3.BACK if aligned_z else Vector3.RIGHT
		for row in [-1, 1]:
			var center_panel: Vector3 = normal * side_s * (leaf_t * 0.5 + 0.004) + Vector3.UP * row * 0.49
			for edge in [-1, 1]:
				_add_trim_box(inter, center_panel + across * edge * 0.29, across * 0.028 + normal * 0.012 + Vector3.UP * 0.76, mat_casing)
				_add_trim_box(inter, center_panel + Vector3.UP * edge * 0.38, across * 0.608 + normal * 0.012 + Vector3.UP * 0.028, mat_casing)

	interactables[door_id] = inter


func _add_door_casing_mesh(frame: Node3D, mat_casing: Material, aligned_z: bool) -> void:
	var jamb_w := 0.06
	var jamb_d := WALL_T + 0.05
	var half := DOOR_W * 0.5
	for side in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		if aligned_z:
			bm.size = Vector3(jamb_d, DOOR_H, jamb_w)
			mi.position = Vector3(0.0, DOOR_H * 0.5, side * (half - jamb_w * 0.5))
		else:
			bm.size = Vector3(jamb_w, DOOR_H, jamb_d)
			mi.position = Vector3(side * (half - jamb_w * 0.5), DOOR_H * 0.5, 0.0)
		mi.mesh = bm
		mi.material_override = mat_casing
		frame.add_child(mi)

	var top := MeshInstance3D.new()
	var tbm := BoxMesh.new()
	if aligned_z:
		tbm.size = Vector3(jamb_d, 0.07, DOOR_W + 0.06)
	else:
		tbm.size = Vector3(DOOR_W + 0.06, 0.07, jamb_d)
	top.mesh = tbm
	top.position = Vector3(0.0, DOOR_H + 0.02, 0.0)
	top.material_override = mat_casing
	frame.add_child(top)


# ==============================================================================
# 4. RAINY WINDOWS (shaders/rain_window.gdshader)
# ==============================================================================

func _build_rain_windows() -> void:
	var win_root := Node3D.new()
	win_root.name = "RainWindows"
	_world_root.add_child(win_root)

	var rain_shader := load("res://shaders/rain_window.gdshader") as Shader
	var mat_rain := ShaderMaterial.new()
	mat_rain.shader = rain_shader
	var mat_frame := PBRMaterialLoader.get_pbr_material("wood_floor_worn", Vector2(1.0, 1.0), Color(0.14, 0.12, 0.11), 0.75)

	# Living Room East window (x = 6.22, z = 0.0)
	_create_window_unit(win_root, "Window_Living_E", Vector3(6.22, 1.58, 0.0), Vector3(0.0, -90.0, 0.0), Vector2(1.48, 1.32), mat_rain, mat_frame)
	# Study North window (x = 0.0, z = -5.72)
	_create_window_unit(win_root, "Window_Study_N", Vector3(0.0, 1.58, -5.72), Vector3(0.0, 0.0, 0.0), Vector2(1.48, 1.32), mat_rain, mat_frame)
	# Bedroom North window (x = 4.0, z = -6.22)
	_create_window_unit(win_root, "Window_Bed_N", Vector3(4.0, 1.58, -6.22), Vector3(0.0, 0.0, 0.0), Vector2(1.48, 1.32), mat_rain, mat_frame)
	# 4th-Floor Stairwell Landing West rainy window (x = -1.96, z = 3.75)
	_create_window_unit(win_root, "Window_Landing_W", Vector3(-1.96, 1.62, 3.75), Vector3(0.0, 90.0, 0.0), Vector2(1.18, 1.24), mat_rain, mat_frame)


func _create_window_unit(parent: Node3D, win_name: String, pos: Vector3, rot_deg: Vector3, sz: Vector2, mat_rain: Material, mat_frame: Material) -> void:
	var unit := Node3D.new()
	unit.name = win_name
	unit.position = pos
	unit.rotation_degrees = rot_deg
	parent.add_child(unit)

	var pane := MeshInstance3D.new()
	pane.name = "GlassPane"
	var qm := QuadMesh.new()
	qm.size = sz
	pane.mesh = qm
	pane.material_override = mat_rain
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	unit.add_child(pane)

	# Architectural sill & window frame casings.
	var sill := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(sz.x + 0.14, 0.05, 0.24)
	sill.mesh = sbm
	sill.position = Vector3(0.0, -sz.y * 0.5 - 0.02, 0.05)
	sill.material_override = mat_frame
	unit.add_child(sill)

	var mullion := MeshInstance3D.new()
	var mbm := BoxMesh.new()
	mbm.size = Vector3(0.04, sz.y, 0.06)
	mullion.mesh = mbm
	mullion.material_override = mat_frame
	unit.add_child(mullion)


# ==============================================================================
# 5. ELECTRICAL BREAKER BOX (HALLWAY WEST WALL)
# ==============================================================================

func _build_breaker_box() -> void:
	var box_inter := Interactable.new()
	box_inter.name = "BreakerBox"
	box_inter.kind = "breaker"
	box_inter.target_id = "breaker_main"
	box_inter.position = Vector3(-1.14, 1.48, 0.92)
	_world_root.add_child(box_inter)

	var mat_metal := PBRMaterialLoader.get_pbr_material("dirty_concrete", Vector2(1.0, 1.0), Color(0.18, 0.20, 0.22), 0.55)
	var body_mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.10, 0.42, 0.32)
	body_mi.mesh = bm
	body_mi.material_override = mat_metal
	box_inter.add_child(body_mi)

	var led := MeshInstance3D.new()
	var lbm := BoxMesh.new()
	lbm.size = Vector3(0.02, 0.04, 0.04)
	led.mesh = lbm
	led.position = Vector3(0.055, 0.12, 0.08)
	_breaker_led_mat = StandardMaterial3D.new()
	_breaker_led_mat.albedo_color = Color(0.95, 0.15, 0.12)
	_breaker_led_mat.emission_enabled = true
	_breaker_led_mat.emission = Color(0.95, 0.15, 0.12)
	_breaker_led_mat.emission_energy_multiplier = 2.4
	led.material_override = _breaker_led_mat
	box_inter.add_child(led)

	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.16, 0.48, 0.38)
	cs.shape = bs
	box_inter.add_child(cs)

	interactables["breaker_main"] = box_inter


# ==============================================================================
# 6. REFLECTION PROBES (1 BOX-PROJECTED PROBE PER ROOM)
# ==============================================================================

func _build_reflection_probes() -> void:
	var probes_root := Node3D.new()
	probes_root.name = "ReflectionProbes"
	_world_root.add_child(probes_root)

	var defs := [
		{"name": "RP_Hallway", "pos": Vector3(0.0, 1.4, 0.0), "size": Vector3(2.8, 3.0, 4.8)},
		{"name": "RP_Living", "pos": Vector3(3.75, 1.4, 0.0), "size": Vector3(5.3, 3.0, 4.8)},
		{"name": "RP_Study", "pos": Vector3(0.0, 1.4, -4.0), "size": Vector3(4.3, 3.0, 3.8)},
		{"name": "RP_Bedroom", "pos": Vector3(4.0, 1.4, -4.25), "size": Vector3(4.3, 3.0, 4.3)},
		{"name": "RP_Bathroom", "pos": Vector3(-2.5, 1.4, -0.75), "size": Vector3(2.8, 3.0, 3.3)},
	]

	for d in defs:
		var rp := ReflectionProbe.new()
		rp.name = str(d["name"])
		rp.position = d["pos"] as Vector3
		rp.size = d["size"] as Vector3
		rp.box_projection = true
		rp.interior = true
		rp.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
		rp.blend_distance = 0.65
		rp.enable_shadows = false
		probes_root.add_child(rp)
		reflection_probes.append(rp)


# ==============================================================================
# 7. AMBIENTCG MOISTURE & LEAK DECALS (5 VERIFIED DECAL IDS)
# ==============================================================================

func _build_ambientcg_decals() -> void:
	var decals_root := Node3D.new()
	decals_root.name = "MoistureDecals"
	_world_root.add_child(decals_root)

	var placements := [
		{"id": "Leaking006", "pos": Vector3(6.14, 0.62, 0.0), "rot": Vector3(0, 0, 90), "size": Vector3(1.1, 0.35, 1.4)},
		{"id": "Leaking012A", "pos": Vector3(-1.14, 1.85, 1.55), "rot": Vector3(0, 0, -90), "size": Vector3(1.2, 0.35, 1.0)},
		{"id": "Leaking013A", "pos": Vector3(-3.64, 1.35, 0.15), "rot": Vector3(0, 0, -90), "size": Vector3(1.4, 0.35, 1.1)},
		{"id": "Leaking016A", "pos": Vector3(0.45, 2.75, -4.45), "rot": Vector3(180, 0, 0), "size": Vector3(1.3, 0.35, 1.3)},
		{"id": "Leaking019A", "pos": Vector3(3.6, 1.45, 2.14), "rot": Vector3(90, 0, 0), "size": Vector3(1.5, 0.35, 1.3)},
		{"id": "Leaking013A", "pos": Vector3(-2.5, 1.55, -2.14), "rot": Vector3(-90, 0, 0), "size": Vector3(1.1, 0.35, 1.0)},
		{"id": "Leaking006", "pos": Vector3(4.0, 0.62, -6.14), "rot": Vector3(-90, 0, 0), "size": Vector3(1.2, 0.35, 1.2)},
	]

	for i in range(placements.size()):
		var p: Dictionary = placements[i]
		var dec := Decal.new()
		dec.name = "Decal_%s_%d" % [str(p["id"]), i]
		dec.position = p["pos"] as Vector3
		dec.rotation_degrees = p["rot"] as Vector3
		dec.size = p["size"] as Vector3
		dec.modulate = Color(0.85, 0.85, 0.85, 0.78)
		dec.upper_fade = 0.25
		dec.lower_fade = 0.25
		PBRMaterialLoader.apply_ambientcg_decal(dec, str(p["id"]))
		decals_root.add_child(dec)
		decals.append(dec)


# ==============================================================================
# 8. FURNITURE & PROPS VIA ASSETSLOT ONLY (ZERO PROCEDURAL FURNITURE!)
# ==============================================================================

func _build_furniture_and_props_asset_slots() -> void:
	var props_root := Node3D.new()
	props_root.name = "AssetSlots"
	_world_root.add_child(props_root)

	_build_architectural_depth_trim(props_root)

	# --- HALLWAY (Lived-in entryway clutter, wall telephone clock, suitcase, stacked boxes) ---
	_spawn_slot(props_root, "ClassicConsole_01", Vector3(0.91, 0.0, 1.24), -90.0, Vector3(1.10, 0.80, 0.40), true)
	_spawn_slot(props_root, "Shelf_01", Vector3(-0.92, 0.0, -1.85), 90.0, Vector3(0.95, 1.70, 0.38), true)
	_spawn_slot(props_root, "cardboard_box_01", Vector3(-0.78, 0.0, 1.65), 14.0, Vector3(0.48, 0.38, 0.42), true)
	_spawn_slot(props_root, "wooden_crate_01", Vector3(-0.78, 0.38, 1.65), -10.0, Vector3(0.42, 0.32, 0.38), false)
	_spawn_slot(props_root, "metal_toolbox", Vector3(-0.82, 0.0, 0.25), 25.0, Vector3(0.45, 0.24, 0.22), true)
	_spawn_slot(props_root, "vintage_flashlight", Vector3(0.85, 0.80, 1.15), 40.0, Vector3(0.08, 0.08, 0.24), false)
	_spawn_slot(props_root, "vintage_oil_lamp", Vector3(0.88, 0.80, 1.58), 15.0, Vector3(0.16, 0.28, 0.16), false)
	_spawn_slot(props_root, "clipboard", Vector3(0.84, 0.80, 0.92), -12.0, Vector3(0.24, 0.03, 0.32), false)
	_spawn_slot(props_root, "vintage_telephone_wall_clock", Vector3(1.14, 1.45, -1.12), -90.0, Vector3(0.26, 0.42, 0.14), false)
	_spawn_slot(props_root, "hanging_picture_frame_01", Vector3(1.14, 1.58, 1.15), -90.0, Vector3(0.55, 0.72, 0.04), false)
	_spawn_slot(props_root, "hanging_picture_frame_03", Vector3(-1.14, 1.62, -0.10), 90.0, Vector3(0.48, 0.62, 0.04), false)
	_spawn_slot(props_root, "industrial_wall_lamp", Vector3(-1.14, 1.98, 1.25), 90.0, Vector3(0.18, 0.26, 0.22), false)
	_spawn_slot(props_root, "potted_plant_02", Vector3(0.86, 0.0, -1.78), 35.0, Vector3(0.42, 0.65, 0.42), false)
	_spawn_slot(props_root, "modern_ceiling_lamp_01", Vector3(0.0, 2.56, 0.0), 0.0, Vector3(0.38, 0.22, 0.38), false)

	# --- LIVING ROOM (Dense horror apartment: chandelier, pillows, rocking chair, packed bookshelf, vases, bottles) ---
	_spawn_slot(props_root, "Sofa_01", Vector3(3.65, 0.0, 1.55), 180.0, Vector3(2.10, 0.85, 0.95), true)
	_spawn_slot(props_root, "throw_pillows_01", Vector3(3.25, 0.44, 1.48), 165.0, Vector3(0.45, 0.35, 0.24), false)
	_spawn_slot(props_root, "ArmChair_01", Vector3(1.98, 0.0, 1.36), 115.0, Vector3(0.90, 0.90, 0.90), true)
	var rock_slot := _spawn_slot(props_root, "Rockingchair_01", Vector3(5.35, 0.0, -0.55), -125.0, Vector3(0.75, 1.05, 0.85), true)
	if animator != null:
		animator.register_rocking_chair(rock_slot)
	_spawn_slot(props_root, "side_table_01", Vector3(4.92, 0.0, 1.58), 0.0, Vector3(0.55, 0.62, 0.55), true)
	_spawn_slot(props_root, "vintage_oil_lamp", Vector3(4.92, 0.62, 1.58), 20.0, Vector3(0.16, 0.28, 0.16), false)
	var spf2 := _spawn_slot(props_root, "standing_picture_frame_02", Vector3(4.82, 0.62, 1.42), -150.0, Vector3(0.18, 0.24, 0.08), false)
	spf2.scale = Vector3(0.36, 0.36, 0.36)
	_spawn_slot(props_root, "CoffeeTable_01", Vector3(3.65, 0.0, 0.25), 0.0, Vector3(1.15, 0.45, 0.65), true)
	_spawn_slot(props_root, "antique_ceramic_vase_01", Vector3(3.38, 0.45, 0.22), 18.0, Vector3(0.22, 0.34, 0.22), false)
	_spawn_slot(props_root, "wine_bottles_01", Vector3(3.86, 0.45, 0.14), -24.0, Vector3(0.24, 0.30, 0.20), false)
	_spawn_slot(props_root, "binder_notebook", Vector3(3.62, 0.45, 0.36), 14.0, Vector3(0.24, 0.05, 0.30), false)
	var mg_liv := _spawn_slot(props_root, "magnifying_glass_01", Vector3(3.96, 0.47, 0.38), -40.0, Vector3(0.18, 0.04, 0.10), false)
	mg_liv.scale = Vector3(0.26, 0.26, 0.26)
	mg_liv.rotation_degrees.x = 90.0
	_spawn_slot(props_root, "ClassicConsole_01", Vector3(4.95, 0.0, -1.78), 0.0, Vector3(1.10, 0.80, 0.40), true)
	_spawn_slot(props_root, "Television_01", Vector3(4.95, 0.80, -1.75), -18.0, Vector3(0.68, 0.55, 0.48), true)
	_spawn_slot(props_root, "vintage_cabinet_01", Vector3(2.61, 0.0, -1.86), 0.0, Vector3(0.95, 0.90, 0.45), true)
	_spawn_slot(props_root, "vintage_electric_kettle", Vector3(2.42, 0.90, -1.84), 25.0, Vector3(0.22, 0.26, 0.20), false)
	_spawn_slot(props_root, "brass_vase_01", Vector3(2.87, 0.90, -1.86), 0.0, Vector3(0.18, 0.30, 0.18), false)
	var gf_clock := _spawn_slot(props_root, "vintage_grandfather_clock_01", Vector3(1.62, 0.0, -1.85), 0.0, Vector3(0.55, 2.05, 0.38), true)
	if animator != null:
		animator.register_haunted_clock(gf_clock)
	# Packed Living Room Bookshelf (every shelf loaded with real glTF books & antiques!)
	_spawn_slot(props_root, "wooden_bookshelf_worn", Vector3(5.85, 0.0, 1.42), -90.0, Vector3(1.05, 1.95, 0.38), true)
	_spawn_slot(props_root, "book_encyclopedia_set_01", Vector3(5.78, 0.38, 1.24), -90.0, Vector3(0.45, 0.26, 0.22), false)
	_spawn_slot(props_root, "book_encyclopedia_set_01", Vector3(5.78, 0.74, 1.56), -90.0, Vector3(0.45, 0.26, 0.22), false)
	_spawn_slot(props_root, "book_encyclopedia_set_01", Vector3(5.78, 1.12, 1.28), -90.0, Vector3(0.45, 0.26, 0.22), false)
	_spawn_slot(props_root, "mantel_clock_01", Vector3(5.78, 1.12, 1.66), -90.0, Vector3(0.24, 0.24, 0.14), false)
	_spawn_slot(props_root, "book_encyclopedia_set_01", Vector3(5.78, 1.48, 1.48), -90.0, Vector3(0.45, 0.26, 0.22), false)
	_spawn_slot(props_root, "brass_vase_01", Vector3(5.78, 1.48, 1.16), 0.0, Vector3(0.16, 0.26, 0.16), false)
	_spawn_slot(props_root, "potted_plant_01", Vector3(5.65, 0.0, 0.32), -45.0, Vector3(0.50, 0.85, 0.50), false)
	var tc_liv := _spawn_slot(props_root, "metal_trash_can", Vector3(5.75, 0.0, -1.78), 0.0, Vector3(0.32, 0.42, 0.32), false)
	tc_liv.scale = Vector3(0.42, 0.42, 0.42)
	_spawn_slot(props_root, "standing_picture_frame_01", Vector3(5.28, 0.80, -1.78), -22.0, Vector3(0.18, 0.24, 0.08), false)
	_spawn_slot(props_root, "fancy_picture_frame_01", Vector3(3.65, 1.65, 2.13), 180.0, Vector3(0.65, 0.82, 0.05), false)
	_spawn_slot(props_root, "hanging_picture_frame_01", Vector3(4.65, 1.62, 2.13), 180.0, Vector3(0.55, 0.72, 0.04), false)
	_spawn_slot(props_root, "hanging_picture_frame_02", Vector3(2.55, 1.65, 2.13), 180.0, Vector3(0.68, 0.52, 0.04), false)
	_spawn_slot(props_root, "industrial_wall_lamp", Vector3(1.36, 1.88, 1.45), 90.0, Vector3(0.18, 0.26, 0.22), false)
	var chand := _spawn_slot(props_root, "Chandelier_01", Vector3(3.65, 1.98, 0.25), 0.0, Vector3(0.85, 0.80, 0.85), false)
	if animator != null:
		animator.register_swaying_lamp(chand, 1.4)

	# Small CRT static overlay quad on TV front face (driven by tension event `tv_static_4s`).
	var tv_quad := MeshInstance3D.new()
	tv_quad.name = "TVStaticOverlay"
	var tqm := QuadMesh.new()
	tqm.size = Vector2(0.44, 0.34)
	tv_quad.mesh = tqm
	tv_quad.position = Vector3(4.86, 1.07, -1.49)
	tv_quad.rotation_degrees = Vector3(0.0, -18.0, 0.0)
	_tv_screen_mat = ShaderMaterial.new()
	_tv_screen_mat.shader = load("res://shaders/crt_static.gdshader") as Shader
	_tv_screen_mat.set_shader_parameter("static_power", 0.0)
	tv_quad.material_override = _tv_screen_mat
	props_root.add_child(tv_quad)

	# --- STUDY (Packed detective/radio-tech workspace — normal chair, packed bookshelves, forensic clutter) ---
	_spawn_slot(props_root, "WoodenTable_01", Vector3(-0.25, 0.0, -4.55), 0.0, Vector3(1.45, 0.76, 0.80), true)
	_spawn_slot(props_root, "dining_chair_02", Vector3(-0.25, 0.0, -3.72), 172.0, Vector3(0.50, 0.90, 0.52), true)
	_commode = _spawn_slot(props_root, "GothicCommode_01", Vector3(1.52, 0.0, -4.10), -90.0, Vector3(1.05, 0.88, 0.52), false)
	_spawn_slot(props_root, "wooden_bookshelf_worn", Vector3(-1.68, 0.0, -3.75), 90.0, Vector3(1.05, 1.95, 0.38), true)
	_spawn_slot(props_root, "book_encyclopedia_set_01", Vector3(-1.62, 0.38, -3.55), 90.0, Vector3(0.48, 0.26, 0.22), false)
	_spawn_slot(props_root, "book_encyclopedia_set_01", Vector3(-1.62, 0.74, -3.90), 90.0, Vector3(0.48, 0.26, 0.22), false)
	_spawn_slot(props_root, "book_encyclopedia_set_01", Vector3(-1.62, 1.10, -3.65), 90.0, Vector3(0.48, 0.26, 0.22), false)
	_spawn_slot(props_root, "book_encyclopedia_set_01", Vector3(-1.62, 1.48, -3.88), 90.0, Vector3(0.48, 0.26, 0.22), false)
	_spawn_slot(props_root, "portable_cassette_player", Vector3(-1.62, 1.48, -3.45), 90.0, Vector3(0.24, 0.14, 0.18), false)
	_spawn_slot(props_root, "desk_lamp_arm_01", Vector3(-0.74, 0.76, -4.68), 35.0, Vector3(0.24, 0.52, 0.34), false)
	_spawn_slot(props_root, "vintage_radio_transceiver", Vector3(0.22, 0.76, -4.65), -14.0, Vector3(0.42, 0.24, 0.28), false)
	_spawn_slot(props_root, "binder_notebook", Vector3(-0.28, 0.76, -4.38), 8.0, Vector3(0.24, 0.05, 0.30), false)
	var mg_st := _spawn_slot(props_root, "magnifying_glass_01", Vector3(-0.02, 0.78, -4.32), 28.0, Vector3(0.18, 0.04, 0.10), false)
	mg_st.scale = Vector3(0.26, 0.26, 0.26)
	mg_st.rotation_degrees.x = 90.0
	_spawn_slot(props_root, "office_notepads", Vector3(-0.56, 0.76, -4.35), -14.0, Vector3(0.24, 0.06, 0.20), false)
	_spawn_slot(props_root, "classic_laptop", Vector3(1.48, 0.88, -4.32), -90.0, Vector3(0.36, 0.24, 0.28), false)
	_spawn_slot(props_root, "Camera_01", Vector3(1.48, 0.88, -3.85), -70.0, Vector3(0.16, 0.12, 0.14), false)
	_spawn_slot(props_root, "metal_toolbox", Vector3(-1.45, 0.0, -5.25), 18.0, Vector3(0.45, 0.24, 0.22), true)
	_spawn_slot(props_root, "old_military_crate", Vector3(1.38, 0.0, -5.22), -15.0, Vector3(0.65, 0.40, 0.42), true)
	var tc_st := _spawn_slot(props_root, "metal_trash_can", Vector3(0.95, 0.0, -5.32), 0.0, Vector3(0.30, 0.40, 0.30), false)
	tc_st.scale = Vector3(0.42, 0.42, 0.42)
	_spawn_slot(props_root, "potted_plant_02", Vector3(-1.48, 0.0, -2.72), 45.0, Vector3(0.42, 0.65, 0.42), false)
	_spawn_slot(props_root, "hanging_picture_frame_03", Vector3(1.89, 1.62, -4.10), -90.0, Vector3(0.48, 0.62, 0.04), false)
	_spawn_slot(props_root, "industrial_wall_lamp", Vector3(-1.86, 1.92, -4.75), 90.0, Vector3(0.18, 0.26, 0.22), false)
	_spawn_slot(props_root, "modern_ceiling_lamp_01", Vector3(0.0, 2.56, -4.0), 0.0, Vector3(0.38, 0.22, 0.38), false)

	# --- 4TH-FLOOR EXTERIOR ENTRY LANDING (Outside Apartment 4B!) ---
	_spawn_slot(props_root, "hanging_industrial_lamp", Vector3(0.0, 2.52, 3.65), 0.0, Vector3(0.32, 0.34, 0.32), false)
	_spawn_slot(props_root, "power_box_01", Vector3(1.88, 1.52, 2.95), -90.0, Vector3(0.34, 0.48, 0.16), false)
	_spawn_slot(props_root, "korean_fire_extinguisher_01", Vector3(1.68, 0.0, 2.65), 0.0, Vector3(0.20, 0.56, 0.20), false)
	_spawn_slot(props_root, "fire_alarm", Vector3(-1.88, 1.62, 2.75), 90.0, Vector3(0.16, 0.22, 0.10), false)
	_spawn_slot(props_root, "wooden_crate_01", Vector3(-1.52, 0.0, 4.72), 18.0, Vector3(0.48, 0.36, 0.42), true)
	_spawn_slot(props_root, "cardboard_box_01", Vector3(-1.52, 0.36, 4.72), -14.0, Vector3(0.42, 0.32, 0.38), false)
	_spawn_slot(props_root, "vintage_suitcase", Vector3(1.12, 0.0, 4.78), -22.0, Vector3(0.54, 0.38, 0.22), true)
	_spawn_slot(props_root, "industrial_wall_lamp", Vector3(-0.78, 2.02, 2.34), 0.0, Vector3(0.18, 0.24, 0.20), false)
	_spawn_slot(props_root, "modular_pipes", Vector3(-1.86, 2.48, 3.75), 90.0, Vector3(0.24, 0.24, 2.6), false)

	# --- BEDROOM (Densely dressed lived-in bedroom: beams, drapes, oil lamp, books, plant, chair, frames) ---
	_spawn_slot(props_root, "GothicBed_01", Vector3(4.55, 0.0, -5.03), 0.0, Vector3(1.75, 1.25, 2.15), true)
	_spawn_slot(props_root, "throw_pillows_01", Vector3(4.55, 0.68, -5.73), 12.0, Vector3(0.48, 0.32, 0.26), false)
	_spawn_slot(props_root, "ClassicNightstand_01", Vector3(3.25, 0.0, -5.55), 0.0, Vector3(0.55, 0.62, 0.45), true)
	_spawn_slot(props_root, "alarm_clock_01", Vector3(3.22, 0.62, -5.52), 15.0, Vector3(0.14, 0.16, 0.09), false)
	_spawn_slot(props_root, "vintage_oil_lamp", Vector3(3.05, 0.62, -5.62), -10.0, Vector3(0.15, 0.26, 0.15), false)
	_spawn_slot(props_root, "side_table_01", Vector3(5.65, 0.0, -5.55), 0.0, Vector3(0.52, 0.60, 0.52), true)
	_spawn_slot(props_root, "portable_cassette_player", Vector3(5.65, 0.60, -5.52), -25.0, Vector3(0.24, 0.14, 0.18), false)
	_spawn_slot(props_root, "GothicCabinet_01", Vector3(2.42, 0.0, -3.90), 90.0, Vector3(1.15, 1.95, 0.55), true)
	_spawn_slot(props_root, "brass_vase_01", Vector3(2.42, 1.95, -3.80), 0.0, Vector3(0.16, 0.28, 0.16), false)
	_spawn_slot(props_root, "dining_chair_02", Vector3(5.32, 0.0, -3.35), -140.0, Vector3(0.50, 0.90, 0.52), true)
	_spawn_slot(props_root, "potted_plant_01", Vector3(2.58, 0.0, -5.62), 30.0, Vector3(0.46, 0.78, 0.46), false)
	_spawn_slot(props_root, "brass_candleholders", CANDLE_BASE, 22.0, Vector3(0.28, 0.30, 0.14), false)
	_spawn_slot(props_root, "cardboard_box_01", Vector3(2.55, 0.0, -4.95), -18.0, Vector3(0.48, 0.38, 0.42), true)
	_spawn_slot(props_root, "vintage_suitcase", Vector3(5.45, 0.0, -2.75), -35.0, Vector3(0.55, 0.40, 0.22), true)
	_spawn_slot(props_root, "standing_picture_frame_01", Vector3(3.38, 0.62, -5.62), -12.0, Vector3(0.18, 0.24, 0.08), false)
	_spawn_slot(props_root, "fancy_picture_frame_01", Vector3(2.12, 1.66, -5.05), 90.0, Vector3(0.62, 0.78, 0.05), false)
	_spawn_slot(props_root, "hanging_picture_frame_02", Vector3(5.88, 1.62, -4.35), -90.0, Vector3(0.68, 0.52, 0.04), false)
	_spawn_slot(props_root, "industrial_wall_lamp", Vector3(5.88, 1.92, -3.15), -90.0, Vector3(0.18, 0.24, 0.20), false)
	_spawn_slot(props_root, "modern_ceiling_lamp_01", Vector3(4.0, 2.56, -4.25), 0.0, Vector3(0.38, 0.22, 0.38), false)

	# --- BATHROOM (Live Mirror, tiled vanity clutter, pipes, shelf supplies, scaled trash can) ---
	_spawn_slot(props_root, "ornate_mirror_01", Vector3(-3.64, 1.03, -0.75), 90.0, Vector3(0.65, 0.90, 0.06), false)
	_spawn_slot(props_root, "industrial_wall_lamp", Vector3(-3.64, 1.88, -0.75), 90.0, Vector3(0.18, 0.24, 0.20), false)
	var b_vase := _spawn_slot(props_root, "antique_ceramic_vase_01", Vector3(-3.30, 0.84, -1.18), 20.0, Vector3(0.14, 0.20, 0.14), false)
	b_vase.scale = Vector3(0.55, 0.55, 0.55)
	_spawn_slot(props_root, "medical_box", Vector3(-3.30, 0.84, -0.35), 90.0, Vector3(0.28, 0.18, 0.16), false)
	_spawn_slot(props_root, "Shelf_01", Vector3(-2.55, 0.0, 0.48), 180.0, Vector3(0.95, 1.70, 0.38), true)
	_spawn_slot(props_root, "medical_box", Vector3(-2.55, 1.08, 0.45), 180.0, Vector3(0.32, 0.22, 0.18), false)
	_spawn_slot(props_root, "brass_vase_01", Vector3(-2.28, 1.44, 0.45), 0.0, Vector3(0.16, 0.24, 0.16), false)
	_spawn_slot(props_root, "wooden_crate_01", Vector3(-2.65, 0.0, -1.92), 12.0, Vector3(0.42, 0.32, 0.36), true)
	_spawn_slot(props_root, "modular_pipes", Vector3(-3.60, 2.52, -0.75), 90.0, Vector3(0.22, 0.22, 2.4), false)
	var tc_bath := _spawn_slot(props_root, "metal_trash_can", Vector3(-3.25, 0.0, 0.38), 0.0, Vector3(0.28, 0.38, 0.28), false)
	tc_bath.scale = Vector3(0.40, 0.40, 0.40)
	_spawn_slot(props_root, "modern_ceiling_lamp_01", Vector3(-2.5, 2.56, -0.75), 0.0, Vector3(0.38, 0.22, 0.38), false)


func _build_architectural_depth_trim(parent: Node3D) -> void:
	# Breaks "box wall" monotony: dark wood ceiling beams, wainscoting chair-rails & animated window drapes!
	var beam_mat := PBRMaterialLoader.get_pbr_material("wood_floor_worn", Vector2(2.0, 1.0), Color(0.15, 0.11, 0.08))
	var drape_mat := StandardMaterial3D.new()
	drape_mat.albedo_color = Color(0.11, 0.12, 0.15)
	drape_mat.roughness = 0.94

	# Exposed ceiling wood beams across Living Room, Study, Hallway & Bedroom
	for bx in [2.35, 3.75, 5.15]:
		_add_trim_box(parent, Vector3(bx, 2.70, 0.0), Vector3(0.14, 0.14, 4.35), beam_mat)
	for bz in [-3.1, -4.7]:
		_add_trim_box(parent, Vector3(0.0, 2.70, bz), Vector3(3.85, 0.14, 0.14), beam_mat)
	for bz2 in [-3.2, -5.0]:
		_add_trim_box(parent, Vector3(4.0, 2.70, bz2), Vector3(3.85, 0.14, 0.14), beam_mat)
	for hz in [-1.0, 0.8]:
		_add_trim_box(parent, Vector3(0.0, 2.70, hz), Vector3(2.38, 0.14, 0.14), beam_mat)

	# Horizontal wainscoting chair-rail along Living Room, Study, Bedroom & Hallway walls (y = 0.95m)
	_add_trim_box(parent, Vector3(3.75, 0.95, 2.16), Vector3(4.9, 0.06, 0.05), beam_mat)
	_add_trim_box(parent, Vector3(3.75, 0.95, -2.16), Vector3(4.9, 0.06, 0.05), beam_mat)
	_add_trim_box(parent, Vector3(6.16, 0.95, 0.0), Vector3(0.05, 0.06, 4.35), beam_mat)
	_add_trim_box(parent, Vector3(-1.90, 0.95, -4.0), Vector3(0.05, 0.06, 3.4), beam_mat)
	_add_trim_box(parent, Vector3(5.90, 0.95, -4.25), Vector3(0.05, 0.06, 3.85), beam_mat)
	_add_trim_box(parent, Vector3(4.0, 0.95, -6.16), Vector3(3.85, 0.06, 0.05), beam_mat)

	# Upper crown molding (y = 2.74m)
	_add_trim_box(parent, Vector3(3.75, 2.74, 2.16), Vector3(4.9, 0.08, 0.07), beam_mat)
	_add_trim_box(parent, Vector3(6.16, 2.74, 0.0), Vector3(0.07, 0.08, 4.35), beam_mat)
	_add_trim_box(parent, Vector3(5.90, 2.74, -4.25), Vector3(0.07, 0.08, 3.85), beam_mat)

	# Dark heavy window drapes flanking Living Room, Study & Bedroom rainy windows (subtle draft sway!)
	var drape_specs := [
		{"pos": Vector3(6.12, 1.62, -0.96), "sz": Vector3(0.10, 1.68, 0.28)},
		{"pos": Vector3(6.12, 1.62, 0.96), "sz": Vector3(0.10, 1.68, 0.28)},
		{"pos": Vector3(-0.96, 1.62, -5.66), "sz": Vector3(0.28, 1.68, 0.10)},
		{"pos": Vector3(0.96, 1.62, -5.66), "sz": Vector3(0.28, 1.68, 0.10)},
		{"pos": Vector3(3.04, 1.62, -6.16), "sz": Vector3(0.28, 1.68, 0.10)},
		{"pos": Vector3(4.96, 1.62, -6.16), "sz": Vector3(0.28, 1.68, 0.10)},
	]
	for ds in drape_specs:
		var dmi := MeshInstance3D.new()
		var dbm := BoxMesh.new()
		dbm.size = ds["sz"] as Vector3
		dmi.mesh = dbm
		dmi.position = ds["pos"] as Vector3
		dmi.material_override = drape_mat
		parent.add_child(dmi)
		if animator != null:
			animator.register_draft_sway(dmi, 0.85)


func _add_trim_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)


func _spawn_slot(parent: Node3D, aid: String, pos: Vector3, yaw_deg: float, sz: Vector3, collide: bool) -> AssetSlot:
	var slot := AssetSlot.new()
	slot.name = "Slot_%s_%d" % [aid, asset_slots.size()]
	slot.asset_id = aid
	slot.expected_size_m = sz
	slot.generate_collision = collide
	slot.fit_scale_to_expected = aid in ["GothicCommode_01", "ClassicConsole_01", "desk_lamp_arm_01", "brass_candleholders", "ArmChair_01", "wooden_crate_01"]
	if aid in ["WoodenTable_01", "vintage_cabinet_01", "CoffeeTable_01", "ClassicNightstand_01", "GothicCabinet_01", "GothicBed_01"]:
		slot.fit_scale_to_expected = true
		slot.fit_footprint = true
	slot.position = pos
	slot.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	parent.add_child(slot)
	asset_slots.append(slot)
	return slot


# ==============================================================================
# 9. ALL 10 CLUES, INTERACTIVE DRAWER, UV SURFACES, EMF SOURCES, PHOTOONLY SILHOUETTES
# ==============================================================================

func _build_ten_clues_and_anomalies() -> void:
	var clues_root := Node3D.new()
	clues_root.name = "CluesAndAnomalies"
	_world_root.add_child(clues_root)

	# 1. clue_police_file (Study desk left — readable dossier)
	_add_clue_trigger(clues_root, "clue_police_file", Vector3(-0.62, 0.80, -4.42), Vector3(0.35, 0.14, 0.35), true, "clue")
	# 2. clue_stopped_clocks (Living Room grandfather clock + Bedroom alarm clock)
	_add_clue_trigger(clues_root, "clue_stopped_clocks", Vector3(1.65, 1.50, -1.78), Vector3(0.55, 0.70, 0.45), false, "clue")
	_add_clue_trigger(clues_root, "clue_stopped_clocks", Vector3(3.22, 0.72, -5.52), Vector3(0.28, 0.28, 0.28), false, "clue", "clue_stopped_clocks_alarm")
	# 3. clue_salt_line (Hallway entry threshold — UV surface + E)
	_add_clue_trigger(clues_root, "clue_salt_line", Vector3(0.0, 0.08, 1.85), Vector3(1.15, 0.25, 0.45), false, "clue")
	var uv_salt := UVRevealSurface.new()
	uv_salt.name = "UV_SaltLine"
	uv_salt.clue_id = "clue_salt_line"
	uv_salt.pattern_kind = "salt_line"
	uv_salt.surface_size = Vector2(1.05, 0.32)
	uv_salt.glow_color = Color(0.58, 0.78, 1.0, 0.95)
	uv_salt.position = Vector3(0.0, 0.015, 1.85)
	uv_salt.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	clues_root.add_child(uv_salt)

	# 4. clue_radio_tape (Study desk right — plays 104.7 MHz tape + transcript)
	_add_clue_trigger(clues_root, "clue_radio_tape", Vector3(0.22, 0.88, -4.65), Vector3(0.48, 0.32, 0.36), false, "radio")

	_build_commode()

	# 6. clue_notebook (Study desk center — 3D inspect)
	_add_clue_trigger(clues_root, "clue_notebook", Vector3(-0.28, 0.82, -4.38), Vector3(0.32, 0.16, 0.34), true, "clue")

	# 7. clue_eviction_note (Hallway console — readable document)
	_add_clue_trigger(clues_root, "clue_eviction_note", Vector3(0.86, 0.84, 0.82), Vector3(0.32, 0.12, 0.32), true, "clue")

	# 8. clue_mirror_uv (Bathroom mirror — UV text + PhotoOnly silhouette!)
	_add_clue_trigger(clues_root, "clue_mirror_uv", Vector3(-3.55, 1.48, -0.75), Vector3(0.25, 0.82, 0.62), false, "clue")
	var uv_mirror := UVRevealSurface.new()
	uv_mirror.name = "UV_MirrorInscription"
	uv_mirror.clue_id = "clue_mirror_uv"
	uv_mirror.pattern_kind = "mirror_text"
	uv_mirror.surface_size = Vector2(0.52, 0.32)
	uv_mirror.glow_color = Color(0.75, 0.42, 1.0, 1.0)
	uv_mirror.position = Vector3(-3.61, 1.50, -0.75)
	uv_mirror.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	clues_root.add_child(uv_mirror)

	var sil_mirror := PhotoAnomalySilhouette.new()
	sil_mirror.name = "PhotoOnly_MirrorSilhouette"
	sil_mirror.clue_id = "clue_mirror_uv"
	sil_mirror.position = Vector3(-3.38, 1.15, -0.75)
	clues_root.add_child(sil_mirror)

	# 9. clue_burnt_clipping (Bathroom sink — 3D inspect)
	_add_clue_trigger(clues_root, "clue_burnt_clipping", Vector3(-3.32, 0.90, -0.75), Vector3(0.32, 0.16, 0.36), true, "clue")

	# 10. clue_cursed_candle (Bedroom at foot of GothicBed_01 — Inspect + EMF Level 5 + UV KS-78 + PhotoOnly silhouette!)
	_add_clue_trigger(clues_root, "clue_cursed_candle", CANDLE_BASE + Vector3(0.00, 0.22, 0.00), Vector3(0.45, 0.42, 0.42), true, "clue")

	var emf_candle := EMFSource.new()
	emf_candle.name = "EMF_CursedCandle"
	emf_candle.clue_id = "clue_cursed_candle"
	emf_candle.max_level = 5
	emf_candle.peak_radius_m = 1.5
	emf_candle.detect_radius_m = 4.6
	emf_candle.position = CANDLE_BASE + Vector3(0.00, 0.20, 0.00)
	clues_root.add_child(emf_candle)

	# Secondary low-level EMF sources for realistic exploration feedback.
	var emf_mirror := EMFSource.new()
	emf_mirror.name = "EMF_Mirror"
	emf_mirror.clue_id = "clue_mirror_uv"
	emf_mirror.max_level = 3
	emf_mirror.peak_radius_m = 1.2
	emf_mirror.detect_radius_m = 3.0
	emf_mirror.position = Vector3(-3.55, 1.48, -0.75)
	clues_root.add_child(emf_mirror)

	var emf_radio := EMFSource.new()
	emf_radio.name = "EMF_Radio"
	emf_radio.clue_id = "clue_radio_tape"
	emf_radio.max_level = 3
	emf_radio.peak_radius_m = 1.1
	emf_radio.detect_radius_m = 2.8
	emf_radio.position = Vector3(0.22, 0.88, -4.65)
	clues_root.add_child(emf_radio)

	var uv_candle := UVRevealSurface.new()
	uv_candle.name = "UV_CandleKS78"
	uv_candle.clue_id = "clue_cursed_candle"
	uv_candle.pattern_kind = "ks78_stamp"
	uv_candle.surface_size = Vector2(0.32, 0.16)
	uv_candle.glow_color = Color(0.70, 0.48, 1.0, 1.0)
	uv_candle.position = CANDLE_BASE + Vector3(0.00, 0.03, 0.23)
	uv_candle.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	clues_root.add_child(uv_candle)

	var sil_candle := PhotoAnomalySilhouette.new()
	sil_candle.name = "PhotoOnly_CandleSilhouette"
	sil_candle.clue_id = "clue_cursed_candle"
	sil_candle.silhouette_size = Vector2(0.70, 1.50)
	sil_candle.position = CANDLE_BASE + Vector3(-0.20, 0.82, 0.10)
	clues_root.add_child(sil_candle)


func _add_clue_trigger(parent: Node3D, clue_id: String, pos: Vector3, sz: Vector3, is_3d_inspect: bool, kind_name: String, reg_key: String = "") -> Interactable:
	var inter := Interactable.new()
	inter.name = "Clue_%s" % (clue_id if reg_key.is_empty() else reg_key)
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
	interactables[clue_id if reg_key.is_empty() else reg_key] = inter
	return inter


# ==============================================================================
# 10. SHADOW-BUDGETED LIGHTING (COLD BLUE #7FB3FF MOON vs WARM TUNGSTEN #FFBE76)
# ==============================================================================

func _build_lighting_shadow_budgeted() -> void:
	var lights_root := Node3D.new()
	lights_root.name = "Lighting"
	_world_root.add_child(lights_root)

	# Cold blue moonlight slicing through rainy windows (#5d9dff) — shadow_enabled = true (2 of 4 max budget).
	_add_moon_spot(lights_root, "MoonSpot_Living_E", Vector3(6.85, 2.15, 0.0), Vector3(3.2, 0.4, 0.0), true)
	_add_moon_spot(lights_root, "MoonSpot_Study_N", Vector3(0.0, 2.15, -6.35), Vector3(-0.2, 0.5, -4.0), true)
	_add_moon_spot(lights_root, "MoonSpot_Bed_N", Vector3(4.0, 2.15, -6.85), Vector3(4.3, 0.4, -4.5), false)

	# Moody horror tungsten pools (lower ambient wash so corners stay shadowy, warm practical lamps pop!).
	# Only 1 ceiling light casts shadows (3 world shadow lights + 1 player flashlight = 4 total!).
	_add_tungsten_light(lights_root, "CeilingLight_Living", Vector3(3.65, 2.35, 0.25), 0.78, 5.4, true)
	_add_tungsten_light(lights_root, "TableLamp_Living", Vector3(4.92, 1.05, 1.55), 1.35, 3.2, false)
	_add_tungsten_light(lights_root, "CeilingLight_Hallway", Vector3(0.0, 2.45, 0.0), 0.65, 4.4, false)
	_add_tungsten_light(lights_root, "CeilingLight_Study", Vector3(0.0, 2.45, -4.0), 0.55, 4.6, false)
	_add_tungsten_light(lights_root, "DeskLamp_Study", Vector3(-0.72, 1.22, -4.62), 1.65, 3.4, false)
	_add_tungsten_light(lights_root, "CeilingLight_Bedroom", Vector3(4.0, 2.45, -4.25), 0.68, 5.0, false)
	_add_tungsten_light(lights_root, "BedsideLamp_Bedroom", Vector3(3.05, 0.96, -5.58), 1.05, 3.0, false)
	_add_tungsten_light(lights_root, "CeilingLight_Bathroom", Vector3(-2.5, 2.45, -0.75), 0.78, 4.4, false)
	# Always-on exterior 4th-floor stairwell landing light (on building common circuit, independent of 4B breaker!)
	var landing_light := OmniLight3D.new()
	landing_light.name = "LandingStairwellLight"
	landing_light.position = Vector3(0.0, 2.38, 3.65)
	landing_light.light_color = Color("#ffbe78")
	landing_light.light_energy = 1.15
	landing_light.omni_range = 5.6
	landing_light.omni_attenuation = 1.85
	landing_light.set_meta("shadow_candidate", true)
	landing_light.shadow_enabled = false
	lights_root.add_child(landing_light)


func _add_moon_spot(parent: Node3D, l_name: String, pos: Vector3, look_target: Vector3, shadows: bool) -> void:
	var spot := SpotLight3D.new()
	spot.name = l_name
	spot.position = pos
	spot.light_color = Color("#5d9dff")
	spot.light_energy = 3.2
	spot.spot_range = 10.5
	spot.spot_angle = 44.0
	spot.set_meta("source_room", get_room_id_at(look_target))
	spot.set_meta("shadow_candidate", true)
	spot.shadow_enabled = shadows
	spot.shadow_bias = 0.03
	spot.light_volumetric_fog_energy = 2.0
	parent.add_child(spot)
	spot.look_at(look_target, Vector3.UP)


func _add_tungsten_light(parent: Node3D, l_name: String, pos: Vector3, energy: float, omni_range: float, shadows: bool) -> void:
	var light := OmniLight3D.new()
	light.name = l_name
	light.position = pos
	light.light_color = Color("#ff9f4d")
	light.light_energy = energy
	light.omni_range = omni_range
	light.omni_attenuation = 2.05
	light.set_meta("shadow_candidate", true)
	light.shadow_enabled = shadows
	light.light_volumetric_fog_energy = 0.9
	light.set_meta("base_energy", energy)
	parent.add_child(light)
	_powered_lights.append(light)


# ==============================================================================
# 11. BATHROOM REVERB AREA3D & RAYCAST OCCLUDED 3D AUDIO EMITTERS
# ==============================================================================

func _build_bathroom_reverb_zone_and_audio() -> void:
	var audio_root := Node3D.new()
	audio_root.name = "AcousticsAndAudio"
	_world_root.add_child(audio_root)

	# Room_Bath Reverb Area3D covering the tiled bathroom.
	var bath_zone := Area3D.new()
	bath_zone.name = "ReverbZone_Bathroom"
	bath_zone.position = Vector3(-2.5, 1.4, -0.75)
	bath_zone.collision_layer = 8 # Layer 4 (ReverbZones)
	bath_zone.collision_mask = 4  # Layer 3 (Player)
	bath_zone.audio_bus_override = true
	bath_zone.audio_bus_name = &"Room_Bath"
	var zcs := CollisionShape3D.new()
	var zbs := BoxShape3D.new()
	zbs.size = Vector3(2.4, 2.7, 2.9)
	zcs.shape = zbs
	bath_zone.add_child(zcs)
	audio_root.add_child(bath_zone)

	# 3D Raycast-occluded spatial emitters (silent safe fallback if CC0 files aren't downloaded yet).
	_add_occluded_emitter(audio_root, "sfx_bath_drip", &"Room_Bath", Vector3(-3.25, 0.95, -0.75), true)
	_add_occluded_emitter(audio_root, "sfx_bath_whisper", &"Room_Bath", Vector3(-3.35, 1.45, -0.75), false)
	_add_occluded_emitter(audio_root, "sfx_radio_1047", &"Room_Dry", Vector3(0.22, 0.92, -4.65), false)
	_add_occluded_emitter(audio_root, "sfx_tv_static", &"Room_Dry", Vector3(4.95, 1.05, -1.75), false)
	_add_occluded_emitter(audio_root, "sfx_wood_creak", &"Room_Dry", Vector3(3.15, 0.15, 0.65), false)
	_add_occluded_emitter(audio_root, "sfx_door_slam", &"Room_Dry", Vector3(1.25, 1.10, 0.0), false)
	_add_occluded_emitter(audio_root, "sfx_breaker_switch", &"Room_Dry", Vector3(-1.14, 1.48, 0.92), false)

	# 2D Ambience beds (rain on window + dark apartment room tone).
	for amb_id in ["amb_rain_window", "amb_room_tone"]:
		var asp := AudioStreamPlayer.new()
		asp.name = "Amb_%s" % amb_id
		asp.bus = &"Ambience"
		if has_node("/root/GameSession"):
			var stream: AudioStream = get_node("/root/GameSession").load_audio_stream_safe(amb_id)
			if stream != null:
				asp.stream = stream
				asp.autoplay = true
		audio_root.add_child(asp)
		ambient_players.append(asp)


func _add_occluded_emitter(parent: Node3D, audio_id: String, bus_name: StringName, pos: Vector3, auto_play: bool) -> OccludedAudioPlayer3D:
	var p := OccludedAudioPlayer3D.new()
	p.name = "OccAudio_%s" % audio_id
	p.audio_id = audio_id
	p.base_bus = bus_name
	p.autoplay_if_available = auto_play
	p.position = pos
	parent.add_child(p)
	occluded_players[audio_id] = p
	return p


# ==============================================================================
# 12. REACTIVE WORLD EVENTS (BREAKER, TENSION DIRECTOR, SURGE)
# ==============================================================================

func _init_power(power_on: bool) -> void:
	_circuit.bind_lamps(_powered_lights, power_on)
	_update_breaker_led(power_on)


func _on_power_changed(power_on: bool) -> void:
	if not _circuit.switch_power(power_on):
		return
	_update_breaker_led(power_on)
	if occluded_players.has("sfx_breaker_switch"):
		(occluded_players["sfx_breaker_switch"] as OccludedAudioPlayer3D).play_safe()


func _update_breaker_led(power_on: bool) -> void:
	if _breaker_led_mat != null:
		var col := Color(0.18, 0.92, 0.35) if power_on else Color(0.95, 0.15, 0.12)
		_breaker_led_mat.albedo_color = col
		_breaker_led_mat.emission = col


func _on_tension_event(event_name: String) -> void:
	match event_name:
		"wood_creak":
			if occluded_players.has("sfx_wood_creak"):
				(occluded_players["sfx_wood_creak"] as OccludedAudioPlayer3D).play_safe()
		"radio_static":
			if occluded_players.has("sfx_radio_1047"):
				(occluded_players["sfx_radio_1047"] as OccludedAudioPlayer3D).play_safe()
		"lamp_flicker":
			_circuit.disturb(2.2)
		"tv_static_4s":
			_tv_static_timer = 4.0
			if occluded_players.has("sfx_tv_static"):
				(occluded_players["sfx_tv_static"] as OccludedAudioPlayer3D).play_safe()
		"bath_whisper":
			if occluded_players.has("sfx_bath_whisper"):
				(occluded_players["sfx_bath_whisper"] as OccludedAudioPlayer3D).play_safe()
		"door_slam":
			if occluded_players.has("sfx_door_slam"):
				(occluded_players["sfx_door_slam"] as OccludedAudioPlayer3D).play_safe()
			if has_node("/root/GameSession"):
				get_node("/root/GameSession").dispatch({"type": "set_door_open", "door_id": "door_bathroom", "open": false})


func _on_surge_started() -> void:
	_on_power_changed(false)
	_tv_static_timer = 4.0
	if occluded_players.has("sfx_tv_static"):
		(occluded_players["sfx_tv_static"] as OccludedAudioPlayer3D).play_safe()


func play_radio_tape_audio() -> void:
	if occluded_players.has("sfx_radio_1047"):
		(occluded_players["sfx_radio_1047"] as OccludedAudioPlayer3D).play_safe()
	# Optional localized voiceover (`assets/audio/vo/{en,tr}/radio_1047.ogg`) if placed in Phase 2.
	if has_node("/root/GameSession") and has_node("/root/I18n"):
		var loc: String = get_node("/root/I18n").get_locale()
		var vo_id := "vo_radio_1047_%s" % loc
		var vo_stream: AudioStream = get_node("/root/GameSession").load_audio_stream_safe(vo_id)
		if vo_stream != null and occluded_players.has("sfx_radio_1047"):
			var p := AudioStreamPlayer3D.new()
			p.stream = vo_stream
			p.bus = &"Room_Dry"
			p.position = (occluded_players["sfx_radio_1047"] as Node3D).position
			add_child(p)
			p.finished.connect(p.queue_free)
			p.play()


func _build_commode() -> void:
	var shell := StaticBody3D.new()
	shell.name = "CabinetShell"
	_commode.add_child(shell)
	var bounds := AABB(Vector3(-0.525, 0, -0.26), _commode.expected_size_m)
	if _commode.loaded_real_asset:
		bounds = AssetSlot.model_bounds(_commode._content_root)
	var mid := bounds.get_center()
	var size := bounds.size
	for side in [-1, 1]:
		_box_shape(shell, mid + Vector3(side * (size.x * 0.5 - 0.02), 0, 0), Vector3(0.04, size.y, size.z))
	_box_shape(shell, Vector3(mid.x, mid.y, bounds.position.z + 0.01), Vector3(size.x, size.y, 0.02))
	_box_shape(shell, Vector3(mid.x, 0.07, mid.z), Vector3(size.x, 0.14, size.z))
	_box_shape(shell, Vector3(mid.x, bounds.end.y - 0.02, mid.z), Vector3(size.x, 0.04, size.z))
	var ids := ["drawer_top", "drawer_commode", "drawer_bottom"]
	for i in range(3):
		var rail := Node3D.new()
		rail.name = "Rail_%s" % ids[i]
		_commode.add_child(rail)
		var parts := _commode.find_children("GothicCommode_01_door0%d" % (i + 1), "MeshInstance3D", true, false)
		var box := AABB(Vector3(-0.44, 0.62 - 0.23 * i, -0.23), Vector3(0.88, 0.19, 0.48))
		if parts.size() == 1:
			var part := parts[0] as MeshInstance3D
			part.reparent(rail, true)
			box = part.transform * part.get_aabb()
		else:
			if _commode.loaded_real_asset:
				push_error("Unexpected commode part count: %d for %s" % [parts.size(), ids[i]])
				return
			var wood := PBRMaterialLoader.get_pbr_material("old_wood_floor")
			_add_trim_box(rail, Vector3(0, box.get_center().y, box.end.z - 0.012), Vector3(0.88, 0.19, 0.024), wood)
			_add_trim_box(rail, Vector3(0, box.position.y + 0.025, 0), Vector3(0.88, 0.014, 0.44), wood)
		var drawer := Interactable.new()
		drawer.kind = "drawer"
		drawer.target_id = ids[i]
		drawer.name = ids[i]
		drawer.slide_offset = Vector3.BACK * box.size.z * 0.68
		rail.add_child(drawer)
		drawer.collision_layer = 3
		var front := box.get_center()
		front.z = box.end.z - 0.028
		var face := _box_shape(drawer, front, Vector3(box.size.x, box.size.y, 0.056))
		_box_shape(drawer, box.get_center() - Vector3.UP * (box.size.y * 0.5 - 0.014), Vector3(box.size.x, 0.028, box.size.z))
		drawer.guard_motion(face, [shell.get_rid()])
		drawer.bind_pivot(rail)
		interactables[drawer.target_id] = drawer
		if i == 1:
			_mount_receipt(rail, drawer, box)


func _box_shape(body: StaticBody3D, center: Vector3, size: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = center
	body.add_child(cs)
	return cs


func _mount_receipt(rail: Node3D, drawer: Interactable, box: AABB) -> void:
	# The scanned inner floor sits 42–46 mm above the lower lip at native scale.
	var socket := Marker3D.new()
	socket.name = "ReceiptSocket"
	socket.position = Vector3(0.025, box.position.y + box.size.y * 0.18, box.end.z - box.size.z * 0.34)
	socket.rotation.y = -0.08
	rail.add_child(socket)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("#d8c59d")
	paper.roughness = 0.94
	_add_trim_box(socket, Vector3.ZERO, Vector3(0.156, 0.001, 0.108), paper)
	var ink := Label3D.new()
	ink.text = "DEMİR ANTİKA     #884\n────────────────\n09 XI      M. KAYA    4B\n1 × PIRINÇ ŞAMDAN\n\nKS-78       ÖDENDİ"
	ink.font_size = 32
	ink.pixel_size = 0.00034
	ink.outline_size = 0
	ink.modulate = Color("#34291d")
	ink.shaded = true
	ink.rotation.x = -PI / 2.0
	ink.position.y = 0.001
	socket.add_child(ink)
	var target := _add_clue_trigger(socket, "clue_receipt", Vector3.UP * 0.008, Vector3(0.16, 0.018, 0.11), true, "clue")
	target.collision_layer = 0
	drawer.travel_changed.connect(_gate_receipt.bind(target))
	_gate_receipt(drawer.travel, target)


func _gate_receipt(progress: float, target: Interactable) -> void:
	if progress >= 0.65:
		target.collision_layer = 2
	elif progress < 0.55:
		target.collision_layer = 0


func get_spawn_position() -> Vector3:
	return $Recovery/Landing.global_position


const CONNECTIONS := {
	"door_entry_4b": ["hallway", "landing"], "door_study": ["hallway", "study"],
	"door_bathroom": ["hallway", "bathroom"], "door_living": ["hallway", "living_room"],
	"door_bedroom": ["living_room", "bedroom"]
}


func _shadow_room(point: Vector3) -> String:
	return get_room_id_at(point)


func _shadow_priority(viewer: Vector3, lamp: Light3D) -> int:
	var room := _shadow_room(viewer)
	var source := str(lamp.get_meta("source_room", _shadow_room(lamp.global_position)))
	if room == source:
		return 0
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and gs.case_state != null:
		for door in CONNECTIONS:
			var pair: Array = CONNECTIONS[door]
			if room in pair and source in pair:
				return 1 if gs.case_state.mechanisms.get(door, {}).get("progress", 0.0) > 0.25 else 2
	return 2


const ROOM_FOOTPRINTS := {
	"landing": Rect2(-2, 2.25, 4, 3),
	"hallway": Rect2(-1.25, -2.25, 2.5, 4.5),
	"bathroom": Rect2(-3.75, -2.25, 2.5, 3),
	"study": Rect2(-2, -5.75, 4, 3.5),
	"bedroom": Rect2(2, -6.25, 4, 4),
	"living_room": Rect2(1.25, -2.25, 5, 4.5)
}


func get_room_id_at(pos: Vector3, previous := "") -> String:
	var local := to_local(pos)
	if local.y < -0.2 or local.y > CEILING_H:
		return "unknown"
	var point := Vector2(local.x, local.z)
	if ROOM_FOOTPRINTS.has(previous) and ROOM_FOOTPRINTS[previous].grow(0.12).has_point(point):
		return previous
	for room in ROOM_FOOTPRINTS:
		if ROOM_FOOTPRINTS[room].has_point(point):
			return room
	return "unknown"


func recover_position(saved: Vector3, radius: float, height: float) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var probe := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = height
	probe.shape = shape
	probe.collision_mask = 1
	var room := get_room_id_at(saved)
	if room != "unknown" and _safe_feet(space, probe, saved):
		return {}
	var options: Array[Node] = get_node("Recovery").get_children()
	options.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return saved.distance_squared_to(a.global_position) < saved.distance_squared_to(b.global_position))
	for marker: Marker3D in options:
		if room == "unknown" or get_room_id_at(marker.global_position) != room:
			continue
		if _safe_feet(space, probe, marker.global_position):
			return {"position":marker.global_position, "reason":"blocked", "marker":marker.name}
	var landing := get_spawn_position()
	if _safe_feet(space, probe, landing):
		return {"position":landing, "reason":"outside" if room == "unknown" else "no_clear_marker", "marker":"Landing"}
	for marker: Marker3D in options:
		if _safe_feet(space, probe, marker.global_position):
			return {"position":marker.global_position, "reason":"landing_blocked", "marker":marker.name}
	push_error("No safe recovery position in Apartment 4B")
	return {}


func _safe_feet(space: PhysicsDirectSpaceState3D, probe: PhysicsShapeQueryParameters3D, feet: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.06, feet - Vector3.UP * 0.12, 1)
	var floor_hit := space.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y < 0.95 or not String(floor_hit.collider.name).begins_with("Floor_"):
		return false
	var height := (probe.shape as CapsuleShape3D).height
	probe.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (height * 0.5 + 0.01))
	return space.intersect_shape(probe, 1).is_empty()


func get_ambient_temperature_c(pos: Vector3) -> float:
	## Paranormal cold-spot physics: drops sharply near the cursed KS-78 candleholder
	## and bathroom mirror anomaly, giving an extra atmospheric horror cue.
	var base_temp := 16.8
	var candle_pos := CANDLE_BASE + Vector3(0.00, 0.22, 0.00)
	var mirror_pos := Vector3(-3.55, 1.48, -0.75)
	var d_candle := pos.distance_to(candle_pos)
	var d_mirror := pos.distance_to(mirror_pos)
	if d_candle < 4.5:
		var t := clampf(1.0 - (d_candle / 4.5), 0.0, 1.0)
		base_temp -= t * t * 19.2 # Drops down to ~ -2.4 C right beside KS-78!
	if d_mirror < 3.0:
		var t2 := clampf(1.0 - (d_mirror / 3.0), 0.0, 1.0)
		base_temp -= t2 * 7.5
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
