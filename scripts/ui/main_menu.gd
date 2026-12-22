class_name MainMenu
extends Control

## Cold Signal Main Menu with Multi-Case Bureau File Select (Case 01: Apartment 4B &
## Case 02: Karasu Ward 4), Best Rank Badges, Per-Case Continue, EN/TR Toggle, Settings, Controls, Quit.

var _selected_case_id: String = "case_01_4b"

var _title_lbl: Label = null
var _subtitle_lbl: Label = null
var _case_lbl: Label = null
var _rank_lbl: Label = null
var _select_lbl: Label = null
var _case_00_btn: Button = null
var _case_01_btn: Button = null
var _case_02_btn: Button = null
var _case_03_btn: Button = null
var _new_btn: Button = null
var _continue_btn: Button = null
var _coop_btn: Button = null
var _lang_btn: Button = null
var _settings_btn: Button = null
var _controls_btn: Button = null
var _quit_btn: Button = null

var _menu_card: PanelContainer = null
var _settings_panel: SettingsPanel = null
var _coop_lobby: CoopLobbyOverlay = null
var _controls_panel: PanelContainer = null
var _controls_title: Label = null
var _controls_body: Label = null
var _controls_back_btn: Button = null


var _first_run_wizard: FirstRunWizard = null
var _menu_diorama: MenuDiorama = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if not DisplayServer.get_name().to_lower().contains("headless"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if has_node("/root/GameSession"):
		_selected_case_id = str(get_node("/root/GameSession").active_case_id)
	_build_ui()
	if has_node("/root/I18n"):
		get_node("/root/I18n").locale_changed.connect(func(_l: String) -> void: refresh_text())
	refresh_text()
	_maybe_show_first_run_wizard()


func _maybe_show_first_run_wizard() -> void:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and not bool(gs.settings.get("first_run_complete", false)):
		open_first_run_wizard()


func open_first_run_wizard() -> void:
	if _first_run_wizard != null:
		_menu_card.visible = false
		_first_run_wizard.open_wizard()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.025, 0.032, 0.048, 1.0)
	add_child(bg)

	_menu_diorama = MenuDiorama.new()
	add_child(_menu_diorama)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.055, 0.072, 0.108, 0.92)
	card_style.border_color = Color(0.32, 0.42, 0.56, 0.9)
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(6)

	_menu_card = PanelContainer.new()
	_menu_card.custom_minimum_size = Vector2(640, 610)
	_menu_card.add_theme_stylebox_override("panel", card_style)
	center.add_child(_menu_card)

	_first_run_wizard = FirstRunWizard.new()
	_first_run_wizard.completed.connect(func(_s: Dictionary) -> void:
		_menu_card.visible = true
		refresh_text()
	)
	center.add_child(_first_run_wizard)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 30)
	m.add_theme_constant_override("margin_right", 30)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 22)
	_menu_card.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 34)
	_title_lbl.modulate = Color(0.86, 0.92, 1.0)
	v.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.add_theme_font_size_override("font_size", 14)
	_subtitle_lbl.modulate = Color(0.62, 0.72, 0.84)
	v.add_child(_subtitle_lbl)

	v.add_child(HSeparator.new())

	# Multi-Case Bureau File Selector.
	_select_lbl = Label.new()
	_select_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_select_lbl.add_theme_font_size_override("font_size", 13)
	_select_lbl.modulate = Color(0.70, 0.78, 0.88)
	v.add_child(_select_lbl)

	var case_grid := GridContainer.new()
	case_grid.columns = 2
	case_grid.add_theme_constant_override("h_separation", 8)
	case_grid.add_theme_constant_override("v_separation", 6)
	v.add_child(case_grid)

	_case_00_btn = _make_case_btn(case_grid, "case_00_tutorial")
	_case_01_btn = _make_case_btn(case_grid, "case_01_4b")
	_case_02_btn = _make_case_btn(case_grid, "case_02_karasu")
	_case_03_btn = _make_case_btn(case_grid, "case_03_relay")

	var cx_btn := _make_case_btn(v, "case_complex_karasu")
	cx_btn.name = "CaseComplexBtn"
	set_meta("case_cx_btn", cx_btn)

	_case_lbl = Label.new()
	_case_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_case_lbl.add_theme_font_size_override("font_size", 15)
	_case_lbl.modulate = Color(0.95, 0.84, 0.62)
	v.add_child(_case_lbl)

	_rank_lbl = Label.new()
	_rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rank_lbl.add_theme_font_size_override("font_size", 13)
	_rank_lbl.modulate = Color(0.68, 0.90, 0.76)
	v.add_child(_rank_lbl)

	v.add_child(HSeparator.new())

	_new_btn = _make_btn(v, _on_new_case)
	_continue_btn = _make_btn(v, _on_continue_case)
	_coop_btn = _make_btn(v, func() -> void:
		_show_panel("coop")
		_coop_lobby.open_lobby()
	)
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

	# 4-Player Listen-Server Co-op Lobby subpanel.
	_coop_lobby = CoopLobbyOverlay.new()
	_coop_lobby.visible = false
	_coop_lobby.closed.connect(func() -> void: _show_panel("menu"))
	_coop_lobby.launch_requested.connect(_on_new_case)
	center.add_child(_coop_lobby)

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


