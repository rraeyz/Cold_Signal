extends SceneTree
## 4B walkable-space and first-contact audit. Run in a disposable user profile.

const DOORS := ["door_entry_4b", "door_study", "door_bathroom", "door_living", "door_bedroom"]
const STEP := 0.10
var space: PhysicsDirectSpaceState3D
var apt: Node3D
var capsule := PhysicsShapeQueryParameters3D.new()
var failures: Array[String] = []
var predecessors := {}
var report := {"stages": [], "contacts": {}}


func _initialize() -> void:
	call_deferred("_run")


func _center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * STEP, 0.88, cell.y * STEP + 0.05)


func _reachable(origin := Vector3.INF) -> Array[Vector2i]:
	predecessors.clear()
	var spawn: Vector3 = apt.get_spawn_position() if origin == Vector3.INF else origin
	var queue: Array[Vector2i] = [Vector2i(roundi(spawn.x / STEP), roundi((spawn.z - 0.05) / STEP))]
	capsule.transform = Transform3D(Basis.IDENTITY, _center(queue[0]))
	capsule.motion = Vector3.ZERO
	if not space.intersect_shape(capsule, 1).is_empty():
		failures.append("spawn obstructed")
		return []
	var seen := {queue[0]: true}
	var i := 0
	while i < queue.size():
		var cell := queue[i]
		i += 1
		var start := _center(cell)
		for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := cell + direction
			if seen.has(next):
				continue
			var finish := _center(next)
			var floor_ray := PhysicsRayQueryParameters3D.create(finish - Vector3.UP * 0.81, finish - Vector3.UP * 0.97, 1)
			if space.intersect_ray(floor_ray).is_empty():
				seen[next] = false
				continue
			capsule.transform = Transform3D(Basis.IDENTITY, finish)
			capsule.motion = Vector3.ZERO
			if not space.intersect_shape(capsule, 1).is_empty():
				seen[next] = false
				continue
			capsule.transform.origin = start
			capsule.motion = finish - start
			if space.cast_motion(capsule)[0] < 1.0:
				continue
			seen[next] = true
			predecessors[next] = cell
			queue.append(next)
	return queue


func _can_reach(cells: Array[Vector2i], key: String) -> bool:
	var target := apt.interactables[key] as Interactable
	if not (target.collision_layer & 2):
		return false
	var col: CollisionShape3D
	for child in target.get_children():
		if child is CollisionShape3D:
			col = child
			break
	if col == null:
		return false
	var aim := col.global_position
	for h: float in [FPSController.STAND_EYE_H, FPSController.CROUCH_EYE_H]:
		for cell in cells:
			var eye := _center(cell)
			eye.y = h
			if eye.distance_squared_to(aim) > 9.0:
				continue
			var ray := PhysicsRayQueryParameters3D.create(eye, aim, 3)
			ray.hit_from_inside = true
			var hit := space.intersect_ray(ray)
			if hit.get("collider") == target and eye.distance_to(hit.position) <= target.contact_distance():
				report.contacts[key] = {"eye":str(eye), "hit":str(hit.position)}
				return true
	return false


func _stage(label: String) -> Array[Vector2i]:
	await physics_frame
	await physics_frame
	var cells := _reachable()
	var rooms := {}
	for cell in cells:
		var room: String = apt._shadow_room(_center(cell))
		rooms[room] = rooms.get(room, 0) + 1
	print(label, " ", cells.size(), " ", rooms)
	report.stages.append({"stage":label, "cells":cells.size(), "rooms":rooms})
	return cells


