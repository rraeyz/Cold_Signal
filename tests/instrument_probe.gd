extends SceneTree
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, msg: String) -> void:
	if not ok:
		errors += 1
		push_error(msg)


func shot(id: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://tool_"+id+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	root.get_node("I18n").set_locale("tr")
	var actor := FPSController.new()
	root.add_child(actor)
	actor.set_physics_process(false)
	actor.position = Vector3.ZERO
	actor.rotation = Vector3.ZERO
	actor.head.rotation = Vector3.ZERO
	var hud := InvestigationHUD.new()
	root.add_child(hud)
	hud.bind_player(actor)
	var rig := actor.instruments
	var wall := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.,2.,.03)
	col.shape = box
	wall.add_child(col)
	wall.position = Vector3(0,1.,-2.)
	root.add_child(wall)
	await physics_frame
	var sight := actor.camera.global_transform
	actor.select_tool(3)
	actor.current_emf_level = 4
	actor.emf_updated.emit(4)
	rig.advance(.18,actor)
	check(rig.meter.visible and rig.raised>=.999,"Raise")
	check(rig.viewport.world_3d!=actor.get_world_3d() and rig.viewport.world_3d!=actor.photo_viewport.world_3d,"World leak")
	check(rig.lamps[3].emission_energy_multiplier>1. and rig.lamps[4].emission_energy_multiplier==0.,"Lamp count")
	await shot("meter")
	wall.position.z = -.14
	await physics_frame
	await physics_frame
	rig.advance(.5,actor)
	check(rig.clearance>.06 and actor.camera.global_transform==sight,"Retraction changed sight")
	await shot("wall")
	actor.select_tool(1)
	rig.advance(.05,actor)
	actor.select_tool(2)
	rig.advance(.07,actor)
	check(rig.meter.visible and rig.raised<.1,"Early swap")
	rig.advance(.02,actor)
	rig.advance(.18,actor)
	check(rig.camera.visible and not rig.meter.visible,"Last requested tool lost")
	wall.position.z = -2.
	await physics_frame
	await physics_frame
	rig.advance(.4,actor)
	await shot("camera")
	actor._pending_exposure = true
	actor.select_tool(3)
	rig.advance(.5,actor)
	check(rig.camera.visible,"Exposure interrupted")
	actor._pending_exposure = false
	actor.set_ui_locked(true)
	rig.advance(.2,actor)
	check(not rig.screen.visible,"Screen leak")
	actor.set_ui_locked(false)
	actor.select_tool(1)
	rig.advance(.2,actor)
	check(not rig.screen.visible,"Instrument still visible")
	hud.free()
	actor.free()
	wall.free()
	await create_timer(.4).timeout
	print("Instrument failures: ",errors)
	quit(int(errors>0))
