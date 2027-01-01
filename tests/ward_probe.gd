extends SceneTree

var errors := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _initialize() -> void:
	call_deferred("_run")


func frame(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://ward_"+id+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_02_karasu")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hud.hide()
	var actor := game.player
	actor.set_physics_process(false)
	var world: KarasuWard4 = game.apartment
	actor.camera.fov = 70
	actor.flashlight_on = true
	await physics_frame
	var clock := world.find_child("WardClock",true,false) as AssetSlot
	if clock.loaded_real_asset:
		var dial := preload("res://scripts/world/stopped_dials.gd")
		for i in 2:
			var hand := clock.find_child(dial.CLOCKS["bedroom.nightstand.alarm"][i],true,false)
			check(absf(rad_to_deg(dial.direction(clock,hand))-dial.READING[i])<.1,"Ward clock reading")
	var storm := world.find_child("AtmosphereFX",true,false).storm as StormLightning
	storm.set_process(false)
	check(storm.windows.size()==2,"Window lighting")
	for id in ["Win_Obs_E","Win_Office_N"]:
		var pane := world.find_child(id,true,false) as MeshInstance3D
		check(pane.material_override.get_shader_parameter("ward_yard") == true,"Missing boiler yard")
		check(pane.has_node("SecuritySash") and pane.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Opaque rain shadow")
	var cot := world.find_child("IsolationCot",true,false)
	var space := world.get_world_3d().direct_space_state
	var bed_ray := PhysicsRayQueryParameters3D.create(Vector3(4.5,1.4,-.78),Vector3(4.5,.05,-.78),1)
	check(space.intersect_ray(bed_ray).get("collider")==cot,"Missing mattress collision")
	var aisle := PhysicsRayQueryParameters3D.create(Vector3(1.82,.52,0),Vector3(5.29,.52,0),1)
	check(space.intersect_ray(aisle).is_empty(),"Aisle obstructed")
	# Allow the player to pass the foot of the cot without lining up exactly.
	var passage := PhysicsShapeQueryParameters3D.new()
	passage.shape = actor._capsule_shape
	passage.collision_mask = 1
	passage.motion = Vector3(0, 0, -1.7)
	for x in [3.04, 3.18, 3.32]:
		passage.transform.origin = Vector3(x, FPSController.STAND_CAPSULE_H * .5, .05)
		check(space.cast_motion(passage)[0] >= 1.0, "Archive approach blocked at x=" + str(x))
	for id in ["clue_k2_fire_report","clue_k2_salvage_manifest"]:
		var target: Interactable = world.interactables[id]
		var ray := PhysicsRayQueryParameters3D.create(Vector3(4.13,1.55,-2.84),target.global_position,3)
		ray.collide_with_areas = true
		check(space.intersect_ray(ray).get("collider")==target,"Cannot pick "+id)
	var origin := Vector3(-3.35,.85,-.65)
	var station := world.find_child("HydroStation",true,false) as Node3D
	check(station != null and (station.to_global(Vector3(0,.728,.56))-Vector3(-3.35,.728,-.65)).length()<.001,"Dish alignment")
	check(is_equal_approx(world.get_ambient_temperature_c(origin),-3.),"Cold spot misaligned")
	check(world.get_shadow_casting_world_light_count()<=3,"Shadow budget exceeded")
	var query := PhysicsRayQueryParameters3D.create(Vector3(-2.03,1.55,-.42),origin,3)
	query.collide_with_areas = true
	var hit := world.get_world_3d().direct_space_state.intersect_ray(query)
	check(hit.get("collider") == world.interactables["clue_k2_ritual_altar"],"Cannot reach tray")
	for view in [
		["archive",Vector3(4.13,0,-2.84),Vector3(4.23,.76,-3.69)],
		["hydro",Vector3(-1.92,0,-.38),Vector3(-3.5,1.27,-.67)],
		["origin",Vector3(-2.46,0,-1.18),Vector3(-3.35,.82,-.65)],
		["obs",Vector3(2.20,0,.21),Vector3(4.65,1.,-.75)],
		["side",Vector3(3.64,0,1.13),Vector3(4.77,.81,-.70)]
	]:
		actor.position = view[1]
		actor.camera.look_at(view[2])
		await physics_frame
		actor._sample_beam(1.)
		actor._write_beam()
		await frame(view[0])
	actor.flashlight_on = false
	actor._write_beam()
	await frame("moon")
	storm.trigger_strike()
	await frame("flash")
	storm._process(.5)
	actor.flashlight_on = true
	actor.position = Vector3(.03,0,.66)
	actor.camera.look_at(Vector3(-.44,0,-.22))
	actor.uv_mode = true
	actor._apply_flashlight_visuals()
	actor._sample_beam(1.)
	actor._write_beam()
	actor._update_uv_surfaces(1.)
	await frame("trace")
	for i in 7:
		var trace := world.find_child("UVFootprint_%02d"%i,true,false) as UVRevealSurface
		check(trace.pattern_kind == ("left_sole" if i%2==0 else "right_sole"),"Gait")
		check(trace.clue_id.is_empty(),"Remote evidence shortcut")
		check(trace.global_basis.z.dot(Vector3.UP)>.99,"Print not flat")
		if i==6:
			check(trace.global_basis.y.dot(Vector3.LEFT)>.9,"Last step reversed")
	check(gs.case_state.get_clue_badges("clue_k2_ritual_altar").is_empty(),"UV through door")
	gs.settings.guided_play = true
	gs.settings.show_objectives = true
	root.get_node("I18n").set_locale("tr")
	var barrier := world.find_child("UV_K2Quarantine",true,false) as UVRevealSurface
	var footprint := world.find_child("UVFootprint_06",true,false) as UVRevealSurface
	var state: CaseState = gs.case_state
	check(not state.ash_views.has("sole"),"Saw print through closed door")
	check(not gs.dispatch({"type":"match_ash","toward":"intake"}).ok,"Premature inference")
	var door: Interactable = world.interactables.door_hydro
	for view in ["east","west","sole"]:
		if view=="west":
			door.set_open_visual(true,true,false)
			await physics_frame
			await physics_frame
		actor.position = Vector3(.01,0,-.78) if view=="east" else Vector3(-2.05,0,-.7)
		actor.camera.look_at(footprint.global_position if view=="sole" else barrier.global_position)
		actor._sample_beam(1.)
		actor._write_beam()
		actor._update_uv_surfaces(1.)
		await frame(view)
		check(state.ash_views.has(view),"Trace missing "+view)
	var notebook := game.get_meta("field_notebook") as FieldNotebookOverlay
	notebook.open_notebook()
	check(notebook._ash.visible,"No ash comparison")
	await frame("diagram")
	notebook._west.pressed.emit()
	check(not state.ash_verified,"Wrong direction accepted")
	notebook._east.pressed.emit()
	check(state.ash_verified,"Correct direction rejected")
	notebook.close_notebook()
	var copy := CaseState.new(gs.case_data)
	var snapshot := state.serialize()
	check(copy.deserialize(snapshot) and copy.ash_verified,"Ash not restored")
	snapshot.ash_views.erase("west")
	check(not copy.deserialize(snapshot),"Missing view loaded")
	var reader := game.get_meta("document_reader") as DocumentReaderOverlay
	for id in DocumentReaderOverlay.WARD_DOCUMENTS:
		var result: Dictionary = world.interactables[id].interact()
		check(reader.visible and reader.active_clue_id==id and not result.open_inspect_3d,"World document "+id)
		reader.close_document()
	for player in world.ambient_players:
		player.stop()
	await create_timer(.15).timeout
	game.free()
	await process_frame
	print("Ward failures: ", errors)
	quit(int(errors>0))
