class_name RadioTunerOverlay
extends Control

## Interactive Analog FM Transceiver Tuner (88.0 - 108.0 MHz).
## Lets the detective scan ghost frequencies (91.4, 98.2, 101.9 MHz) and lock onto
## the 104.7 MHz anomaly carrier (with a Quick-Tune button so no one can get stuck).

signal closed()
signal frequency_changed(tenths: int)
signal tape_playback_requested(clue_id: String)

const MIN_FREQ := 88.0
const MAX_FREQ := 108.0
const TARGET_FREQ := 104.7
var _tenths := 924
var _stable_time := 0.0
var _held_key := 0
var _held_time := 0.0
var _assist := CheckBox.new()
var _transcript := Button.new()
var _lock_progress := ProgressBar.new()

var is_open: bool = false
var current_clue_id: String = "clue_radio_tape"
var current_freq: float = 92.4
var is_locked: bool = false

var _title_lbl: Label = null
var _freq_lbl: Label = null
var _signal_lbl: Label = null
var _ghost_lbl: Label = null
var _dial_canvas: Control = null
var _freq_slider: HSlider = null
var _vu_bar: ProgressBar = null
var _quick_btn: Button = null
var _play_btn: Button = null
var _close_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	if has_node("/root/I18n"):
		get_node("/root/I18n").locale_changed.connect(func(_l: String) -> void: _refresh_ui())
	if has_node("/root/GameSession"):
		get_node("/root/GameSession").ui_force_close_requested.connect(func(_r: String) -> void:
			if is_open:
				close_tuner()
		)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.04, 0.88)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var chassis := PanelContainer.new()
	chassis.custom_minimum_size = Vector2(640, 390)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.08, 0.09, 0.98)
	st.border_color = Color(0.42, 0.36, 0.24, 0.95)
	st.set_border_width_all(3)
	st.set_corner_radius_all(6)
	chassis.add_theme_stylebox_override("panel", st)
	center.add_child(chassis)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 22)
	chassis.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 19)
	_title_lbl.modulate = Color(0.95, 0.84, 0.56)
	v.add_child(_title_lbl)

	# Illuminated analog dial canvas.
	var dial_frame := PanelContainer.new()
	dial_frame.custom_minimum_size = Vector2(560, 74)
	var dst := StyleBoxFlat.new()
	dst.bg_color = Color(0.11, 0.09, 0.05, 1.0)
	dst.border_color = Color(0.55, 0.44, 0.22, 0.9)
	dst.set_border_width_all(2)
	dial_frame.add_theme_stylebox_override("panel", dst)
	v.add_child(dial_frame)

	_dial_canvas = Control.new()
	_dial_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dial_canvas.draw.connect(_on_draw_dial)
	dial_frame.add_child(_dial_canvas)

	_freq_lbl = Label.new()
	_freq_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_freq_lbl.add_theme_font_size_override("font_size", 24)
	_freq_lbl.modulate = Color(1.0, 0.78, 0.36)
	v.add_child(_freq_lbl)

	_freq_slider = HSlider.new()
	_freq_slider.min_value = MIN_FREQ
	_freq_slider.max_value = MAX_FREQ
	_freq_slider.step = 0.1
	_freq_slider.value = current_freq
	_freq_slider.value_changed.connect(_on_freq_changed)
	v.add_child(_freq_slider)

	_vu_bar = ProgressBar.new()
	_vu_bar.min_value = 0.0
	_vu_bar.max_value = 100.0
	_vu_bar.custom_minimum_size = Vector2(0, 18)
	_vu_bar.show_percentage = false
	v.add_child(_vu_bar)

	_signal_lbl = Label.new()
	_signal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_signal_lbl.add_theme_font_size_override("font_size", 15)
	v.add_child(_signal_lbl)

	_ghost_lbl = Label.new()
	_ghost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ghost_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ghost_lbl.custom_minimum_size = Vector2(0, 44)
	_ghost_lbl.add_theme_font_size_override("font_size", 14)
	_ghost_lbl.modulate = Color(0.76, 0.88, 0.98)
	v.add_child(_ghost_lbl)

	_lock_progress.max_value = EvidenceRules.LOCK_MS
	_lock_progress.show_percentage = false
	_lock_progress.custom_minimum_size.y = 6
	v.add_child(_lock_progress)
	var access := HBoxContainer.new()
	access.alignment = BoxContainer.ALIGNMENT_CENTER
	access.add_theme_constant_override("separation", 18)
	_assist.toggled.connect(func(_on: bool) -> void:
		_reset_lock()
		_evaluate_signal()
		_refresh_ui()
	)
	access.add_child(_assist)
	_transcript.pressed.connect(_read_transcript)
	access.add_child(_transcript)
	v.add_child(access)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	v.add_child(btn_row)

	_quick_btn = Button.new()
	_quick_btn.custom_minimum_size = Vector2(185, 40)
	_quick_btn.pressed.connect(func() -> void: tune_to(TARGET_FREQ))
	btn_row.add_child(_quick_btn)

	_play_btn = Button.new()
	_play_btn.custom_minimum_size = Vector2(185, 40)
	_play_btn.disabled = true
	_play_btn.pressed.connect(_on_play_tape)
	btn_row.add_child(_play_btn)

	_close_btn = Button.new()
	_close_btn.custom_minimum_size = Vector2(150, 40)
	_close_btn.pressed.connect(close_tuner)
	btn_row.add_child(_close_btn)


