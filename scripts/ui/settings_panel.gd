class_name SettingsPanel
extends PanelContainer

## Complete M20 Bilingual Tabbed Settings Panel:
## - Display & Graphics: Live Gamma (0.7-1.6) + 5-step Calibration Strip, FOV (60-100),
##   Window Mode (Windowed/Borderless/Fullscreen), Graphics Preset, Atmosphere Profile, VSync, FPS Cap
## - Audio & Captions: 5 Audio Bus Sliders (Master/Ambience/SFX/UI/VO) + Live Test Button,
##   Closed Captions & Large Subtitles
## - Controls & Accessibility: Mouse Sensitivity, Invert-Y, Toggle Crouch, Head-Bob,
##   Reduced Grain, Colorblind EMF, Objective Tracker, Speedrun Timer, Full Keybind Remapping + Reset
## - Difficulty & Mutators: 3 Difficulties + 5 Bureau Mutators with live Score Multiplier.

signal closed()

var _archive_lbl: Label = null
var _title_lbl: Label = null
var _tabs: TabContainer = null
var _master_lbl: Label = null
var _master_slider: HSlider = null
var _amb_lbl: Label = null
var _amb_slider: HSlider = null
var _sfx_lbl: Label = null
var _sfx_slider: HSlider = null
var _ui_lbl: Label = null
var _ui_slider: HSlider = null
var _vo_lbl: Label = null
var _vo_slider: HSlider = null
var _audio_test_btn: Button = null
var _sens_lbl: Label = null
var _sens_slider: HSlider = null
var _fov_lbl: Label = null
var _fov_slider: HSlider = null
var _gamma_lbl: Label = null
var _gamma_slider: HSlider = null
var _win_mode_lbl: Label = null
var _window_mode_opt: OptionButton = null
var _preset_lbl: Label = null
var _preset_opt: OptionButton = null
var _atmo_lbl: Label = null
var _atmo_opt: OptionButton = null
var _fps_lbl: Label = null
var _fps_opt: OptionButton = null
var _vsync_chk: CheckBox = null
var _dispatch_voice := CheckBox.new()
var _field_voice := CheckBox.new()
var _speech_text := CheckBox.new()
var _guided_play := CheckBox.new()
var _captions_chk: CheckBox = null
var _large_sub_chk: CheckBox = null
var _invert_y_chk: CheckBox = null
var _toggle_crouch_chk: CheckBox = null
var _hold_record_chk: CheckBox = null
var _head_bob_chk: CheckBox = null
var _steady_chk: CheckBox
var _reduced_grain_chk: CheckBox = null
var _colorblind_chk: CheckBox = null
var _tracker_chk: CheckBox = null
var _speedrun_chk: CheckBox = null
var _text_scale_lbl: Label = null
var _text_scale_opt: OptionButton = null
var _kb_header_lbl: Label = null
var _kb_reset_btn: Button = null
var _diff_lbl: Label = null
var _diff_opt: OptionButton = null
var _mutator_chks: Dictionary = {}
var _mult_lbl: Label = null
var _keybind_lbls: Dictionary = {}
var _keybind_btns: Dictionary = {}
var _rebinding_action: String = ""
var _lang_lbl: Label = null
var _lang_btn: Button = null
var _apply_btn: Button = null
var _initial_window_mode: String = "windowed"


func _ready() -> void:
	BureauTheme.apply_to(self)
	custom_minimum_size = Vector2(844, 612)
	_build_ui()
	_finish_panel()
	load_from_session()
	if has_node("/root/I18n"):
		get_node("/root/I18n").locale_changed.connect(func(_l: String) -> void: refresh_text())
	refresh_text()


