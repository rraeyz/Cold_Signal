class_name BreakerPanelOverlay
extends PanelContainer

## 4-Circuit Interactive Electrical Breaker Panel (`main`, `hall_bath`, `living`, `study_bed`).
## Lets players toggle individual room circuits or restore Main power cleanly,
## updating `GameSession.case_state.power_on` and per-circuit power flags.

signal closed()
signal circuit_toggled(circuit_id: String, enabled: bool)

var is_open: bool = false
var circuits: Dictionary = {
	"main": false,
	"hall_bath": true,
	"living": true,
	"study_bed": true,
}

var _title_lbl: Label = null
var _status_lbl: Label = null
var _buttons: Dictionary = {}
var _close_btn: Button = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(460, 360)
	visible = false
	_build_ui()


func _build_ui() -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 18)
	m.add_theme_constant_override("margin_bottom", 18)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.modulate = Color(0.95, 0.78, 0.42)
	v.add_child(_title_lbl)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 13)
	v.add_child(_status_lbl)

	v.add_child(HSeparator.new())

	for cid in ["main", "hall_bath", "living", "study_bed"]:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 40)
		btn.pressed.connect(func() -> void: toggle_circuit(cid))
		v.add_child(btn)
		_buttons[cid] = btn

	v.add_child(HSeparator.new())

	_close_btn = Button.new()
	_close_btn.custom_minimum_size = Vector2(0, 36)
	_close_btn.pressed.connect(close_panel)
	v.add_child(_close_btn)


func open_panel() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and gs.case_state != null:
		circuits["main"] = bool(gs.case_state.power_on)
	is_open = true
	visible = true
	_refresh_ui()


func close_panel() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	closed.emit()


func toggle_circuit(circuit_id: String) -> bool:
	var next_state := not bool(circuits.get(circuit_id, false))
	circuits[circuit_id] = next_state
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		if circuit_id == "main":
			gs.dispatch({"type": "set_power_on", "on": next_state})
		gs.play_ui_sound("sfx_breaker_switch")
	circuit_toggled.emit(circuit_id, next_state)
	_refresh_ui()
	return next_state


func _refresh_ui() -> void:
	var i18n := get_node_or_null("/root/I18n")
	var on_str := str(i18n.call("t", "breaker.on")) if i18n != null else "ON"
	var off_str := str(i18n.call("t", "breaker.off")) if i18n != null else "TRIPPED"
	_title_lbl.text = str(i18n.call("t", "breaker.title")) if i18n != null else "ELECTRICAL BREAKER PANEL"
	_close_btn.text = str(i18n.call("t", "ui.close")) if i18n != null else "Close"

	var main_on := bool(circuits.get("main", false))
	var active_sub := 0
	for k in ["hall_bath", "living", "study_bed"]:
		if bool(circuits.get(k, false)):
			active_sub += 1
	_status_lbl.text = "%s | %d/3" % [on_str if main_on else off_str, active_sub]
	_status_lbl.modulate = Color(0.45, 0.95, 0.58) if main_on else Color(0.95, 0.42, 0.36)

	var label_keys := {
		"main": "breaker.main",
		"hall_bath": "breaker.hall_bath",
		"living": "breaker.living",
		"study_bed": "breaker.study_bed",
	}
	for cid_v in label_keys.keys():
		var cid: String = str(cid_v)
		var btn: Button = _buttons[cid] as Button
		var lbl: String = str(i18n.call("t", label_keys[cid])) if i18n != null else cid.to_upper()
		var st: bool = bool(circuits.get(cid, false))
		btn.text = "%s — [%s]" % [lbl, on_str if st else off_str]
		btn.modulate = Color(0.82, 1.0, 0.86) if st else Color(1.0, 0.72, 0.68)
