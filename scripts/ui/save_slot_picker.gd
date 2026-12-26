class_name SaveSlotPicker
extends PanelContainer

## 3 Manual Save Slots + Autosave Picker UI per Case (with Ironman protection).

signal slot_saved(slot_idx: int)
signal slot_loaded(slot_idx: int)
signal closed()

var load_only := false
var is_open: bool = false
var _case_id: String = "case_01_4b"
var _title_lbl: Label = null
var _status_lbl: Label = null
var _rows_box: VBoxContainer = null
var _close_btn: Button = null


func _ready() -> void:
	BureauTheme.apply_to(self)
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
	var lang := get_node("/root/I18n")
	var sm := get_node("/root/SaveManager") as SaveManagerService
	var gs := get_node("/root/GameSession")
	_title_lbl.text = lang.t("save.slots_title")
	_close_btn.text = lang.t("ui.close")
	var ironman := bool(gs.settings.get("mutator_ironman", false))
	_status_lbl.text = lang.t("save.ironman") if ironman and not load_only else ""
	for ch in _rows_box.get_children():
		_rows_box.remove_child(ch)
		ch.queue_free()
	for slot in sm.list_slots(_case_id):
		var idx := int(slot.slot)
		var row := HBoxContainer.new()
		_rows_box.add_child(row)
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var details: String = lang.t("save.clues", {"count":slot.clues}) if slot.exists else lang.t("save.empty")
		label.text = "%s   ·   %s" % [lang.t("save.slot", {"n":idx}), details]
		row.add_child(label)
		if not load_only:
			var save_btn := Button.new()
			save_btn.text = lang.t("save.write")
			save_btn.disabled = ironman
			save_btn.pressed.connect(_save.bind(idx))
			row.add_child(save_btn)
		var load_btn := Button.new()
		load_btn.text = lang.t("save.load")
		load_btn.disabled = not sm.has_save(slot.path)
		load_btn.pressed.connect(_load.bind(idx))
		row.add_child(load_btn)


func _save(idx: int) -> void:
	var gs := get_node("/root/GameSession")
	var sm := get_node("/root/SaveManager")
	var lang := get_node("/root/I18n")
	if load_only or gs.settings.get("mutator_ironman", false):
		return
	gs.capture_pose()
	if sm.save_slot(gs.case_state, _case_id, idx):
		refresh_slots()
		_status_lbl.text = lang.t("menu.saved_toast")
		slot_saved.emit(idx)
	else:
		_status_lbl.text = lang.t("save.fail")


func _load(idx: int) -> void:
	var gs := get_node("/root/GameSession")
	if not gs.continue_case_by_id(_case_id, idx):
		_status_lbl.text = get_node("/root/I18n").t("save." + gs.load_error)
		return
	slot_loaded.emit(idx)