func open_tab(tab_idx: int) -> void:
	load_from_session()
	if _tabs != null and tab_idx >= 0 and tab_idx < _tabs.get_tab_count():
		_tabs.current_tab = tab_idx


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	_archive_lbl = Label.new()
	_archive_lbl.add_theme_font_override("font", MONO)
	_archive_lbl.add_theme_font_size_override("font_size", 14)
	_archive_lbl.modulate = Color(0.82, 0.64, 0.34, 0.88)
	var mast := HBoxContainer.new()
	vbox.add_child(mast)
	_archive_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mast.add_child(_archive_lbl)
	var code := Label.new()
	code.text = "CS    /    07     1978"
	code.add_theme_font_override("font", MONO)
	code.add_theme_font_size_override("font_size",13)
	code.add_theme_color_override("font_color",Color("a49881"))
	mast.add_child(code)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 30)
	_title_lbl.modulate = Color(0.96, 0.88, 0.70)
	vbox.add_child(_title_lbl)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(0.72, 0.52, 0.24, 0.72)
	vbox.add_child(rule)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_tabs)

	_build_display_tab()
	_build_audio_tab()
	_build_controls_tab()
	_build_mutators_tab()

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	vbox.add_child(bottom)

	_lang_lbl = Label.new()
	_lang_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(_lang_lbl)

	_lang_btn = Button.new()
	_lang_btn.custom_minimum_size = Vector2(160, 36)
	_lang_btn.pressed.connect(func() -> void:
		if has_node("/root/I18n"):
			get_node("/root/I18n").toggle_locale()
			refresh_text()
	)
	bottom.add_child(_lang_btn)

	_apply_btn = Button.new()
	_apply_btn.custom_minimum_size = Vector2(180, 36)
	_apply_btn.pressed.connect(_on_apply)
	bottom.add_child(_apply_btn)


func _build_display_tab() -> void:
	var v := VBoxContainer.new()
	var sc := ScrollContainer.new()
	sc.name = "DisplayTab"
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(sc)
	v.add_theme_constant_override("separation",10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)

	_gamma_lbl = Label.new()
	v.add_child(_gamma_lbl)
	_gamma_slider = _make_slider(v, 0.70, 1.60, 0.05, 1.05)
	_gamma_slider.value_changed.connect(func(_v: float) -> void: refresh_text())

	# 5-step Live Gamma Calibration Strip
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 4)
	v.add_child(strip)
	for lum in [0.02, 0.05, 0.11, 0.22, 0.38]:
		var sw := ColorRect.new()
		sw.color = Color(lum, lum, lum)
		sw.custom_minimum_size = Vector2(60, 22)
		sw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strip.add_child(sw)

	_fov_lbl = Label.new()
	v.add_child(_fov_lbl)
	_fov_slider = _make_slider(v, 60.0, 100.0, 1.0, 75.0)
	_fov_slider.value_changed.connect(func(_v: float) -> void: refresh_text())

	var wrow := HBoxContainer.new()
	v.add_child(wrow)
	_win_mode_lbl = Label.new()
	_win_mode_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrow.add_child(_win_mode_lbl)
	_window_mode_opt = OptionButton.new()
	for wm in ["windowed", "borderless", "fullscreen"]:
		_window_mode_opt.add_item(wm)
		_window_mode_opt.set_item_metadata(_window_mode_opt.item_count - 1, wm)
	wrow.add_child(_window_mode_opt)

	var prow := HBoxContainer.new()
	v.add_child(prow)
	_preset_lbl = Label.new()
	_preset_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prow.add_child(_preset_lbl)
	_preset_opt = OptionButton.new()
	for p in ["low", "medium", "high", "ultra"]:
		_preset_opt.add_item(p)
		_preset_opt.set_item_metadata(_preset_opt.item_count - 1, p)
	prow.add_child(_preset_opt)

	var arow := HBoxContainer.new()
	v.add_child(arow)
	_atmo_lbl = Label.new()
	_atmo_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arow.add_child(_atmo_lbl)
	_atmo_opt = OptionButton.new()
	for a in ["cold_noir", "high_visibility", "retro_1978"]:
		_atmo_opt.add_item(a)
		_atmo_opt.set_item_metadata(_atmo_opt.item_count - 1, a)
	arow.add_child(_atmo_opt)

	var frow := HBoxContainer.new()
	v.add_child(frow)
	_fps_lbl = Label.new()
	_fps_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frow.add_child(_fps_lbl)
	_fps_opt = OptionButton.new()
	for cap in [0, 60, 120, 144]:
		_fps_opt.add_item(str(cap))
		_fps_opt.set_item_metadata(_fps_opt.item_count - 1, cap)
	frow.add_child(_fps_opt)

	_vsync_chk = CheckBox.new()
	v.add_child(_vsync_chk)


