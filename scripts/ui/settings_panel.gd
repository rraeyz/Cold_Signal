class_name SettingsPanel
extends PanelContainer

## Complete M20 Bilingual Tabbed Settings Panel:
## - Display & Graphics: Live Gamma (0.7-1.6) + 5-step Calibration Strip, FOV (60-100),
##   Graphics Preset (Low/Med/High/Ultra), Atmosphere Profile, VSync, Window Mode, FPS Cap
## - Audio & Captions: 5 Audio Bus Sliders (Master/Ambience/SFX/UI/VO) + Live Test Button,
##   Closed Captions & Large Subtitles
## - Controls & Accessibility: Mouse Sensitivity, Invert-Y, Toggle Crouch, Head-Bob,
##   Reduced Grain, Colorblind EMF, Objective Tracker, Speedrun Timer, Keybind Remapping + Reset
## - Difficulty & Mutators: 3 Difficulties + 5 Bureau Mutators with live Score Multiplier.

signal closed()

var _title_lbl: Label = null
var _tabs: TabContainer = null
var _master_lbl: Label = null
var _master_slider: HSlider = null
var _amb_lbl: Label = null
var _amb_slider: HSlider = null
var _sfx_slider: HSlider = null
var _ui_slider: HSlider = null
var _vo_slider: HSlider = null
var _sens_lbl: Label = null
var _sens_slider: HSlider = null
var _fov_lbl: Label = null
var _fov_slider: HSlider = null
var _gamma_lbl: Label = null
var _gamma_slider: HSlider = null
var _preset_opt: OptionButton = null
var _atmo_opt: OptionButton = null
var _fps_opt: OptionButton = null
var _vsync_chk: CheckBox = null
var _captions_chk: CheckBox = null
var _large_sub_chk: CheckBox = null
var _invert_y_chk: CheckBox = null
var _toggle_crouch_chk: CheckBox = null
var _head_bob_chk: CheckBox = null
var _steady_chk: CheckBox
var _reduced_grain_chk: CheckBox = null
var _colorblind_chk: CheckBox = null
var _tracker_chk: CheckBox = null
var _speedrun_chk: CheckBox = null
var _diff_opt: OptionButton = null
var _mutator_chks: Dictionary = {}
var _mult_lbl: Label = null
var _keybind_btns: Dictionary = {}
var _rebinding_action: String = ""
var _lang_lbl: Label = null
var _lang_btn: Button = null
var _apply_btn: Button = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	custom_minimum_size = Vector2(720, 560)
	_build_ui()
	load_from_session()
	if has_node("/root/I18n"):
		get_node("/root/I18n").locale_changed.connect(func(_l: String) -> void: refresh_text())
	refresh_text()


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.modulate = Color(0.95, 0.80, 0.44)
	vbox.add_child(_title_lbl)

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
	v.name = "Display"
	v.add_theme_constant_override("separation", 8)
	_tabs.add_child(v)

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

	var prow := HBoxContainer.new()
	v.add_child(prow)
	var pl := Label.new()
	pl.text = "Graphics Preset:"
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prow.add_child(pl)
	_preset_opt = OptionButton.new()
	for p in ["low", "medium", "high", "ultra"]:
		_preset_opt.add_item(p.capitalize())
		_preset_opt.set_item_metadata(_preset_opt.item_count - 1, p)
	prow.add_child(_preset_opt)

	var arow := HBoxContainer.new()
	v.add_child(arow)
	var al := Label.new()
	al.text = "Atmosphere Profile:"
	al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arow.add_child(al)
	_atmo_opt = OptionButton.new()
	for a in ["cold_noir", "high_visibility", "retro_1978"]:
		_atmo_opt.add_item(a.replace("_", " ").capitalize())
		_atmo_opt.set_item_metadata(_atmo_opt.item_count - 1, a)
	arow.add_child(_atmo_opt)

	var frow := HBoxContainer.new()
	v.add_child(frow)
	var fl := Label.new()
	fl.text = "FPS Cap:"
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frow.add_child(fl)
	_fps_opt = OptionButton.new()
	for cap in [0, 60, 120, 144]:
		_fps_opt.add_item("Unlimited" if cap == 0 else ("%d FPS" % cap))
		_fps_opt.set_item_metadata(_fps_opt.item_count - 1, cap)
	frow.add_child(_fps_opt)

	_vsync_chk = CheckBox.new()
	_vsync_chk.text = "VSync Enabled"
	v.add_child(_vsync_chk)


