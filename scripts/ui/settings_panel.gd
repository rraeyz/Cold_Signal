class_name SettingsPanel
extends PanelContainer

## Reusable bilingual Settings panel (Master/Ambience Volume, Mouse Sensitivity, FOV, EN/TR).

signal closed()

var _title_lbl: Label = null
var _master_lbl: Label = null
var _master_slider: HSlider = null
var _amb_lbl: Label = null
var _amb_slider: HSlider = null
var _sens_lbl: Label = null
var _sens_slider: HSlider = null
var _fov_lbl: Label = null
var _fov_slider: HSlider = null
var _lang_lbl: Label = null
var _lang_btn: Button = null
var _apply_btn: Button = null


func _ready() -> void:
	custom_minimum_size = Vector2(460, 380)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.11, 0.96)
	style.border_color = Color(0.32, 0.42, 0.54, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	add_theme_stylebox_override("panel", style)
	_build_ui()
	load_from_session()
	if has_node("/root/I18n"):
		get_node("/root/I18n").locale_changed.connect(func(_l: String) -> void: refresh_text())
	refresh_text()


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 22)
	vbox.add_child(_title_lbl)
	vbox.add_child(HSeparator.new())

	_master_lbl = Label.new()
	vbox.add_child(_master_lbl)
	_master_slider = HSlider.new()
	_master_slider.min_value = 0.05
	_master_slider.max_value = 1.0
	_master_slider.step = 0.05
	vbox.add_child(_master_slider)

	_amb_lbl = Label.new()
	vbox.add_child(_amb_lbl)
	_amb_slider = HSlider.new()
	_amb_slider.min_value = 0.05
	_amb_slider.max_value = 1.0
	_amb_slider.step = 0.05
	vbox.add_child(_amb_slider)

	_sens_lbl = Label.new()
	vbox.add_child(_sens_lbl)
	_sens_slider = HSlider.new()
	_sens_slider.min_value = 0.0008
	_sens_slider.max_value = 0.0060
	_sens_slider.step = 0.0002
	vbox.add_child(_sens_slider)

	_fov_lbl = Label.new()
	vbox.add_child(_fov_lbl)
	_fov_slider = HSlider.new()
	_fov_slider.min_value = 60.0
	_fov_slider.max_value = 95.0
	_fov_slider.step = 1.0
	vbox.add_child(_fov_slider)

	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 12)
	vbox.add_child(lang_row)
	_lang_lbl = Label.new()
	_lang_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lang_row.add_child(_lang_lbl)
	_lang_btn = Button.new()
	_lang_btn.custom_minimum_size = Vector2(180, 34)
	_lang_btn.pressed.connect(func() -> void:
		if has_node("/root/I18n"):
			get_node("/root/I18n").toggle_locale()
			refresh_text()
	)
	lang_row.add_child(_lang_btn)

	_apply_btn = Button.new()
	_apply_btn.custom_minimum_size = Vector2(0, 40)
	_apply_btn.pressed.connect(_on_apply)
	vbox.add_child(_apply_btn)


func load_from_session() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs == null:
		return
	var s: Dictionary = gs.settings
	_master_slider.value = float(s.get("master_volume", 0.85))
	_amb_slider.value = float(s.get("ambience_volume", 0.80))
	_sens_slider.value = float(s.get("mouse_sensitivity", 0.0024))
	_fov_slider.value = float(s.get("fov", 75.0))


func refresh_text() -> void:
	var i18n := get_node_or_null("/root/I18n")
	if i18n == null:
		return
	_title_lbl.text = i18n.t("settings.title")
	_master_lbl.text = i18n.t("settings.master_vol")
	_amb_lbl.text = i18n.t("settings.ambience_vol")
	_sens_lbl.text = i18n.t("settings.sensitivity")
	_fov_lbl.text = "%s (%.0f)" % [i18n.t("settings.fov"), _fov_slider.value]
	_lang_lbl.text = i18n.t("settings.language")
	_lang_btn.text = i18n.t("menu.language")
	_apply_btn.text = i18n.t("settings.apply")


func _on_apply() -> void:
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs != null:
		gs.update_settings({
			"locale": i18n.get_locale() if i18n != null else "en",
			"master_volume": _master_slider.value,
			"ambience_volume": _amb_slider.value,
			"mouse_sensitivity": _sens_slider.value,
			"fov": _fov_slider.value,
		})
		gs.play_ui_sound("ui_click")
	closed.emit()
