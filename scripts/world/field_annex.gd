extends "res://scripts/world/field_fittings.gd"
## Local +Z points back through the entry. The contact prints are leads,
## never evidence. Filing one uses the same board action as a handwritten note.
const CONFIG := {
	"training":[2.25,4.6,"dirty_concrete","cracked_concrete_wall","ff633e","case_00_tutorial","case_01_4b"],
	"ward":[2.55,6.2,"blue_floor_tiles_01","dirty_tiles","90dfce","case_02_karasu","suspect_nermin_arslan"],
	"relay":[2.2,7.4,"anti_slip_concrete","asbestos_sheet","76cfff","case_03_relay","mert"],
	"complex":[3.15,6.5,"dirty_concrete","cracked_concrete_wall","ffbb66","complex_orhan_kaya","case_complex_karasu"]
}
var site: String
var depth: float
var lang: Node
var session: Node
var signs: Dictionary = {}
var prints: Array[Node3D] = []
var status: Label3D
var contact_order: Array[int] = []
var solved := false
var motion: Tween
var keys: Array[Node3D] = []
var indicators: Array[StandardMaterial3D] = []
var shutter: Node3D
var sound := AudioStreamPlayer3D.new()
var witness: Node3D


class Contact extends Interactable:
	var index: int
	var station: Node

	func hold_seconds() -> float:
		return 0. if station.solved else .58

	func _prompt() -> String:
		return "[E] " + station.action_text(index)

	func interact(context: Dictionary = {}) -> Dictionary:
		return station.select_print(index,context)


static func attach(parent: Node3D, id: String, entry: Vector3, yaw: float, width: float) -> void:
	var room := preload("res://scripts/world/field_annex.gd").new()
	room.name = "FieldAnnex"
	room.position = entry
	room.rotation.y = yaw
	parent.add_child(room)
	room.build(id,width)


func build(id: String, width: float) -> void:
	site = id
	set_process(false)
	session = get_node("/root/GameSession")
	lang = get_node("/root/I18n")
	var cfg: Array = CONFIG[id]
	var half: float = cfg[0]
	depth = cfg[1]
	var floor_mat := PBRMaterialLoader.get_pbr_material(cfg[2],Vector2(2,3))
	var wall := PBRMaterialLoader.get_pbr_material(cfg[3],Vector2(3,1.5),Color("6a99a6") if site=="ward" else Color("8d9391"))
	var roof := PBRMaterialLoader.get_pbr_material("asbestos_sheet",Vector2(2,3))
	var offset := .1 if site == "training" else 0.
	_slab(Vector3(0,-.08,-(depth+offset)*.5),Vector3(half*2,.16,depth-offset),floor_mat)
	_slab(Vector3(0,2.98,-depth*.5),Vector3(half*2,.16,depth),roof)
	_slab(Vector3(0,1.45,-depth),Vector3(half*2,2.9,.16),wall)
	for side in [-1.,1.]:
		_slab(Vector3(side*half,1.45,-depth*.5),Vector3(.16,2.9,depth),wall)
		# Return wall also seals the part of the ward beyond its old perimeter.
		var span := half-width*.5
		_slab(Vector3(side*(half-span*.5),1.45,-.18),Vector3(span,2.9,.14),wall)
		_prop("industrial_wall_lamp",Vector3(side*(half-.185),2.03,-depth*.57),Vector3(.29,.37,.19),-side*90,false)
		_lamp(Vector3(side*(half-.55),1.92,-depth*.57),cfg[4],2.64)
	_prop("hanging_industrial_lamp",Vector3(0,2.36,-1.38),Vector3(.39,.54,.39),0,false)
	sound.position = Vector3(0,1.62,.5-depth)
	sound.volume_db = -9
	add_child(sound)
	var effect := "breaker_switch" if site == "relay" else ("keypad_beep" if site == "complex" else "cassette_click")
	var audio := "res://assets/audio/sfx/"+effect+".ogg"
	if ResourceLoader.exists(audio):
		sound.stream = load(audio)
	var gate := _mount(Vector3(0,2.44,.155),0)
	_panel(gate,Vector2(width+.46,.31),Color("193135"),0.)
	signs[_label(gate,"",.085)] = "title"
	_lamp(Vector3(0,2.17,-1.38),cfg[4],3.9)
	_lamp(Vector3(.45,2.25,1.),cfg[4],1.78)
	_lamp(Vector3(-.6,2.26,1.52-depth),"ffd9ad",3.65)
	_furnish(half)
	var board := _mount(Vector3(0,1.62,.104-depth),0)
	_panel(board,Vector2(3.45,1.92),Color("122025") if site == "relay" else Color("32281e"),0.)
	var question := _label(board,"",.092)
	question.position.y = .78
	if site == "relay":
		_panel(board,Vector2(2.82,.165),Color("122025"),.22).position.y = .78
		question.position.z = .232
	signs[question] = "question"
	status = _label(board,"",.076)
	status.position.y = -.81
	for i in 2:
		var card := _mount(Vector3((i-.5)*1.66,1.69,.14-depth),0)
		prints.append(card)
		if site == "training" and i == 0:
			var seal := UVRevealSurface.new()
			seal.pattern_kind = "ks78_stamp"
			seal.position = Vector3(0,.08,.025)
			seal.surface_size = Vector2(1.05,.56)
			card.add_child(seal)
		if site in ["relay","complex"]:
			_machine(card,i)
		else:
			_print(card,i,cfg[5+i])
		var contact := Contact.new()
		contact.kind = "search_prop"
		contact.target_id = "annex_"+site+str(i)
		contact.index = i
		contact.station = self
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(1.48,1.31,.105)
		if site == "relay":
			shape.position.z = .24
		elif site == "complex":
			shape.position.z = .445 if i == 0 else .04
		contact.add_child(shape)
		card.add_child(contact)
	solved = session.case_state != null and session.case_state.board_cards.has("note:annex_"+site)
	if solved:
		_set_signal(1,true)
		if shutter:
			shutter.position.y = -.48
	_refresh()
	lang.locale_changed.connect(_refresh)


