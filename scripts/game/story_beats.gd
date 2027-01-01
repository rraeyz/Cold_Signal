class_name StoryBeats
extends Node

## Non-blocking center-screen narrative / inner-monologue coordinator.
## Preserves full free-roam exploration while actively pulling the player
## into the mystery at scene arrival, first entry into key rooms, and
## critical investigation breakthroughs (breaker, 104.7 MHz radio, echo, report).

const ROOM_BEATS_4B := {
	"hallway": {"tag": "beat.tag.room", "body": "beat.4b.hallway"},
	"living_room": {"tag": "beat.tag.room", "body": "beat.4b.living"},
	"study": {"tag": "beat.tag.room", "body": "beat.4b.study"},
	"bedroom": {"tag": "beat.tag.room", "body": "beat.4b.bedroom"},
	"bathroom": {"tag": "beat.tag.room", "body": "beat.4b.bathroom"},
}

const CALLS := {
	"beat.k2.arrival":preload("res://assets/audio/dispatch/ward.ogg"),
	"beat.k3.arrival":preload("res://assets/audio/dispatch/relay.ogg"),
	"beat.cx.arrival":preload("res://assets/audio/dispatch/access.ogg")
}
var _pending := ""
var _voice: AudioStreamPlayer
var _hud: InvestigationHUD = null
var _session: Node = null
var _case_id: String = "case_01_4b"
var _triggered: Dictionary = {}
var _last_room: String = ""


func setup(hud: InvestigationHUD, session: Node) -> void:
	_hud = hud
	_session = session
	_case_id = str(session.active_case_id) if session != null else "case_01_4b"
	_triggered.clear()
	_last_room = ""
	if _session != null and _session.case_state != null:
		# On continue/load, mark already-achieved milestones silently so we don't replay past beats.
		var st: CaseState = _session.case_state
		if _session.start_reason != _session.StartReason.NEW:
			_triggered["arrival"] = true
			if st.power_on:
				_triggered["power_on"] = true
			if st.is_clue_discovered("clue_radio_tape"):
				_triggered["radio_tuned"] = true
			if not st.radio_test.origin.is_empty():
				_triggered["echo_located"] = true
			if st.is_clue_discovered("clue_cursed_candle") or st.is_clue_discovered("clue_receipt"):
				_triggered["brass_found"] = true
			if _session.case_data != null and DeductionEngine.is_ready_to_deduce(_session.case_data, st):
				_triggered["report_ready"] = true
	if _session != null:
		if not _session.power_changed.is_connected(on_power_changed):
			_session.power_changed.connect(on_power_changed)
		if not _session.clue_discovered.is_connected(on_clue_discovered):
			_session.clue_discovered.connect(on_clue_discovered)


func triggered_count() -> int:
	return _triggered.size()


func _fire(beat_id: String, tag_key: String, body_key: String, duration: float = 6.5) -> bool:
	if _triggered.has(beat_id) or _hud == null:
		return false
	var i18n := get_node_or_null("/root/I18n")
	if i18n == null:
		return false
	_triggered[beat_id] = true
	if CALLS.has(body_key):
		_pending = body_key
	elif _case_id=="case_00_tutorial":
		# The tracker already displays the current exercise. A queued room hint
		# can be obsolete before it appears (e.g. picking up the manual at spawn).
		return true
	elif beat_id=="arrival" or _session.settings.get("guided_play",false):
		_hud.show_narrative_beat(str(i18n.t(tag_key)), str(i18n.t(body_key)), duration)
	return true