func _build_audio_tab() -> void:
	var v := VBoxContainer.new()
	v.name = "Audio"
	v.add_theme_constant_override("separation", 6)
	_tabs.add_child(v)

	_master_lbl = Label.new()
	v.add_child(_master_lbl)
	_master_slider = _make_slider(v, 0.05, 1.0, 0.05, 0.85)

	_amb_lbl = Label.new()
	v.add_child(_amb_lbl)
	_amb_slider = _make_slider(v, 0.05, 1.0, 0.05, 0.80)

	var sfx_l := Label.new()
	sfx_l.text = "SFX Volume"
	v.add_child(sfx_l)
	_sfx_slider = _make_slider(v, 0.05, 1.0, 0.05, 0.85)

	var ui_l := Label.new()
	ui_l.text = "UI Volume"
	v.add_child(ui_l)
	_ui_slider = _make_slider(v, 0.05, 1.0, 0.05, 0.80)

	var vo_l := Label.new()
	vo_l.text = "Voice / Radio Tape Volume"
	v.add_child(vo_l)
	_vo_slider = _make_slider(v, 0.05, 1.0, 0.05, 0.90)

	var test_btn := Button.new()
	test_btn.text = "Live Audio Test (UI Click)"
	test_btn.pressed.connect(func() -> void:
		var gs := get_node_or_null("/root/GameSession")
		if gs != null:
			gs.play_ui_sound("ui_click")
	)
	v.add_child(test_btn)

	_captions_chk = CheckBox.new()
	_captions_chk.text = "Directional Closed Captions / Sound Radar"
	v.add_child(_captions_chk)

	_large_sub_chk = CheckBox.new()
	_large_sub_chk.text = "Large Subtitles (Accessibility)"
	v.add_child(_large_sub_chk)


func _build_controls_tab() -> void:
	var sc := ScrollContainer.new()
	sc.name = "Controls"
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
	_invert_y_chk = _make_chk(acc_grid, "Invert Mouse Y")
	_toggle_crouch_chk = _make_chk(acc_grid, "Toggle Crouch")
	_head_bob_chk = _make_chk(acc_grid, "Head Bobbing")
	_steady_chk = _make_chk(acc_grid, "Steady lamps and flashlight")
	_reduced_grain_chk = _make_chk(acc_grid, "Reduced Film Grain")
	_colorblind_chk = _make_chk(acc_grid, "Colorblind EMF Palette (Okabe-Ito)")
	_tracker_chk = _make_chk(acc_grid, "Live Objective Tracker")
	_speedrun_chk = _make_chk(acc_grid, "Speedrun Timer HUD")

	v.add_child(HSeparator.new())
	var kb_head := HBoxContainer.new()
	v.add_child(kb_head)
	var kbl := Label.new()
	kbl.text = "Keybind Remapping (Gamepad Auto-Mapped)"
	kbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kb_head.add_child(kbl)
	var reset_btn := Button.new()
	reset_btn.text = "Reset Defaults"
	reset_btn.pressed.connect(func() -> void:
		InputRemapper.reset_defaults()
		_refresh_keybind_labels()
	)
	kb_head.add_child(reset_btn)

	var kb_grid := GridContainer.new()
	kb_grid.columns = 2
	v.add_child(kb_grid)
	for act in ["interact", "flashlight_toggle", "uv_toggle", "crouch", "sprint", "evidence_board"]:
		var al := Label.new()
		al.text = act.replace("_", " ").capitalize()
		al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kb_grid.add_child(al)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(120, 28)
		btn.pressed.connect(func() -> void:
			_rebinding_action = act
			btn.text = get_node("/root/I18n").t("bind.listen")
		)
		kb_grid.add_child(btn)
		_keybind_btns[act] = btn
	_refresh_keybind_labels()


