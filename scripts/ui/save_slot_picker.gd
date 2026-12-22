class_name SaveSlotPicker
extends PanelContainer

## 3 Manual Save Slots + Autosave Picker UI per Case (with Ironman protection).

signal slot_saved(slot_idx: int)
signal slot_loaded(slot_idx: int)
signal closed()

var is_open: bool = false
var _case_id: String = "case_01_4b"
var _title_lbl: Label = null
var _status_lbl: Label = null
var _rows_box: VBoxContainer = null
var _close_btn: Button = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(560, 360)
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

	var head := HBoxContainer.new()
	v.add_child(head)
	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.modulate = Color(0.95, 0.80, 0.44)
	head.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.pressed.connect(close_picker)
	head.add_child(_close_btn)

	_status_lbl = Label.new()
	_status_lbl.modulate = Color(0.68, 0.86, 0.96)
	v.add_child(_status_lbl)

	_rows_box = VBoxContainer.new()
	_rows_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rows_box.add_theme_constant_override("separation", 8)
	v.add_child(_rows_box)


func open_for_case(case_id: String) -> void:
	_case_id = case_id
	is_open = true
	visible = true
	refresh_slots()


func close_picker() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	closed.emit()


func refresh_slots() -> void:
	var i18n := get_node_or_null("/root/I18n")
	var sm := get_node_or_null("/root/SaveManager")
	var gs := get_node_or_null("/root/GameSession")
	_title_lbl.text = str(i18n.call("t", "save.slots_title")) if i18n != null else "BUREAU SAVE SLOTS (ATOMIC + .BAK)"
	_close_btn.text = str(i18n.call("t", "ui.close")) if i18n != null else "Close"
	var ironman := gs != null and bool(gs.settings.get("mutator_ironman", false))
	_status_lbl.text = "IRONMAN MUTATOR ACTIVE — Manual saving locked." if ironman else ("Active Case: %s" % _case_id)

	for ch in _rows_box.get_children():
		ch.queue_free()

	var slots: Array = sm.call("list_slots", _case_id) as Array if (sm != null and sm.has_method("list_slots")) else []
	for s_v in slots:
		var s: Dictionary = s_v as Dictionary
		var idx: int = int(s.get("slot", 1))
		var exists: bool = bool(s.get("exists", false))
		var clues_n: int = int(s.get("clues", 0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_rows_box.add_child(row)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "Slot %d — %s" % [idx, ("Saved (%d clues)" % clues_n) if exists else "Empty"]
		row.add_child(lbl)

		var save_btn := Button.new()
		save_btn.text = "Save"
		save_btn.disabled = ironman
		save_btn.pressed.connect(func() -> void:
			if gs != null and sm != null and gs.case_state != null:
				if bool(sm.call("save_slot", gs.case_state, _case_id, idx)):
					_status_lbl.text = "Saved atomically to Slot %d!" % idx
					slot_saved.emit(idx)
					refresh_slots()
		)
		row.add_child(save_btn)

		var load_btn := Button.new()
		load_btn.text = "Load"
		load_btn.disabled = not exists
		load_btn.pressed.connect(func() -> void:
			if gs != null and sm != null and gs.case_data != null:
				var st: CaseState = sm.call("load_slot", gs.case_data, _case_id, idx) as CaseState
				if st != null:
					gs.case_state = st
					_status_lbl.text = "Loaded Slot %d!" % idx
					slot_loaded.emit(idx)
		)
		row.add_child(load_btn)
