class_name FirstRunWizard
extends PanelContainer

## Streamer & newcomer friendly 10-second First-Run Setup Wizard:
## 1. Language (EN / TR)
## 2. Live Gamma / Brightness Calibration Strip ("Adjust until emblem is barely visible")
## 3. Master Volume
## 4. Difficulty Preset (Detective / Standard / Nightmare) + High Visibility Streamer Toggle

signal completed(settings: Dictionary)

var _title_lbl: Label = null
var _subtitle_lbl: Label = null
var _lang_en_btn: Button = null
var _lang_tr_btn: Button = null
var _gamma_slider: HSlider = null
var _gamma_val_lbl: Label = null
var _gamma_emblem_lbl: Label = null
var _gamma_strip_rects: Array[ColorRect] = []
var _vol_slider: HSlider = null
var _vol_val_lbl: Label = null
var _diff_opt: OptionButton = null
var _streamer_chk: CheckButton = null
var _start_btn: Button = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(680, 520)
	visible = false
	_build_ui()
	refresh_text()


func _build_ui() -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 22)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.modulate = Color(0.96, 0.78, 0.42)
	v.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_lbl.add_theme_font_size_override("font_size", 13)
	_subtitle_lbl.modulate = Color(0.74, 0.82, 0.90)
	v.add_child(_subtitle_lbl)

	v.add_child(HSeparator.new())

	# 1. Language Row
	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 12)
	v.add_child(lang_row)

	_lang_en_btn = Button.new()
	_lang_en_btn.text = "English (EN)"
	_lang_en_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lang_en_btn.custom_minimum_size = Vector2(0, 36)
	_lang_en_btn.pressed.connect(func() -> void: _set_locale("en"))
	lang_row.add_child(_lang_en_btn)

	_lang_tr_btn = Button.new()
	_lang_tr_btn.text = "Türkçe (TR)"
	_lang_tr_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lang_tr_btn.custom_minimum_size = Vector2(0, 36)
	_lang_tr_btn.pressed.connect(func() -> void: _set_locale("tr"))
	lang_row.add_child(_lang_tr_btn)

	# 2. Live Gamma Calibration Strip
	var gamma_box := VBoxContainer.new()
	gamma_box.add_theme_constant_override("separation", 6)
	v.add_child(gamma_box)

	var g_head := HBoxContainer.new()
	gamma_box.add_child(g_head)
	var g_lbl := Label.new()
	g_lbl.name = "GammaTitle"
	g_lbl.text = "Gamma / Brightness Calibration"
	g_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_head.add_child(g_lbl)
	_gamma_val_lbl = Label.new()
	_gamma_val_lbl.text = "1.00"
	g_head.add_child(_gamma_val_lbl)

	# Calibration visual test bar (5 dark steps + hidden 104.7 emblem in box 2)
	var strip := HBoxContainer.new()
	strip.custom_minimum_size = Vector2(0, 46)
	strip.add_theme_constant_override("separation", 4)
	gamma_box.add_child(strip)
	var base_lum: Array[float] = [0.012, 0.032, 0.068, 0.135, 0.24]
	for idx in range(base_lum.size()):
		var rect := ColorRect.new()
		rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rect.color = Color(base_lum[idx], base_lum[idx], base_lum[idx], 1.0)
		rect.set_meta("base_lum", base_lum[idx])
		strip.add_child(rect)
		_gamma_strip_rects.append(rect)
		if idx == 1:
			_gamma_emblem_lbl = Label.new()
			_gamma_emblem_lbl.text = "03:14"
			_gamma_emblem_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_gamma_emblem_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_gamma_emblem_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
			_gamma_emblem_lbl.add_theme_font_size_override("font_size", 14)
			rect.add_child(_gamma_emblem_lbl)

	_gamma_slider = HSlider.new()
	_gamma_slider.min_value = 0.70
	_gamma_slider.max_value = 1.60
	_gamma_slider.step = 0.05
	_gamma_slider.value = 1.00
	_gamma_slider.value_changed.connect(_on_gamma_changed)
	gamma_box.add_child(_gamma_slider)

	# 3. Master Volume
	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 10)
	v.add_child(vol_row)
	var v_lbl := Label.new()
	v_lbl.name = "VolTitle"
	v_lbl.text = "Master Volume"
	v_lbl.custom_minimum_size = Vector2(180, 0)
	vol_row.add_child(v_lbl)
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.value = 0.85
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.value_changed.connect(func(val: float) -> void: _vol_val_lbl.text = "%d%%" % int(round(val * 100.0)))
	vol_row.add_child(_vol_slider)
	_vol_val_lbl = Label.new()
	_vol_val_lbl.text = "85%"
	_vol_val_lbl.custom_minimum_size = Vector2(48, 0)
	vol_row.add_child(_vol_val_lbl)

	# 4. Difficulty & Streamer High Visibility
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 10)
	v.add_child(diff_row)
	var d_lbl := Label.new()
	d_lbl.name = "DiffTitle"
	d_lbl.text = "Difficulty"
	d_lbl.custom_minimum_size = Vector2(180, 0)
	diff_row.add_child(d_lbl)
	_diff_opt = OptionButton.new()
	_diff_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_diff_opt.add_item("Detective (Story / Streamer)", 0)
	_diff_opt.add_item("Standard (Recommended)", 1)
	_diff_opt.add_item("Nightmare (Scarce Light)", 2)
	_diff_opt.selected = 1
	diff_row.add_child(_diff_opt)

	_streamer_chk = CheckButton.new()
	_streamer_chk.text = "High Visibility / Streamer Atmosphere (Recommended for video)"
	_streamer_chk.button_pressed = false
	v.add_child(_streamer_chk)

	v.add_child(HSeparator.new())

	_start_btn = Button.new()
	_start_btn.custom_minimum_size = Vector2(0, 44)
	_start_btn.pressed.connect(_on_finish_pressed)
	v.add_child(_start_btn)

	_on_gamma_changed(_gamma_slider.value)


