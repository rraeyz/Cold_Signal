extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hud.hide()
	var actor := game.player
	actor.set_physics_process(false)
	actor.position = Vector3(0,0,-2.85)
	actor.head.position.y = 1.66
	actor.head.rotation.x = -.15
	actor.camera.fov = 75
	await physics_frame
	await physics_frame
	var world := game.apartment
	var bench = world.bench
	check(not bench.live,"Unpowered scope lit")
	for view in ["dark","power","detail"]:
		if view == "power":
			gs.dispatch({"type":"set_power_on","on":true})
			world.set_receiver_dial(890)
			check(bench.live and bench.trace.get_shader_parameter("lock_amount")==0.,"Noise missing")
			world.set_receiver_dial(1047)
			check(bench.trace.get_shader_parameter("lock_amount")==1.,"Carrier missing")
			world.play_radio_tape_audio()
		if view == "detail":
			actor.position = Vector3(.35,0,-3.67)
			actor.camera.fov = 48
			actor.camera.look_at(Vector3(.28,1.15,-5.12))
		if DisplayServer.get_name() != "headless":
			actor._sample_beam(1.)
			actor._write_beam()
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://bench_"+view+".png")
	bench.play()
	var first: float = bench.feed.rotation.z
	var second: float = bench.takeup.rotation.z
	bench._process(.3)
	check(absf(angle_difference(second,bench.takeup.rotation.z)) > absf(angle_difference(first,bench.feed.rotation.z)), "Reel speed ratio")
	gs.dispatch({"type":"set_radio_plug","connected":false})
	check(not bench.live and not bench.is_processing(),"Unplug did not stop transport")
	game.free()
	await process_frame
	print("Bench failures: ",failures)
	quit(int(failures>0))
