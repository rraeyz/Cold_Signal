class_name OpeningCall
extends Node
## A single, interruptible dispatch on the field unit. The final knock comes
## from the clock in the apartment and never goes through the field channel.

signal call_finished()

const WINDOWS := [
	[.20, 2.95, "opening.call"],
	[3.0, 12.0, "opening.record"],
	[12.4, 14.4, "opening.knock"],
	[14.8, 19.6, "opening.reply"],
]
var elapsed := 0.0
var finished := false
var _phase := -1
var _hud: InvestigationHUD
var _field := AudioStreamPlayer.new()
var clock := OccludedAudioPlayer3D.new()
var _player: FPSController
var _session: Node
var _caption := PanelContainer.new()
var _photo: TextureRect
var _source := Label.new()
var _line := Label.new()
var _skip := Label.new()


func begin(hud: InvestigationHUD, player: FPSController, socket: Node3D) -> void:
	_session = get_node("/root/GameSession")
	_player = player
	_hud = hud
	_hud.set_opening_mode(true)
	_field.stream = ExperimentTape.stream(_session,get_node("/root/I18n").get_locale())
	_field.bus = &"Room_Dry"
	_field.volume_db = -4
	add_child(_field)
	clock.name = "ClockStrike"
	clock.audio_id = "sfx_wood_knock"
	clock.position = Vector3(0,1.4,.16)
	clock.pitch_scale = .74
	clock.unit_size = 5.0
	clock.base_volume_db = 0
	socket.add_child(clock)
	_build_caption()
	var i18n := get_node_or_null("/root/I18n")
	if i18n != null and not i18n.locale_changed.is_connected(_on_locale_changed):
		i18n.locale_changed.connect(_on_locale_changed)
	if _session != null and not _session.settings_changed.is_connected(_on_settings_changed):
		_session.settings_changed.connect(_on_settings_changed)
	_refresh()


func _on_locale_changed(_loc: String) -> void:
	_refresh()


func _on_settings_changed(_settings: Dictionary) -> void:
	_refresh()


func _exit_tree() -> void:
	var i18n := get_node_or_null("/root/I18n")
	if i18n != null and i18n.locale_changed.is_connected(_on_locale_changed):
		i18n.locale_changed.disconnect(_on_locale_changed)
	if _session != null and is_instance_valid(_session) and _session.settings_changed.is_connected(_on_settings_changed):
		_session.settings_changed.disconnect(_on_settings_changed)
	var owned: Array = [_field, clock, _caption, _source, _line, _skip]
	for n in owned:
		if is_instance_valid(n):
			var node := n as Node
			if node != null and node.get_parent() == null:
				node.free()


func _build_caption() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("0a1016df")
	style.content_margin_left = 21
	style.content_margin_right = 21
	style.content_margin_top = 12
	style.content_margin_bottom = 14
	style.border_width_left = 3
	style.border_color = Color("82bbc3")
	_caption.add_theme_stylebox_override("panel", style)
	_caption.anchor_left = .22
	_caption.anchor_right = .78
	_caption.anchor_top = .89
	_caption.anchor_bottom = .89
	_caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_caption)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_caption.add_child(row)
	_photo = TextureRect.new()
	_photo.texture = load("res://assets/films/house.webp")
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_photo.custom_minimum_size = Vector2(144,81)
	_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_photo)
	var rows := VBoxContainer.new()
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rows)
	var top := HBoxContainer.new()
	rows.add_child(top)
	_source.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_source.add_theme_font_size_override("font_size", 14)
	_skip.add_theme_font_size_override("font_size", 13)
	_skip.modulate = Color("a0aab1")
	top.add_child(_source)
	top.add_child(_skip)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(_line)
	_caption.hide()


func _refresh() -> void:
	if finished:
		return
	var loc := get_node("/root/I18n")
	_line.add_theme_font_size_override("font_size", 23 if _session.settings.get("large_subtitles", false) else 18)
	_skip.text = loc.t("opening.skip")
	if _phase < 0:
		return
	_photo.visible = _phase == 0
	var from_clock := _phase == 2
	_source.modulate = Color("f7bd80") if from_clock else Color("92d2dc")
	_source.text = loc.t("opening.room" if from_clock else "opening.dispatch")
	if from_clock:
		_source.text += "   " + ClosedCaptionsOverlay.compute_direction_arrow(_player.camera, clock.global_position)
	_line.text = loc.t(WINDOWS[_phase][2])


func advance(delta: float) -> void:
	if finished:
		return
	if _hud._radio_playing or _session.case_state.surge_active:
		finish()
		return
	if _field.stream_paused != _player.ui_locked:
		_field.stream_paused = _player.ui_locked
	clock.stream_paused = _player.ui_locked
	if _player.ui_locked:
		_caption.hide()
		return
	var before := elapsed
	elapsed += minf(.25, delta)
	if elapsed >= 20:
		finish()
		return
	for i in WINDOWS.size():
		var cue: Array = WINDOWS[i]
		if before < cue[0] and elapsed >= cue[0]:
			_phase = i
			_refresh()
			if i == 1 and _field.stream != null:
				_field.play()
			elif i == 2:
				_field.stop()
				clock.play_safe()
	if _phase >= 0:
		_caption.visible = elapsed < WINDOWS[_phase][1]
		if _phase == 1 and _caption.visible:
			var lines: Array = _session.case_data.get_clue("clue_radio_tape").transcript_lines
			var key := ExperimentTape.cue(lines,elapsed-3.0)
			if not key.is_empty():
				_line.text = get_node("/root/I18n").t(key)
		if _phase == 2 and not _session.settings.get("closed_captions", true):
			_caption.hide()


func finish() -> void:
	if finished:
		return
	finished = true
	_field.stop()
	clock.stop()
	_caption.hide()
	_hud.set_opening_mode(false)
	call_finished.emit()