func _make_case_btn(parent: Node, cid: String) -> Button:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 36)
	b.pressed.connect(func() -> void: select_case(cid))
	parent.add_child(b)
	return b


func _make_btn(parent: Node, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 38)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _show_panel(which: String) -> void:
	_menu_card.visible = which == "menu"
	_settings_panel.visible = which == "settings"
	_controls_panel.visible = which == "controls"
	if _coop_lobby != null:
		_coop_lobby.visible = which == "coop"


func select_case(cid: String) -> void:
	_selected_case_id = cid
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		gs.active_case_id = cid
		gs.play_ui_sound("ui_click")
	refresh_text()


func refresh_text() -> void:
	var i18n := get_node_or_null("/root/I18n")
	var sm := get_node_or_null("/root/SaveManager")
	if i18n == null:
		return
	_title_lbl.text = i18n.t("app.title")
	_subtitle_lbl.text = i18n.t("app.subtitle")
	_select_lbl.text = i18n.t("menu.select_case")
	_case_00_btn.text = i18n.t("menu.case_00_btn")
	_case_01_btn.text = i18n.t("menu.case_01_btn")
	_case_02_btn.text = i18n.t("menu.case_02_btn")
	_case_03_btn.text = i18n.t("menu.case_03_btn")
	if has_meta("case_cx_btn"):
		var cxb := get_meta("case_cx_btn") as Button
		cxb.text = i18n.t("menu.case_cx_btn")
		cxb.modulate = Color(1.0, 0.90, 0.55) if _selected_case_id == "case_complex_karasu" else Color(0.76, 0.84, 0.96)
	_case_00_btn.modulate = Color(1.0, 0.92, 0.68) if _selected_case_id == "case_00_tutorial" else Color(0.72, 0.76, 0.84)
	_case_01_btn.modulate = Color(1.0, 0.92, 0.68) if _selected_case_id == "case_01_4b" else Color(0.72, 0.76, 0.84)
	_case_02_btn.modulate = Color(1.0, 0.92, 0.68) if _selected_case_id == "case_02_karasu" else Color(0.72, 0.76, 0.84)
	_case_03_btn.modulate = Color(1.0, 0.92, 0.68) if _selected_case_id == "case_03_relay" else Color(0.72, 0.76, 0.84)

	var title_map: Dictionary = {
		"case_00_tutorial": "case.tut.title",
		"case_01_4b": "case.4b.title",
		"case_02_karasu": "case.k2.title",
		"case_03_relay": "case.k3.title",
		"case_complex_karasu": "case.cx.title",
	}
	var tkey: String = str(title_map.get(_selected_case_id, "case.4b.title"))
	_case_lbl.text = i18n.t(tkey)

	var best_rank := ""
	var has_case_save := false
	if sm != null:
		var profile: Dictionary = sm.load_profile()
		var ranks: Dictionary = profile.get("ranks", {}) as Dictionary
		best_rank = str(ranks.get(_selected_case_id, ""))
		var save_path: String = str(sm.get_save_path_for_case(_selected_case_id))
		has_case_save = bool(sm.has_save(save_path))

	_rank_lbl.text = i18n.t("menu.case_rank_badge", {"rank": best_rank}) if not best_rank.is_empty() else i18n.t("menu.case_unsolved")
	_new_btn.text = i18n.t("menu.new_case")
	_continue_btn.text = i18n.t("menu.continue_case")
	_continue_btn.disabled = not has_case_save
	_coop_btn.text = i18n.t("menu.coop_btn")
	_lang_btn.text = i18n.t("menu.language")
	_settings_btn.text = i18n.t("menu.settings")
	_controls_btn.text = i18n.t("menu.controls")
	_quit_btn.text = i18n.t("menu.quit")
	_controls_title.text = i18n.t("controls.title")
	_controls_body.text = i18n.t("controls.body")
	_controls_back_btn.text = i18n.t("menu.back")


var _loading_screen: LoadingScreen = null


func _ensure_loading_screen() -> LoadingScreen:
	if _loading_screen == null or not is_instance_valid(_loading_screen):
		_loading_screen = LoadingScreen.new()
		add_child(_loading_screen)
	return _loading_screen


func _on_new_case() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		gs.play_ui_sound("ui_click")
		gs.start_case_by_id(_selected_case_id)
	_ensure_loading_screen().start_threaded_load("res://scenes/game/case_4b_main.tscn")


func _on_continue_case() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		gs.play_ui_sound("ui_click")
		gs.continue_case_by_id(_selected_case_id)
	_ensure_loading_screen().start_threaded_load("res://scenes/game/case_4b_main.tscn")