func _run() -> void:
	root.get_node("GameSession").start_case_by_id("case_01_4b")
	apt = load("res://scenes/world/apartment_4b.tscn").instantiate()
	root.add_child(apt)
	space = apt.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = 0.33
	shape.height = FPSController.STAND_CAPSULE_H
	capsule.shape = shape
	capsule.collision_mask = 1
	_check_rooms()
	var cells := await _stage("closed")
	report.real_slots = apt.asset_slots.filter(func(slot: AssetSlot) -> bool: return slot.loaded_real_asset).size()
	print("Real 4B slots: ", report.real_slots, "/", apt.asset_slots.size())
	if "--strict" in OS.get_cmdline_user_args() and report.real_slots != apt.asset_slots.size():
		failures.append("missing models")
	for body: Interactable in apt.interactables.values():
		if body.kind in ["door", "drawer"]:
			_check_sweep(body)
	for door in DOORS:
		if not _can_reach(cells, door):
			failures.append("closed " + door)
		apt.interactables[door].set_open_visual(true, true)
		cells = await _stage(door)
	if "--grid" in OS.get_cmdline_user_args():
		_dump_map(cells)
	for key: String in apt.interactables:
		if key not in DOORS and key != "clue_receipt" and not _can_reach(cells, key):
			failures.append(key)
	if _can_reach(cells, "clue_receipt"):
		failures.append("closed receipt")
	apt.interactables.drawer_commode.set_open_visual(true, true)
	cells = await _stage("drawer")
	if not _can_reach(cells, "clue_receipt"):
		failures.append("open receipt")
	for room in ["landing", "hallway", "living_room", "study", "bathroom", "bedroom"]:
		if not report.stages.back().rooms.has(room):
			failures.append(room)
	# Negative control. The solver must lose access when furniture blocks the door.
	for slot: AssetSlot in apt.asset_slots:
		if slot.asset_id == "ArmChair_01":
			slot.position = Vector3(0.0, 0, 2.25)
			break
	var blocked := await _stage("blocked fixture")
	if blocked.is_empty() or report.stages.back().rooms.has("hallway"):
		failures.append("blocked entry not detected")
	report.failures = failures
	var file := FileAccess.open("user://layout.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print("Layout: ", failures, " report ", ProjectSettings.globalize_path("user://layout.json"))
	apt.queue_free()
	await process_frame
	await process_frame
	quit(int(not failures.is_empty()))


func _dump_map(cells: Array[Vector2i]) -> void:
	var legend := {}
	var chars := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
	var grid := ""
	capsule.motion = Vector3.ZERO
	for z in range(-63, 23, 2):
		for x in range(12, 63):
			var cell := Vector2i(x, z)
			if cells.has(cell):
				grid += "."
				continue
			capsule.transform = Transform3D(Basis.IDENTITY, _center(cell))
			var items := space.intersect_shape(capsule, 1)
			if items.is_empty():
				grid += " "
				continue
			var body: Node = items[0].collider
			var key := str(body.get_parent().name if body.name == "SlotCollision" else body.name)
			if not legend.has(key):
				legend[key] = chars[legend.size() % chars.length()]
			grid += legend[key]
		grid += "\n"
	print(grid, legend)


func _check_sweep(body: Interactable) -> void:
	var steps := ceili(absf(body.open_angle_deg) / 2.0) if body.kind == "door" else ceili(body.slide_offset.length() / 0.02)
	var probe := body._probe
	if probe == null or steps < 1:
		failures.append("missing guard " + body.target_id)
		return
	for i in steps + 1:
		var progress := float(i) / steps
		probe.transform = body._pivot_node.get_parent_node_3d().global_transform * body._pose_at(progress) * body._probe_offset
		var hits := space.intersect_shape(probe, 1)
		if not hits.is_empty():
			var collider: Node = hits[0].collider
			failures.append("%s at %.2f hits %s" % [body.target_id, progress, collider.get_path()])
			return


func _check_rooms() -> void:
	var seen := {}
	var data: CaseData = root.get_node("GameSession").case_data
	for id in Apartment4B.ROOMS:
		var room: RoomDefinition = Apartment4B.ROOMS[id]
		var scene := apt.get_node("GeneratedApartment/Rooms/" + id)
		if room.room_id != id or scene.get_node("Shell").definition != room:
			failures.append("room mismatch " + id)
		if id != "landing":
			var dims: Array = data.get_room(id).get("size_m", [])
			if dims.size() != 3 or not Vector3(dims[0], dims[1], dims[2]).is_equal_approx(Vector3(room.footprint.size.x, room.height, room.footprint.size.y)):
				failures.append("case dimensions " + id)
		for door in room.doors:
			var other: RoomDefinition = Apartment4B.ROOMS.get(room.doors[door])
			if not apt.interactables.has(door) or other == null or other.doors.get(door) != id:
				failures.append("unpaired doorway " + door)
		for slot: AssetSlot in scene.find_children("*", "AssetSlot", true, false):
			if not slot.placement_id.begins_with(id + ".") or seen.has(slot.placement_id) or slot.asset_id.is_empty():
				failures.append("invalid placement " + str(slot.get_path()))
			seen[slot.placement_id] = true
	var desk := apt.placements["study.desk"] as AssetSlot
	var attached := [apt.interactables.radio_plug, apt.interactables.clue_radio_tape, apt.interactables.clue_notebook,
		apt.interactables.clue_police_file, apt.occluded_players.sfx_radio_1047,
		apt.find_child("EMF_Radio", true, false), apt.find_child("DeskLamp_Study", true, false)]
	var initial := desk.position
	var shift := Vector3.RIGHT * 0.4
	var positions: Array[Vector3] = []
	for node: Node3D in attached:
		positions.append(node.global_position)
	desk.position = initial + shift
	for index in attached.size():
		if not (positions[index] + shift).is_equal_approx(attached[index].global_position):
			failures.append("detached " + str(attached[index].name))
	desk.position = initial
	print("Placement IDs: ", seen.size(), ", desk attachments: ", attached.size())
