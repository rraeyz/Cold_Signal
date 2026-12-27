extends SceneTree

const LAYERS := preload("res://scripts/world/room_light_layers.gd")
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hud.hide()
	var actor := game.player
	actor.set_physics_process(false)
	actor.position = Vector3(.16,0,.54)
	actor.camera.look_at(Vector3(-.76,.29,-1.15))
	actor.flashlight_on = false
	actor._write_beam()
	var world: Apartment4B = game.apartment
	world._init_power(true)
	world._circuit.advance(1.,true)
	await physics_frame
	await physics_frame
	var manager := world.find_child("DynamicShadowManager",true,false) as DynamicShadowManager
	manager.set_process(false)
	var lamp := world.find_child("CeilingLight_Bathroom",true,false) as OmniLight3D
	var rooms := world.get_node("GeneratedApartment/Rooms")
	for room in LAYERS.BITS:
		var floor_mesh := rooms.get_node(room+"/Shell/Floor_"+room).find_children("*","MeshInstance3D",false,false)[0] as MeshInstance3D
		check(floor_mesh.layers == (1|LAYERS.BITS[room]),"Wrong floor mask "+room)
	for budget in [1,3,2,1]:
		manager.set_budget(budget)
		manager.update_shadows_now(.6)
		check(manager.get_active_shadow_count() == budget, "Exceeded shadow budget")
		for light in manager._candidates:
			var expected: int = light.get_meta("original_receivers" if light.shadow_enabled else "local_receivers",0)
			check(expected > 0 and light.light_cull_mask == expected,"Light receiver mismatch "+light.name)
	check(lamp.light_cull_mask == LAYERS.BITS.bathroom,"Bathroom lamp escaped room")
	check(world.live_mirror.layers == 16,"Reflection recursion")
	for silhouette in get_nodes_in_group("photo_anomalies"):
		check(silhouette.layers == 2,"Photograph layer changed")
	if DisplayServer.get_name() != "headless":
		for light in world.find_children("*","Light3D",true,false):
			light.visible = light == lamp
		var local := lamp.light_cull_mask
		for mode in ["control","isolated"]:
			lamp.light_cull_mask = 1 if mode == "control" else local
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://spill_"+mode+".png")
	game.free()
	await process_frame
	print("Spill failures: ",errors)
	quit(int(errors>0))