func _build_audio_tab() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "AudioTab"
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation",6)
	scroll.add_child(v)

	_master_lbl = Label.new()
	v.add_child(_master_lbl)
	_master_slider = _make_slider(v, 0.05, 1.0, 0.05, 0.85)

	_amb_lbl = Label.new()
	v.add_child(_amb_lbl)
	_amb_slider = _make_slider(v, 0.05, 1.0, 0.05, 0.80)

	_sfx_lbl = Label.new()
	v.add_child(_sfx_lbl)
	_sfx_slider = _make_slider(v, 0.05, 1.0, 0.05, 0.85)

	_ui_lbl = Label.new()
	v.add_child(_ui_lbl)
	_ui_slider = _make_slider(v, 0.05, 1.0, 0.05, 0.80)

	_vo_lbl = Label.new()
	v.add_child(_vo_lbl)
	_vo_slider = _make_slider(v, 0.05, 1.0, 0.05, 0.90)

	_audio_test_btn = Button.new()
	_audio_test_btn.pressed.connect(func() -> void:
		var gs := get_node_or_null("/root/GameSession")
		if gs != null:
			gs.play_ui_sound("ui_click")
	)
	v.add_child(_audio_test_btn)

	_captions_chk = CheckBox.new()
	v.add_child(_dispatch_voice)
	v.add_child(_field_voice)
	v.add_child(_speech_text)
	v.add_child(_captions_chk)

	_large_sub_chk = CheckBox.new()
	v.add_child(_large_sub_chk)


func _build_controls_tab() -> void:
	var sc := ScrollContainer.new()
	sc.name = "ControlsTab"
	sc.follow_focus = true
	_tabs.add_child(sc)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	sc.add_child(v)

	_sens_lbl = Label.new()
	v.add_child(_sens_lbl)
	_sens_slider = _make_slider(v, 0.0008, 0.0060, 0.0002, 0.0024)

	var acc_grid := GridContainer.new()
	acc_grid.columns = 2
	v.add_child(acc_grid)
	_invert_y_chk = _make_chk(acc_grid, "")
	_toggle_crouch_chk = _make_chk(acc_grid, "")
	_hold_record_chk = _make_chk(acc_grid, "")
	_head_bob_chk = _make_chk(acc_grid, "")
	_steady_chk = _make_chk(acc_grid, "")
	_reduced_grain_chk = _make_chk(acc_grid, "")
	_colorblind_chk = _make_chk(acc_grid, "")
	_tracker_chk = _make_chk(acc_grid, "")
	_speedrun_chk = _make_chk(acc_grid, "")

	var ts_row := HBoxContainer.new()
	v.add_child(ts_row)
	_text_scale_lbl = Label.new()
	_text_scale_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ts_row.add_child(_text_scale_lbl)
	_text_scale_opt = OptionButton.new()
	for pair in [["100%", 1.0], ["125%", 1.25], ["150%", 1.5]]:
		_text_scale_opt.add_item(str(pair[0]))
		_text_scale_opt.set_item_metadata(_text_scale_opt.item_count - 1, float(pair[1]))
	ts_row.add_child(_text_scale_opt)

	v.add_child(HSeparator.new())
	var kb_head := HBoxContainer.new()
	v.add_child(kb_head)
	_kb_header_lbl = Label.new()
	_kb_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kb_head.add_child(_kb_header_lbl)
	_kb_reset_btn = Button.new()
	_kb_reset_btn.pressed.connect(func() -> void:
		InputRemapper.reset_defaults()
		_persist_keybinds_now()
		_refresh_keybind_labels()
	)
	kb_head.add_child(_kb_reset_btn)

	var kb_grid := GridContainer.new()
	kb_grid.columns = 2
	v.add_child(kb_grid)
	for act in InputRemapper.REMAPPABLE_ACTIONS:
		var al := Label.new()
		al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kb_grid.add_child(al)
		_keybind_lbls[act] = al
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(140, 28)
		btn.pressed.connect(func() -> void:
			_rebinding_action = act
			btn.text = get_node("/root/I18n").t("bind.listen")
		)
		kb_grid.add_child(btn)
		_keybind_btns[act] = btn
	_refresh_keybind_labels()


