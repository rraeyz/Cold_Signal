class_name CaseBriefingOverlay
extends PanelContainer

## Cinematic Typewriter + Live 104.7 MHz Oscilloscope Case Briefing & Pre-Case
## Bureau Archive Desk (inspired by Conrad Stevenson's Paranormal P.I.).
## Players can read 3 historical clippings and pin up to 3 starting leads onto
## the Evidence Board before entering, or press [SPACE] / Skip anytime.

signal briefing_finished(pinned_leads: Array)

var is_open: bool = false
var _full_text: String = ""
var _shown_chars: float = 0.0
var _wave_phase: float = 0.0
var _pinned_leads: Array[String] = []
var _clipping_keys: Array[String] = []

var _title_lbl: Label = null
var _body_lbl: Label = null
var _wave_canvas: Control = null
var _archive_box: HBoxContainer = null
var _lead_count_lbl: Label = null
var _enter_btn: Button = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.028, 0.042, 0.96)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(820, 540)
	center.add_child(card)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 22)
	card.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.modulate = Color(0.95, 0.76, 0.38)
	v.add_child(_title_lbl)

	# Live 104.7 MHz Oscilloscope Strip
	_wave_canvas = _OscilloscopeCanvas.new()
	_wave_canvas.custom_minimum_size = Vector2(740, 56)
	v.add_child(_wave_canvas)

	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.custom_minimum_size = Vector2(740, 120)
	_body_lbl.add_theme_font_size_override("font_size", 15)
	_body_lbl.modulate = Color(0.86, 0.92, 0.96)
	v.add_child(_body_lbl)

	v.add_child(HSeparator.new())

	_lead_count_lbl = Label.new()
	_lead_count_lbl.add_theme_font_size_override("font_size", 13)
	_lead_count_lbl.modulate = Color(0.75, 0.85, 0.96)
	v.add_child(_lead_count_lbl)

	_archive_box = HBoxContainer.new()
	_archive_box.add_theme_constant_override("separation", 10)
	_archive_box.custom_minimum_size = Vector2(740, 140)
	v.add_child(_archive_box)

	_enter_btn = Button.new()
	_enter_btn.custom_minimum_size = Vector2(0, 42)
	_enter_btn.pressed.connect(close_briefing)
	v.add_child(_enter_btn)


func open_for_case(case_id: String) -> void:
	is_open = true
	visible = true
	_pinned_leads.clear()
	_shown_chars = 0.0

	var i18n := get_node_or_null("/root/I18n")
	var title_str := "CASE BRIEFING // 104.7 MHz"
	var body_str := "03:14 emergency carrier detected. Investigate the site and verify every claim."
	if i18n != null:
		var gs := get_node_or_null("/root/GameSession")
		if gs != null and gs.case_data != null:
			title_str = str(i18n.call("t", gs.case_data.title_key))
			body_str = str(i18n.call("t", gs.case_data.summary_key))
		_enter_btn.text = str(i18n.call("t", "briefing.enter"))
	else:
		_enter_btn.text = "Enter Field Site [SPACE]"

	_title_lbl.text = title_str
	_full_text = body_str
	_body_lbl.text = ""

	# Build 3 Bureau Pre-Case Archive Clippings
	for ch in _archive_box.get_children():
		ch.queue_free()
	_clipping_keys = [
		"briefing.clip_01",
		"briefing.clip_02",
		"briefing.clip_03",
	]
	var group: String = {"case_complex_karasu":"cx","case_00_tutorial":"tut","case_03_relay":"k3"}.get(case_id,"")
	if not group.is_empty():
		_clipping_keys.clear()
		for i in range(1,4):
			_clipping_keys.append("briefing.%s.%d" % [group,i])
	elif case_id == "case_02_karasu":
		_clipping_keys = ["briefing.clip_k2_01", "briefing.clip_k2_02", "briefing.clip_k2_03"]
	for key in _clipping_keys:
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.toggle_mode = true
		var clip_txt := str(i18n.call("t", key)) if i18n != null else key
		btn.text = clip_txt
		btn.toggled.connect(func(on: bool) -> void: _toggle_lead(clip_txt, on))
		_archive_box.add_child(btn)
	_refresh_lead_label()


func _toggle_lead(lead_text: String, on: bool) -> void:
	if on:
		if not _pinned_leads.has(lead_text) and _pinned_leads.size() < 3:
			_pinned_leads.append(lead_text)
	else:
		_pinned_leads.erase(lead_text)
	_refresh_lead_label()


func _refresh_lead_label() -> void:
	var i18n := get_node_or_null("/root/I18n")
	if i18n != null:
		_lead_count_lbl.text = str(i18n.call("t", "briefing.archive_hint", {"n": _pinned_leads.size()}))
	else:
		_lead_count_lbl.text = "Pre-Case Archive Leads Pinned: %d / 3" % _pinned_leads.size()


func _process(delta: float) -> void:
	if not is_open:
		return
	_wave_phase += delta * 4.5
	if _wave_canvas != null:
		_wave_canvas.set_meta("phase", _wave_phase)
		_wave_canvas.queue_redraw()
	if _shown_chars < float(_full_text.length()):
		_shown_chars = minf(float(_full_text.length()), _shown_chars + delta * 68.0)
		_body_lbl.text = _full_text.substr(0, int(_shown_chars))


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if (event as InputEventKey).keycode == KEY_SPACE:
			if _shown_chars < float(_full_text.length()):
				_shown_chars = float(_full_text.length())
				_body_lbl.text = _full_text
			else:
				close_briefing()
			get_viewport().set_input_as_handled()


func close_briefing() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and gs.case_state != null:
		for lead in _pinned_leads:
			gs.dispatch({"type": "add_note", "text": "[ARCHIVE] " + lead})
	briefing_finished.emit(_pinned_leads.duplicate())


class _OscilloscopeCanvas extends Control:
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.02, 0.04, 0.055, 1.0))
		draw_rect(r, Color(0.24, 0.44, 0.56, 0.7), false, 1.0)
		var ph := float(get_meta("phase", 0.0))
		var mid_y := size.y * 0.5
		var pts := PackedVector2Array()
		var steps := 72
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var x := t * size.x
			var env := sin(t * PI)
			var y := mid_y + (sin(t * 28.0 + ph) * 14.0 + sin(t * 71.0 - ph * 1.7) * 5.0) * env
			pts.append(Vector2(x, y))
		draw_polyline(pts, Color(0.32, 0.92, 0.68, 0.92), 2.0, true)
