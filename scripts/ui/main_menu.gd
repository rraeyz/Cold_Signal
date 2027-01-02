class_name MainMenu
extends Control

## AAA Horror Detective Main Menu (Alan Wake 2 / Resident Evil inspired layout):
## - Full-screen live 3D rainy-window detective desk backdrop (`MenuDiorama`)
## - Left-side atmospheric gradient scrim keeping right 65% wide open to the 3D scene
## - Left-aligned cinematic typography (`COLD SIGNAL` + `104.7 MHz // 03:14` frequency tag)
## - Sleek borderless left-rail action buttons + slide-out Bureau Case Dossier drawer
##   for all 5 playable cases & 16-Room Karasu Complex Operation, plus 4-Player Co-op Lobby.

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
var _archive := MetaBoardOverlay.new()
var _archive_btn := Button.new()
var _slots := SaveSlotPicker.new()
var _continue_btn: Button = null
var _continue_meta_lbl: Label = null
var _cases_toggle_btn: Button = null
var _coop_btn: Button = null
var _lang_btn: Button = null
var _settings_btn: Button = null
var _controls_btn: Button = null
var _credits_btn: Button = null
var _quit_btn: Button = null

var _menu_card: Control = null
var _location := TextureRect.new()
var _cases_drawer: PanelContainer = null
var _settings_panel: SettingsPanel = null
var _coop_lobby: CoopLobbyOverlay = null
var _credits_screen: CreditsScreen = null
var _controls_panel: PanelContainer = null
var _controls_title: Label = null
var _controls_body: Label = null
var _controls_rebind_btn: Button = null
var _controls_back_btn: Button = null

var _first_run_wizard: FirstRunWizard = null
var _menu_diorama: MenuDiorama = null
var _loading_screen: LoadingScreen = null


