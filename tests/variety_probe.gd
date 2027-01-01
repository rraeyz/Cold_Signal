extends SceneTree
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, why: String) -> void:
	if not ok:
		push_error(why)
		errors += 1


func capture(id: String) -> void:
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://var-"+id+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	root.get_node("I18n").set_locale("tr")
	for cid in ["case_02_karasu","case_03_relay","case_complex_karasu"]:
		gs.start_case_by_id(cid)
		var state: CaseState = gs.case_state
		var game = preload("res://scenes/game/case_4b_main.tscn").instantiate()
		root.add_child(game)
		await physics_frame
		await physics_frame
		if game.opening:
			game.opening.finish()
		if game.has_meta("briefing_overlay"):
			game.get_meta("briefing_overlay").close_briefing()
		game.player.set_physics_process(false)
		game.player.ui_locked = false
		game.hud._process(.5)
		check(not game.hud._objective_lbl.visible,"Default HUD exposed the next action")
		var map = game.get_meta("blueprint_map")
		map.open_map()
		check(not map._lead.visible and not map._guided,"Default map exposes route")
		map.close_map()
		if cid=="case_02_karasu":
			var walk = game.apartment.get_node("WardWalk")
			walk.set_physics_process(false)
			walk.advance(walk.STOPS[0],0.,1.1)
			check(not walk.visible and walk.step==0,"Walk started without evidence")
			for id in ["clue_k2_evac_order","clue_k2_melted_clock"]:
				gs.dispatch({"type":"discover_clue","clue_id":id})
			walk.advance(walk.STOPS[2],0.,1.1)
			walk.advance(walk.STOPS[0],0.,.7)
			walk.advance(walk.STOPS[0],2.,.5)
			check(walk.visible and walk.step==0 and walk.dwell==0.,"Skipped or moving")
			game.player.global_position = Vector3(3.,0,1.6)
			game.player.camera.look_at(Vector3(4.36,.3,.82))
			await capture("walk")
			for point in walk.STOPS:
				var query := PhysicsShapeQueryParameters3D.new()
				query.collision_mask = 1
				query.shape = game.player._capsule_shape
				query.transform.origin = point+Vector3.UP*.88
				var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
				check(space.intersect_shape(query,1).is_empty(),"Blocked footprint "+str(point))
				check(not state.ward_gap_verified,"Premature interval")
				walk.advance(point,0.,1.1)
			var resumed := CaseState.new(gs.case_data)
			check(not walk.visible and resumed.deserialize(state.serialize()) and resumed.ward_gap_verified,"Lost interval")
		elif cid=="case_03_relay":
			var bank = game.apartment.find_child("Supply_b17",true,false)
			bank.interact()
			check(bank.closed and state.rescue=="unresolved","Early rescue")
			gs.dispatch({"type":"discover_clue","clue_id":CaseState.SLIP})
			gs.dispatch({"type":"trace_call","origin":"B-17"})
			gs.dispatch({"type":"dispatch_team","entrance":"adjacent"})
			check(bank.hold_seconds()>2.,"No live circuit")
			game.player.global_position = Vector3(0,0,-9.68)
			game.player.camera.look_at(bank.global_position)
			bank.handling.emit(.67)
			await capture("power")
			bank.handling.emit(0.)
			check(state.rescue=="team_sent","Release confirmed a rescue")
			bank.handling.emit(1.)
			bank.interact()
			var resumed := CaseState.new(gs.case_data)
			check(resumed.deserialize(state.serialize()) and resumed.rescue=="confirmed","Lost rescue")
		else:
			gs.dispatch({"type":"discover_clue","clue_id":"clue_cx_keycard_log"})
			game.review.open("clue_cx_relay_log")
			game.review.trace.select(0)
			await capture("trace")
		game.free()
		await process_frame
	print("Variety failures: ",errors)
	quit(int(errors>0))
