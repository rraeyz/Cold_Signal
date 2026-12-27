extends SceneTree

var failures := 0
var actor: FPSController
var salt: Interactable


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func aim(offset: Vector3) -> void:
	actor.camera.look_at(salt.global_position + offset)
	actor.current_interactable = actor._pick_contact()
	actor._apply_flashlight_visuals()
	actor._sample_beam(1.)
	actor._write_beam()
	actor._update_uv_surfaces(1.)


func frame(tag: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://salt_"+tag+".png")


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var game: Case4BMain = load("res://scenes/game/case_4b_main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hud.hide()
	actor = game.player
	actor.set_physics_process(false)
	salt = game.apartment.interactables[EvidenceRules.SALT]
	var state: CaseState = gs.case_state
	await physics_frame
	await physics_frame
	actor.flashlight_on = true
	actor.uv_mode = true
	actor.position = Vector3(0,0,3.29)
	aim(Vector3.ZERO)
	check(actor.current_interactable != salt and not state.is_clue_discovered(EvidenceRules.SALT),"Closed door bypass")
	actor.position = Vector3(0,0,1.05)
	actor.uv_mode = false
	actor.camera.fov = 58
	aim(Vector3.ZERO)
	await frame("standing")
	check(actor.try_interact().ok and not state.is_clue_discovered(EvidenceRules.SALT),"Plain interaction bypass")
	actor.is_crouching = true
	actor.head.position.y = FPSController.CROUCH_EYE_H
	actor.camera.fov = 48
	aim(Vector3(-.32,0,0))
	check(actor.try_interact().ok and not state.is_clue_discovered(EvidenceRules.SALT),"Undisturbed line credited")
	aim(Vector3(.072,0,.177))
	await frame("close")
	check(actor.try_interact().ok and state.is_clue_discovered(EvidenceRules.SALT),"Dragged grains not recognised")
	check(not state.get_clue_badges(EvidenceRules.SALT).has("uv"),"Unlit mark granted UV badge")
	actor.uv_mode = true
	aim(Vector3.ZERO)
	await frame("uv")
	check(state.get_clue_badges(EvidenceRules.SALT).has("uv"),"UV verification missing")
	game.free()
	await process_frame
	print("Salt probe failures: ", failures)
	quit(int(failures>0))