func open_wizard() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		_gamma_slider.value = float(gs.settings.get("gamma", 1.0))
		_vol_slider.value = float(gs.settings.get("master_volume", 0.85))
		var diff: String = str(gs.settings.get("difficulty", "standard"))
		_diff_opt.selected = 0 if diff == "detective" else (2 if diff == "nightmare" else 1)
		_streamer_chk.button_pressed = str(gs.settings.get("atmosphere_profile", "cold_noir")) == "high_visibility"
	_on_gamma_changed(_gamma_slider.value)
	refresh_text()
	visible = true


func _set_locale(loc: String) -> void:
	if has_node("/root/I18n"):
		get_node("/root/I18n").set_locale(loc)
	refresh_text()


func _on_gamma_changed(val: float) -> void:
	if _gamma_val_lbl != null:
		_gamma_val_lbl.text = "%.2f" % val
	for rect in _gamma_strip_rects:
		var base := float(rect.get_meta("base_lum", 0.05))
		var adj := clampf(pow(base, 1.0 / maxf(0.4, val)), 0.0, 1.0)
		rect.color = Color(adj, adj, adj * 1.04, 1.0)
	if _gamma_emblem_lbl != null:
		var vis := clampf((val - 0.65) * 0.48, 0.08, 0.85)
		_gamma_emblem_lbl.modulate = Color(vis, vis * 0.96, vis * 0.88, 1.0)


func refresh_text() -> void:
	var i18n := get_node_or_null("/root/I18n")
	if i18n == null:
		return
	_title_lbl.text = str(i18n.call("t", "wizard.title"))
	_subtitle_lbl.text = str(i18n.call("t", "wizard.subtitle"))
	_start_btn.text = str(i18n.call("t", "wizard.confirm"))
	_streamer_chk.text = str(i18n.call("t", "wizard.streamer_vis"))
	_diff_opt.set_item_text(0, str(i18n.call("t", "diff.detective")))
	_diff_opt.set_item_text(1, str(i18n.call("t", "diff.standard")))
	_diff_opt.set_item_text(2, str(i18n.call("t", "diff.nightmare")))


func _on_finish_pressed() -> void:
	var diff_names: Array[String] = ["detective", "standard", "nightmare"]
	var diff_str: String = diff_names[clampi(_diff_opt.selected, 0, 2)]
	var loc: String = str(get_node("/root/I18n").get_locale()) if has_node("/root/I18n") else "en"
	var new_s := {
		"locale": loc,
		"gamma": _gamma_slider.value,
		"master_volume": _vol_slider.value,
		"difficulty": diff_str,
		"atmosphere_profile": "high_visibility" if _streamer_chk.button_pressed else "cold_noir",
		"first_run_complete": true,
	}
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		gs.update_settings(new_s)
	visible = false
	completed.emit(new_s)
