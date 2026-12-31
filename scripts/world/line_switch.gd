extends Interactable
## A local supply, separate from the case breaker. The developed plate and
## the task light survive loading a save via the notebook entry.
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
	handling.connect(_turn)
	_turn(0.)


func _turn(progress: float) -> void:
	var t := 1. if closed else progress
	wheel.rotation.z = -t*1.48*PI
	lamp.light_energy = .19+t*t*2.15
	plate.visible = closed


func hold_seconds() -> float:
	return .26 if closed else 1.18


func _prompt() -> String:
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
	session.toast_requested.emit(text,false)
	return {"ok":true}