func _ready() -> void:
	if get_node("/root/CoopNet").is_active:
		get_node("/root/CoopNet").disconnect_session()
	BureauTheme.apply_to(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Deep night fallback behind 3D diorama
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.020, 0.030, 1.0)
	add_child(bg)

	# Full-screen live 3D rainy-window detective desk scene!
	_menu_diorama = MenuDiorama.new()
	add_child(_menu_diorama)

	# Smooth left-to-right atmospheric gradient scrim so left typography is razor sharp
	# while the right 65% showcases the 3D desk, glowing lamp, rain window & radio!
	var scrim := TextureRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.012, 0.016, 0.026, 0.94),
		Color(0.014, 0.018, 0.030, 0.72),
		Color(0.014, 0.018, 0.030, 0.14),
		Color(0.010, 0.014, 0.022, 0.35),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.34, 0.68, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 256
	gtex.height = 16
	gtex.fill_from = Vector2(0.0, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	scrim.texture = gtex
	add_child(scrim)

	# Main Title Overlay Layer (Left Rail + Active Case Badge + Optional Right Dossier Drawer)
	_menu_card = Control.new()
	_menu_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_menu_card)

	var left_rail := VBoxContainer.new()
	left_rail.anchor_left = 0.055
	left_rail.anchor_right = 0.40
	left_rail.anchor_top = 0.09
	left_rail.anchor_bottom = 0.91
	left_rail.add_theme_constant_override("separation", 6)
	_menu_card.add_child(left_rail)

	# Frequency & timestamp broadcast badge
	var freq_lbl := Label.new()
	freq_lbl.text = "●  KARASU   /   03:14"
	freq_lbl.add_theme_font_size_override("font_size", 12)
	freq_lbl.modulate = Color(0.95, 0.68, 0.32, 0.92)
	left_rail.add_child(freq_lbl)

	# Cinematic wide-tracked Game Title
	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 46)
	_title_lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	_title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_title_lbl.add_theme_constant_override("shadow_offset_x", 2)
	_title_lbl.add_theme_constant_override("shadow_offset_y", 3)
	left_rail.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.add_theme_font_size_override("font_size", 14)
	_subtitle_lbl.modulate = Color(0.68, 0.78, 0.90, 0.9)
	left_rail.add_child(_subtitle_lbl)

	# Crisp thin amber accent rule
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(220, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.color = Color(0.92, 0.64, 0.28, 0.85)
	left_rail.add_child(rule)

	var spacer_top := Control.new()
	spacer_top.custom_minimum_size = Vector2(0, 12)
	left_rail.add_child(spacer_top)

	# Active Case readout right above menu items
	_case_lbl = Label.new()
	_case_lbl.add_theme_font_size_override("font_size", 15)
	_case_lbl.modulate = Color(0.96, 0.84, 0.56)
	left_rail.add_child(_case_lbl)

	_rank_lbl = Label.new()
	_rank_lbl.add_theme_font_size_override("font_size", 12)
	_rank_lbl.modulate = Color(0.56, 0.88, 0.72)
	left_rail.add_child(_rank_lbl)

	var spacer_mid := Control.new()
	spacer_mid.custom_minimum_size = Vector2(0, 14)
	left_rail.add_child(spacer_mid)

	# Sleek Borderless AAA Left-Rail Menu Entries
	_new_btn = _make_rail_btn(left_rail, _on_new_case, true)
	_continue_btn = _make_rail_btn(left_rail, _on_continue_case, false)
	_continue_meta_lbl = Label.new()
	_continue_meta_lbl.add_theme_font_size_override("font_size", 12)
	_continue_meta_lbl.modulate = Color(0.84, 0.78, 0.64, 0.90)
	_continue_meta_lbl.visible = false
	left_rail.add_child(_continue_meta_lbl)
	_cases_toggle_btn = _make_rail_btn(left_rail, func() -> void:
		if _cases_drawer != null:
			_cases_drawer.visible = not _cases_drawer.visible
	, false)
	_coop_btn = _make_rail_btn(left_rail, func() -> void:
		_show_panel("coop")
		_coop_lobby.open_lobby()
	, false)
	_settings_btn = _make_rail_btn(left_rail, func() -> void:
		_settings_panel.load_from_session()
		_show_panel("settings")
	, false)
	_controls_btn = _make_rail_btn(left_rail, func() -> void: _show_panel("controls"), false)
	_lang_btn = _make_rail_btn(left_rail, func() -> void:
		if has_node("/root/I18n"):
			var next_loc: String = get_node("/root/I18n").toggle_locale()
			if has_node("/root/GameSession"):
				get_node("/root/GameSession").update_settings({"locale": next_loc})
				get_node("/root/GameSession").play_ui_sound("ui_click")
	, false)
	_credits_btn = _make_rail_btn(left_rail, func() -> void:
		_show_panel("credits")
		_credits_screen.open_credits()
	, false)
	_quit_btn = _make_rail_btn(left_rail, func() -> void: get_tree().quit(), false)


	# Translucent Slide-Out Case Dossier Selector (top-right, hidden by default so 3D diorama breathes!)
	var drawer_style := StyleBoxFlat.new()
	drawer_style.bg_color = Color(0.03, 0.042, 0.065, 0.86)
	drawer_style.border_color = Color(0.85, 0.62, 0.30, 0.65)
	drawer_style.set_border_width_all(1)
	drawer_style.border_width_left = 3
	drawer_style.set_corner_radius_all(4)

	_cases_drawer = PanelContainer.new()
	_cases_drawer.anchor_left = 0.56
	_cases_drawer.anchor_right = 0.955
	_cases_drawer.anchor_top = 0.055
	_cases_drawer.anchor_bottom = 0.945
	_cases_drawer.visible = false
	_cases_drawer.add_theme_stylebox_override("panel", drawer_style)
	_menu_card.add_child(_cases_drawer)

	var dm := MarginContainer.new()
	dm.add_theme_constant_override("margin_left", 20)
	dm.add_theme_constant_override("margin_right", 20)
	dm.add_theme_constant_override("margin_top", 16)
	dm.add_theme_constant_override("margin_bottom", 16)
	_cases_drawer.add_child(dm)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	dm.add_child(dv)

	_select_lbl = Label.new()
	_select_lbl.add_theme_font_size_override("font_size", 16)
	_select_lbl.modulate = Color(0.95, 0.78, 0.42)
	dv.add_child(_select_lbl)
	dv.add_child(HSeparator.new())
	_location.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_location.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_location.size_flags_vertical = SIZE_EXPAND_FILL
	_location.mouse_filter = MOUSE_FILTER_IGNORE
	dv.add_child(_location)

	_case_00_btn = _make_case_btn(dv, "case_00_tutorial")
	_case_01_btn = _make_case_btn(dv, "case_01_4b")
	_case_02_btn = _make_case_btn(dv, "case_02_karasu")
	_case_03_btn = _make_case_btn(dv, "case_03_relay")
	var cx_btn := _make_case_btn(dv, "case_complex_karasu")
	cx_btn.name = "CaseComplexBtn"
	set_meta("case_cx_btn", cx_btn)
	_archive_btn.custom_minimum_size.y = 40
	_archive_btn.pressed.connect(func() -> void:
		_show_panel("archive")
		_archive.open_meta()
	)
	dv.add_child(_archive_btn)

	# Centered Modal Subpanels (First-Run Wizard, Settings, Co-op Lobby, Credits, Controls)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_slots.load_only = true
	center.add_child(_archive)
	_archive.closed.connect(func() -> void: _show_panel("menu"))
	center.add_child(_slots)
	_slots.closed.connect(func() -> void: _show_panel("menu"))
	_slots.slot_loaded.connect(func(_idx: int) -> void:
		_slots.close_picker()
		_ensure_loading_screen().start_threaded_load("res://scenes/game/case_4b_main.tscn")
	)

	_first_run_wizard = FirstRunWizard.new()
	_first_run_wizard.completed.connect(func(_s: Dictionary) -> void:
		_menu_card.visible = true
		refresh_text()
	)
	center.add_child(_first_run_wizard)

	_settings_panel = SettingsPanel.new()
	_settings_panel.visible = false
	_settings_panel.closed.connect(func() -> void: _show_panel("menu"))
	center.add_child(_settings_panel)

	_coop_lobby = CoopLobbyOverlay.new()
	_coop_lobby.visible = false
	_coop_lobby.closed.connect(func() -> void: _show_panel("menu"))
	_coop_lobby.launch_requested.connect(func() -> void:
		_ensure_loading_screen().start_threaded_load("res://scenes/game/case_4b_main.tscn")
	)
	center.add_child(_coop_lobby)

	_credits_screen = CreditsScreen.new()
	_credits_screen.visible = false
	_credits_screen.closed.connect(func() -> void: _show_panel("menu"))
	center.add_child(_credits_screen)

	_controls_panel = PanelContainer.new()
	_controls_panel.custom_minimum_size = Vector2(620, 440)
	_controls_panel.visible = false
	center.add_child(_controls_panel)

	var cm := MarginContainer.new()
	cm.add_theme_constant_override("margin_left", 28)
	cm.add_theme_constant_override("margin_right", 28)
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

	_controls_rebind_btn = Button.new()
	_controls_rebind_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_controls_rebind_btn.custom_minimum_size = Vector2(0, 38)
	_controls_rebind_btn.modulate = Color(1.0, 0.90, 0.62)
	_controls_rebind_btn.pressed.connect(func() -> void:
		_settings_panel.open_tab(2)
		_show_panel("settings")
	)
	crow.add_child(_controls_rebind_btn)

	_controls_back_btn = Button.new()
	_controls_back_btn.custom_minimum_size = Vector2(140, 38)
	_controls_back_btn.pressed.connect(func() -> void: _show_panel("menu"))
	crow.add_child(_controls_back_btn)


func _make_rail_btn(parent: Node, cb: Callable, is_primary: bool) -> Button:
	var b := Button.new()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(310, 40 if is_primary else 34)
	b.add_theme_font_size_override("font_size", 19 if is_primary else 16)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.88, 0.62, 0.24, 0.16) if is_primary else Color(0.0, 0.0, 0.0, 0.0)
	normal.border_width_left = 3 if is_primary else 0
	normal.border_color = Color(0.96, 0.72, 0.32, 0.95)
	normal.content_margin_left = 14
	normal.content_margin_right = 12
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6

	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.88, 0.64, 0.26, 0.26)
	hover.border_width_left = 4
	hover.border_color = Color(1.0, 0.80, 0.40, 1.0)
	hover.content_margin_left = 18
	hover.content_margin_right = 12
	hover.content_margin_top = 6
	hover.content_margin_bottom = 6

	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.95, 0.70, 0.30, 0.36)

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.0, 0.0, 0.0, 0.0)

	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_color_override("font_color", Color(0.98, 0.92, 0.78) if is_primary else Color(0.82, 0.87, 0.94))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.82))
	b.add_theme_color_override("font_disabled_color", Color(0.42, 0.46, 0.54, 0.65))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _make_case_btn(parent: Node, cid: String) -> Button:
	var b := Button.new()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 40)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.mouse_entered.connect(_preview_case.bind(cid))
	b.focus_entered.connect(_preview_case.bind(cid))
	b.mouse_exited.connect(func() -> void: _preview_case(_selected_case_id))
	b.pressed.connect(func() -> void: select_case(cid))
	parent.add_child(b)
	return b


