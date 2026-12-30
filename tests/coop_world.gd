extends "res://tests/routes_complex.gd"
## Run with bash tools/test_coop.sh --world after importing the 3D assets.
var net: CoopNetwork

func wait_until(cb: Callable) -> bool:
	var end := Time.get_ticks_msec()+105000
	while not cb.call():
		if Time.get_ticks_msec()>end:
			return false
		await process_frame
	return true

func _run() -> void:
	gs = root.get_node("GameSession")
	net = root.get_node("CoopNet")
	var host := OS.get_cmdline_user_args()[0]=="host"
	var port := int(OS.get_cmdline_user_args()[1])
	if host:
		if net.host_listen_server(port)!=OK:
			quit(1)
			return
		print("Host ready")
		if not await wait_until(func(): return net.squad_peers.size()==2) or not net.deploy():
			quit(1)
			return
	else:
		net.join_listen_server("127.0.0.1",port)
		await net.deployed
	game = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	actor = game.player
	actor.set_physics_process(false)
	space = actor.get_world_3d().direct_space_state
	capsule.collision_mask = 1
	capsule.shape = actor._capsule_shape
	await physics_frame
	await physics_frame
	game.get_meta("briefing_overlay").close_briefing()
	game._sync_input_lock()
	var items: Dictionary = game.apartment.interactables
	var ok := true
	if host:
		for key in ["hub_brief","keycard_log","door_wing_ward","ward_chart"]:
			if not await _visit(key):
				ok=false
				break
		ok = ok and await wait_until(func(): return gs.case_state.is_clue_discovered("clue_cx_relay_log"))
		ok = ok and await wait_until(func(): return items.door_relay_vault.travel==1)
	else:
		ok = await wait_until(func(): return gs.case_state.is_clue_discovered("clue_cx_ward_chart"))
		for id in ["door_wing_gen","door_relay_vault","shortcut_bath_isolation","shortcut_study_ward"]:
			ok = ok and not items[id].is_locked
		for key in ["door_wing_gen","turbine_fuel","door_relay_vault","relay_log"]:
			if not await _visit(key):
				ok=false
				break
		await create_timer(1.).timeout
	ok = ok and gs.case_state.get_discovered_clue_count()==5
	print(OS.get_cmdline_user_args()[0]," world passed: ",ok," ",gs.case_state.discovered_clues.keys())
	net.disconnect_session()
	game.free()
	await process_frame
	quit(int(not ok))