func open_tuner(clue_id: String = "clue_radio_tape") -> void:
	_reset_lock()
	current_clue_id = clue_id
	is_open = true
	visible = true
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and gs.case_data != null and gs.case_data.rules_version == 2:
		gs.dispatch({"type":"observe_source", "clue_id":clue_id, "source":"radio_carrier"})
	if gs != null and gs.case_state != null and gs.case_state.is_clue_discovered(clue_id):
		tune_to(TARGET_FREQ)
	else:
		tune_to(92.4)
	_refresh_ui()


func close_tuner() -> void:
	if not is_open:
		return
	is_open = false
	_reset_lock()
	visible = false
	closed.emit()
	var session := get_node("/root/GameSession")
	var state: CaseState = session.case_state
	if state != null and state.case_id == "case_01_4b" and state.is_clue_discovered(current_clue_id) and state.radio_test.elapsed < 0:
		var key := "supply.hint" if state.radio_test.connected else "supply.again"
		session.toast_requested.emit(get_node("/root/I18n").t(key), false)


func _reset_lock() -> void:
	is_locked = false
	_stable_time = 0.0
	_lock_progress.value = 0
	_held_time = 0.0
	_held_key = 0


func tune_to(freq: float) -> void:
	var next := clampi(roundi(freq * 10.0), 880, 1080)
	if next != _tenths:
		is_locked = false
		_stable_time = 0.0
		_lock_progress.value = 0
	_tenths = next
	frequency_changed.emit(_tenths)
	current_freq = _tenths / 10.0
	_freq_slider.set_value_no_signal(current_freq)
	_evaluate_signal()
	_refresh_ui()


func _on_freq_changed(val: float) -> void:
	tune_to(val)


var band_pass_on: bool = false
var noise_gate_on: bool = false
var collected_cassettes: Array[String] = ["tape_0314_emergency"]
var _wave_t: float = 0.0
var _band_btn: CheckButton = null
var _gate_btn: CheckButton = null
var _decrypt_lbl: Label = null


func set_subcarrier_filters(bp: bool, ng: bool) -> bool:
	band_pass_on = bp
	noise_gate_on = ng
	if _band_btn != null:
		_band_btn.button_pressed = bp
	if _gate_btn != null:
		_gate_btn.button_pressed = ng
	_refresh_ui()
	return is_subcarrier_decrypted()


func is_subcarrier_decrypted() -> bool:
	return is_locked and band_pass_on and noise_gate_on


