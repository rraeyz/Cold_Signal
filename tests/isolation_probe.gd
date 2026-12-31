extends SceneTree
var errors := 0
var player: FPSController
var world: KarasuComplex
var state: CaseState


func _initialize() -> void:
	call_deferred("run")


func check(valid: bool, msg: String) -> void:
	if not valid:
		print("FAIL ",msg)
		errors += 1


func aim(at: Vector3, target: Interactable) -> bool:
	player.global_position = at
	player.camera.look_at(target.get_child(0).global_position)
	player.current_interactable = player._pick_contact()
	check(player.current_interactable==target,"focus "+target.target_id+" got "+str(player.current_interactable.target_id if player.current_interactable else "none"))
	return player.current_interactable==target


func press(t: float, held: bool) -> void:
	var input := InputEventKey.new()
	input.keycode = KEY_E
	input.physical_keycode = KEY_E
	input.pressed = true
	player._unhandled_input(input)
	player._advance_contact(t,true)
	if not held:
		player._advance_contact(.1,false)


func run() -> void:
	var session := root.get_node("GameSession")
	session.start_case_by_id("case_complex_karasu")
	state = session.case_state
	world = KarasuComplex.new()
	root.add_child(world)
	player = FPSController.new()
	world.add_child(player)
	player.set_physics_process(false)
	player.camera.make_current()
	await physics_frame
	await physics_frame
	var search = world.find_child("IsolationSearch",true,false)
	var door: Interactable = search.gate
	var tray: Interactable = search.drawer
	var key: Interactable = search.key
	var outside := Vector3(3.1,.012,-4.92)
	var desk := Vector3(1.56,.012,-4.16)
	check(door.is_locked and key.collision_layer==0,"closed on start")
	check(not session.dispatch({"type":"take_duty_key"}).ok,"early pickup")
	check(not session.dispatch({"type":"set_door_open","door_id":"door_isolation","open":true}).ok,"locked command")
	if aim(outside,door):
		press(.1,true)
	check(door.is_locked and not state.is_door_open(door.target_id),"locked from outside")
	check(player.move_and_collide(Vector3(0,0,-1.85))!=null,"closed gate blocks")
	if aim(desk,tray):
		press(.1,true)
	await create_timer(.9).timeout
	check(tray.travel==1. and key.collision_layer==2,"drawer tray exposes key")
	if aim(desk,key):
		press(.28,false)
		check(not state.duty_key and door.is_locked,"release aborts pickup")
		press(.73,true)
	check(state.duty_key and not door.is_locked and not key.visible,"key taken")
	if aim(outside,door):
		press(.21,false)
		check(not state.is_door_open(door.target_id),"release aborts turn")
		press(.65,true)
	await create_timer(1.52).timeout
	check(door.travel==1.,"open for passage")
	check(player.move_and_collide(Vector3(0,0,-2.83))==null,"walk inside")
	if aim(Vector3(6.41,.012,-7.85),search.curtain):
		press(.47,false)
		check(search.fabric.get_shader_parameter("gather")==0.,"fabric resets")
		press(1.16,true)
	check(state.board_cards.has("note:double_bed") and search.fabric.get_shader_parameter("gather")==1.,"compare numbers")
	var copy := CaseState.new(state.case_data)
	check(copy.deserialize(JSON.parse_string(JSON.stringify(state.serialize()))) and copy.duty_key and copy.is_door_open(door.target_id) and copy.board_cards.has("note:double_bed"),"save round trip")
	world.free()
	session.start_case_by_id("case_complex_karasu")
	world = KarasuComplex.new()
	root.add_child(world)
	player = FPSController.new()
	world.add_child(player)
	player.set_physics_process(false)
	player.camera.make_current()
	await physics_frame
	await physics_frame
	door = world.interactables.door_isolation
	if aim(Vector3(3.1,.012,-7.45),door):
		press(.1,true)
	await create_timer(1.45).timeout
	check(door.travel==1. and not session.case_state.duty_key,"escape from shortcut")
	world.free()
	await process_frame
	print("Isolation failures: ",errors)
	quit(int(errors>0))
