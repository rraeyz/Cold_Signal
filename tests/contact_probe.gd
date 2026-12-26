extends SceneTree
## Exercise actual physics queries with occlusion, angular tolerance and pose changes.

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func _initialize() -> void:
	call_deferred("_run")


func _box(body: StaticBody3D, pos: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	body.position = pos
	root.add_child(body)


func _run() -> void:
	root.get_node("GameSession").start_case_by_id("case_01_4b")
	var player := FPSController.new()
	root.add_child(player)
	player.set_physics_process(false)
	player.position = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	var eye := player.camera.global_position
	var target := Interactable.new()
	target.kind = "faucet"
	target.target_id = "probe"
	_box(target, eye + Vector3.FORWARD * 1.2, Vector3.ONE * 0.18)
	var barrier := StaticBody3D.new()
	_box(barrier, eye + Vector3.RIGHT * 5, Vector3(1, 2, 0.08))
	await physics_frame
	await physics_frame
	player._update_interaction_hover()
	check(player.current_interactable == target, "Visible target")
	barrier.position = eye + Vector3.FORWARD * 0.6
	await physics_frame
	await physics_frame
	check(not player.try_interact().ok, "Stale command accepted")
	player._update_interaction_hover()
	check(player.current_interactable == null, "Wall must clear prompt")
	barrier.position = Vector3(0.62, 1.34, 0.0)
	await physics_frame
	await physics_frame
	check(not player.can_stand_up(), "Off-axis overhead obstruction")
	barrier.position.x = 5.0
	target.position.z = -1.72
	target.kind = "drawer"
	await physics_frame
	await physics_frame
	check(player.can_stand_up() and player._pick_contact() == null, "Drawer beyond reach")
	target.kind = "door"
	check(player._pick_contact() == target, "Door surface within reach despite pivot")
	target.position = eye + Vector3(0.034, 0, -1)
	target.kind = "clue"
	(target.get_child(0).shape as BoxShape3D).size = Vector3.ONE * 0.018
	await physics_frame
	await physics_frame
	check(player._pick_contact() == target, "Small target within cone")
	target.position.x = 0.1
	await physics_frame
	await physics_frame
	check(player._pick_contact() == null, "Outside cone")
	player.free()
	target.free()
	barrier.free()
	print("Contact probe: ", failures, " failures")
	quit(int(failures > 0))
