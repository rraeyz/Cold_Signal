class_name DocumentReaderOverlay
extends Control

## Weathered Dossier Parchment Reader with clickable forensic hotspots!
## Lets detectives inspect physical paper evidence (police file, receipt, eviction notice,
## burnt newspaper clipping, Mert's notebook) and manually click highlighted forensic clues
## (KS-78, 03:14, 1978, 104.7 MHz) to log verified detective annotations.

signal closed()
signal hotspot_verified(clue_id: String, hotspot_id: String)

var verified_hotspots: Dictionary = {} # hotspot_id -> true
var active_clue_id: String = ""

var _docs_data: Dictionary = {}
var _header_lbl: Label = null
var _body_lbl: RichTextLabel = null
var _hotspots_box: HFlowContainer = null
var _note_lbl: Label = null
var _close_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_load_docs()
	_build_ui()


func _load_docs() -> void:
	var path := "res://data/interrogations.json"
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(parsed) == TYPE_DICTIONARY:
			_docs_data = (parsed as Dictionary).get("documents", {}) as Dictionary


func has_document(clue_id: String) -> bool:
	return _docs_data.has(clue_id)


func open_document(clue_id: String) -> bool:
	if not _docs_data.has(clue_id):
		return false
	active_clue_id = clue_id
	visible = true
	_refresh_doc()
	return true


func close_document() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func click_hotspot(hotspot_id: String) -> bool:
	if active_clue_id.is_empty() or not _docs_data.has(active_clue_id):
		return false
	var ddef: Dictionary = _docs_data[active_clue_id] as Dictionary
	var hs_arr: Array = ddef.get("hotspots", []) as Array
	var i18n := get_node_or_null("/root/I18n")
	for hs_v in hs_arr:
		var hs: Dictionary = hs_v as Dictionary
		if str(hs.get("id", "")) == hotspot_id:
			verified_hotspots[hotspot_id] = true
			var note_txt := str(i18n.t(str(hs.get("note_key", "")))) if i18n != null else hotspot_id
			_note_lbl.text = "🔴 " + note_txt
			var gs := get_node_or_null("/root/GameSession")
			if gs != null:
				gs.play_ui_sound("ui_click")
			hotspot_verified.emit(active_clue_id, hotspot_id)
			_refresh_doc()
			return true
	return false


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.02, 0.03, 0.88)
	add_child(bg)

	# Aged parchment dossier sheet
	var sheet := PanelContainer.new()
	sheet.anchor_left = 0.22
	sheet.anchor_right = 0.78
	sheet.anchor_top = 0.10
	sheet.anchor_bottom = 0.90
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.86, 0.81, 0.70, 0.98)
	style.border_color = Color(0.32, 0.24, 0.15, 1.0)
	style.set_border_width_all(3)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(26)
	sheet.add_theme_stylebox_override("panel", style)
	add_child(sheet)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	sheet.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)
	_header_lbl = Label.new()
	_header_lbl.add_theme_font_size_override("font_size", 20)
	_header_lbl.add_theme_color_override("font_color", Color(0.14, 0.10, 0.07))
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_header_lbl)

	_close_btn = Button.new()
	_close_btn.pressed.connect(close_document)
	top.add_child(_close_btn)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0, 2)
	divider.color = Color(0.38, 0.28, 0.18, 0.7)
	vbox.add_child(divider)

	_body_lbl = RichTextLabel.new()
	_body_lbl.bbcode_enabled = true
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.add_theme_color_override("default_color", Color(0.12, 0.09, 0.06))
	vbox.add_child(_body_lbl)

	_hotspots_box = HFlowContainer.new()
	_hotspots_box.add_theme_constant_override("h_separation", 10)
	_hotspots_box.add_theme_constant_override("v_separation", 8)
	vbox.add_child(_hotspots_box)

	_note_lbl = Label.new()
	_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_lbl.add_theme_font_size_override("font_size", 14)
	_note_lbl.add_theme_color_override("font_color", Color(0.58, 0.10, 0.08))
	vbox.add_child(_note_lbl)


func _refresh_doc() -> void:
	var i18n := get_node_or_null("/root/I18n")
	var ddef: Dictionary = _docs_data.get(active_clue_id, {}) as Dictionary
	_header_lbl.text = str(i18n.t(str(ddef.get("header_key", active_clue_id)))) if i18n != null else active_clue_id
	_close_btn.text = str(i18n.t("menu.back")) if i18n != null else "Close"
	var body_txt := str(i18n.t(str(ddef.get("body_key", "")))) if i18n != null else ""
	_body_lbl.text = "[font_size=16]%s[/font_size]" % body_txt

	for ch in _hotspots_box.get_children():
		ch.queue_free()

	var hs_arr: Array = ddef.get("hotspots", []) as Array
	for hs_v in hs_arr:
		var hs: Dictionary = hs_v as Dictionary
		var hsid := str(hs.get("id", ""))
		var hlbl := str(i18n.t(str(hs.get("label_key", hsid)))) if i18n != null else hsid
		var done := verified_hotspots.has(hsid)
		var btn := Button.new()
		btn.text = ("✓ [ %s ]" % hlbl) if done else ("🔍 %s" % hlbl)
		btn.modulate = Color(0.85, 0.20, 0.18) if done else Color(0.24, 0.20, 0.16)
		btn.pressed.connect(func() -> void: click_hotspot(hsid))
		_hotspots_box.add_child(btn)
