extends "res://scripts/world/field_fittings.gd"
## Physical key, drawer, barred gate and a second ID hidden behind the curtain.
## Only the saved mechanism drives the animated tray. The key rides on its pivot.
signal key_requested()

const KEY := preload("res://assets/original/duty_key.glb")
const FILES := preload("res://assets/original/ward_files.glb")
const GRIP := preload("res://assets/original/ward_handle.glb")
var session: Node
var lang: Node
var drawer: Interactable
var key: Contact
var gate: Contact
var fabric: ShaderMaterial
var curtain: Contact
var tray_label: Label3D
var tag: Label3D
var cue := AudioStreamPlayer3D.new()


class Contact extends Interactable:
	var owner_station: Node

	func hold_seconds() -> float:
		if target_id=="duty_key":
			return .64
		if target_id=="duty_curtain":
			return 1.05
		return .5 if owner_station.needs_key_turn() else 0.

	func _prompt() -> String:
		if kind=="door" and not is_locked and not owner_station.needs_key_turn():
			return super._prompt()
		return "[E] "+owner_station.prompt(target_id)

	func interact(context: Dictionary = {}) -> Dictionary:
		if kind!="door":
			return owner_station.search(target_id)
		if is_locked:
			var camera := get_viewport().get_camera_3d()
			if camera==null or to_local(camera.global_position).z>=0.:
				owner_station.rattle()
				return {"ok":false,"locked":true}
			# The inside turn latch keeps old saves and the bathroom shortcut safe.
			is_locked = false
			return owner_station.unbolt()
		if owner_station.needs_key_turn():
			return owner_station.unbolt()
		return super.interact(context)


func install(world: Node3D, material: ShaderMaterial) -> void:
	session = get_node("/root/GameSession")
	lang = get_node("/root/I18n")
	fabric = material
	_build_cabinet()
	_build_gate()
	curtain = _contact(self,"duty_curtain",Vector3(6.78,1.39,-9.01),Vector3(2.51,2.11,.085))
	curtain.handling.connect(_pull)
	if session.case_state!=null and session.case_state.board_cards.has("note:double_bed"):
		_finish_pull()
	world.interactables["door_isolation"] = gate
	world.interactables["drawer_duty"] = drawer
	lang.locale_changed.connect(_translate)
	_translate()
	add_child(cue)
	cue.volume_db = -8.
	cue.max_distance = 7.


func _translate(_locale := "") -> void:
	tray_label.text = lang.t("duty.tray")
	tag.text = lang.t("duty.tag")


func _box(body: CollisionObject3D, at: Vector3, size: Vector3) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	shape.position = at
	body.add_child(shape)
	return shape


func _contact(parent: Node3D, id: String, at: Vector3, size: Vector3) -> Contact:
	var item := Contact.new()
	item.owner_station = self
	item.kind = "search_prop"
	item.target_id = id
	item.position = at
	_box(item,Vector3.ZERO,size)
	parent.add_child(item)
	return item


func _build_cabinet() -> void:
	var shelf := StaticBody3D.new()
	shelf.position = Vector3(1.56,0,-5.57)
	shelf.add_child(preload("res://assets/original/duty_cabinet.glb").instantiate())
	_box(shelf,Vector3(0,.402,0),Vector3(1.12,.804,.56))
	_box(shelf,Vector3(0,1.51,0),Vector3(1.12,.988,.56))
	add_child(shelf)
	for loc in [Vector3(-.22,1.049,0),Vector3(.227,1.393,0),Vector3(-.243,1.701,0)]:
		var files := FILES.instantiate() as Node3D
		files.position = loc
		shelf.add_child(files)
	_prop("medical_box",shelf.position+Vector3(.22,1.049,0),Vector3(.387,.19,.29),-4,false)
	_prop("office_notepads",shelf.position+Vector3(-.235,1.393,.02),Vector3(.315,.074,.28),6,false)
	_prop("cardboard_box_01",shelf.position+Vector3(.23,1.701,0),Vector3(.403,.251,.32),-4,false)
	var slide := _mount(shelf.position+Vector3.UP*.913,0)
	slide.add_child(preload("res://assets/original/duty_tray.glb").instantiate())
	drawer = Interactable.new()
	drawer.kind = "drawer"
	drawer.target_id = "drawer_duty"
	drawer.slide_offset = Vector3(0,0,.455)
	drawer.pivot_node_path = NodePath("..")
	var front := _box(drawer,Vector3(0,0,.267),Vector3(1.,.19,.06))
	slide.add_child(drawer)
	drawer.collision_layer = 3
	drawer.guard_motion(front,[shelf.get_rid()])
	tray_label = _label(slide,"",.045)
	tray_label.modulate = Color("361b0c")
	tray_label.outline_size = 0
	tray_label.position.z = .317
	key = _contact(slide,"duty_key",Vector3(.038,-.044,.032),Vector3(.395,.087,.226))
	var brass := KEY.instantiate() as Node3D
	brass.name = "BrassKey"
	brass.position.y = -.024
	key.add_child(brass)
	var stamp := _label(brass,"04",.05)
	stamp.rotation.x = -PI*.5
	stamp.position = Vector3(-.141,.016,0)
	stamp.modulate = Color("551710")
	stamp.outline_size = 0
	key.handling.connect(func(t: float) -> void:
		brass.position.y = -.024+.13*t
		brass.rotation.z = .27*t)
	drawer.travel_changed.connect(_expose)
	_expose(drawer.travel)


