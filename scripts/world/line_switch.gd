extends Interactable
## A local supply, separate from the case breaker. The developed plate and
## the task light survive loading a save via the notebook entry.
var indicators: Array[StandardMaterial3D] = []
var wheel: Node3D
var lamp: OmniLight3D
var plate: MeshInstance3D
var closed := false
var snap := AudioStreamPlayer3D.new()


func install(dial: Node3D, light: OmniLight3D, print_face: MeshInstance3D) -> void:
	wheel = dial
	lamp = light
	plate = print_face
	closed = get_node("/root/GameSession").case_state.board_cards.has("note:"+target_id)
	var sound := "res://assets/audio/sfx/breaker_switch.ogg"
	if ResourceLoader.exists(sound):
		snap.stream = load(sound)
	snap.volume_db = -8.
	add_child(snap)
	if target_id=="b17":
		for i in 6:
			var diode := MeshInstance3D.new()
			var face := QuadMesh.new()
			face.size = Vector2(.061,.025)
			diode.mesh = face
			diode.position = Vector3((i-2.5)*.082,-.36,.01)
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			diode.material_override = mat
			diode.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(diode)
			indicators.append(mat)
		get_node("/root/GameSession").state_changed.connect(_refresh)
	handling.connect(_turn)
	_turn(0.)


func _refresh(action: String, _result: Dictionary) -> void:
	if action in ["dispatch_team","operator_reply"]:
		_turn(0.)


func _pending() -> bool:
	if target_id!="b17":
		return false
	var state: CaseState = get_node("/root/GameSession").case_state
	return state.rescue=="team_sent" and not state.report_submitted and not state.dispatch_request_id.is_empty()


func _turn(progress: float) -> void:
	var t := 1. if closed else progress
	wheel.rotation.z = -t*1.48*PI
	if not indicators.is_empty():
		var live := _pending()
		var done: bool = get_node("/root/GameSession").case_state.rescue=="confirmed"
		if live and closed:
			wheel.rotation.z -= progress*TAU
		for i in indicators.size():
			var color := Color("ffb247") if live and i<=int(progress*6) else Color("382c21")
			indicators[i].albedo_color = Color("61ffbd") if done else color
		lamp.light_color = Color("8bfada") if done else Color("ffc071")
	lamp.light_energy = .19+t*t*2.15
	plate.visible = closed


func hold_seconds() -> float:
	if _pending():
		return 2.1
	return .26 if closed else 1.18


func _prompt() -> String:
	if _pending():
		return "[E] "+get_node("/root/I18n").t("relay.power")
	return "[E] "+get_node("/root/I18n").t("line.read" if closed else "line.turn")


func interact(_context: Dictionary = {}) -> Dictionary:
	var session := get_node("/root/GameSession")
	var text: String = get_node("/root/I18n").t("line."+target_id)
	if not closed:
		var result: Dictionary = session.dispatch({"type":"add_note","note_id":target_id,"text":text})
		if not result.get("ok",false):
			return result
		if snap.stream:
			snap.play()
		closed = true
		_turn(1.)
	if _pending():
		var reply: Dictionary = session.dispatch({"type":"operator_reply","request_id":session.case_state.dispatch_request_id})
		if reply.ok:
			if snap.stream:
				snap.play()
			session.toast_requested.emit(get_node("/root/I18n").t("relay.confirmed"),false)
		return reply
	session.toast_requested.emit(text,false)
	return {"ok":true}
