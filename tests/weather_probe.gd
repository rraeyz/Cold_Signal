extends SceneTree

var errors := 0
var rolls := 0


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
	root.get_texture().get_image().save_png("user://storm_"+id+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false) # Hold the injected tension at exactly 100 during rendering.
	game.hud.hide()
	var actor := game.player
	actor.set_physics_process(false)
	actor.position = Vector3(2.02,0,0)
	actor.rotation.y = -PI*.5
	actor.camera.fov = 75
	actor.flashlight_on = false
	actor._write_beam()
	var world: Apartment4B = game.apartment
	var storm := world.storm
	storm.set_process(false)
	storm.thunder_rolled.connect(func(): rolls+=1)
	await process_frame
	await physics_frame
	check(get_nodes_in_group("storm_controllers").size()==1,"Two storm clocks")
	check(storm.glass.size()==1 and storm.windows.size()==3,"Missing rain or moonlight")
	var steady: bool = gs.settings.get("steady_lights",false)
	gs.settings.steady_lights = false
	var pane := storm.glass[0]
	var rain := world.ambient_players[0].stream
	if rain != null:
		check(rain.loop and absf(rain.get_length()-18.) < .05,"Invalid rain loop")
	gs.case_state.tension = 100.
	await process_frame
	await process_frame
	check(is_equal_approx(pane.get_shader_parameter("rain_intensity"),1.45),"Tension did not strengthen rain")
	await frame("night")
	storm.trigger_strike(.9)
	check(is_equal_approx(pane.get_shader_parameter("sky_flash"),1.),"Sky stayed dark")
	check(storm._flash_light.light_energy == 0.,"Global flash leaked into interior")
	for spot: SpotLight3D in storm.windows:
		check(spot.light_energy > storm.windows[spot],"No light through window")
	await frame("peak")
	storm._process(.15)
	check(storm._strength == 0.,"No interstroke pause")
	storm._process(.1)
	check(storm._strength > .5 and storm._strength < 1.,"Missing return stroke")
	storm._process(.2)
	for spot: SpotLight3D in storm.windows:
		check(is_equal_approx(spot.light_energy,storm.windows[spot]),"Light did not recover")
	check(rolls == 0,"Thunder came early")
	storm._process(.5)
	check(rolls == 1,"Missing thunder")
	gs.settings.steady_lights = true
	storm.trigger_strike(.5)
	check(is_zero_approx(storm._strength),"Accessibility setting ignored")
	storm._process(.7)
	check(rolls==2 and world.get_shadow_casting_world_light_count()<=3,"Thunder or shadow regression")
	gs.settings.steady_lights = steady
	storm._thunder_player.stop()
	for player in world.ambient_players:
		player.stop()
	await create_timer(.15).timeout
	game.free()
	await process_frame
	print("Weather failures: ",errors)
	quit(int(errors>0))
