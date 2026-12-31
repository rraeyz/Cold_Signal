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

var _commode: AssetSlot
signal receiver_silenced
signal echo_located

var _dial: Node3D
var _dial_home := Basis.IDENTITY
var _dial_setting := 924
var _local_playing := false
@onready var bench: StaticBody3D = $GeneratedApartment/Rooms/study/Mechanisms/Bench
var supply: ReceiverSupply
var _echo: OccludedAudioPlayer3D
var _knock: OccludedAudioPlayer3D
var _field_copy: AudioStreamPlayer

var placements: Dictionary[String, AssetSlot] = {}
@onready var _world_root: Node3D = $GeneratedApartment


func _ready() -> void:
	if has_node("/root/GameSession"):
		get_node("/root/GameSession").ensure_active_case()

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
	_world_root.add_child(preload("res://scripts/world/landing_mail.gd").new())
	_build_lighting_shadow_budgeted()
	_build_bathroom_reverb_zone_and_audio()
	preload("res://scripts/world/room_light_layers.gd").bind(self,_world_root,ROOMS)
	WorldOptHelper.ensure_shadow_manager(_world_root, 3).priority_at = _shadow_priority

	_matte_study_desk()

	var atmo := AtmosphereFX.new()
	atmo.storm = storm
	atmo.cold_spot_pos = _socket("bedroom.candle").global_position + Vector3(0.00, 0.28, 0.00)
	atmo.center_pos = Vector3(1.5, 1.4, -1.8)
	_world_root.add_child(atmo)
	var holder := _socket("bedroom.candle")
	interactables[EvidenceRules.BRASS].travel_changed.connect(func(_fraction: float) -> void:
		atmo.move_cold_spot(holder.global_position+Vector3.UP*.28)
	)
	AtmosphereFX.add_uv_footprint_trail(_world_root, [
		Vector3(-0.35, 0.015, 0.65),
		Vector3(-0.85, 0.015, 0.05),
		Vector3(-1.55, 0.015, -0.45),
		Vector3(-2.35, 0.015, -0.75),
	])

	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		gs.state_changed.connect(_supply_changed)
		gs.power_changed.connect(_on_power_changed)
		supply.sync(gs.case_state.radio_test.connected, gs.case_state.power_on, true)
		if gs.case_state.is_clue_discovered("clue_radio_tape"):
			_dial_setting = EvidenceRules.TARGET
		_position_dial(gs.case_state.power_on and gs.case_state.radio_test.connected)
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
	env.ambient_light_color = Color("728499")
	env.ambient_light_energy = .24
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
	var mat_living_wall := PBRMaterialLoader.get_pbr_material("decrepit_wallpaper", Vector2(0.72, 0.72), Color(0.29, 0.27, 0.24), 0.85, true, Color("#dfc99b"), 0.6, true)
	var mat_study_wall := PBRMaterialLoader.get_pbr_material("blue_plaster_weathered", Vector2(0.52, 0.52), Color(0.20, 0.25, 0.30), 0.85, true, Color("#b5d6cc"), 0.6, true)
	var mat_bed_wall := PBRMaterialLoader.get_pbr_material("decrepit_wallpaper", Vector2(.49,.49), Color("#73544c"), .88, true, Color("#cfa29b"), .48, true)
	var mat_bath_wall := PBRMaterialLoader.get_pbr_material("dirty_tiles", Vector2(0.68, 0.68), Color(0.32, 0.35, 0.36), 0.45, true, Color("#c7d7df"), 0.6, true)
	var mat_trim := PBRMaterialLoader.get_pbr_material("wood_floor_worn", Vector2(0.85, 0.85), Color(0.16, 0.12, 0.09), 0.72, true, Color("#b7997a"), 0.6, true)

	var half_w := WALL_T * 0.5
	var mat_landing_wall := PBRMaterialLoader.get_pbr_material("cracked_concrete_wall", Vector2(0.48, 0.48), Color(0.32, 0.34, 0.36), 0.90, true, Color("#e5ddc8"))
	# --- EXTERIOR & INTERIOR WALLS (with doorway/window cutouts & baseboards) ---
	# South Hallway wall (z = 2.25, x[-1.25, 1.25]) with walkable Front Entry Door `door_entry_4b` at x = 0.0!
	_add_wall_x_with_door(arch, "Wall_Hall_S", 2.25, -1.25, 1.25, 0.0, mat_hall_wall, mat_trim)
	# Shared South Living / North-East Landing partition (z = 2.25, x[1.25, 2.0]) split into non-overlapping skins,
	# then full-thickness South Living exterior wall x[2.0, 6.25 + half_w].
	_add_wall_x_split(arch, "Wall_Living_Landing_S", 1.25, 2.0, 2.25, mat_living_wall, mat_landing_wall, mat_trim)
	_add_wall_x(arch, "Wall_Living_S", 2.0, 6.25 + half_w, 2.25, mat_living_wall, mat_trim)

	# --- 4TH-FLOOR APARTMENT BUILDING ENTRY LANDING (Player starts OUTSIDE Apartment 4B!) ---
	# Landing footprint: x[-2.0, 2.0], z[2.25, 5.25] (4.0 x 3.0m weathered stairwell landing)
	_add_wall_x(arch, "Wall_Landing_NW", -2.0 - half_w, -1.25, 2.25, mat_landing_wall, mat_trim)
	_add_wall_x(arch, "Wall_Landing_S", -2.0 - half_w, 2.0 + half_w, 5.25, mat_landing_wall, mat_trim)
	_add_wall_z_with_window(arch, "Wall_Landing_W", -2.0, 2.25 + half_w, 5.25 - half_w, 3.15, 4.35, 1.0, 2.25, mat_landing_wall, mat_trim)
	_add_wall_z(arch, "Wall_Landing_E", 2.0, 2.25 + half_w, 5.25 - half_w, mat_landing_wall, mat_trim)
	# Stairwell iron safety guardrail along East landing alcove (visual depth)
	var rail_mat := PBRMaterialLoader.get_pbr_material("blue_metal_plate", Vector2(1.5, 1.0), Color(0.14, 0.16, 0.19), 0.55)
	_add_trim_box(arch, Vector3(1.52, 0.96, 4.35), Vector3(0.05, 0.05, 1.45), rail_mat)
	for rz in [3.68, 4.12, 4.56, 5.02]:
		_add_trim_box(arch, Vector3(1.52, 0.48, rz), Vector3(0.04, 0.96, 0.04), rail_mat)
	# Overhead concrete lintel beam & crime-scene yellow police tape across Door 4B threshold!
	_add_trim_box(arch, Vector3(0.0, 2.68, 3.65), Vector3(3.9, 0.18, 0.20), mat_landing_wall)
	arch.add_child(preload("res://scripts/world/karasu_portal.gd").new())
	# Weathered welcome doormat outside Door 4B & apartment directory board on West landing wall
	var mat_doormat := PBRMaterialLoader.get_pbr_material("dirty_carpet", Vector2(1.2, 0.8), Color(0.22, 0.16, 0.12), 0.96)
	_add_trim_box(arch, Vector3(0.0, 0.012, 2.72), Vector3(0.84, 0.02, 0.48), mat_doormat)
	var board_frame := MeshInstance3D.new()
	var bfbm := BoxMesh.new()
	bfbm.size = Vector3(0.56, 0.44, 0.04)
	board_frame.mesh = bfbm
	board_frame.position = Vector3(1.12, 1.74, 2.35)
	board_frame.material_override = mat_trim
	arch.add_child(board_frame)
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color("755940")
	bronze.metallic = .56
	bronze.roughness = .51
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color("1a2221")
	enamel.roughness = .6
	_add_trim_box(board_frame,Vector3(0,0,.022),Vector3(.516,.4,.009),bronze)
	_add_trim_box(board_frame,Vector3(0,0,.028),Vector3(.499,.383,.008),enamel)
	for h in [.06,-.046]:
		_add_trim_box(board_frame,Vector3(0,h,.033),Vector3(.432,.003,.002),bronze)
	for i in 3:
		var line := Label3D.new()
		line.text = ["KARASU    /    IV","4A      —","4B      M. KAYA"][i]
		line.font_size = 46
		line.outline_size = 0
		line.pixel_size = .00122
		line.modulate = Color("c9aa70") if i == 0 else Color("d8d1b6")
		line.position = Vector3(0,.115-i*.113,.035)
		board_frame.add_child(line)

	# Paired tall windows frame the one surviving solid pier behind the clock.
	_add_wall_z_with_window(arch, "Wall_Living_NE", 6.25, -2.25 + half_w, 0.0, -1.48, -0.46, 0.46, 2.41, mat_living_wall, mat_trim)
	_add_wall_z_with_window(arch, "Wall_Living_SE", 6.25, 0.0, 2.25 - half_w, 0.46, 1.48, 0.46, 2.41, mat_living_wall, mat_trim)

	# Partition Hallway <-> Living Room (x = 1.25, trimmed between z = ±2.25) with door_living at z = 0.0.
	_add_wall_z_with_door(arch, "Wall_Hall_Living", 1.25, -2.25 + half_w, 2.25 - half_w, 0.0, mat_hall_wall, mat_trim)

	# Partition Hallway <-> Bathroom (x = -1.25, trimmed between z = ±2.25) with door_bathroom at z = -1.0.
	_add_wall_z_with_door(arch, "Wall_Hall_Bath", -1.25, -2.25 + half_w, 2.25 - half_w, -1.0, mat_hall_wall, mat_trim)

	# Bathroom exterior walls: West (x = -3.75), South (z = 0.75, stops flush at Hall_Bath west face),
	# North (z = -2.25, split skin where Bathroom meets Study at x[-2.0, -1.25]).
	_add_wall_z(arch, "Wall_Bath_W", -3.75, -2.25 + half_w, 0.75 - half_w, mat_bath_wall, mat_trim)
	_add_wall_x(arch, "Wall_Bath_S", -3.75 - half_w, -1.25 - half_w, 0.75, mat_bath_wall, mat_trim)
	_add_wall_x(arch, "Wall_Bath_N", -3.75 - half_w, -2.0, -2.25, mat_bath_wall, mat_trim)
	_add_wall_x_split(arch, "Wall_Study_Bath_N", -2.0, -1.25, -2.25, mat_study_wall, mat_bath_wall, mat_trim)

	# Partition Hallway <-> Study (z = -2.25, x[-1.25, 1.25]) with door_study at x = 0.0.
	_add_wall_x_with_door(arch, "Wall_Hall_Study", -2.25, -1.25, 1.25, 0.0, mat_hall_wall, mat_trim)
	# Study short south stub x[1.25, 2.0] at z = -2.25.
	_add_wall_x(arch, "Wall_Study_SE", 1.25, 2.0, -2.25, mat_study_wall, mat_trim)

	# Study West exterior wall (x = -2.0, trimmed between z = -5.75 and z = -2.25).
	_add_wall_z(arch, "Wall_Study_W", -2.0, -5.75 + half_w, -2.25 - half_w, mat_study_wall, mat_trim)
	# Study North exterior wall (z = -5.75, stops flush at Study_Bed west face x = 2.0 - half_w).
	_add_wall_x_with_window(arch, "Wall_Study_N", -5.75, -2.0 - half_w, 2.0 - half_w, -0.75, 0.75, 0.9, 2.25, mat_study_wall, mat_trim)

	# Partition Study <-> Bedroom (x = 2.0, trimmed between z = -6.25 and z = -2.25).
	_add_wall_z(arch, "Wall_Study_Bed", 2.0, -6.25 + half_w, -2.25 - half_w, mat_study_wall, mat_trim)

	# Partition Living Room <-> Bedroom (z = -2.25, x[2.0, 6.25 + half_w]) with door_bedroom at x = 3.75.
	_add_wall_x_with_door(arch, "Wall_Living_Bed", -2.25, 2.0, 6.25 + half_w, 3.75, mat_living_wall, mat_trim)

	# Bedroom East exterior wall (x = 6.0) & North exterior wall (z = -6.25) with window.
	_add_wall_z(arch, "Wall_Bed_E", 6.0, -6.25 + half_w, -2.25 - half_w, mat_bed_wall, mat_trim)
	_add_wall_x_with_window(arch, "Wall_Bed_N", -6.25, 2.0 - half_w, 6.0 + half_w, 3.25, 4.75, 0.9, 2.25, mat_bed_wall, mat_trim)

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

	var petrol := PBRMaterialLoader.get_pbr_material("blue_metal_plate",Vector2(.76,.76),
		Color("215351"),.59,true,Color("56877c"),.48).duplicate() as StandardMaterial3D
	petrol.metallic_texture = null
	petrol.metallic = .12
	petrol.roughness_texture = null
	petrol.roughness = .64
	petrol.metallic_specular = .24
	var ebony := mat_casing.duplicate() as StandardMaterial3D
	ebony.albedo_color = Color("485149")
	_create_hinged_door(doors_root, "door_entry_4b", Vector3(0.0, 0.0, 2.25), false, -88.0, ebony, petrol)
	if interactables.has("door_entry_4b"):
		var entry_leaf := interactables["door_entry_4b"] as Interactable
		var fittings := (load("res://assets/original/entry_4b.glb") as PackedScene).instantiate()
		fittings.name = "EntryFittings"
		entry_leaf.add_child(fittings)
		_mount_seal(entry_leaf)
	_create_hinged_door(doors_root, "door_living", Vector3(1.25, 0.0, 0.0), true, 88.0, mat_casing, mat_leaf)
	_create_hinged_door(doors_root, "door_bathroom", Vector3(-1.25, 0.0, -1.0), true, -88.0, mat_casing, mat_leaf)
	_create_hinged_door(doors_root, "door_study", Vector3(0.0, 0.0, -2.25), false, 88.0, mat_casing, mat_leaf)
	_create_hinged_door(doors_root, "door_bedroom", Vector3(3.75, 0.0, -2.25), false, -88.0, mat_casing, mat_leaf)