func get_active_numbers_station_code() -> String:
	var gs := get_node_or_null("/root/GameSession")
	var seed_val := 40314
	if gs != null and gs.case_state != null:
		seed_val = int(gs.case_state.rng_seed) if gs.case_state.get("rng_seed") != null else 40314
	return KeypadOverlay.derive_seed_code(seed_val, "0314")


func _process(delta: float) -> void:
	if not is_open:
		return
	_wave_t += delta * 5.0
	if _held_key != 0:
		_held_time += delta
	if not is_locked and EvidenceRules.in_band(_tenths, _assist.button_pressed):
		_stable_time += delta
		_lock_progress.value = _stable_time * 1000.0
		if _stable_time + 0.000001 >= EvidenceRules.LOCK_MS / 1000.0:
			is_locked = true
			_evaluate_signal()
			_refresh_ui()
	if _dial_canvas != null:
		_dial_canvas.queue_redraw()


func _evaluate_signal() -> void:
	var dist := absf(current_freq - TARGET_FREQ)
	var strength := 12.0
	if is_locked:
		strength = 98.0
	elif dist < 2.2:
		strength = lerpf(28.0, 82.0, 1.0 - dist / 2.2)
	elif absf(current_freq - 91.4) < 0.35 or absf(current_freq - 98.2) < 0.35 or absf(current_freq - 101.9) < 0.35:
		strength = 54.0
	if _vu_bar != null:
		_vu_bar.value = strength
	if _play_btn != null:
		_play_btn.disabled = not is_locked
	_transcript.disabled = not is_locked
	if _dial_canvas != null:
		_dial_canvas.queue_redraw()


func _confirm_signal(source: String) -> bool:
	if not is_open or not is_locked:
		return false
	var gs := get_node("/root/GameSession")
	if gs.case_data.rules_version == 2:
		var result: Dictionary = gs.dispatch({"type":"finish_tuning", "clue_id":current_clue_id,
			"source":source, "tenths":_tenths, "held_ms":roundi(_stable_time * 1000),
			"assisted":_assist.button_pressed})
		return result.ok
	if not gs.case_state.is_clue_discovered(current_clue_id):
		gs.dispatch({"type":"discover_clue", "clue_id":current_clue_id})
	return true


func _on_play_tape() -> void:
	if _confirm_signal("radio_played"):
		tape_playback_requested.emit(current_clue_id)
		close_tuner()


func _read_transcript() -> void:
	if not _confirm_signal("radio_transcript"):
		return
	var clue: Dictionary = get_node("/root/GameSession").case_data.get_clue(current_clue_id)
	var lines := PackedStringArray()
	for line in clue.get("transcript_lines", []):
		lines.append(get_node("/root/I18n").t(line.text_key))
	_ghost_lbl.text = "\n".join(lines)


func _refresh_ui() -> void:
	var i18n := get_node_or_null("/root/I18n")
	if i18n == null:
		return
	_assist.text = i18n.t("tuner.assist")
	_transcript.text = i18n.t("tuner.transcript")
	_title_lbl.text = i18n.t("tuner.title")
	var session := get_node("/root/GameSession")
	if session.case_state != null and session.case_state.case_id == "case_01_4b":
		var mains: bool = session.case_state.power_on and session.case_state.radio_test.connected
		_title_lbl.text = "FM   /   " + i18n.t("supply.local" if mains else "supply.copy")
	_freq_lbl.text = i18n.t("tuner.freq_label", {"freq": "%.1f" % current_freq})
	_quick_btn.text = i18n.t("tuner.lock_btn")
	_play_btn.text = i18n.t("tuner.play_btn")
	_close_btn.text = i18n.t("tuner.close_btn")

	var dist := absf(current_freq - TARGET_FREQ)
	if is_locked:
		_signal_lbl.text = i18n.t("tuner.signal_locked")
		_signal_lbl.modulate = Color(0.45, 0.96, 0.58)
		if is_subcarrier_decrypted():
			_ghost_lbl.text = "%s [SUB-CARRIER: CODE %s]" % [i18n.t("tuner.choose"), get_active_numbers_station_code()]
		else:
			_ghost_lbl.text = i18n.t("tuner.choose")
	elif EvidenceRules.in_band(_tenths, _assist.button_pressed):
		_signal_lbl.text = i18n.t("tuner.hold")
		_signal_lbl.modulate = Color(0.98, 0.82, 0.38)
		_ghost_lbl.text = ""
	elif dist < 2.2:
		_signal_lbl.text = i18n.t("tuner.signal_near")
		_signal_lbl.modulate = Color(0.98, 0.82, 0.38)
		_ghost_lbl.text = i18n.t("hud.radio_hint")
	else:
		_signal_lbl.text = i18n.t("tuner.signal_weak")
		_signal_lbl.modulate = Color(0.68, 0.72, 0.78)
		if absf(current_freq - 91.4) < 0.35:
			_ghost_lbl.text = i18n.t("tuner.ghost_914")
		elif absf(current_freq - 98.2) < 0.35:
			_ghost_lbl.text = "%s [%s]" % [i18n.t("tuner.ghost_982"), get_active_numbers_station_code()]
		elif absf(current_freq - 101.9) < 0.35:
			_ghost_lbl.text = i18n.t("tuner.ghost_1019")
		else:
			_ghost_lbl.text = ""