func _expose(t: float) -> void:
	var taken: bool = session.case_state!=null and session.case_state.duty_key
	key.visible = not taken
	key.collision_layer = 2 if not taken and t>=.75 else 0


func _build_gate() -> void:
	var pivot := _mount(Vector3(2.59,0,-6),0)
	gate = Contact.new()
	gate.owner_station = self
	gate.kind = "door"
	gate.target_id = "door_isolation"
	gate.position.x = .51
	gate.pivot_node_path = NodePath("..")
	var state: CaseState = session.case_state
	gate.is_locked = state==null or (not state.duty_key and not state.mechanisms.has("door_isolation"))
	var shape := _box(gate,Vector3.UP*1.14,Vector3(1.02,2.22,.069))
	pivot.add_child(gate)
	gate.collision_layer = 3
	gate.guard_motion(shape)
	gate.add_child(preload("res://assets/original/isolation_gate.glb").instantiate())
	hardware(gate,Vector3(0,1.14,0),false,.07,false)
	var inserted := KEY.instantiate() as Node3D
	inserted.visible = false
	gate.add_child(inserted)
	gate.handling.connect(func(t: float) -> void:
		inserted.visible = t>0.
		inserted.position = Vector3(.327,.973,.149-.064*smoothstep(0.,.54,t))
		inserted.basis = Basis(Vector3.BACK,smoothstep(.54,1.,t)*PI*.5)*Basis(Vector3.UP,PI*.5))
	tag = _label(gate,"",.054)
	tag.modulate = Color("531b0d")
	tag.position = Vector3(-.062,.671,.045)
	tag.outline_size = 0


static func hardware(leaf: Interactable, center: Vector3, along_z: bool, depth: float, face := true) -> void:
	leaf.handle_axis = Vector3.LEFT if along_z else Vector3.BACK
	for side in [-1.,1.]:
		var mount := Node3D.new()
		mount.position = center
		mount.rotation.y = -PI*.5 if along_z else 0.
		leaf.add_child(mount)
		if face:
			var trim := preload("res://assets/original/ward_face.glb").instantiate() as Node3D
			trim.scale.z = side
			trim.position.z = side*depth*.5
			mount.add_child(trim)
		var spindle := Node3D.new()
		spindle.position = mount.transform*Vector3(.321,-.064,side*(depth*.5+.019))
		leaf.add_child(spindle)
		var grip := GRIP.instantiate() as Node3D
		grip.scale.z = side
		grip.rotation.y = mount.rotation.y
		spindle.add_child(grip)
		leaf.handles.append(spindle)


func _sound(at: Vector3, file: String) -> void:
	var path := "res://assets/audio/sfx/"+file+".ogg"
	if ResourceLoader.exists(path):
		cue.global_position = at
		cue.stream = load(path)
		cue.play()


func needs_key_turn() -> bool:
	return not gate.is_locked and not session.case_state.mechanisms.has("door_isolation")


func prompt(id: String) -> String:
	if id=="door_isolation":
		var camera := get_viewport().get_camera_3d()
		if gate.is_locked and camera and gate.to_local(camera.global_position).z<0.:
			return lang.t("duty.exit")
		return lang.t("duty.locked" if gate.is_locked else "duty.turn")
	return lang.t("duty.pull" if id=="duty_curtain" else "duty.take")


func rattle() -> void:
	if not session.settings.get("guided_play",false):
		_sound(gate.global_position,"wood_knock")
		session.toast_requested.emit(lang.t("duty.locked"),false)
		return
	key_requested.emit()
	_sound(gate.global_position,"wood_knock")
	if not session.case_state.searching_duty_key or not session.settings.get("show_objectives",true):
		session.toast_requested.emit(lang.t("duty.hint"),false)


func unbolt() -> Dictionary:
	_sound(gate.global_position,"breaker_switch")
	return session.dispatch({"type":"set_door_open","door_id":"door_isolation","open":true,"inside":not session.case_state.duty_key})


func _pull(t: float) -> void:
	fabric.set_shader_parameter("gather",smoothstep(0.,1.,t))


func _finish_pull() -> void:
	_pull(1.)
	curtain.collision_layer = 0


func search(id: String) -> Dictionary:
	if id=="duty_key":
		var result: Dictionary = session.dispatch({"type":"take_duty_key"})
		if result.get("ok",false):
			_expose(drawer.travel)
			gate.is_locked = false
			_sound(key.global_position,"cassette_click")
			session.toast_requested.emit(lang.t("duty.found"),false)
		return result
	var text: String = lang.t("duty.note")
	var note: Dictionary = session.dispatch({"type":"add_note","note_id":"double_bed","text":text})
	if note.get("ok",false):
		_finish_pull()
		_sound(Vector3(1.53,1,-10.44),"wood_knock")
		session.toast_requested.emit(text,false)
	return note
