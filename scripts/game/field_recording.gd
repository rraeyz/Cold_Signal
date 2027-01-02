extends AudioStreamPlayer
## The player can revisit a recollection in the journal. Never speak over a
## call, a warning, a conversation, or the evidence being listened to.
const TAKES := {
	"flat":preload("res://assets/field_voice/flat.ogg"),
	"ward":preload("res://assets/field_voice/ward.ogg"),
	"relay":preload("res://assets/field_voice/relay.ogg"),
	"access":preload("res://assets/field_voice/access.ogg")
}
const CUTS := {"flat":3.95,"ward":4.32,"relay":4.91,"access":5.05}
var actor: FPSController
var hud: InvestigationHUD
var session: Node
var state: CaseState
var code := ""
var elapsed := -1.
var delivered := false
var wait := 0.
var label := Label.new()


static func available(st: CaseState) -> String:
	match st.case_id:
		"case_01_4b":
			if st.is_clue_discovered("clue_radio_tape"):
				return "flat"
		"case_02_karasu":
			if st.attendant_cleared:
				return "ward"
		"case_03_relay":
			if st.relay_test.verified:
				return "relay"
		"case_complex_karasu":
			if st.board_cards.has("note:double_bed"):
				return "access"
	return ""


func install(game: Case4BMain) -> void:
	actor = game.player
	hud = game.hud
	session = game.get_node("/root/GameSession")
	state = session.case_state
	delivered = not available(state).is_empty()
	game.add_child(self)
	label.hide()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("outline_size",8)
	label.add_theme_color_override("font_outline_color",Color("090b0be0"))
	label.add_theme_color_override("font_color",Color("ede6d4"))
	hud.add_child(label)
	label.set_anchor(SIDE_LEFT,.18)
	label.set_anchor(SIDE_RIGHT,.82)
	label.set_anchor(SIDE_TOP,.72)
	label.set_anchor(SIDE_BOTTOM,.86)
	game.get_meta("field_notebook").replay_voice.connect(replay)


func replay() -> void:
	if available(state).is_empty():
		return
	stop()
	elapsed = -1.
	delivered = false
	wait = .9


func _process(delta: float) -> void:
	if state != session.case_state or state.report_submitted:
		stop()
		label.hide()
		set_process(false)
		return
	if delivered and elapsed < 0.:
		return
	var suspended := actor.ui_locked or hud._opening_mode or hud._radio_playing or hud._narrative_timer > 0. or hud._surge_banner.visible or not hud.visible
	stream_paused = suspended
	if suspended:
		label.hide()
		return
	if elapsed < 0.:
		code = available(state)
		if code.is_empty():
			return
		wait += delta
		if wait < 1.15:
			return
		delivered = true
		elapsed = 0.
		stream = TAKES[code]
		if session.settings.get("field_voice",true) and DisplayServer.get_name()!="headless":
			play()
	volume_db = linear_to_db(session.settings.get("vo_volume",.9))
	if playing and not session.settings.get("field_voice",true):
		stop()
	elapsed += delta
	var duration := maxf(stream.get_length(),CUTS[code]+2.8)
	if elapsed >= duration:
		label.hide()
		elapsed = -1.
		return
	label.visible = session.settings.get("speech_text",true)
	if label.visible:
		label.add_theme_font_size_override("font_size",25 if session.settings.get("large_subtitles",false) else 20)
		label.text = get_node("/root/I18n").t("reel."+code+(".a" if elapsed < CUTS[code] else ".b"))
		label.modulate.a = clampf(minf(elapsed,duration-elapsed)*5.,0.,1.)
