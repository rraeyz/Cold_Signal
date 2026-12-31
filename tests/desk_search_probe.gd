extends SceneTree
var errors := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, msg: String) -> void:
	if not ok:
		print("FAIL ",msg)
		errors += 1


func run() -> void:
	if not ResourceLoader.exists(AssetSlot.model_path("metal_office_desk")):
		print("Desk mesh test requires the real model pack")
		quit()
		return
	var session := root.get_node("GameSession")
	for spec in [["case_00_tutorial",BureauTraining,6],["case_03_relay",KarasuRelay,6],["case_complex_karasu",KarasuComplex,18]]:
		session.start_case_by_id(spec[0])
		var w: Node3D = spec[1].new()
		root.add_child(w)
		var actor := FPSController.new()
		w.add_child(actor)
		actor.set_physics_process(false)
		var all := w.find_children("Drawer_*","Interactable",true,false)
		check(all.size()==spec[2],"drawer count "+str(all.size()))
		await physics_frame
		await physics_frame
		for drawer: Interactable in all:
			var mark := drawer.get_parent().find_children("*","Interactable",false,false)
			if mark.size()!=2:
				continue
			var clue: Interactable = mark[1]
			var origin: Vector3 = clue.global_position
			var face: Vector3 = drawer.get_child(0).global_position
			actor.position = face+drawer.global_basis.z*.84
			actor.position.y = .014
			actor.camera.look_at(face)
			actor.current_interactable = actor._pick_contact()
			print(drawer.name," eye ",actor.global_position," target ",face)
			check(actor.current_interactable==drawer and clue.collision_layer==0,"closed "+drawer.name)
			if actor.current_interactable!=drawer:
				continue
			actor.try_interact()
			await create_timer(.85).timeout
			check(drawer.travel==1. and origin.distance_to(clue.global_position)>.3,"extend "+drawer.name)
			actor.camera.look_at(clue.global_position)
			actor.current_interactable = actor._pick_contact()
			check(actor.current_interactable==clue,"print reach "+clue.target_id)
			if actor.current_interactable==clue:
				actor.try_interact()
				check(session.case_state.board_cards.has("note:"+clue.target_id),"add note")
			drawer.interact()
			await create_timer(.85).timeout
			check(drawer.travel==0. and clue.collision_layer==0,"retract "+drawer.name)
		w.free()
		await process_frame
	print("Desk search failures: ",errors)
	quit(int(errors>0))
