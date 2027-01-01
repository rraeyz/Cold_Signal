class_name PauseMenu
extends Control

## In-game Pause Menu with Resume, Save Progress, Settings, Controls, EN/TR toggle, and Main Menu.

signal resumed()

var _title_lbl: Label = null
var _resume_btn: Button = null
var _slots := SaveSlotPicker.new()
var _slots_btn: Button
var _save_btn: Button = null
var _lang_btn: Button = null
var _settings_btn: Button = null
var _controls_btn: Button = null
var _menu_btn: Button = null
var _saved_lbl: Label = null

var _main_box: PanelContainer = null
var _settings_panel: SettingsPanel = null
var _controls_panel: PanelContainer = null
var _controls_title: Label = null
var _controls_body: Label = null
var _controls_rebind_btn: Button = null
var _controls_back_btn: Button = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	if has_node("/root/I18n"):
		get_node("/root/I18n").locale_changed.connect(func(_l: String) -> void: refresh_text())
	refresh_text()


func toggle_pause() -> void:
	if _slots.is_open:
		_slots.close_picker()
	elif visible:
		close_pause()
	else:
		open_pause()


func open_pause() -> void:
	visible = true
	_saved_lbl.visible = false
	_show_subpanel("main")
	refresh_text()


func close_pause() -> void:
	if not visible:
		return
	visible = false
	resumed.emit()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.05, 0.85)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# Main pause card (uses 1978 BureauTheme aged-dossier brass styling).
	_main_box = PanelContainer.new()
	_main_box.custom_minimum_size = Vector2(380, 400)
	center.add_child(_main_box)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 22)
	_main_box.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.modulate = Color(0.96, 0.86, 0.62)
	v.add_child(_title_lbl)
	v.add_child(HSeparator.new())

	_resume_btn = _make_btn(v, close_pause)
	_save_btn = _make_btn(v, func() -> void:
		var gs := get_node_or_null("/root/GameSession")
		if gs != null and gs.save_current_case():
			_saved_lbl.visible = true
			gs.play_ui_sound("ui_click")
	)
	center.add_child(_slots)
	_slots.closed.connect(func() -> void: _show_subpanel("main"))
	_slots.slot_loaded.connect(func(_idx: int) -> void: get_tree().reload_current_scene())
	_slots_btn = _make_btn(v, func() -> void:
		_show_subpanel("slots")
		_slots.open_for_case(get_node("/root/GameSession").case_state.case_id)
	)
	_lang_btn = _make_btn(v, func() -> void:
		if has_node("/root/I18n"):
			get_node("/root/I18n").toggle_locale()
	)
	_settings_btn = _make_btn(v, func() -> void:
		_settings_panel.load_from_session()
		_show_subpanel("settings")
	)
	_controls_btn = _make_btn(v, func() -> void: _show_subpanel("controls"))
	_menu_btn = _make_btn(v, func() -> void:
		var scene := get_tree().current_scene
		if scene and scene.has_node("FieldAutosave"):
			scene.get_node("FieldAutosave").flush()
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	)

	_saved_lbl = Label.new()
	_saved_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_saved_lbl.modulate = Color(0.55, 0.94, 0.65)
	_saved_lbl.visible = false
	v.add_child(_saved_lbl)

	# Settings subpanel.
	_settings_panel = SettingsPanel.new()
	_settings_panel.visible = false
	_settings_panel.closed.connect(func() -> void: _show_subpanel("main"))
	center.add_child(_settings_panel)

	# Controls subpanel.
	_controls_panel = PanelContainer.new()
	_controls_panel.custom_minimum_size = Vector2(600, 410)
	_controls_panel.visible = false
	center.add_child(_controls_panel)

	var cm := MarginContainer.new()
	cm.add_theme_constant_override("margin_left", 24)
	cm.add_theme_constant_override("margin_right", 24)
	cm.add_theme_constant_override("margin_top", 22)
	cm.add_theme_constant_override("margin_bottom", 22)
	_controls_panel.add_child(cm)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 12)
	cm.add_child(cv)

	_controls_title = Label.new()
	_controls_title.add_theme_font_size_override("font_size", 22)
	_controls_title.modulate = Color(0.96, 0.86, 0.62)
	cv.add_child(_controls_title)
	cv.add_child(HSeparator.new())

	_controls_body = Label.new()
	_controls_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_controls_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(_controls_body)

	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 10)
	cv.add_child(crow)

	_controls_rebind_btn = _make_btn(crow, func() -> void:
		_settings_panel.open_tab(2)
		_show_subpanel("settings")
	)
	_controls_rebind_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_controls_rebind_btn.modulate = Color(1.0, 0.90, 0.62)

	_controls_back_btn = _make_btn(crow, func() -> void: _show_subpanel("main"))
	_controls_back_btn.custom_minimum_size = Vector2(140, 38)


func _make_btn(parent: Node, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 38)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _show_subpanel(which: String) -> void:
	_main_box.visible = which == "main"
	_settings_panel.visible = which == "settings"
	_controls_panel.visible = which == "controls"


func refresh_text() -> void:
	var i18n := get_node_or_null("/root/I18n")
	if i18n == null:
		return
	_title_lbl.text = i18n.t("menu.paused")
	_resume_btn.text = i18n.t("menu.resume")
	_slots_btn.text = i18n.t("save.slots_title")
	_slots_btn.disabled = get_node("/root/CoopNet").is_active
	_save_btn.text = i18n.t("coop.save" if get_node("/root/GameSession").squad_save else "menu.save_now")
	_lang_btn.text = i18n.t("menu.language")
	_settings_btn.text = i18n.t("menu.settings")
	_controls_btn.text = i18n.t("menu.controls")
	_menu_btn.text = i18n.t("menu.return_menu")
	_saved_lbl.text = i18n.t("menu.saved_toast")
	_controls_title.text = i18n.t("controls.title")
	_controls_body.text = i18n.t("controls.body")
	if _controls_rebind_btn != null:
		_controls_rebind_btn.text = i18n.t("controls.rebind_btn")
	_controls_back_btn.text = i18n.t("menu.back")


func back() -> void:
	if _slots.is_open:
		_slots.close_picker()
	elif not _main_box.visible:
		_show_subpanel("main")
	else:
		close_pause()


func capturing_key() -> bool:
	return _settings_panel.visible and not _settings_panel._rebinding_action.is_empty()