func _mount_seal(leaf: Interactable) -> void:
	# The seal is already cut at the jamb. Its uneven ends remain on the leaf.
	var seal := Node3D.new()
	seal.name = "EvidenceSeal"
	seal.position = Vector3(0,.235,.030)
	seal.rotation.z = deg_to_rad(-6.0)
	leaf.add_child(seal)
	var strip := ImmediateMesh.new()
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("ca952b")
	paper.roughness = .71
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.vertex_color_use_as_albedo = true
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,paper)
	for i in 87:
		var x := (i-43)*.01
		var ridge := 1.0 - smoothstep(.014,.04,absf(absf(x)-.29))
		var wear := 1.0 - .13*absf(sin(i*1.57)) - .04*absf(sin(i*.34))
		for edge in [-1,1]:
			var nick := .006 if (i+edge*3)%19 == 0 else .0
			var lift := .0011*sin(i*.85+edge*.28) + .012*ridge
			strip.surface_set_normal(Vector3.BACK)
			strip.surface_set_color(Color(wear,wear,wear))
			strip.surface_add_vertex(Vector3(x,edge*(.049-nick),lift))
	strip.surface_end()
	var mesh := MeshInstance3D.new()
	mesh.mesh = strip
	seal.add_child(mesh)
	for side in [-1,1]:
		for j in 4:
			var ink := StandardMaterial3D.new()
			ink.albedo_color = Color("2c251d")
			_add_trim_box(seal,Vector3(side*(.345+j*.02),0,.006),Vector3(.011,.075,.001),ink)
			(seal.get_child(-1) as MeshInstance3D).rotation.z = -.36
	var label := Label3D.new()
	label.text = "POLİS     /     GİRİLMEZ"
	label.font_size = 64
	label.pixel_size = .00079
	label.modulate = Color("231d14")
	label.outline_size = 0
	label.position.z = .004
	seal.add_child(label)


