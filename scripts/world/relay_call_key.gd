extends Interactable
## Physical alternative to the dispatch buttons on the payphone document.

var entrance: String
var lamp: StandardMaterial3D
var waiting := false
var cap: Node3D
var press: Tween


func _ready() -> void:
	super()
	cap = preload("res://assets/original/relay_key.glb").instantiate()
	cap.position.y = -.031
	add_child(cap)
	var gs := get_node("/root/GameSession")
	gs.state_changed.connect(_on_action)
	_refresh(gs.case_state)


func _on_action(action: String, _result: Dictionary) -> void:
	if action in ["trace_call","dispatch_team","operator_reply"]:
		_refresh(get_node("/root/GameSession").case_state)


func _refresh(state: CaseState) -> void:
	var live := state.traced_call and (state.rescue=="unresolved" or entrance=="adjacent")
	var color := Color("ffad48") if state.rescue!="confirmed" else Color("69ffc8")
	lamp.albedo_color = color if live else Color("272327")
	lamp.emission = color
	lamp.emission_energy_multiplier = 2.4 if live else 0.


func get_prompt_text() -> String:
	var st: CaseState = get_node("/root/GameSession").case_state
	var i18n := get_node("/root/I18n")
	var key := entrance
	if not st.is_clue_discovered(CaseState.SLIP):
		key = "seek"
	elif not st.traced_call:
		key = "read"
	elif st.rescue == "confirmed":
		key = "received"
	elif st.rescue == "team_sent":
		key = "listen"
	return i18n.t("hud.interact_prompt",{"action":i18n.field_text("relay."+key)})


func interact(_context: Dictionary = {}) -> Dictionary:
	var gs := get_node("/root/GameSession")
	var st: CaseState = gs.case_state
	if st.report_submitted or waiting:
		return {"ok":false}
	if press != null:
		press.kill()
	press = create_tween()
	press.tween_property(cap,"position:z",-.014,.055)
	press.tween_property(cap,"position:z",0.,.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var key := "seek"
	var result := {"ok":false}
	if st.traced_call:
		if st.rescue=="unresolved":
			result = gs.dispatch({"type":"dispatch_team","entrance":entrance})
			key = "team_sent" if result.ok else "wrong"
		elif st.rescue=="team_sent":
			# Acknowledgement is tied to the active request, even if the
			# player reopens the paper or loads another case during the call.
			key = "waiting"
			result = {"ok":true}
			_listen(st,st.dispatch_request_id)
		else:
			key = "confirmed"
	elif st.is_clue_discovered(CaseState.SLIP):
		key = "read"
		result = {"ok":true,"read_document":true}
	gs.play_ui_sound("sfx_keypad_beep")
	gs.toast_requested.emit(get_node("/root/I18n").field_text("relay."+key),not result.ok)
	interacted.emit(self,result)
	return result


func _listen(state: CaseState, request: String) -> void:
	waiting = true
	await get_tree().create_timer(3.2,false).timeout
	waiting = false
	var gs := get_node("/root/GameSession")
	if gs.case_state!=state or state.report_submitted or state.rescue!="team_sent":
		return
	if gs.dispatch({"type":"operator_reply","request_id":request}).ok:
		gs.toast_requested.emit(get_node("/root/I18n").t("relay.confirmed"),false)