func _show_panel(which: String) -> void:
	_menu_card.visible = which == "menu"
	_settings_panel.visible = which == "settings"
	_controls_panel.visible = which == "controls"
	if _coop_lobby != null:
		_coop_lobby.visible = which == "coop"
	if _credits_screen != null:
		_credits_screen.visible = which == "credits"


func _preview_case(cid: String) -> void:
	_location.texture = preload("res://scripts/ui/dossier_art.gd").texture(cid)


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
	_menu_diorama.focus_case(_selected_case_id)
	_preview_case(_selected_case_id)
	_title_lbl.text = i18n.t("app.title")
	_subtitle_lbl.text = i18n.t("app.subtitle")
	_select_lbl.text = i18n.t("menu.select_case")
	_case_00_btn.text = "  " + i18n.t("menu.case_00_btn")
	_case_01_btn.text = "  " + i18n.t("menu.case_01_btn")
	_case_02_btn.text = "  " + i18n.t("menu.case_02_btn")
	_case_03_btn.text = "  " + i18n.t("menu.case_03_btn")
	if has_meta("case_cx_btn"):
		var cxb := get_meta("case_cx_btn") as Button
		cxb.text = "  " + i18n.t("menu.case_cx_btn")
		cxb.modulate = Color(1.0, 0.90, 0.52) if _selected_case_id == "case_complex_karasu" else Color(0.76, 0.84, 0.96)
	_case_00_btn.modulate = Color(1.0, 0.92, 0.62) if _selected_case_id == "case_00_tutorial" else Color(0.76, 0.82, 0.90)
	_case_01_btn.modulate = Color(1.0, 0.92, 0.62) if _selected_case_id == "case_01_4b" else Color(0.76, 0.82, 0.90)
	_case_02_btn.modulate = Color(1.0, 0.92, 0.62) if _selected_case_id == "case_02_karasu" else Color(0.76, 0.82, 0.90)
	_case_03_btn.modulate = Color(1.0, 0.92, 0.62) if _selected_case_id == "case_03_relay" else Color(0.76, 0.82, 0.90)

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
		for idx in range(1, 4):
			has_case_save = has_case_save or sm.has_save(sm.get_slot_path(_selected_case_id, idx))

	_rank_lbl.text = i18n.t("menu.case_rank_badge", {"rank": best_rank}) if not best_rank.is_empty() else i18n.t("menu.case_unsolved")
	_archive_btn.text = i18n.t("story.archive")
	_new_btn.text = "▸  " + i18n.t("menu.new_case" if _selected_case_id == "case_01_4b" else "menu.start_selected")
	_continue_btn.text = "   " + i18n.t("menu.continue_case")
	_continue_btn.disabled = not has_case_save
	if _continue_meta_lbl != null:
		var summ: Dictionary = sm.get_save_summary(_selected_case_id) if sm != null else {"exists": false}
		_continue_meta_lbl.visible = bool(summ.get("exists", false))
		if _continue_meta_lbl.visible:
			var secs := maxi(0, int(round(float(summ.get("elapsed_seconds", 0.0)))))
			var time_str := "%02d:%02d" % [secs / 60, secs % 60]
			_continue_meta_lbl.text = "      " + i18n.t("menu.continue_summary", {"clues": int(summ.get("clues", 0)), "time": time_str})
	_cases_toggle_btn.text = "   " + i18n.t("menu.select_case") + "  (5)"
	_coop_btn.text = "   " + i18n.t("menu.coop_btn")
	_settings_btn.text = "   " + i18n.t("menu.settings")
	_controls_btn.text = "   " + i18n.t("menu.controls")
	_lang_btn.text = "   " + i18n.t("menu.language")
	_credits_btn.text = "   " + i18n.t("menu.credits")
	_quit_btn.text = "   " + i18n.t("menu.quit")
	_controls_title.text = i18n.t("controls.title")
	_controls_body.text = i18n.t("controls.body")
	if _controls_rebind_btn != null:
		_controls_rebind_btn.text = i18n.t("controls.rebind_btn")
	_controls_back_btn.text = i18n.t("menu.back")


func _ensure_loading_screen() -> LoadingScreen:
	if _loading_screen == null or not is_instance_valid(_loading_screen):
		_loading_screen = LoadingScreen.new()
		add_child(_loading_screen)
	return _loading_screen


func _on_new_case() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		gs.play_ui_sound("ui_click")
		gs.deploy_investigation(_selected_case_id)
	_ensure_loading_screen().start_threaded_load("res://scenes/game/case_4b_main.tscn")


func _on_continue_case() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		gs.play_ui_sound("ui_click")
		if not gs.continue_case_by_id(_selected_case_id):
			_show_panel("slots")
			_slots.open_for_case(_selected_case_id)
			_slots._status_lbl.text = get_node("/root/I18n").t("save." + gs.load_error)
			return
	_ensure_loading_screen().start_threaded_load("res://scenes/game/case_4b_main.tscn")
