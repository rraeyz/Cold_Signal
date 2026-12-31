extends "res://scripts/world/field_fittings.gd"
## Use the six split drawer meshes from the real desk. Every loose object
## and the front collision follow the same moving local frame.
const RAIL := preload("res://scripts/world/drawer_rails.gd")
const PHOTOS := {
	"training":"case_01_4b",
	"relay":"mert",
	"command":"complex_orhan_kaya",
	"tapes":"case_02_karasu",
	"armory":"case_03_relay"
}


class Print extends Interactable:
	var code := ""

	func hold_seconds() -> float:
		return .58

	func _prompt() -> String:
		return "[E] "+get_node("/root/I18n").t("drawer.read")

	func interact(_context: Dictionary = {}) -> Dictionary:
		if collision_layer==0:
			return {"ok":false}
		var session := get_node("/root/GameSession")
		var text: String = get_node("/root/I18n").t("drawer."+code)
		var result := {"ok":true}
		if not session.case_state.board_cards.has("note:"+target_id):
			result = session.dispatch({"type":"add_note","note_id":target_id,"text":text})
		session.toast_requested.emit(text,false)
		return result


func fit(world: Node3D, site: String) -> void:
	if site=="ward":
		_line(Vector3(2.35,1.65,-3.82),90,"fire",["before","scorch","news"],["03.14","B4","04.10"])
		_lamp(Vector3(2.91,2.16,-3.64),"99c9ba",2.9)
	elif site=="training":
		_manual(world.interactables.clue_tut_brief)
		_line(Vector3(-3.403,1.58,-4.89),90,"lab",["threshold","uv","house"],["01","365 nm","02"])
		_lamp(Vector3(-2.84,2.17,-4.86),"ed482d",2.6)
		_lamp(Vector3(-1.84,1.28,.29),"ffbf78",1.81)
	elif site=="relay":
		_lamp(Vector3(3.14,1.27,1.51),"ffc781",1.85)
	for slot: AssetSlot in world.asset_slots:
		if not slot.loaded_real_asset or slot.asset_id!="metal_office_desk":
			continue
		var code := site
		if site=="complex":
			code = "tapes" if slot.position.x< -13 else ("armory" if slot.position.x> -7 else "command")
		for i in range(1,7):
			var part := slot.find_child("metal_office_desk_drawer_0%d"%i,true,false) as MeshInstance3D
			if part:
				_rail(slot,part,code,i)


func _rail(slot: AssetSlot, part: MeshInstance3D, code: String, index: int) -> void:
	var pivot := Node3D.new()
	slot.add_child(pivot)
	part.reparent(pivot,true)
	var bounds := part.transform*part.get_aabb()
	var drawer := Interactable.new()
	drawer.name = "Drawer_%s_%d"%[code,index]
	drawer.kind = "drawer"
	drawer.target_id = "desk_%s_%d"%[code,index]
	drawer.slide_offset = Vector3.BACK*bounds.size.z*.57
	var front := bounds.get_center()
	front.z = bounds.end.z-.009
	var shape := RAIL._box_shape(drawer,front,Vector3(bounds.size.x,bounds.size.y-.008,.05))
	pivot.add_child(drawer)
	drawer.collision_layer = 3
	drawer.guard_motion(shape,[slot._collision.get_rid()])
	drawer.bind_pivot(pivot)
	# The two top drawers contain papers. A red mark identifies the one
	# whose back carries a handwritten witness statement.
	var chosen := 4 if code in ["relay","tapes"] else 1
	if index==chosen:
		var pin := _panel(pivot,Vector2(.058,.036),Color("b03921"),0.)
		pin.position = front+Vector3(.132,.017,-.032)
		_photo(pivot,drawer,bounds,code)
	elif index in [1,4]:
		var papers := AssetSlot.new()
		papers.asset_id = "office_notepads"
		papers.position = Vector3(front.x,bounds.position.y+.024,front.z-.249)
		papers.expected_size_m = Vector3(.218,.042,.273)
		papers.fit_scale_to_expected = true
		papers.fit_footprint = true
		papers.generate_collision = false
		pivot.add_child(papers)