func _create_hinged_door(parent: Node3D, door_id: String, center: Vector3, aligned_z: bool, open_deg: float, mat_casing: Material, mat_leaf: Material) -> void:
	var frame := Node3D.new()
	frame.name = "DoorFrame_%s" % door_id
	frame.set_meta("portal_id",door_id)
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
	mat_rain.set_shader_parameter("courtyard", true)
	var mat_frame := PBRMaterialLoader.get_pbr_material("wood_floor_worn", Vector2(1.0, 1.0), Color(0.14, 0.12, 0.11), 0.75)

	for side in [-1,1]:
		var win_name := "Window_Living_NE" if side < 0 else "Window_Living_SE"
		_create_window_unit(win_root,win_name,Vector3(6.22,1.435,.97*side),Vector3(0,-90,0),Vector2(1.02,1.95),mat_rain,mat_frame)
		var unit := win_root.get_node(win_name) as Node3D
		var curtain := preload("res://scripts/world/window_textiles.gd").panel(side,false)
		curtain.position = Vector3(-side*.18,1.075,.235)
		if side < 0:
			curtain.scale = Vector3(.72,.59,1)
			curtain.position.x = .25
		unit.add_child(curtain)
		animator.register_draft_sway(curtain,.22)
		_add_trim_box(unit,Vector3(.14*side,1.084,.235),Vector3(1.55,.04,.04),mat_frame)
		_add_trim_box(unit,Vector3(0,-.28,.06),Vector3(1.02,.028,.066),mat_frame)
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
	for side in [-1,1]:
		_add_trim_box(unit, Vector3(side*sz.x*.5,0,.064), Vector3(.08,sz.y+.12,.15),mat_frame)
		_add_trim_box(unit, Vector3(0,side*sz.y*.5,.067), Vector3(sz.x,.068,.14),mat_frame)
	_add_trim_box(unit, Vector3(0,.335,.056), Vector3(sz.x,.036,.062),mat_frame)
	if win_name == "Window_Study_N":
		# A slatted blind left crooked, the last few blades buckled.
		var blind := MultiMesh.new()
		blind.transform_format = MultiMesh.TRANSFORM_3D
		var slat := BoxMesh.new()
		slat.size = Vector3(1.5,.005,.062)
		blind.mesh = slat
		blind.instance_count = 13
		for i in blind.instance_count:
			var rot := Vector3(.28+.07*sin(i)+(.68 if i==11 else 0.),0,-.003*i)
			blind.set_instance_transform(i, Transform3D(Basis.from_euler(rot),Vector3(0,.68-.041*i,.18)))
		var rack := MultiMeshInstance3D.new()
		rack.multimesh = blind
		rack.material_override = mat_frame
		unit.add_child(rack)
		for side in [-1,1]:
			_add_trim_box(unit,Vector3(side*.55,.435-side*.011,.212),Vector3(.013,.512+side*.022,.005),mat_frame)
	elif win_name == "Window_Bed_N":
		_add_trim_box(unit,Vector3(0,.86,.21),Vector3(2.25,.038,.043),mat_frame)
		for side in [-1,1]:
			var curtain := preload("res://scripts/world/window_textiles.gd").panel(side,win_name=="Window_Bed_N")
			unit.add_child(curtain)
			animator.register_draft_sway(curtain,.32)



