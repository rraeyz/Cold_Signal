class_name MainMenu
extends Control

## Cold Signal Main Menu (New Case / Continue / Language EN-TR / Settings / Controls / Quit).
## 100% localized via I18n with live language switching.

var _title_lbl: Label = null
var _subtitle_lbl: Label = null
var _case_lbl: Label = null
var _new_btn: Button = null
var _continue_btn: Button = null
var _lang_btn: Button = null
var _settings_btn: Button = null
var _controls_btn: Button = null
var _quit_btn: Button = null

var _menu_card: PanelContainer = null
var _settings_panel: SettingsPanel = null
var _controls_panel: PanelContainer = null
var _controls_title: Label = null
var _controls_body: Label = null
var _controls_back_btn: Button = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if not DisplayServer.get_name().to_lower().contains("headless"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_ui()
	if has_node("/root/I18n"):
		get_node("/root/I18n").locale_changed.connect(func(_l: String) -> void: refresh_text())
	refresh_text()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.025, 0.032, 0.048, 1.0)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.06, 0.08, 0.12, 0.96)
	card_style.border_color = Color(0.28, 0.38, 0.52, 0.9)
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(6)

	_menu_card = PanelContainer.new()
	_menu_card.custom_minimum_size = Vector2(540, 480)
	_menu_card.add_theme_stylebox_override("panel", card_style)
	center.add_child(_menu_card)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 36)
	m.add_theme_constant_override("margin_right", 36)
	m.add_theme_constant_override("margin_top", 30)
	m.add_theme_constant_override("margin_bottom", 30)
	_menu_card.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 36)
	_title_lbl.modulate = Color(0.86, 0.92, 1.0)
	v.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.add_theme_font_size_override("font_size", 14)
	_subtitle_lbl.modulate = Color(0.62, 0.72, 0.84)
	v.add_child(_subtitle_lbl)

	_case_lbl = Label.new()
	_case_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_case_lbl.add_theme_font_size_override("font_size", 16)
	_case_lbl.modulate = Color(0.95, 0.84, 0.62)
	v.add_child(_case_lbl)

	v.add_child(HSeparator.new())

	_new_btn = _make_btn(v, _on_new_case)
	_continue_btn = _make_btn(v, _on_continue_case)
	_lang_btn = _make_btn(v, func() -> void:
		if has_node("/root/I18n"):
			var next_loc: String = get_node("/root/I18n").toggle_locale()
			if has_node("/root/GameSession"):
				get_node("/root/GameSession").update_settings({"locale": next_loc})
				get_node("/root/GameSession").play_ui_sound("ui_click")
	)
	_settings_btn = _make_btn(v, func() -> void:
		_settings_panel.load_from_session()
		_show_panel("settings")
	)
	_controls_btn = _make_btn(v, func() -> void: _show_panel("controls"))
	_quit_btn = _make_btn(v, func() -> void: get_tree().quit())

	# Settings subpanel.
	_settings_panel = SettingsPanel.new()
	_settings_panel.visible = false
	_settings_panel.closed.connect(func() -> void: _show_panel("menu"))
	center.add_child(_settings_panel)

	# Controls subpanel.
	_controls_panel = PanelContainer.new()
	_controls_panel.custom_minimum_size = Vector2(580, 400)
	_controls_panel.visible = false
	_controls_panel.add_theme_stylebox_override("panel", card_style)
	center.add_child(_controls_panel)

	var cm := MarginContainer.new()
	cm.add_theme_constant_override("margin_left", 28)
	cm.add_theme_constant_override("margin_right", 28)
	cm.add_theme_constant_override("margin_top", 24)
	cm.add_theme_constant_override("margin_bottom", 24)
	_controls_panel.add_child(cm)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 12)
	cm.add_child(cv)

	_controls_title = Label.new()
	_controls_title.add_theme_font_size_override("font_size", 22)
	cv.add_child(_controls_title)
	cv.add_child(HSeparator.new())

	_controls_body = Label.new()
	_controls_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_controls_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(_controls_body)

	_controls_back_btn = _make_btn(cv, func() -> void: _show_panel("menu"))


func _make_btn(parent: Node, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 42)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _show_panel(which: String) -> void:
	_menu_card.visible = which == "menu"
	_settings_panel.visible = which == "settings"
	_controls_panel.visible = which == "controls"


func refresh_text() -> void:
	var i18n := get_node_or_null("/root/I18n")
	var sm := get_node_or_null("/root/SaveManager")
	if i18n == null:
		return
	_title_lbl.text = i18n.t("app.title")
	_subtitle_lbl.text = i18n.t("app.subtitle")
	_case_lbl.text = i18n.t("case.4b.title")
	_new_btn.text = i18n.t("menu.new_case")
	_continue_btn.text = i18n.t("menu.continue_case")
	_continue_btn.disabled = sm == null or not bool(sm.has_save())
	_lang_btn.text = i18n.t("menu.language")
	_settings_btn.text = i18n.t("menu.settings")
	_controls_btn.text = i18n.t("menu.controls")
	_quit_btn.text = i18n.t("menu.quit")
	_controls_title.text = i18n.t("controls.title")
	_controls_body.text = i18n.t("controls.body")
	_controls_back_btn.text = i18n.t("menu.back")


func _on_new_case() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		gs.play_ui_sound("ui_click")
		gs.start_new_case()
	get_tree().change_scene_to_file("res://scenes/game/case_4b_main.tscn")


func _on_continue_case() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		gs.play_ui_sound("ui_click")
		gs.continue_saved_case()
	get_tree().change_scene_to_file("res://scenes/game/case_4b_main.tscn")
