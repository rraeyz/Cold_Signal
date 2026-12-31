extends SceneTree
## A continuous, collision-checked walk from the actual spawn. No clue grants.
const STEP := .20
const ROUTE := [
	"hub_brief","keycard_log","door_wing_apt","salt_threshold","stopped_clock",
	"cursed_relic","serial_manifest","mirror_echo","door_wing_ward","ward_chart",
	"hydro_scorch","door_wing_gen","turbine_fuel","door_relay_vault","relay_log","roof_antenna"
]
var game: Case4BMain
var actor: FPSController
var space: PhysicsDirectSpaceState3D
var capsule := PhysicsShapeQueryParameters3D.new()
var distance := 0.
var gs: Node


func _initialize() -> void:
	call_deferred("_run")


func _center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x*STEP,0.,cell.y*STEP)


func _path(target: Interactable, aim: Vector3) -> Array[Vector2i]:
	var start := Vector2i(roundi(actor.position.x/STEP),roundi(actor.position.z/STEP))
	var queue: Array[Vector2i] = [start]
	var parent := {start:start}
	var i := 0
	while i < queue.size():
		var cell := queue[i]
		i += 1
		var base := _center(cell)
		var eye := base + Vector3.UP*FPSController.STAND_EYE_H
		if eye.distance_to(aim) < 2.4:
			var ray := PhysicsRayQueryParameters3D.create(eye,aim,3,[actor.get_rid()])
			ray.hit_from_inside = true
			var hit := space.intersect_ray(ray)
			if hit.get("collider")==target and eye.distance_to(hit.position)<target.contact_distance()-.005:
				var steps: Array[Vector2i] = []
				while cell != start:
					steps.push_front(cell)
					cell = parent[cell]
				steps.push_front(start)
				return steps
		for direction in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next: Vector2i = cell+direction
			if parent.has(next):
				continue
			var end := _center(next)
			var ground := PhysicsRayQueryParameters3D.create(end+Vector3.UP*.055,end-Vector3.UP*.05,1)
			if space.intersect_ray(ground).is_empty():
				continue
			capsule.transform.origin = end+Vector3.UP*.88
			capsule.motion = Vector3.ZERO
			if not space.intersect_shape(capsule,1).is_empty():
				continue
			capsule.transform.origin = base+Vector3.UP*.88
			capsule.motion = end-base
			if space.cast_motion(capsule)[0] >= 1.:
				parent[next] = cell
				queue.append(next)
	print("No route from ",actor.position," to ",aim," cells ",i)
	return []


func _visit(key: String) -> bool:
	var id := key if key.begins_with("door_") else "clue_cx_"+key
	var target: Interactable = game.apartment.interactables[id]
	var shape: CollisionShape3D = target.find_children("*","CollisionShape3D",true,false)[0]
	var aim := shape.global_position
	var steps := _path(target,aim)
	if steps.is_empty():
		return false
	for cell in steps:
		var shift := _center(cell)-actor.position
		if shift.length() > STEP+.003:
			return false
		var collision := actor.move_and_collide(shift)
		if collision != null:
			print("Blocked ",collision.get_collider().get_path()," at ",actor.position)
			return false
		distance += shift.length()
	actor.camera.look_at(aim)
	actor.current_interactable = actor._pick_contact()
	print(key," at ",actor.position," contact ",actor.current_interactable)
	if actor.current_interactable != target:
		return false
	if key=="salt_threshold":
		actor.uv_mode = true
		actor.flashlight_on = true
		actor._apply_flashlight_visuals()
		actor._update_uv_surfaces(1.)
		actor.uv_mode = false
		actor._apply_flashlight_visuals()
		return gs.case_state.get_clue_badges(id).has("uv")
	if key=="mirror_echo":
		actor.select_tool(FPSController.TOOL_CAMERA)
		var exposure := actor.capture_photo()
		for frame in 10:
			if not actor._pending_exposure:
				break
			await process_frame
		actor.select_tool(FPSController.TOOL_INSPECT)
		if not exposure.ok or gs.case_state.photos.is_empty():
			return false
		var photo: Dictionary = gs.case_state.photos.back()
		print("Mirror photo ",photo.clue_id," silhouette ",photo.has_silhouette)
		return photo.clue_id==id and photo.has_silhouette and gs.case_state.get_clue_badges(id).has("photo")
	if key=="cursed_relic":
		actor.select_tool(FPSController.TOOL_EMF)
	var result := actor.try_interact()
	actor.select_tool(FPSController.TOOL_INSPECT)
	if not result.ok:
		print(result)
		return false
	if target.kind=="door":
		for frame in 140:
			await physics_frame
			if target.travel >= 1.:
				return true
		print("Blocked door ",target.travel)
		return false
	var reader: DocumentReaderOverlay = game.get_meta("document_reader")
	if reader.visible:
		reader.close_document()
	if game.inspect_overlay.is_open:
		game.inspect_overlay.close_overlay()
	if key == "relay_log":
		if not game.review.visible or gs.case_state.is_clue_discovered(id):
			return false
		var trace = game.review.trace
		for index in [0,1,3]:
			trace.select(index)
		if trace.verdict()!="field.dead":
			return false
		game.review.confirm()
		if gs.case_state.is_clue_discovered(id):
			return false
		trace.select(1)
		trace.select(2)
		trace.select(4)
		game.review.confirm()
	if game.radio_tuner.is_open:
		game.radio_tuner.close_tuner()
	await physics_frame
	return gs.case_state.is_clue_discovered(id)


func _submit() -> bool:
	var board := game.evidence_board as EvidenceBoardUI
	board.open_board()
	for q in gs.case_data.final_questions:
		var widgets: Dictionary = board._question_widgets[q.id]
		var menu: OptionButton = widgets.option_btn
		for j in menu.item_count:
			if menu.get_item_metadata(j)==q.correct_option:
				menu.select(j)
		for key in q.supporting_clues:
			if not widgets.checks.has(key):
				return false
			widgets.checks[key].button_pressed = true
	board._on_submit_report()
	return gs.case_state.report_submitted and game.closure_screen.visible


func _run() -> void:
	gs = root.get_node("GameSession")
	gs.start_case_by_id("case_complex_karasu")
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
	var failures := []
	for key in ROUTE:
		if not await _visit(key):
			failures.append(key)
			break
	var count: int = gs.case_state.get_discovered_clue_count()
	var accepted := count == 12 and _submit()
	print("Final report accepted: ",accepted)
	if not accepted:
		failures.append("report")
	print("Walked ",distance," m, clues ",count," failures: ",failures)
	game.free()
	await process_frame
	quit(int(not failures.is_empty()))