func _photo(pivot: Node3D, drawer: Interactable, box: AABB, code: String) -> void:
	var clue := Print.new()
	clue.kind = "search_prop"
	clue.target_id = "print_"+code
	clue.code = code
	clue.position = Vector3(box.get_center().x,box.position.y+.036,box.end.z-.237)
	RAIL._box_shape(clue,Vector3.UP*.014,Vector3(.32,.049,.254))
	pivot.add_child(clue)
	var card := Node3D.new()
	card.rotation = Vector3(-PI*.5,.085,0)
	clue.add_child(card)
	_panel(card,Vector2(.269,.201),Color("efd9a9"),0.)
	var image := _panel(card,Vector2(.252,.157),Color.WHITE,.002)
	image.position.y = .012
	var mat := image.material_override as StandardMaterial3D
	mat.albedo_texture = ART.texture(PHOTOS[code])
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var title := _label(card,"KARASU    /    03.14",.011)
	title.position.y = -.082
	title.modulate = Color("431715")
	title.outline_size = 0
	clue.handling.connect(func(t: float) -> void:
		card.position.y = .235*t
		card.rotation.x = -PI*.5+.64*t)
	drawer.travel_changed.connect(RAIL.gate.bind(clue))
	RAIL.gate(drawer.travel,clue)


# Contact prints are on a drying line. Pulling one down reveals the second
# exposure underneath. It becomes a field note, never a free required clue.
func _line(at: Vector3, yaw: float, code: String, films: Array, stamps: Array) -> void:
	var wall := _mount(at,yaw)
	_panel(wall,Vector2(1.97,.014),Color("41220f"),.05).position.y = .238
	for x in [-.969,.969]:
		var socket := _panel(wall,Vector2(.042,.064),Color("977845"),.053)
		socket.position = Vector3(x,.238,.053)
	for i in 3:
		var card := Node3D.new()
		card.position = Vector3((i-1)*.628,.018,.064)
		card.rotation.z = [.08,-.029,-.07][i]
		wall.add_child(card)
		_panel(card,Vector2(.574,.446),Color("e4d1a8"),0.)
		var picture := _panel(card,Vector2(.53,.34),Color.WHITE,.003)
		picture.position.y = .023
		var mat := picture.material_override as StandardMaterial3D
		mat.albedo_texture = load("res://assets/films/%s.webp"%films[i])
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var stamp := _label(card,stamps[i],.044)
		stamp.position.y = -.183
		stamp.modulate = Color("3e1d10")
		stamp.outline_size = 0
		var peg := _panel(card,Vector2(.037,.102),Color("802513" if i==1 else "a47b4c"),.019)
		peg.position.y = .223
		if i!=1:
			continue
		var pin := Print.new()
		pin.kind = "search_prop"
		pin.target_id = "print_"+code
		pin.code = code
		pin.position.z = .073
		RAIL._box_shape(pin,Vector3.ZERO,Vector3(.594,.51,.067))
		wall.add_child(pin)
		var hidden := _panel(wall,Vector2(.53,.351),Color.WHITE,.01)
		hidden.material_override.albedo_texture = ART.texture("case_02_karasu" if code=="fire" else "case_01_4b")
		pin.handling.connect(func(t: float) -> void:
			card.position = Vector3(0,.018-.394*t,.064+.21*t)
			card.rotation.x = -.3*t)


func _manual(target: Interactable) -> void:
	var sheet := _mount(Vector3(-1.52,.801,.418),0)
	sheet.rotation.x = -PI*.5
	_panel(sheet,Vector2(.202,.27),Color("eddcae"),0.)
	var heading := _label(sheet,"KARASU    /    00",.014)
	heading.position.y = .11
	heading.modulate = Color("46251a")
	heading.outline_size = 0
	var print_face := _panel(sheet,Vector2(.176,.106),Color.WHITE,.001)
	print_face.position.y = .034
	print_face.material_override.albedo_texture = load("res://assets/films/uv.webp")
	print_face.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mark := _label(sheet,"UV    •    365 nm",.014)
	mark.modulate = Color("6f1b0f")
	mark.position.y = -.045
	mark.outline_size = 0
	for row in 4:
		_panel(sheet,Vector2(.163-.02*(row%3),.002),Color("6b5643"),.001).position.y = -.072-row*.012
	target.handling.connect(func(t: float) -> void:
		sheet.position.y = .801+.117*t
		sheet.rotation.x = -PI*.5+.49*t)