func _build_mutators_tab() -> void:
	var v := VBoxContainer.new()
	v.name = "Difficulty"
	v.add_theme_constant_override("separation", 8)
	_tabs.add_child(v)

	var drow := HBoxContainer.new()
	v.add_child(drow)
	var dl := Label.new()
	dl.text = "Difficulty Mode:"
	dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drow.add_child(dl)
	_diff_opt = OptionButton.new()
	for did in ["detective", "standard", "nightmare"]:
		_diff_opt.add_item(did.capitalize())
		_diff_opt.set_item_metadata(_diff_opt.item_count - 1, did)
	_diff_opt.item_selected.connect(func(_i: int) -> void: _update_mult_label())
	drow.add_child(_diff_opt)

	for mid in MutatorRules.MUTATORS.keys():
		var m_dict: Dictionary = MutatorRules.MUTATORS[mid] as Dictionary
		var cb := CheckBox.new()
		cb.text = "%s (x%.2f)" % [str(mid).replace("_", " ").capitalize(), float(m_dict["score_mult"])]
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
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT or (what==NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()):
		if not _rebinding_action.is_empty():
			_rebinding_action = ""
			_refresh_keybind_labels()


func _input(event: InputEvent) -> void:
	if _rebinding_action.is_empty() or not is_visible_in_tree() or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode!=0 else event.keycode
	var action := _rebinding_action
	_rebinding_action = ""
	_refresh_keybind_labels()
	if key==KEY_ESCAPE:
		return
	if InputRemapper.conflicts(action,key):
		_keybind_btns[action].text = get_node("/root/I18n").t("bind.busy")+" "+OS.get_keycode_string(key)
		return
	InputRemapper.rebind_action_key(action,key)
	_refresh_keybind_labels()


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
	_mult_lbl.text = "Total Case Score Multiplier: x%.2f" % mult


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
	_captions_chk.button_pressed = bool(s.get("closed_captions", true))
	_large_sub_chk.button_pressed = bool(s.get("large_subtitles", false))
	_invert_y_chk.button_pressed = bool(s.get("invert_y", false))
	_toggle_crouch_chk.button_pressed = bool(s.get("toggle_crouch", false))
	_head_bob_chk.button_pressed = bool(s.get("head_bob", true))
	_steady_chk.button_pressed = bool(s.get("steady_lights", false))
	_reduced_grain_chk.button_pressed = bool(s.get("reduced_grain", false))
	_colorblind_chk.button_pressed = bool(s.get("colorblind_emf", false))
	_tracker_chk.button_pressed = bool(s.get("objective_tracker", true))
	_speedrun_chk.button_pressed = bool(s.get("speedrun_timer", false))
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
	_title_lbl.text = i18n.t("settings.title")
	_master_lbl.text = i18n.t("settings.master_vol")
	_amb_lbl.text = i18n.t("settings.ambience_vol")
	_steady_chk.text = i18n.t("settings.steady_lights")
	_sens_lbl.text = i18n.t("settings.sensitivity")
	_fov_lbl.text = "%s (%.0f)" % [i18n.t("settings.fov"), _fov_slider.value]
	_gamma_lbl.text = "Gamma / Brightness (%.2f)" % _gamma_slider.value
	_lang_lbl.text = i18n.t("settings.language")
	_lang_btn.text = i18n.t("menu.language")
	_apply_btn.text = i18n.t("settings.apply")


func _on_apply() -> void:
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs != null:
		var diff := str(_diff_opt.get_item_metadata(maxi(0, _diff_opt.selected)))
		var mut_patch := MutatorRules.build_settings_patch(diff, _get_active_mutators())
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
			"closed_captions": _captions_chk.button_pressed,
			"large_subtitles": _large_sub_chk.button_pressed,
			"invert_y": _invert_y_chk.button_pressed,
			"toggle_crouch": _toggle_crouch_chk.button_pressed,
			"head_bob": _head_bob_chk.button_pressed,
			"steady_lights": _steady_chk.button_pressed,
			"reduced_grain": _reduced_grain_chk.button_pressed,
			"colorblind_emf": _colorblind_chk.button_pressed,
			"objective_tracker": _tracker_chk.button_pressed,
			"speedrun_timer": _speedrun_chk.button_pressed,
			"keybinds": InputRemapper.export_keybinds(),
		}
		for k in mut_patch.keys():
			patch[k] = mut_patch[k]
		gs.update_settings(patch)
		gs.play_ui_sound("ui_click")
	closed.emit()