func _on_draw_dial() -> void:
	var sz := _dial_canvas.size
	if sz.x < 10.0:
		return
	# Tick marks from 88 to 108 MHz.
	var steps := 40
	for i in range(steps + 1):
		var frac := float(i) / float(steps)
		var x := lerpf(16.0, sz.x - 16.0, frac)
		var major := (i % 4) == 0
		var y0 := 14.0 if major else 26.0
		var col := Color(0.92, 0.78, 0.45, 0.85) if major else Color(0.65, 0.55, 0.35, 0.55)
		_dial_canvas.draw_line(Vector2(x, y0), Vector2(x, sz.y - 12.0), col, 2.0 if major else 1.0)

	# Live oscilloscope overlay wave on dial glass.
	var wave_pts := PackedVector2Array()
	var w_amp := 12.0 if is_locked else 5.0
	var w_col := Color(0.35, 0.96, 0.62, 0.72) if is_locked else Color(0.95, 0.72, 0.30, 0.42)
	for j in range(49):
		var t := float(j) / 48.0
		var wx := lerpf(16.0, sz.x - 16.0, t)
		var wy := sz.y * 0.5 + sin(t * 24.0 + _wave_t) * w_amp * sin(t * PI)
		wave_pts.append(Vector2(wx, wy))
	_dial_canvas.draw_polyline(wave_pts, w_col, 1.6, true)

	# Target 104.7 subtle amber marker dot.
	var target_frac := (TARGET_FREQ - MIN_FREQ) / (MAX_FREQ - MIN_FREQ)
	var tx := lerpf(16.0, sz.x - 16.0, target_frac)
	_dial_canvas.draw_circle(Vector2(tx, 10.0), 3.5, Color(0.35, 0.95, 0.55, 0.75))

	# Glowing red analog tuning needle.
	var cur_frac := (current_freq - MIN_FREQ) / (MAX_FREQ - MIN_FREQ)
	var nx := lerpf(16.0, sz.x - 16.0, cur_frac)
	_dial_canvas.draw_line(Vector2(nx, 4.0), Vector2(nx, sz.y - 4.0), Color(1.0, 0.22, 0.18, 0.98), 3.0)


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("pause_menu"):
		close_tuner()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		tune_to(current_freq + (0.1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -0.1))
	elif event is InputEventKey and event.keycode in [KEY_LEFT, KEY_RIGHT]:
		if event.pressed:
			if _held_key != event.keycode:
				_held_time = 0.0
			_held_key = event.keycode
			var step := 0.5 if event.echo and _held_time > 0.7 else 0.1
			tune_to(current_freq + (step if event.keycode == KEY_RIGHT else -step))
		else:
			_held_key = 0
	else:
		return
	get_viewport().set_input_as_handled()