# ==============================================================================
# 5. ELECTRICAL BREAKER BOX (HALLWAY WEST WALL)
# ==============================================================================

func _build_breaker_box() -> void:
	var box_inter := Interactable.new()
	box_inter.name = "BreakerBox"
	box_inter.kind = "breaker"
	box_inter.target_id = "breaker_main"
	# Wall_Hall_Bath east face is at x = -1.25 + 0.08 = -1.17; mount 0.10m cabinet flush at -1.12.
	box_inter.position = Vector3(-1.12, 1.48, 0.92)
	_world_root.add_child(box_inter)

	var mat_metal := PBRMaterialLoader.get_pbr_material("blue_metal_plate", Vector2(0.8, 0.8), Color(0.24, 0.27, 0.29), 0.48)
	var mat_trim_dark := StandardMaterial3D.new()
	mat_trim_dark.albedo_color = Color(0.11, 0.13, 0.15)
	mat_trim_dark.metallic = 0.65
	mat_trim_dark.roughness = 0.42
	var body_mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.10, 0.44, 0.34)
	body_mi.mesh = bm
	body_mi.material_override = mat_metal
	box_inter.add_child(body_mi)

	# Door frame bezel and handle so the breaker panel reads clearly against the plaster wall.
	var door_plate := MeshInstance3D.new()
	var dpm := BoxMesh.new()
	dpm.size = Vector3(0.016, 0.38, 0.28)
	door_plate.mesh = dpm
	door_plate.position = Vector3(0.052, 0.0, 0.0)
	door_plate.material_override = mat_trim_dark
	box_inter.add_child(door_plate)

	var latch := MeshInstance3D.new()
	var ltm := BoxMesh.new()
	ltm.size = Vector3(0.018, 0.07, 0.018)
	latch.mesh = ltm
	latch.position = Vector3(0.064, 0.0, -0.105)
	latch.material_override = mat_metal
	box_inter.add_child(latch)

	var led := MeshInstance3D.new()
	var lbm := BoxMesh.new()
	lbm.size = Vector3(0.02, 0.036, 0.036)
	led.mesh = lbm
	led.position = Vector3(0.062, 0.125, 0.085)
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

	for item in _world_root.get_node("Rooms").find_children("*", "AssetSlot", true, false):
		var slot := item as AssetSlot
		if slot.placement_id.is_empty() or placements.has(slot.placement_id):
			push_error("Missing or duplicate placement: " + str(slot.get_path()))
			continue
		placements[slot.placement_id] = slot
		asset_slots.append(slot)
	_commode = placements["study.commode"]
	live_mirror.reparent(_socket("bathroom.mirror"), false)
	live_mirror.position = Vector3(0, 0.35, 0.045)
	live_mirror.rotation = Vector3.ZERO
	preload("res://scripts/world/arched_glass.gd").fit(placements["bathroom.mirror"], live_mirror)
	preload("res://scripts/world/stopped_dials.gd").set_time(placements)
	animator.register_rocking_chair(placements["living_room.rocker"])
	animator.register_haunted_clock(placements["living_room.clock"])
	animator.register_swaying_lamp(placements["living_room.chandelier"], 1.4)

	_tv_screen_mat = preload("res://scripts/world/crt_face.gd").install(placements["living_room.vintage_cabinet_01.tv"])


func _build_architectural_depth_trim(parent: Node3D) -> void:
	# Breaks "box wall" monotony: dark wood ceiling beams, wainscoting chair-rails & animated window drapes!
	var joinery := preload("res://scripts/world/hall_joinery.gd").new()
	joinery.name = "HallJoinery"
	_world_root.get_node("Rooms/hallway").add_child(joinery)
	var beam_mat := PBRMaterialLoader.get_pbr_material("wood_floor_worn", Vector2(2.0, 1.0), Color(0.15, 0.11, 0.08))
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
	_add_trim_box(parent, Vector3(2.29, 0.95, -2.16), Vector3(1.8, 0.06, 0.05), beam_mat)
	_add_trim_box(parent, Vector3(6.16, 0.95, 0.0), Vector3(0.05, 0.06, 0.86), beam_mat)
	_add_trim_box(parent, Vector3(-1.90, 0.95, -4.0), Vector3(0.05, 0.06, 3.4), beam_mat)
	_add_trim_box(parent, Vector3(5.90, 0.95, -4.25), Vector3(0.05, 0.06, 3.85), beam_mat)
	_add_trim_box(parent, Vector3(2.66, 0.95, -6.16), Vector3(1.08, 0.06, 0.05), beam_mat)
	_add_trim_box(parent, Vector3(5.34, 0.95, -6.16), Vector3(1.08, 0.06, 0.05), beam_mat)

	# Upper crown molding (y = 2.74m)
	_add_trim_box(parent, Vector3(3.75, 2.74, 2.16), Vector3(4.9, 0.08, 0.07), beam_mat)
	_add_trim_box(parent, Vector3(6.16, 2.74, 0.0), Vector3(0.07, 0.08, 4.35), beam_mat)
	_add_trim_box(parent, Vector3(5.90, 2.74, -4.25), Vector3(0.07, 0.08, 3.85), beam_mat)



