class_name InterrogationOverlay
extends Control

## Bureau Police Intercom / Suspect Interrogation Overlay (L.A. Noire / Ace Attorney style).
## Players review suspect testimonies line-by-line and present discovered clues to catch
## lies & expose hidden confessions — pure forensic detective gameplay!

signal closed()
signal contradiction_exposed(suspect_id: String, clue_id: String)

var exposed_suspects: Dictionary = {} # suspect_id -> confession_text

var _data: Dictionary = {}
var _active_suspect_idx: int = 0
var _active_stmt_idx: int = 0
var _suspect_list: Array = []

var _title_lbl: Label = null
var _suspect_tabs_box: VBoxContainer = null
var _speaker_lbl: Label = null
var _stmt_counter_lbl: Label = null
var _statement_lbl: RichTextLabel = null
var _feedback_lbl: Label = null
var _evidence_box: HFlowContainer = null
var _prev_btn: Button = null
var _next_btn: Button = null
var _close_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_load_data()
	_build_ui()


func _load_data() -> void:
	var path := "res://data/interrogations.json"
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(parsed) == TYPE_DICTIONARY:
			_data = parsed as Dictionary


func open_interrogation() -> void:
	visible = true
	_load_active_case_suspects()
	_active_suspect_idx = 0
	_active_stmt_idx = 0
	_refresh_view()


func close_interrogation() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _load_active_case_suspects() -> void:
	var cid := "case_01_4b"
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		cid = str(gs.active_case_id)
	var cases_map: Dictionary = _data.get("cases", {}) as Dictionary
	var cblock: Dictionary = cases_map.get(cid, cases_map.get("case_01_4b", {})) as Dictionary
	_suspect_list = cblock.get("suspects", []) as Array


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.05, 0.92)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.09
	panel.anchor_right = 0.91
	panel.anchor_top = 0.08
	panel.anchor_bottom = 0.92
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.065, 0.095, 0.98)
	style.border_color = Color(0.86, 0.62, 0.28, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)
	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.modulate = Color(0.96, 0.82, 0.48)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.pressed.connect(close_interrogation)
	top.add_child(_close_btn)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	vbox.add_child(body)

	# Left sidebar: Suspect roster
	_suspect_tabs_box = VBoxContainer.new()
	_suspect_tabs_box.custom_minimum_size = Vector2(230, 0)
	_suspect_tabs_box.add_theme_constant_override("separation", 8)
	body.add_child(_suspect_tabs_box)

	# Right panel: Testimony + Present Evidence
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	body.add_child(right)

	var hdr := HBoxContainer.new()
	right.add_child(hdr)
	_speaker_lbl = Label.new()
	_speaker_lbl.add_theme_font_size_override("font_size", 18)
	_speaker_lbl.modulate = Color(0.90, 0.94, 1.0)
	_speaker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(_speaker_lbl)

	_stmt_counter_lbl = Label.new()
	_stmt_counter_lbl.modulate = Color(0.68, 0.76, 0.88)
	hdr.add_child(_stmt_counter_lbl)

	var stmt_panel := PanelContainer.new()
	stmt_panel.custom_minimum_size = Vector2(0, 140)
	var sp_style := StyleBoxFlat.new()
	sp_style.bg_color = Color(0.08, 0.10, 0.14, 0.96)
	sp_style.border_color = Color(0.32, 0.42, 0.56, 0.7)
	sp_style.set_border_width_all(1)
	sp_style.set_corner_radius_all(4)
	sp_style.set_content_margin_all(14)
	stmt_panel.add_theme_stylebox_override("panel", sp_style)
	right.add_child(stmt_panel)

	_statement_lbl = RichTextLabel.new()
	_statement_lbl.bbcode_enabled = true
	_statement_lbl.fit_content = false
	_statement_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stmt_panel.add_child(_statement_lbl)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 10)
	right.add_child(nav)
	_prev_btn = Button.new()
	_prev_btn.pressed.connect(func() -> void: _step_statement(-1))
	nav.add_child(_prev_btn)
	_next_btn = Button.new()
	_next_btn.pressed.connect(func() -> void: _step_statement(1))
	nav.add_child(_next_btn)

	_feedback_lbl = Label.new()
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_lbl.add_theme_font_size_override("font_size", 15)
	right.add_child(_feedback_lbl)

	var ev_scroll := ScrollContainer.new()
	ev_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(ev_scroll)

	_evidence_box = HFlowContainer.new()
	_evidence_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_evidence_box.add_theme_constant_override("h_separation", 8)
	_evidence_box.add_theme_constant_override("v_separation", 8)
	ev_scroll.add_child(_evidence_box)


func _step_statement(delta_i: int) -> void:
	if _suspect_list.is_empty():
		return
	var sdef: Dictionary = _suspect_list[_active_suspect_idx] as Dictionary
	var stmts: Array = sdef.get("statements", []) as Array
	if stmts.is_empty():
		return
	_active_stmt_idx = clampi(_active_stmt_idx + delta_i, 0, stmts.size() - 1)
	_feedback_lbl.text = ""
	_refresh_view()


