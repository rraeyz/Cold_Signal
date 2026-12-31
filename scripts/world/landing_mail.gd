extends "res://scripts/world/field_fittings.gd"
## An optional contact on the landing. Pull the red tab to see the addressee.
class Letter extends Interactable:
	var envelope: Node3D

	func hold_seconds() -> float:
		return .74

	func _prompt() -> String:
		return "[E] "+get_node("/root/I18n").t("mail.pull")

	func interact(_context: Dictionary = {}) -> Dictionary:
		var gs := get_node("/root/GameSession")
		var text: String = get_node("/root/I18n").t("mail.message")
		if not gs.case_state.board_cards.has("note:"+target_id):
			var result: Dictionary = gs.dispatch({"type":"add_note","note_id":target_id,"text":text})
			if not result.get("ok",false):
				return result
		pose(1.)
		gs.toast_requested.emit(text,false)
		return {"ok":true}

	func pose(t: float) -> void:
		if get_node("/root/GameSession").case_state.board_cards.has("note:"+target_id):
			t = 1.
		envelope.position = Vector3(0,-.055-.05*t,.018+.127*t)
		envelope.rotation.x = -.95*(1.-t)


func _ready() -> void:
	var boxes := _mount(Vector3(-1.19,1.18,2.444),0)
	boxes.add_child(preload("res://assets/original/tenement_mail.glb").instantiate())
	boxes.add_to_group("room_fitting")
	for i in 2:
		var tag := _label(boxes,["4A","4B"][i],.048)
		tag.position = Vector3(.332*i-.166,-.029,.126)
		tag.modulate = Color("291801")
		tag.outline_size = 0
	var letter := Letter.new()
	letter.name = "UnclaimedMail"
	letter.target_id = "unclaimed_4b"
	letter.kind = "search_prop"
	letter.position = Vector3(.166,.089,.144)
	preload("res://scripts/world/drawer_rails.gd")._box_shape(letter,Vector3.DOWN*.08,Vector3(.32,.37,.135))
	boxes.add_child(letter)
	var paper := Node3D.new()
	letter.add_child(paper)
	_panel(paper,Vector2(.231,.141),Color("e4c895"),.002)
	_panel(paper,Vector2(.23,.026),Color("b62d15"),.004).position.y = -.055
	var address := _label(paper,"M. KAYA    /   4B",.016)
	address.position.y = .018
	address.outline_size = 0
	address.modulate = Color("31200c")
	letter.envelope = paper
	letter.handling.connect(letter.pose)
	letter.pose(0.)
