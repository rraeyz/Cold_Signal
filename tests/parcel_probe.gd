extends SceneTree

var errors := 0
var player: FPSController
var target: Interactable


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func capture(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	player.camera.look_at(target.global_position)
	player._sample_beam(1.)
	player._write_beam()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://parcel_"+id+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	player = game.player
	game.set_process(false)
	player.set_physics_process(false)
	game.hud.hide()
	player.position = Vector3(3.04,0,-3.68)
	player.head.position.y = FPSController.CROUCH_EYE_H
	player.camera.fov = 56
	target = game.apartment.interactables[EvidenceRules.BRASS]
	var origin := target.global_position
	await physics_frame
	await physics_frame
	check(target.covered() and not gs.case_state.stamp_seen,"Parcel was already open")
	if DisplayServer.get_name() != "headless":
		player.position = Vector3(3.78,0,-2.96)
		player.head.position.y = 1.66
		player.camera.rotation = Vector3.ZERO
		player.head.rotation.x = -.15
		player.camera.fov = 75
		await room_shot("entry")
		player.position = Vector3(3.17,0,-3.42)
		player.camera.look_at(Vector3(4.76,.89,-4.53))
		await room_shot("bed")
		player.position = Vector3(3.04,0,-3.68)
		player.head.position.y = FPSController.CROUCH_EYE_H
		player.camera.fov = 56
	await capture("closed")
	player.position = target.get_parent().to_global(Vector3(0,0,.675))
	await physics_frame
	check(target.interact().ok and not target.interact().ok,"Repeated pull")
	for tick in 105:
		await physics_frame
		if target.blocked:
			break
	check(target.blocked and target.travel > .01 and target.travel < .95,"No partial stop at player's capsule")
	var fraction := target.travel
	print("Obstruction stopped pull at ",fraction)
	var state: CaseState = gs.case_state
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(state.serialize()))
	check(state.deserialize(snapshot),"Mid-pull save rejected")
	target.restore_from_state()
	await physics_frame
	await physics_frame
	check(is_equal_approx(target.travel,fraction) and target.blocked,"Reload moved through blocker")
	check(not state.observations.has("brass_seen"),"Pull awarded evidence")
	player.position = Vector3(3.04,0,-3.68)
	for tick in 120:
		await physics_frame
		if not target.covered():
			break
	check(target.global_position.is_equal_approx(origin+target.global_basis.z*.30),"Incorrect end pose")
	check(not target.blocked and not target.covered(),"Did not resume")
	await capture("open")
	player.position = Vector3(3.02,0,-3.88)
	await capture("detail")
	check(target.interact().get("open_inspect_3d",false),"No inspection after pull")
	check(state.observations.has("brass_seen") and not state.is_clue_discovered(EvidenceRules.BRASS),"Incorrect identity after unwrapping")
	game.free()
	await process_frame
	print("Parcel probe: ",errors," failures")
	quit(int(errors>0))


func room_shot(id: String) -> void:
	player._sample_beam(1.)
	player._write_beam()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://bed_"+id+".png")