func _print(card: Node3D, index: int, id: String) -> void:
	var texture := ART.texture(id)
	var ratio := texture.get_width()/float(texture.get_height())
	var size := Vector2(minf(1.46,.94*ratio),minf(.94,1.46/ratio))
	_panel(card,Vector2(1.53,1.17),Color("cfc2a1"),0.)
	var image := _panel(card,size,Color.WHITE,.004)
	image.position.y = .086
	var mat := image.material_override as StandardMaterial3D
	mat.albedo_texture = texture
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("a7b4ae")
	var caption := _label(card,"",.082)
	caption.position.y = -.48
	caption.modulate = Color("192628")
	caption.outline_size = 0
	signs[caption] = str(index)


func _machine(card: Node3D, index: int) -> void:
	var caption := _label(card,"",.079)
	signs[caption] = str(index)
	if site == "relay":
		_panel(card,Vector2(1.16,.135),Color("142020"),.223).position.y = .46
		var panel := preload("res://assets/original/relay_panel.glb").instantiate() as Node3D
		card.add_child(panel)
		panel.position.y = -.08
		caption.position = Vector3(0,.46,.234)
		var cap := preload("res://assets/original/relay_key.glb").instantiate() as Node3D
		card.add_child(cap)
		cap.position = Vector3(0,-.24,.21)
		keys.append(cap)
		var strip := _panel(card,Vector2(.49,.05),Color("cd8533"),.235)
		strip.position.y = .36
		indicators.append(strip.material_override)
	elif index == 0:
		var safe := preload("res://assets/original/relay_safe.glb").instantiate() as Node3D
		card.add_child(safe)
		shutter = safe.find_child("Shutter",true,false)
		safe.position.y = .127
		safe.scale = Vector3.ONE*.84
		caption.position = Vector3(0,.523,.049)
		var slip := _label(card,"03.09   /   + 05",.055)
		slip.position = Vector3(0,.13,.233)
	else:
		_print(card,index,"case_complex_karasu")
		signs.erase(caption)
		caption.free()


func _set_signal(index: int, valid: bool) -> void:
	for i in indicators.size():
		var mat := indicators[i]
		mat.emission_enabled = true
		mat.emission = Color("73ffc2") if valid else Color("ff361a")
		mat.emission_energy_multiplier = 3. if i == index else 0.


