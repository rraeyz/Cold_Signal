class_name KeypadOverlay
extends PanelContainer

## Signalis-inspired 4-Digit Combination Safe / Locked Drawer Keypad Overlay.
## Supports fixed story codes ("0314", "1978") OR Dynamic Replay Seed codes
## derived from the Radio Numbers Station frequency.

signal unlocked(target_id: String, code: String)
signal closed()

var is_open: bool = false
var target_id: String = ""
var expected_code: String = "0314"
var entered_code: String = ""

var _title_lbl: Label = null
var _display_lbl: Label = null
var _hint_lbl: Label = null
var _close_btn: Button = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = GROW_DIRECTION_BOTH
	grow_vertical = GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(360, 420)
	visible = false
	_build_ui()


func _build_ui() -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 22)
	m.add_theme_constant_override("margin_right", 22)
	m.add_theme_constant_override("margin_top", 18)
	m.add_theme_constant_override("margin_bottom", 18)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.modulate = Color(0.95, 0.78, 0.42)
	v.add_child(_title_lbl)

	_display_lbl = Label.new()
	_display_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_display_lbl.add_theme_font_size_override("font_size", 32)
	_display_lbl.modulate = Color(0.42, 0.96, 0.70)
	v.add_child(_display_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hint_lbl.modulate = Color(0.70, 0.78, 0.88)
	v.add_child(_hint_lbl)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)

	var keys: Array[String] = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "CLR", "0", "OK"]
	for k in keys:
		var btn := Button.new()
		btn.text = k
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(84, 46)
		btn.pressed.connect(func() -> void: _on_key(k))
		grid.add_child(btn)

	_close_btn = Button.new()
	_close_btn.custom_minimum_size = Vector2(0, 34)
	_close_btn.pressed.connect(close_keypad)
	v.add_child(_close_btn)


func open_keypad(tid: String, code: String = "0314") -> void:
	target_id = tid
	expected_code = code if code.length() == 4 else "0314"
	entered_code = ""
	is_open = true
	visible = true
	_refresh_display()


func close_keypad() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not is_open or not event is InputEventKey or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	var key: int = event.keycode
	if key == KEY_ESCAPE:
		close_keypad()
	elif key == KEY_BACKSPACE:
		entered_code = entered_code.left(maxi(0,entered_code.length()-1))
		_refresh_display()
	elif key in [KEY_ENTER, KEY_KP_ENTER]:
		_on_key("OK")
	elif key >= KEY_0 and key <= KEY_9:
		_on_key(str(key - KEY_0))
	elif key >= KEY_KP_0 and key <= KEY_KP_9:
		_on_key(str(key - KEY_KP_0))


func press_digit(d: String) -> void:
	_on_key(d)


func submit_code(code: String) -> bool:
	entered_code = code if code.length() == 4 else ""
	return _check_code()


func _on_key(k: String) -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		gs.play_ui_sound("sfx_keypad_beep")
	if k == "CLR":
		entered_code = ""
		_refresh_display()
		return
	if k == "OK":
		_check_code()
		return
	if entered_code.length() < 4:
		entered_code += k
		_refresh_display()
		if entered_code.length() == 4:
			_check_code()


func _check_code() -> bool:
	var gs := get_node_or_null("/root/GameSession")
	if entered_code == expected_code:
		if gs != null:
			gs.play_ui_sound("ui_report_success")
		unlocked.emit(target_id, expected_code)
		close_keypad()
		return true
	if gs != null:
		gs.play_ui_sound("ui_report_error")
	entered_code = ""
	_refresh_display(true)
	return false


func _refresh_display(show_error: bool = false) -> void:
	var i18n := get_node_or_null("/root/I18n")
	_title_lbl.text = str(i18n.call("t", "keypad.title")) if i18n != null else "SECURITY KEYPAD"
	_close_btn.text = str(i18n.call("t", "ui.close")) if i18n != null else "Close"
	var padded := entered_code
	while padded.length() < 4:
		padded += "_"
	_display_lbl.text = "%s %s %s %s" % [padded[0], padded[1], padded[2], padded[3]]
	if show_error:
		_hint_lbl.text = str(i18n.call("t", "keypad.wrong")) if i18n != null else "INVALID CODE — CHECK RADIO NUMBERS STATION"
		_hint_lbl.modulate = Color(1.0, 0.42, 0.36)
	else:
		_hint_lbl.text = str(i18n.call("t", "keypad.hint")) if i18n != null else "Enter 4-digit cipher (Radio / Archive)"
		_hint_lbl.modulate = Color(0.70, 0.78, 0.88)
	if target_id == "drawer_relay" and i18n != null:
		_hint_lbl.text = i18n.t("keypad.relay_wrong" if show_error else "keypad.relay_hint")
	reset_size()


static func derive_seed_code(seed_val: int, default_code: String = "0314") -> String:
	if seed_val == 0 or seed_val == 40314:
		return default_code
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val * 7919 + 314
	return "%04d" % rng.randi_range(1000, 9999)