func _process(_delta: float) -> void:
	if _hud==null or (_pending.is_empty() and not _voice):
		return
	var actor := _hud._player_ref
	if _voice:
		_voice.stream_paused = actor!=null and actor.ui_locked
		if not _voice.playing and not _voice.stream_paused:
			set_process(false)
		if not _session.settings.get("dispatch_voice",false):
			_voice.stop()
		return
	if actor!=null and actor.ui_locked:
		return
	_voice = AudioStreamPlayer.new()
	_voice.bus = &"Master"
	_voice.volume_db = linear_to_db(_session.settings.get("vo_volume",.9))
	add_child(_voice)
	_voice.stream = CALLS[_pending]
	if _session.settings.get("dispatch_voice",false):
		_voice.play()
	if _session.settings.get("speech_text",true):
		var lang := get_node("/root/I18n")
		_hud.show_narrative_beat(lang.t("beat.tag.case"),lang.t(_pending),_voice.stream.get_length()+.7)
	_pending = ""


func on_arrival() -> void:
	if _case_id == "case_00_tutorial":
		_fire("arrival", "beat.tag.case", "beat.tut.arrival")
	elif _case_id == "case_complex_karasu":
		_fire("arrival", "beat.tag.case", "beat.cx.arrival")
	elif _case_id == "case_01_4b":
		_fire("arrival", "beat.tag.case", "beat.4b.arrival", 7.4)
	elif _case_id == "case_02_karasu":
		_fire("arrival", "beat.tag.case", "beat.k2.arrival", 7.2)
	elif _case_id == "case_03_relay":
		_fire("arrival", "beat.tag.case", "beat.k3.arrival", 7.2)


func on_room_entered(room_id: String) -> void:
	if room_id == _last_room or room_id.is_empty():
		return
	_last_room = room_id
	if _case_id != "case_01_4b":
		if room_id=="ward_isolation" and not _session.case_state.board_cards.has("note:double_bed"):
			_fire("room_isolation","beat.tag.room","duty.compare_goal",5.)
		var clues := {
			"observation_ward":"clue_k2_evac_order","archive_vault":"clue_k3_payphone_slip",
			"hub_corridor":"clue_cx_relay_log","training_bay":"clue_tut_uv",
			"physician_office":"clue_k2_ward_broadcast", "archive_storage":"clue_k2_salvage_manifest",
			"relay_control":"clue_k3_relay_tape","antenna_stairwell":"clue_k3_payphone_slip",
			"ward_records":"clue_cx_ward_chart","hub_armory":"clue_cx_keycard_log",
			"darkroom_sim":"clue_tut_camera"
		}
		if clues.has(room_id) and _session.case_state != null and not _session.case_state.is_clue_discovered(clues[room_id]):
			_fire("room_" + room_id, "beat.tag.room", "field.room." + room_id, 5.)
		return
	if ROOM_BEATS_4B.has(room_id):
		var spec: Dictionary = ROOM_BEATS_4B[room_id]
		_fire("room_" + room_id, str(spec["tag"]), str(spec["body"]), 6.6)


func on_power_changed(power_on: bool) -> void:
	if _case_id == "case_01_4b" and power_on:
		_fire("power_on", "beat.tag.breakthrough", "beat.4b.power_on", 6.8)


func on_echo_located() -> void:
	if _case_id == "case_01_4b":
		_fire("echo_located", "beat.tag.breakthrough", "beat.4b.echo_located", 7.2)


func on_clue_discovered(clue_id: String, newly_discovered: bool, _badge: String, _badge_added: bool) -> void:
	if not newly_discovered:
		return
	if _case_id == "case_01_4b":
		if clue_id == "clue_radio_tape":
			_fire("radio_tuned", "beat.tag.breakthrough", "beat.4b.radio_tuned", 7.4)
		elif clue_id == "clue_cursed_candle" or clue_id == "clue_receipt":
			_fire("brass_found", "beat.tag.room", "beat.4b.brass_found", 6.8)
	if _session != null and _session.case_data != null and _session.case_state != null:
		if not _session.case_state.report_submitted and DeductionEngine.is_ready_to_deduce(_session.case_data, _session.case_state):
			_fire("report_ready", "beat.tag.closure", "beat.4b.report_ready" if _case_id == "case_01_4b" else "beat.report_ready", 7.6)