func _slab(at: Vector3, size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = size
	mesh.material_override = material
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(mesh)
	body.add_child(shape)
	add_child(body)
	WorldOptHelper.tag_surface(body,"concrete")


func _furnish(half: float) -> void:
	var edge := half-.57
	match site:
		"training":
			_prop("WoodenTable_01",Vector3(-edge,0,-2.2),Vector3(1.84,.8,.79),90)
			_prop("filmstrip_projector_8mm",Vector3(-edge,.8,-2.4),Vector3(.38,.4,.34),80,false)
			_prop("office_notepads",Vector3(-edge,.8,-1.72),Vector3(.32,.05,.26),-18,false)
			_prop("metal_stool_01",Vector3(-1.06,0,-1.66),Vector3(.39,.57,.39),11)
			_prop("steel_frame_shelves_01",Vector3(edge,0,-2.75),Vector3(1.4,1.85,.56),-90)
		"ward":
			var cot := StaticBody3D.new()
			cot.position = Vector3(-1.65,0,-1.74)
			cot.rotation.y = PI*.5
			cot.add_child(preload("res://assets/original/karasu_cot.glb").instantiate())
			var bounds := CollisionShape3D.new()
			bounds.shape = BoxShape3D.new()
			bounds.shape.size = Vector3(2.1,1.14,1.05)
			bounds.position.y = .57
			cot.add_child(bounds)
			add_child(cot)
			_prop("old_bed_frame",Vector3(-1.65,0,-4.27),Vector3(1.04,.97,2.06),0)
			_prop("wheelchair_01",Vector3(1.45,0,-1.74),Vector3(.71,.97,1.08),-34)
			_prop("industrial_storage_cart",Vector3(edge,0,-3.96),Vector3(1.18,.92,.62),-90)
			_prop("medical_box",Vector3(1.56,0,-4.72),Vector3(.49,.25,.34),-20)
		"relay":
			for side in [-1,1]:
				_prop("steel_frame_shelves_01",Vector3(side*edge,0,-1.68),Vector3(1.62,1.92,.54),-side*90)
			_prop("metal_tool_chest",Vector3(-edge,0,-5.24),Vector3(1.46,1.13,.68),90)
			_prop("metal_toolbox",Vector3(-1.31,0,-4.16),Vector3(.55,.27,.34),24)
			_prop("industrial_storage_cart",Vector3(1.54,0,-4.7),Vector3(1.32,1.,.62),-80)
			_lamp(Vector3(1.35,1.26,-3.88),"fe8847",2.88)
		"complex":
			for i in 3:
				_prop("steel_frame_shelves_02",Vector3(edge,0,-1.32-i*1.71),Vector3(1.5,2.,.55),-90)
			_prop("industrial_storage_cart",Vector3(-1.85,0,-2.),Vector3(1.28,1.,.7),42)
			_prop("GothicCabinet_01",Vector3(-edge,0,-4.67),Vector3(1.65,2.12,.76),90)
			for i in 3:
				_prop("cardboard_box_01",Vector3(-1.41,0,-3.46-.66*i),Vector3(.59,.49,.54),i*6)
			_lamp(Vector3(1.42,1.73,-3.22),"8cbfc8",3.6)


func _text(key: String) -> String:
	return lang.t("annex."+site+"."+key,{"board":InputRemapper.get_action_key_label("evidence_board").to_upper()})


func _refresh(_locale := "") -> void:
	for label in signs:
		label.text = _text(signs[label])
	status.text = _text("result" if solved else ("next" if contact_order else "hint"))


func action_text(index: int) -> String:
	return _text("result" if solved else str(index))


func select_print(index: int, context: Dictionary) -> Dictionary:
	if motion != null and motion.is_running():
		return {"ok":false}
	var note_id := "annex_"+site
	if solved and session.case_state.board_cards.has("note:"+note_id):
		session.toast_requested.emit(_text("note"),false)
		return {"ok":true}
	solved = false
	var valid := false
	match site:
		"training": valid = context.get("uv_active",false) and index == 0
		"ward": valid = index == (1 if contact_order.is_empty() else 0)
		"relay": valid = index == 1
		"complex": valid = index == contact_order.size()
	var card := prints[index]
	motion = create_tween().set_trans(Tween.TRANS_SINE)
	if sound.stream:
		sound.play()
	if site == "relay":
		_set_signal(index,valid)
		motion.tween_property(keys[index],"position:z",.172,.09)
		motion.tween_property(keys[index],"position:z",.21,.21)
	elif shutter and (index == 0 or not valid):
		motion.tween_property(shutter,"position:y",-.48 if valid else 0.,.5)
	else:
		motion.tween_property(card,"position:z",.26-depth,.22)
		motion.parallel().tween_property(card,"rotation:z",.05 if valid else -.11,.22)
		motion.tween_property(card,"position:z",.14-depth,.32)
		motion.parallel().tween_property(card,"rotation:z",0.,.32)
	if not valid:
		contact_order.clear()
		status.text = _text("miss")
		session.toast_requested.emit(status.text,false)
		return {"ok":false}
	contact_order.append(index)
	if site in ["complex","ward"] and contact_order.size() == 1:
		_refresh()
		return {"ok":true}
	contact_order.clear()
	var result: Dictionary = session.dispatch({"type":"add_note","note_id":note_id,"text":_text("note")})
	solved = result.get("ok",false)
	_refresh()
	if solved:
		if site == "ward" and not witness:
			_wake_witness()
		session.toast_requested.emit(_text("note"),false)
	return result


# The witness waits behind the investigator until the player turns around.
# No timer can expire while reading the board. No collision blocks the exit.
func _wake_witness() -> void:
	witness = preload("res://assets/original/relay_afterimage.glb").instantiate()
	witness.position = Vector3(0,1.15,.51)
	witness.rotation.y = PI
	witness.scale = Vector3.ONE*1.42
	add_child(witness)
	var film := ShaderMaterial.new()
	film.shader = preload("res://shaders/relay_afterimage.gdshader")
	for mesh: MeshInstance3D in witness.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = film
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var knock := AudioStreamPlayer3D.new()
	witness.add_child(knock)
	var path := "res://assets/audio/sfx/wood_knock.ogg"
	if ResourceLoader.exists(path):
		knock.stream = load(path)
		knock.pitch_scale = .79
		knock.play()
	set_process(true)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var line := witness.global_position-camera.global_position
	if line.length() > 1.45 and -camera.global_basis.z.dot(line.normalized()) < .84:
		return
	set_process(false)
	var retreat := create_tween()
	retreat.tween_interval(.46)
	retreat.tween_property(witness,"position:x",1.05,.58).set_trans(Tween.TRANS_SINE)
	retreat.tween_callback(witness.hide)