func _build_mutators_tab() -> void:
	var v := VBoxContainer.new()
	var sc := ScrollContainer.new()
	sc.name = "DifficultyTab"
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(sc)
	v.add_theme_constant_override("separation",10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)

	v.add_child(_guided_play)
	var drow := HBoxContainer.new()
	v.add_child(drow)
	_diff_lbl = Label.new()
	_diff_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drow.add_child(_diff_lbl)
	_diff_opt = OptionButton.new()
	for did in ["detective", "standard", "nightmare"]:
		_diff_opt.add_item(did)
		_diff_opt.set_item_metadata(_diff_opt.item_count - 1, did)
	_diff_opt.item_selected.connect(func(_i: int) -> void: _update_mult_label())
	drow.add_child(_diff_opt)

	for mid in MutatorRules.MUTATORS.keys():
		var cb := CheckBox.new()
		cb.toggled.connect(func(_on: bool) -> void: _update_mult_label())
		v.add_child(cb)
		_mutator_chks[mid] = cb

	_mult_lbl = Label.new()
	_mult_lbl.add_theme_font_size_override("font_size", 16)
	_mult_lbl.modulate = Color(0.96, 0.82, 0.42)
	v.add_child(_mult_lbl)
	_update_mult_label()


func _make_slider(parent: Node, mn: float, mx: float, st: float, val: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = st
	s.value = val
	parent.add_child(s)
	return s


func _make_chk(parent: Node, label_text: String) -> CheckBox:
	var cb := CheckBox.new()
	cb.text = label_text
	parent.add_child(cb)
	return cb


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or (what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()):
		if not _rebinding_action.is_empty():
			_rebinding_action = ""
			_refresh_keybind_labels()


func _input(event: InputEvent) -> void:
	if _rebinding_action.is_empty() or not is_visible_in_tree() or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	var action := _rebinding_action
	_rebinding_action = ""
	_refresh_keybind_labels()
	if key == KEY_ESCAPE:
		return
	if InputRemapper.conflicts(action, key):
		_keybind_btns[action].text = get_node("/root/I18n").t("bind.busy") + " " + OS.get_keycode_string(key)
		return
	InputRemapper.rebind_action_key(action, key)
	_persist_keybinds_now()
	_refresh_keybind_labels()


func _persist_keybinds_now() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		gs.settings["keybinds"] = InputRemapper.export_keybinds()
		var sm := get_node_or_null("/root/SaveManager")
		if sm != null:
			sm.save_settings(gs.settings)


func _refresh_keybind_labels() -> void:
	for act_v in _keybind_btns.keys():
		var act := str(act_v)
		var btn := _keybind_btns[act_v] as Button
		if btn != null:
			btn.text = InputRemapper.get_action_key_label(act)


func _get_active_mutators() -> Array:
	var out: Array = []
	for mid in _mutator_chks.keys():
		if (_mutator_chks[mid] as CheckBox).button_pressed:
			out.append(str(mid))
	return out


func _update_mult_label() -> void:
	if _mult_lbl == null or _diff_opt == null:
		return
	var diff := str(_diff_opt.get_item_metadata(maxi(0, _diff_opt.selected)))
	var mult := MutatorRules.compute_score_multiplier(diff, _get_active_mutators())
	var i18n := get_node_or_null("/root/I18n")
	if i18n != null:
		_mult_lbl.text = i18n.t("settings.score_multiplier", {"mult": "%.2f" % mult})
	else:
		_mult_lbl.text = "x%.2f" % mult


func load_from_session() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs == null:
		return
	var s: Dictionary = gs.settings
	_master_slider.value = float(s.get("master_volume", 0.85))
	_amb_slider.value = float(s.get("ambience_volume", 0.80))
	_sfx_slider.value = float(s.get("sfx_volume", 0.85))
	_ui_slider.value = float(s.get("ui_volume", 0.80))
	_vo_slider.value = float(s.get("vo_volume", 0.90))
	_sens_slider.value = float(s.get("mouse_sensitivity", 0.0024))
	_fov_slider.value = float(s.get("fov", 75.0))
	_gamma_slider.value = float(s.get("gamma", 1.05))
	_vsync_chk.button_pressed = bool(s.get("vsync", true))
	_dispatch_voice.button_pressed = bool(s.get("dispatch_voice",false))
	_field_voice.button_pressed = bool(s.get("field_voice",true))
	_speech_text.button_pressed = bool(s.get("speech_text",true))
	_guided_play.button_pressed = bool(s.get("guided_play",false))
	_captions_chk.button_pressed = bool(s.get("closed_captions", true))
	_large_sub_chk.button_pressed = bool(s.get("large_subtitles", false))
	_invert_y_chk.button_pressed = bool(s.get("invert_y", false))
	_toggle_crouch_chk.button_pressed = bool(s.get("toggle_crouch", false))
	_hold_record_chk.button_pressed = bool(s.get("hold_to_record", false))
	_head_bob_chk.button_pressed = bool(s.get("head_bob", true))
	_steady_chk.button_pressed = bool(s.get("steady_lights", false))
	_reduced_grain_chk.button_pressed = bool(s.get("reduced_grain", false))
	_colorblind_chk.button_pressed = bool(s.get("colorblind_emf", false))
	_tracker_chk.button_pressed = bool(s.get("objective_tracker", true))
	_speedrun_chk.button_pressed = bool(s.get("speedrun_timer", false))
	var saved_scale := float(s.get("text_scale", 1.0))
	var snapped_scale := 1.5 if saved_scale >= 1.375 else (1.25 if saved_scale >= 1.125 else 1.0)
	_select_meta(_text_scale_opt, snapped_scale)
	var live_win := GraphicsManager.current_window_mode_name()
	_initial_window_mode = live_win if not DisplayServer.get_name().to_lower().contains("headless") else str(s.get("window_mode", "windowed"))
	_select_meta(_window_mode_opt, _initial_window_mode)
	_select_meta(_preset_opt, str(s.get("graphics_preset", "high")))
	_select_meta(_atmo_opt, str(s.get("atmosphere_profile", "cold_noir")))
	_select_meta(_fps_opt, int(s.get("fps_cap", 0)))
	_select_meta(_diff_opt, str(s.get("difficulty", "standard")))
	var saved_muts: Array = s.get("mutators", []) as Array
	for mid in _mutator_chks.keys():
		(_mutator_chks[mid] as CheckBox).button_pressed = saved_muts.has(mid)
	_update_mult_label()
	_refresh_keybind_labels()


func _select_meta(opt: OptionButton, target: Variant) -> void:
	for i in range(opt.item_count):
		if opt.get_item_metadata(i) == target:
			opt.select(i)
			return


func refresh_text() -> void:
	var i18n := get_node_or_null("/root/I18n")
	if i18n == null:
		return
	if _archive_lbl != null:
		_archive_lbl.text = i18n.t("settings.archive_banner")
	_title_lbl.text = i18n.t("settings.title")
	_tabs.set_tab_title(0, "01   "+i18n.t("settings.tab_display").to_upper())
	_tabs.set_tab_title(1, "02   "+i18n.t("settings.tab_audio").to_upper())
	_tabs.set_tab_title(2, "03   "+i18n.t("settings.tab_controls").to_upper())
	_tabs.set_tab_title(3, "04   "+i18n.t("settings.tab_difficulty").to_upper())

	_gamma_lbl.text = "%s (%.2f)" % [i18n.t("settings.gamma"), _gamma_slider.value]
	_fov_lbl.text = "%s (%.0f)" % [i18n.t("settings.fov"), _fov_slider.value]
	_win_mode_lbl.text = i18n.t("settings.window_mode")
	_window_mode_opt.set_item_text(0, i18n.t("settings.win_windowed"))
	_window_mode_opt.set_item_text(1, i18n.t("settings.win_borderless"))
	_window_mode_opt.set_item_text(2, i18n.t("settings.win_fullscreen"))
	_preset_lbl.text = i18n.t("settings.graphics_preset")
	_preset_opt.set_item_text(0, i18n.t("settings.preset_low"))
	_preset_opt.set_item_text(1, i18n.t("settings.preset_medium"))
	_preset_opt.set_item_text(2, i18n.t("settings.preset_high"))
	_preset_opt.set_item_text(3, i18n.t("settings.preset_ultra"))
	_atmo_lbl.text = i18n.t("settings.atmosphere")
	_atmo_opt.set_item_text(0, i18n.t("settings.atmo_cold_noir"))
	_atmo_opt.set_item_text(1, i18n.t("settings.atmo_high_visibility"))
	_atmo_opt.set_item_text(2, i18n.t("settings.atmo_retro_1978"))
	_fps_lbl.text = i18n.t("settings.fps_cap")
	for i in _fps_opt.item_count:
		var cap := int(_fps_opt.get_item_metadata(i))
		_fps_opt.set_item_text(i, i18n.t("settings.fps_unlimited") if cap == 0 else "%d FPS" % cap)
	_vsync_chk.text = i18n.t("settings.vsync")

	_master_lbl.text = i18n.t("settings.master_vol")
	_amb_lbl.text = i18n.t("settings.ambience_vol")
	_sfx_lbl.text = i18n.t("settings.sfx_vol")
	_ui_lbl.text = i18n.t("settings.ui_vol")
	_vo_lbl.text = i18n.t("settings.vo_vol")
	_audio_test_btn.text = i18n.t("settings.audio_test")
	_dispatch_voice.text = i18n.t("settings.dispatch_voice")
	_field_voice.text = i18n.t("settings.field_voice")
	_speech_text.text = i18n.t("settings.speech_text")
	_guided_play.text = i18n.t("settings.guided_play")
	_captions_chk.text = i18n.t("settings.captions")
	_large_sub_chk.text = i18n.t("settings.large_subtitles")

	_sens_lbl.text = i18n.t("settings.sensitivity")
	_invert_y_chk.text = i18n.t("settings.invert_y")
	_toggle_crouch_chk.text = i18n.t("settings.toggle_crouch")
	_hold_record_chk.text = i18n.t("settings.hold_to_record")
	_head_bob_chk.text = i18n.t("settings.head_bob")
	_steady_chk.text = i18n.t("settings.steady_lights")
	_reduced_grain_chk.text = i18n.t("settings.reduced_grain")
	_colorblind_chk.text = i18n.t("settings.colorblind_emf")
	_tracker_chk.text = i18n.t("settings.objective_tracker")
	_speedrun_chk.text = i18n.t("settings.speedrun_timer")
	_text_scale_lbl.text = i18n.t("settings.text_scale")
	_kb_header_lbl.text = i18n.t("settings.keybinds_header")
	_kb_reset_btn.text = i18n.t("settings.reset_defaults")
	for act_v in _keybind_lbls.keys():
		var act := str(act_v)
		(_keybind_lbls[act_v] as Label).text = i18n.t("bind.act." + act)

	_diff_lbl.text = i18n.t("settings.difficulty_mode")
	_diff_opt.set_item_text(0, i18n.t("diff.detective"))
	_diff_opt.set_item_text(1, i18n.t("diff.standard"))
	_diff_opt.set_item_text(2, i18n.t("diff.nightmare"))
	for mid in _mutator_chks.keys():
		var m_dict: Dictionary = MutatorRules.MUTATORS[mid] as Dictionary
		var cb := _mutator_chks[mid] as CheckBox
		cb.text = "%s (x%.2f)" % [i18n.t("mutator." + str(mid)), float(m_dict["score_mult"])]
	_update_mult_label()

	_lang_lbl.text = i18n.t("settings.language")
	_lang_btn.text = i18n.t("menu.language")
	_apply_btn.text = i18n.t("settings.apply")


func _on_apply() -> void:
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs != null:
		var diff := str(_diff_opt.get_item_metadata(maxi(0, _diff_opt.selected)))
		var mut_patch := MutatorRules.build_settings_patch(diff, _get_active_mutators())
		var chosen_win := str(_window_mode_opt.get_item_metadata(maxi(0, _window_mode_opt.selected)))
		var patch: Dictionary = {
			"locale": i18n.get_locale() if i18n != null else "en",
			"master_volume": _master_slider.value,
			"ambience_volume": _amb_slider.value,
			"sfx_volume": _sfx_slider.value,
			"ui_volume": _ui_slider.value,
			"vo_volume": _vo_slider.value,
			"mouse_sensitivity": _sens_slider.value,
			"fov": _fov_slider.value,
			"gamma": _gamma_slider.value,
			"graphics_preset": str(_preset_opt.get_item_metadata(maxi(0, _preset_opt.selected))),
			"atmosphere_profile": str(_atmo_opt.get_item_metadata(maxi(0, _atmo_opt.selected))),
			"fps_cap": int(_fps_opt.get_item_metadata(maxi(0, _fps_opt.selected))),
			"vsync": _vsync_chk.button_pressed,
			"dispatch_voice": _dispatch_voice.button_pressed,
			"field_voice": _field_voice.button_pressed,
			"speech_text": _speech_text.button_pressed,
			"guided_play": _guided_play.button_pressed,
			"closed_captions": _captions_chk.button_pressed,
			"large_subtitles": _large_sub_chk.button_pressed,
			"text_scale": float(_text_scale_opt.get_item_metadata(maxi(0, _text_scale_opt.selected))),
			"invert_y": _invert_y_chk.button_pressed,
			"toggle_crouch": _toggle_crouch_chk.button_pressed,
			"hold_to_record": _hold_record_chk.button_pressed,
			"head_bob": _head_bob_chk.button_pressed,
			"steady_lights": _steady_chk.button_pressed,
			"reduced_grain": _reduced_grain_chk.button_pressed,
			"colorblind_emf": _colorblind_chk.button_pressed,
			"objective_tracker": _tracker_chk.button_pressed,
			"speedrun_timer": _speedrun_chk.button_pressed,
			"keybinds": InputRemapper.export_keybinds(),
		}
		if chosen_win != _initial_window_mode:
			patch["window_mode"] = chosen_win
		for k in mut_patch.keys():
			patch[k] = mut_patch[k]
		gs.update_settings(patch)
		gs.play_ui_sound("ui_click")
	closed.emit()


const MONO := preload("res://assets/fonts/LiberationMono-Bold.ttf")


func _paper(color: String, x: int, y: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(color)
	b.content_margin_top = y
	b.content_margin_bottom = y
	b.content_margin_left = x
	b.content_margin_right = x
	return b


func _level(caption: Label, slider: HSlider) -> void:
	var parent := slider.get_parent()
	var row := HBoxContainer.new()
	parent.add_child(row)
	parent.move_child(row,caption.get_index())
	row.add_theme_constant_override("separation",16)
	row.custom_minimum_size.y = 33
	caption.reparent(row,false)
	caption.custom_minimum_size.x = 270
	slider.reparent(row,false)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.add_theme_stylebox_override("slider",_paper("0d1210",1,3))
	slider.add_theme_stylebox_override("grabber_area",_paper("b19865",1,3))
	slider.add_theme_stylebox_override("grabber_area_highlight",_paper("f3cf90",1,3))
	var readout := Label.new()
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	readout.custom_minimum_size.x = 76
	readout.add_theme_font_override("font",MONO)
	readout.add_theme_color_override("font_color",Color("eed9a8"))
	row.add_child(readout)
	var update := func(v: float) -> void:
		readout.text = "%d%%" % roundi(v*100.) if slider.max_value==1. else "%d%%" % roundi(slider.ratio*100.)
	slider.value_changed.connect(update)
	update.call(slider.value)


func _finish_panel() -> void:
	var shell := _paper("101614",4,4)
	shell.border_width_top = 4
	shell.border_color = Color("b99864")
	shell.shadow_color = Color("000000a0")
	shell.shadow_size = 16
	add_theme_stylebox_override("panel",shell)
	var sheet := _paper("222924",20,15)
	sheet.border_width_top = 2
	sheet.border_color = Color("e1cda3")
	_tabs.add_theme_stylebox_override("panel",sheet)
	_tabs.add_theme_stylebox_override("tab_selected",_paper("e1cda3",20,10))
	_tabs.add_theme_stylebox_override("tab_unselected",_paper("171e1b",20,10))
	_tabs.add_theme_stylebox_override("tab_hovered",_paper("38443f",20,10))
	_tabs.add_theme_color_override("font_selected_color",Color("251c16"))
	_tabs.add_theme_color_override("font_unselected_color",Color("bcb6a3"))
	_tabs.add_theme_font_override("font",MONO)
	_tabs.add_theme_font_size_override("font_size",16)
	_level(_master_lbl,_master_slider)
	_level(_amb_lbl,_amb_slider)
	_level(_sfx_lbl,_sfx_slider)
	_level(_ui_lbl,_ui_slider)
	_level(_vo_lbl,_vo_slider)
	_level(_sens_lbl,_sens_slider)
	for child in find_children("*","Button",true,false):
		var button := child as Button
		if button is CheckBox:
			button.add_theme_stylebox_override("normal",_paper("00000000",5,4))
			button.add_theme_stylebox_override("pressed",_paper("314037",5,4))
			button.add_theme_color_override("font_pressed_color",Color("e5e9ca"))
		else:
			button.add_theme_stylebox_override("normal",_paper("121916",13,7))
		button.add_theme_stylebox_override("hover",_paper("4b483a",10,6))
		var focus := _paper("00000000",0,0)
		focus.border_color = Color("dfbd7f")
		focus.set_border_width_all(2)
		button.add_theme_stylebox_override("focus",focus)
		if button is OptionButton:
			button.custom_minimum_size.x = 232
	_apply_btn.add_theme_font_override("font",MONO)
	_apply_btn.add_theme_stylebox_override("normal",_paper("87382c",16,9))
	_apply_btn.add_theme_stylebox_override("hover",_paper("a44834",16,9))
	_apply_btn.add_theme_color_override("font_color",Color("fff0d7"))
