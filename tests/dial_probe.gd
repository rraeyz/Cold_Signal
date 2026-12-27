extends SceneTree

const Dials := preload("res://scripts/world/stopped_dials.gd")
var failed := false


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, msg: String) -> void:
	if not ok:
		failed = true
		push_error(msg)


func _run() -> void:
	root.get_node("GameSession").start_case_by_id("case_01_4b")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	game.player.set_physics_process(false)
	game.set_process(false)
	game.hud.hide()
	await physics_frame
	var apt := game.apartment as Apartment4B
	var animator := apt.animator
	animator.set_process(false)
	var rocker := apt.placements["living_room.rocker"]
	var start := rocker.rotation
	animator._process(.35)
	check(rocker.rotation.is_equal_approx(start),"Chair moved before impulse")
	animator.start_rocking()
	animator._process(.25)
	check(not rocker.rotation.is_equal_approx(start),"No impulse")
	animator._process(6.)
	check(rocker.rotation.is_equal_approx(start),"Rocker did not settle")
	var camera := game.player.camera
	if DisplayServer.get_name() != "headless":
		game.player.position = Vector3(2.02,0,0)
		game.player.rotation.y = -PI/2
		game.player.head.rotation.x = -.15
		camera.fov = 75
		await shot("room")
	for key in Dials.CLOCKS:
		var slot := apt.placements[key]
		if not slot.loaded_real_asset:
			check("--strict" not in OS.get_cmdline_user_args(),"Model missing")
			continue
		var clear := false
		for mi in slot.find_children("*","MeshInstance3D",true,false):
			for idx in mi.mesh.get_surface_count():
				var mat: StandardMaterial3D = mi.get_active_material(idx)
				if mat.resource_name.to_lower().ends_with("_glass"):
					clear = mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and mat.albedo_color.a < .2
		check(clear,"Opaque dial glass")
		for i in 2:
			var hand := slot.find_child(Dials.CLOCKS[key][i],true,false) as MeshInstance3D
			var angle := rad_to_deg(Dials.direction(slot,hand))
			print(key," ",hand.name," ",angle)
			check(absf(angle-Dials.READING[i])<.05,"Incorrect hand angle")
			if i == 0 and DisplayServer.get_name() != "headless":
				var normal := slot.global_basis.z.normalized()
				camera.global_transform = Transform3D(slot.global_basis.orthonormalized(),hand.global_position+normal*.72)
				camera.fov = 42 if key.begins_with("living") else 20
				game.player._sample_beam(1.)
				game.player._write_beam()
				await shot(key)
	game.free()
	await process_frame
	quit(int(failed))


func shot(id: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://dial_" + id + ".png")