func present_evidence(clue_id: String) -> Dictionary:
	## Evaluates whether `clue_id` exposes a lie in the currently selected suspect statement.
	if _suspect_list.is_empty():
		return {"ok": false, "exposed": false}
	var sdef: Dictionary = _suspect_list[_active_suspect_idx] as Dictionary
	var stmts: Array = sdef.get("statements", []) as Array
	if _active_stmt_idx < 0 or _active_stmt_idx >= stmts.size():
		return {"ok": false, "exposed": false}
	var stmt: Dictionary = stmts[_active_stmt_idx] as Dictionary
	var valid_clues: Array = stmt.get("contradiction_clues", []) as Array
	var i18n := get_node_or_null("/root/I18n")
	var sid := str(sdef.get("id", ""))
	if valid_clues.has(clue_id):
		var conf_key := str(stmt.get("confession_key", ""))
		var conf_txt := str(i18n.t(conf_key)) if (i18n != null and not conf_key.is_empty()) else conf_key
		exposed_suspects[sid] = conf_txt
		_feedback_lbl.modulate = Color(0.98, 0.76, 0.34)
		_feedback_lbl.text = "%s\n%s" % [
			str(i18n.t("interrog.contradiction_hit")) if i18n != null else "CONTRADICTION EXPOSED!",
			conf_txt,
		]
		var gs := get_node_or_null("/root/GameSession")
		if gs != null:
			gs.play_ui_sound("ui_click")
		contradiction_exposed.emit(sid, clue_id)
		_refresh_suspect_buttons()
		return {"ok": true, "exposed": true, "suspect_id": sid, "clue_id": clue_id}
	else:
		_feedback_lbl.modulate = Color(0.92, 0.45, 0.42)
		_feedback_lbl.text = str(i18n.t("interrog.no_contradiction")) if i18n != null else "No contradiction with this statement."
		return {"ok": true, "exposed": false, "suspect_id": sid, "clue_id": clue_id}


func _refresh_suspect_buttons() -> void:
	for ch in _suspect_tabs_box.get_children():
		ch.queue_free()
	var i18n := get_node_or_null("/root/I18n")
	for i in range(_suspect_list.size()):
		var sdef: Dictionary = _suspect_list[i] as Dictionary
		var sid := str(sdef.get("id", ""))
		var sname := CaseData.display_name(sdef, i18n)
		var badge := "  [✓]" if exposed_suspects.has(sid) else ""
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 44)
		btn.text = "%s%s" % [sname, badge]
		btn.modulate = Color(1.0, 0.88, 0.52) if i == _active_suspect_idx else Color(0.76, 0.82, 0.90)
		var idx := i
		btn.pressed.connect(func() -> void:
			_active_suspect_idx = idx
			_active_stmt_idx = 0
			_feedback_lbl.text = ""
			_refresh_view()
		)
		_suspect_tabs_box.add_child(btn)
	if i18n != null:
		var hint := Label.new()
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_font_size_override("font_size", 12)
		hint.modulate = Color(0.65, 0.74, 0.85)
		hint.text = str(i18n.t("interrog.hint"))
		_suspect_tabs_box.add_child(hint)


func _refresh_view() -> void:
	var i18n := get_node_or_null("/root/I18n")
	var gs := get_node_or_null("/root/GameSession")
	_title_lbl.text = str(i18n.t("interrog.title")) if i18n != null else "BUREAU INTERROGATION LINE"
	_close_btn.text = str(i18n.t("menu.back")) if i18n != null else "Back"
	_prev_btn.text = "◀ " + (str(i18n.t("interrog.prev")) if i18n != null else "Previous")
	_next_btn.text = (str(i18n.t("interrog.next")) if i18n != null else "Next") + " ▶"

	_refresh_suspect_buttons()

	if not _suspect_list.is_empty():
		var sdef: Dictionary = _suspect_list[_active_suspect_idx] as Dictionary
		var stmts: Array = sdef.get("statements", []) as Array
		var role_txt := str(i18n.t(str(sdef.get("role_key", "")))) if i18n != null else ""
		_speaker_lbl.text = "%s — %s" % [CaseData.display_name(sdef, i18n), role_txt]
		_stmt_counter_lbl.text = "%d / %d" % [_active_stmt_idx + 1, maxi(1, stmts.size())]
		if _active_stmt_idx < stmts.size():
			var st: Dictionary = stmts[_active_stmt_idx] as Dictionary
			var txt := str(i18n.t(str(st.get("text_key", "")))) if i18n != null else ""
			_statement_lbl.text = "[font_size=17]\"%s\"[/font_size]" % txt
		_prev_btn.disabled = _active_stmt_idx <= 0
		_next_btn.disabled = _active_stmt_idx >= stmts.size() - 1

	for ch in _evidence_box.get_children():
		ch.queue_free()

	if gs != null and gs.case_state != null and gs.case_data != null:
		var found_ids: Array = gs.case_state.discovered_clues.keys()
		if found_ids.is_empty():
			var empty_l := Label.new()
			empty_l.text = str(i18n.t("interrog.no_clues")) if i18n != null else "Discover clues first to challenge statements."
			empty_l.modulate = Color(0.65, 0.70, 0.78)
			_evidence_box.add_child(empty_l)
		else:
			for cid_v in found_ids:
				var cid := str(cid_v)
				var cdef: Dictionary = gs.case_data.get_clue(cid)
				var ctitle := str(i18n.t(str(cdef.get("title_key", cid)))) if i18n != null else cid
				var b := Button.new()
				b.text = "📎 " + ctitle
				b.pressed.connect(func() -> void: present_evidence(cid))
				_evidence_box.add_child(b)