func _add_trim_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)


func _socket(key: String) -> Node3D:
	return placements[key].get_node("Socket") as Node3D


# ==============================================================================
# 9. ALL 10 CLUES, INTERACTIVE DRAWER, UV SURFACES, EMF SOURCES, PHOTOONLY SILHOUETTES
# ==============================================================================

func _build_ten_clues_and_anomalies() -> void:
	var clues_root := Node3D.new()
	clues_root.name = "CluesAndAnomalies"
	_world_root.add_child(clues_root)

	# 1. clue_police_file (Study desk left — readable dossier)
	_add_clue_trigger(_socket("study.desk.police_file"), "clue_police_file", Vector3(0, 0.022, 0), Vector3(0.22, 0.044, 0.30), true, "clue")
	# 2. clue_stopped_clocks (Living Room grandfather clock + Bedroom alarm clock)
	_add_clue_trigger(_socket("living_room.clock"), "clue_stopped_clocks", Vector3(0, 1.732, 0.14), Vector3(0.44, 0.46, 0.25), false, "clue")
	_add_clue_trigger(_socket("bedroom.nightstand.alarm"), "clue_stopped_clocks", Vector3(0, 0.10, 0), Vector3(0.28, 0.28, 0.28), false, "clue", "clue_stopped_clocks_alarm")
	interactables.clue_stopped_clocks.source_id = "living_dial"
	interactables.clue_stopped_clocks_alarm.source_id = "bedside_dial"
	# 3. clue_salt_line (Hallway entry threshold — UV surface + E)
	var salt := get_node("GeneratedApartment/Rooms/hallway/EvidenceSockets/Salt") as Node3D
	preload("res://scripts/world/salt_trace.gd").scatter(salt)
	_add_clue_trigger(salt, EvidenceRules.SALT, Vector3(0,.022,0), Vector3(1.06,.044,.54), false, "clue")
	var uv_salt := UVRevealSurface.new()
	uv_salt.name = "UV_SaltLine"
	uv_salt.clue_id = "clue_salt_line"
	uv_salt.pattern_kind = "halite"
	uv_salt.surface_size = preload("res://scripts/world/salt_trace.gd").SIZE
	uv_salt.glow_color = Color(0.58, 0.78, 1.0, 0.95)
	uv_salt.position = Vector3(0,.011,0)
	uv_salt.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	salt.add_child(uv_salt)

	supply = ReceiverSupply.new()
	supply.name = "ReceiverSupply"
	supply.position = Vector3(.485,.762,.212)
	placements["study.desk"].add_child(supply)
	_add_clue_trigger(supply, "radio_plug", Vector3(-.022,.045,.023),Vector3(.25,.102,.165),false,"radio_plug")
	# 4. clue_radio_tape (Study desk right — plays 104.7 MHz tape + transcript)
	_add_clue_trigger(_socket("study.desk.radio"), "clue_radio_tape", Vector3(0, 0.12, 0), Vector3(0.48, 0.32, 0.36), false, "radio")

	_build_commode()

	# 6. clue_notebook (Study desk center — 3D inspect)
	_add_clue_trigger(_socket("study.desk.notebook"), "clue_notebook", Vector3(0, 0.026, 0), Vector3(0.19, 0.052, 0.22), true, "clue")

	# 7. clue_eviction_note (Hallway console — readable document)
	_add_clue_trigger(_socket("hallway.console.notice"), "clue_eviction_note", Vector3(0, 0.04, -0.08), Vector3(0.32, 0.12, 0.32), true, "clue")

	# 8. clue_mirror_uv (Bathroom mirror — UV text + PhotoOnly silhouette!)
	_add_clue_trigger(_socket("bathroom.mirror"), "clue_mirror_uv", live_mirror.position + Vector3(0,0,.032), Vector3(live_mirror.mirror_size.x,live_mirror.mirror_size.y,.06), false, "clue")
	var uv_mirror := UVRevealSurface.new()
	uv_mirror.name = "UV_MirrorInscription"
	uv_mirror.clue_id = "clue_mirror_uv"
	uv_mirror.pattern_kind = "traced_glass"
	uv_mirror.surface_size = Vector2(0.415, 0.205)
	uv_mirror.glow_color = Color(0.75, 0.42, 1.0, 1.0)
	uv_mirror.position = live_mirror.position + Vector3(0,.04,.002)
	_socket("bathroom.mirror").add_child(uv_mirror)

	var sil_mirror := PhotoAnomalySilhouette.new()
	sil_mirror.name = "PhotoOnly_MirrorSilhouette"
	sil_mirror.clue_id = "clue_mirror_uv"
	sil_mirror.silhouette_size = Vector2(.308,.56)
	sil_mirror.position = live_mirror.position + Vector3(0,-.026,.001)
	_socket("bathroom.mirror").add_child(sil_mirror)
	(sil_mirror.material_override as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED

	# 9. clue_burnt_clipping (Bathroom sink — 3D inspect)
	var clipping := get_node("GeneratedApartment/Rooms/bathroom/EvidenceSockets/Clipping") as Node3D
	_add_clue_trigger(clipping, "clue_burnt_clipping", Vector3(0, .028, 0), Vector3(.285, .056, .274), true, "clue")

	# 10. clue_cursed_candle (Bedroom at foot of GothicBed_01 — Inspect + EMF Level 5 + UV KS-78 + PhotoOnly silhouette!)
	var parcel := placements["bedroom.candle"].get_parent() as Node3D
	var brass := _add_clue_trigger(parcel, EvidenceRules.BRASS, Vector3(0,.091,.012), Vector3(.362,.166,.384), true, "parcel")

	var emf_candle := EMFSource.new()
	emf_candle.name = "EMF_CursedCandle"
	emf_candle.clue_id = "clue_cursed_candle"
	emf_candle.max_level = 5
	emf_candle.peak_radius_m = 1.5
	emf_candle.detect_radius_m = 4.6
	emf_candle.position = Vector3(0.00, 0.20, 0.00)
	_socket("bedroom.candle").add_child(emf_candle)

	# Secondary low-level EMF sources for realistic exploration feedback.
	var emf_mirror := EMFSource.new()
	emf_mirror.name = "EMF_Mirror"
	emf_mirror.clue_id = "clue_mirror_uv"
	emf_mirror.max_level = 3
	emf_mirror.peak_radius_m = 1.2
	emf_mirror.detect_radius_m = 3.0
	emf_mirror.position = Vector3(0, 0.45, 0.09)
	_socket("bathroom.mirror").add_child(emf_mirror)

	var emf_radio := EMFSource.new()
	emf_radio.name = "EMF_Radio"
	emf_radio.clue_id = "clue_radio_tape"
	emf_radio.max_level = 3
	emf_radio.peak_radius_m = 1.1
	emf_radio.detect_radius_m = 2.8
	emf_radio.position = Vector3.UP * 0.12
	_socket("study.desk.radio").add_child(emf_radio)

	var uv_candle := UVRevealSurface.new()
	uv_candle.name = "UV_CandleKS78"
	uv_candle.clue_id = "clue_cursed_candle"
	uv_candle.pattern_kind = "ks78_stamp"
	uv_candle.surface_size = Vector2(0.32, 0.16)
	uv_candle.glow_color = Color(0.70, 0.48, 1.0, 1.0)
	uv_candle.position = Vector3(-.028,.016,.159)
	uv_candle.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_socket("bedroom.candle").add_child(uv_candle)

	var sil_candle := PhotoAnomalySilhouette.new()
	sil_candle.name = "PhotoOnly_CandleSilhouette"
	sil_candle.clue_id = "clue_cursed_candle"
	sil_candle.silhouette_size = Vector2(0.70, 1.50)
	sil_candle.position = Vector3(-0.223, 0.82, 0.018)
	_socket("bedroom.candle").add_child(sil_candle)
	brass.travel_changed.connect(func(value: float) -> void:
		sil_candle.visible = value >= 1.
		uv_candle.visible = value >= 1.
	)
	brass.bind_parcel(parcel)
	_build_non_quest_search_props()


func _build_non_quest_search_props() -> void:
	# Layer-2-only non-quest storage inspection triggers wrapped 2 cm outside each furniture's
	# Layer-1 SlotCollision XZ perimeter and sliced in Y below any tabletop clues so crosshair
	# rays hit Layer 2 cleanly without adding Layer-1 blockers or stealing clue focus.
	var defs := [
		["bedroom.gothiccabinet_01", "search_bedroom_wardrobe", 0.14, 0.84],
		["bedroom.nightstand", "search_bedroom_nightstand", 0.12, 0.70],
		["living_room.vintage_cabinet_01", "search_living_tv_cabinet", 0.10, 0.82],
		["hallway.console", "search_hallway_console", 0.48, 0.80],
		["hallway.cardboard_box_01", "search_hallway_boxes", 0.10, 0.88],
		["living_room.side_table_01", "search_living_side_table", 0.12, 0.76],
		["study.bookshelf", "search_study_bookshelf", 0.22, 0.82],
	]
	for entry in defs:
		var slot_key := str(entry[0])
		if not placements.has(slot_key):
			continue
		var host := placements[slot_key] as AssetSlot
		var center := Vector3(0.0, host.expected_size_m.y * 0.5, 0.0)
		var sz := host.expected_size_m
		var slot_col := host.get_node_or_null("SlotCollision") as StaticBody3D
		if slot_col != null and slot_col.get_child_count() > 0:
			var cs := slot_col.get_child(0) as CollisionShape3D
			if cs != null and cs.shape is BoxShape3D:
				center = cs.position
				sz = (cs.shape as BoxShape3D).size
		var y_base := center.y - sz.y * 0.5
		var y0 := y_base + sz.y * float(entry[2])
		var y1 := y_base + sz.y * float(entry[3])
		var trig_pos := Vector3(center.x, (y0 + y1) * 0.5, center.z)
		var trig_sz := Vector3(sz.x + 0.04, maxf(0.16, y1 - y0), sz.z + 0.04)
		var inter := _add_clue_trigger(host, str(entry[1]), trig_pos, trig_sz, false, "search_prop")
		inter.name = "SearchProp_%s" % str(entry[1])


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
	_add_moon_spot(lights_root, "MoonSpot_Living_E", Vector3(6.85, 2.15, -.98), Vector3(3.2, 0.4, 0.0), true)
	_add_moon_spot(lights_root, "MoonSpot_Study_N", Vector3(0.0, 2.15, -6.35), Vector3(-0.2, 0.5, -4.0), true)
	_add_moon_spot(lights_root, "MoonSpot_Bed_N", Vector3(4.0, 2.15, -6.85), Vector3(4.3, 0.4, -4.5), false)

	# Moody horror tungsten pools (lower ambient wash so corners stay shadowy, warm practical lamps pop!).
	# Only 1 ceiling light casts shadows (3 world shadow lights + 1 player flashlight = 4 total!).
	var strip := _world_root.get_node("Rooms/living_room/FixedProps/Kitchen/Strip") as Node3D
	var tube := SpotLight3D.new()
	tube.name = "CounterLight_Living"
	tube.light_color = Color("ffdbac")
	tube.spot_angle = 64
	tube.spot_range = 1.13
	tube.rotation_degrees.x = -90
	tube.set_meta("base_energy",1.24)
	strip.add_child(tube)
	if strip.has_meta("diffuser"):
		tube.set_meta("diffuser",strip.get_meta("diffuser"))
	_powered_lights.append(tube)
	_add_tungsten_light(lights_root, "CeilingLight_Living", Vector3(3.65, 2.35, 0.25), 0.78, 5.4, true)
	_add_tungsten_light(lights_root, "TableLamp_Living", Vector3(4.87, 1.05, 1.73), 1.35, 3.2, false)
	_add_tungsten_light(lights_root, "CeilingLight_Hallway", Vector3(0.0, 2.45, 0.0), 0.65, 4.4, false)
	_add_tungsten_light(lights_root, "CeilingLight_Study", Vector3(0.0, 2.45, -4.0), 0.55, 4.6, false)
	_powered_lights.append(preload("res://scripts/world/desk_optics.gd").mount(placements["study.desk.lamp"]))
	_add_tungsten_light(lights_root, "CeilingLight_Bedroom", Vector3(4.0, 2.45, -4.25), 0.68, 5.0, false)
	_add_tungsten_light(placements["bedroom.nightstand.vintage_oil_lamp"], "BedsideLamp_Bedroom", Vector3(0, .32, 0), 1.05, 3.0, false)
	_add_tungsten_light(lights_root, "CeilingLight_Bathroom", Vector3(-2.5, 2.45, -0.75), 0.78, 4.4, false)
	# Always-on exterior 4th-floor stairwell landing light (on building common circuit, independent of 4B breaker!)
	var landing_light := OmniLight3D.new()
	landing_light.name = "LandingStairwellLight"
	landing_light.position = Vector3(0.0, 2.38, 3.65)
	landing_light.light_color = Color("#9fc5df")
	landing_light.light_energy = 1.55
	landing_light.omni_range = 5.6
	landing_light.omni_attenuation = 1.85
	landing_light.set_meta("shadow_candidate", true)
	landing_light.shadow_enabled = false
	lights_root.add_child(landing_light)
	# The stairwell circuit stays on even when the flat is isolated.
	var fixture := placements["landing.industrial_wall_lamp"] as AssetSlot
	if fixture.loaded_real_asset:
		var body := fixture.find_child("industrial_wall_lamp",true,false) as MeshInstance3D
		if body != null and body.mesh.get_surface_count() > 1:
			var glass := body.get_active_material(1).duplicate() as StandardMaterial3D
			glass.emission_enabled = true
			glass.emission = Color("ffbc72")
			glass.emission_energy_multiplier = 2.3
			body.set_surface_override_material(1,glass)
	var sconce := SpotLight3D.new()
	sconce.position = fixture.position + Vector3(0,.1,.19)
	sconce.light_color = Color("ffb96b")
	sconce.spot_angle = 61
	sconce.spot_range = 1.94
	sconce.light_energy = 1.95
	sconce.light_specular = .28
	sconce.basis = Basis.looking_at(Vector3(.34,-1,-.18))
	lights_root.add_child(sconce)


func _matte_study_desk() -> void:
	var desk := placements.get("study.desk") as AssetSlot
	if desk == null or not desk.loaded_real_asset or desk._content_root == null:
		return
	for m in desk._content_root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var base_mat := mi.get_active_material(s)
			if base_mat is StandardMaterial3D:
				var mat := (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				mat.metallic = 0.0
				mat.metallic_specular = 0.14
				mat.roughness_texture = null
				mat.roughness = 0.84
				mi.set_surface_override_material(s, mat)


func _add_moon_spot(parent: Node3D, l_name: String, pos: Vector3, look_target: Vector3, shadows: bool) -> void:
	var spot := SpotLight3D.new()
	spot.name = l_name
	spot.position = pos
	spot.light_color = Color("#82b0cd")
	spot.light_energy = 3.2
	spot.light_specular = 0.22
	storm.register_window(spot)
	spot.light_size = .23
	spot.shadow_blur = 2.8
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
	var receiver := placements["study.desk.radio"]
	_dial = receiver.find_child("vintage_radio_transceiver_dial", true, false) as Node3D
	if _dial != null:
		_dial_home = _dial.basis
	var cone := receiver.find_child("vintage_radio_transceiver_speaker", true, false) as Node3D
	var socket := _socket("study.desk.radio")
	var center := socket.to_local(cone.global_position) if cone else Vector3.UP * .16
	_add_occluded_emitter(socket, "sfx_radio_1047", &"Room_Dry", center, false)
	_add_occluded_emitter(placements["living_room.vintage_cabinet_01.tv"], "sfx_tv_static", &"Room_Dry", Vector3(0,.26,.15), false)
	_add_occluded_emitter(audio_root, "sfx_wood_creak", &"Room_Dry", Vector3(3.15, 0.15, 0.65), false)
	_add_occluded_emitter(audio_root, "sfx_door_slam", &"Room_Dry", Vector3(1.25, 1.10, 0.0), false)
	_add_occluded_emitter(audio_root, "sfx_breaker_switch", &"Room_Dry", Vector3(-1.14, 1.48, 0.92), false)

	_knock = OccludedAudioPlayer3D.new()
	_knock.audio_id = "sfx_wood_knock"
	_knock.position = Vector3(0, .12, .06)
	supply.add_child(_knock)
	_echo = OccludedAudioPlayer3D.new()
	_echo.audio_id = "sfx_radio_1047"
	audio_root.add_child(_echo)
	_field_copy = AudioStreamPlayer.new()
	_field_copy.bus = &"Room_Dry"
	var speaker: AudioStreamPlayer3D = occluded_players["sfx_radio_1047"]
	speaker.finished.connect(_reset_tape)
	audio_root.add_child(_field_copy)

	# 2D Ambience beds (rain on window + dark apartment room tone).
	for amb_id in ["amb_rain_window", "amb_room_tone"]:
		var asp := AudioStreamPlayer.new()
		asp.name = "Amb_%s" % amb_id
		asp.bus = &"Ambience"
		if has_node("/root/GameSession"):
			var stream: AudioStream = get_node("/root/GameSession").load_audio_stream_safe(amb_id)
			if stream != null:
				if stream is AudioStreamOggVorbis:
					stream = stream.duplicate()
					(stream as AudioStreamOggVorbis).loop = true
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
	_sync_supply(power_on)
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
			if _powered() and not _local_playing and not _field_copy.playing and occluded_players.has("sfx_radio_1047"):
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
	animator.start_rocking()
	_on_power_changed(false)
	_tv_static_timer = 4.0
	if occluded_players.has("sfx_tv_static"):
		(occluded_players["sfx_tv_static"] as OccludedAudioPlayer3D).play_safe()


func set_receiver_dial(tenths: int) -> void:
	if _powered():
		_dial_setting = clampi(tenths, 880, 1080)
		_position_dial(true)


func _position_dial(live: bool) -> void:
	bench.tune(live,_dial_setting)
	if _dial != null:
		var angle := deg_to_rad(270.0 * (_dial_setting - 880) / 200.0) if live else 0.0
		_dial.basis = _dial_home * Basis(Vector3.RIGHT, angle)


func _powered() -> bool:
	var state: CaseState = get_node("/root/GameSession").case_state
	return state.power_on and state.radio_test.connected


func _sync_supply(power: bool) -> void:
	var state: CaseState = get_node("/root/GameSession").case_state
	supply.sync(state.radio_test.connected, power)
	_position_dial(power and state.radio_test.connected)
	if not power or not state.radio_test.connected:
		var speaker: AudioStreamPlayer3D = occluded_players["sfx_radio_1047"]
		speaker.stop()
		if _local_playing:
			receiver_silenced.emit()
			_reset_tape()


func _supply_changed(action: String, result: Dictionary) -> void:
	if action != "set_radio_plug" or not result.get("changed", false):
		return
	var state: CaseState = get_node("/root/GameSession").case_state
	_sync_supply(state.power_on)
	if state.radio_test.elapsed == 0:
		_field_copy.stop()
		receiver_silenced.emit()
	get_node("/root/GameSession").play_ui_sound("sfx_cassette_click")


func advance_experiment(delta: float, room: String, suspended: bool) -> void:
	var gs := get_node("/root/GameSession")
	var state: CaseState = gs.case_state
	var i18n := get_node("/root/I18n")
	for cue in state.radio_test.advance(delta, room, suspended or state.surge_active):
		if cue == "knock":
			_knock.play_safe()
			gs.toast_requested.emit(i18n.t("supply.knock"),false)
		else:
			_echo.global_position = Vector3(-3.25,1.2,-.78) if cue == "bathroom" else Vector3(4.5,1.1,-4.3)
			_echo.play_safe()
			echo_located.emit()
			gs.toast_requested.emit(i18n.t("supply.echo", {"room":i18n.t("room." + cue)}),true)


func _reset_tape() -> void:
	if _local_playing:
		_local_playing = false
		occluded_players["sfx_radio_1047"].stream = get_node("/root/GameSession").load_audio_stream_safe("sfx_radio_1047")


func play_radio_tape_audio() -> void:
	var speaker: AudioStreamPlayer3D = occluded_players["sfx_radio_1047"]
	speaker.stop()
	_field_copy.stop()
	_reset_tape()
	var tape := ExperimentTape.stream(get_node("/root/GameSession"),get_node("/root/I18n").get_locale())
	_local_playing = _powered()
	bench.play()
	if _local_playing:
		speaker.stream = tape
		speaker.play()
	else:
		_field_copy.stream = tape
		_field_copy.play()


func _build_commode() -> void:
	preload("res://scripts/world/drawer_rails.gd").install(_commode,
		["drawer_top","drawer_commode","drawer_bottom"],interactables,1,_mount_receipt)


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
	var rails := preload("res://scripts/world/drawer_rails.gd")
	drawer.travel_changed.connect(rails.gate.bind(target))
	rails.gate(drawer.travel,target)


func get_spawn_position() -> Vector3:
	return $Recovery/Landing.global_position


const ROOMS := {
	"landing": preload("res://scenes/world/4b/landing.tres"),
	"hallway": preload("res://scenes/world/4b/hallway.tres"),
	"bathroom": preload("res://scenes/world/4b/bathroom.tres"),
	"study": preload("res://scenes/world/4b/study.tres"),
	"bedroom": preload("res://scenes/world/4b/bedroom.tres"),
	"living_room": preload("res://scenes/world/4b/living_room.tres"),
}


func _shadow_room(point: Vector3) -> String:
	return get_room_id_at(point)


func _shadow_priority(viewer: Vector3, lamp: Light3D) -> int:
	var room := _shadow_room(viewer)
	var source := str(lamp.get_meta("source_room", _shadow_room(lamp.global_position)))
	if room == source:
		return 0
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and gs.case_state != null and ROOMS.has(room):
		var definition: RoomDefinition = ROOMS[room]
		for door in definition.doors:
			if definition.doors[door] == source:
				return 1 if gs.case_state.mechanisms.get(door, {}).get("progress", 0.0) > 0.25 else 2
	return 2


func get_blueprint_rooms() -> Array[Dictionary]:
	var map: Array[Dictionary] = []
	var i18n := get_node("/root/I18n")
	for room: RoomDefinition in ROOMS.values():
		map.append({"id":room.room_id, "label":i18n.t(room.label_key), "rect":room.footprint})
	return map


func get_room_id_at(pos: Vector3, previous := "") -> String:
	var local := to_local(pos)
	if ROOMS.has(previous) and ROOMS[previous].contains(local, 0.12):
		return previous
	for id in ROOMS:
		if ROOMS[id].contains(local):
			return id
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
	var candle_pos := _socket("bedroom.candle").global_position + Vector3.UP * 0.22
	var mirror_pos := _socket("bathroom.mirror").to_global(Vector3(0, 0.45, 0.09))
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
