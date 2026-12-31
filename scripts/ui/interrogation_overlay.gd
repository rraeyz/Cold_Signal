class_name InterrogationOverlay
extends Control

## Bureau Police Intercom / Suspect Interrogation Overlay (L.A. Noire / Ace Attorney style).
## Players review suspect testimonies line-by-line and present discovered clues to catch
## lies & expose hidden confessions — pure forensic detective gameplay!

signal closed()
signal contradiction_exposed(suspect_id: String, clue_id: String)

var exposed_suspects: Dictionary = {} # suspect_id -> confession_text

var _active_suspect_idx: int = 0
var _active_stmt_idx: int = 0
var _suspect_list: Array = []

var _record_lbl := Label.new()
var _sources_lbl := Label.new()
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
	BureauTheme.apply_to(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	get_node("/root/GameSession").ui_force_close_requested.connect(func(_r: String) -> void: close_interrogation())
	_build_ui()


func open_interrogation() -> void:
	var gs := get_node("/root/GameSession")
	_suspect_list = gs.case_data.interviews
	exposed_suspects.clear()
	if _suspect_list.is_empty():
		gs.toast_requested.emit(get_node("/root/I18n").t("interrog.none"), false)
		return
	visible = true
	_feedback_lbl.text = ""
	for person in _suspect_list:
		for line in person.statements:
			if line.get("outcome", "") == "contradiction" and line.routes.has(gs.case_state.testimony.get(line.id, [])):
				exposed_suspects[person.id] = get_node("/root/I18n").t(line.reply)
	_active_suspect_idx = 0
	_active_stmt_idx = 0
	if gs.active_case_id == "case_03_relay" and gs.case_state.interview_requirement("n_return").is_empty():
		_active_stmt_idx = 1
	_refresh_view()


func close_interrogation() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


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
	_speaker_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speaker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(_speaker_lbl)

	_stmt_counter_lbl = Label.new()
	_stmt_counter_lbl.modulate = Color(0.68, 0.76, 0.88)
	hdr.add_child(_stmt_counter_lbl)

	var stmt_panel := PanelContainer.new()
	stmt_panel.custom_minimum_size = Vector2(0, 106)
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
	_record_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_record_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_record_lbl.modulate = Color("a2d1bb")
	_record_lbl.add_theme_font_size_override("font_size",14)
	nav.add_child(_record_lbl)

	_feedback_lbl = Label.new()
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_lbl.add_theme_font_size_override("font_size", 15)
	right.add_child(_feedback_lbl)

	right.add_child(HSeparator.new())
	_sources_lbl.modulate = Color("b6c8dd")
	_sources_lbl.add_theme_font_size_override("font_size",14)
	right.add_child(_sources_lbl)
	var ev_scroll := ScrollContainer.new()
	ev_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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
	if not visible or _suspect_list.is_empty():
		return {"ok":false,"exposed":false}
	var person: Dictionary = _suspect_list[_active_suspect_idx]
	var stmt: Dictionary = person.statements[_active_stmt_idx]
	var gs := get_node("/root/GameSession")
	var result: Dictionary = gs.dispatch({"type":"present_evidence","statement":stmt.id,"clue_id":clue_id})
	if not result.ok:
		_feedback_lbl.text = get_node("/root/I18n").t("interrog.unknown")
		return result
	result.suspect_id = person.id
	_feedback(result.message, clue_id, result.get("reply", ""))
	_mark_sources()
	if result.exposed:
		exposed_suspects[person.id] = get_node("/root/I18n").t(result.reply)
		gs.play_ui_sound("ui_click")
		contradiction_exposed.emit(person.id, clue_id)
		_refresh_suspect_buttons()
	return result


func _feedback(key: String, cid: String, reply: String) -> void:
	var i18n := get_node("/root/I18n")
	var clue: Dictionary = get_node("/root/GameSession").case_data.get_clue(cid)
	_feedback_lbl.text = i18n.t(key, {"title":i18n.t(clue.title_key)})
	_feedback_lbl.modulate = Color("d8c9a9")
	if not reply.is_empty():
		_feedback_lbl.text += "\n" + i18n.t(reply)
		_feedback_lbl.modulate = Color("9fcbbf") if key == "interrog.corroborated" else Color("f2bf74")


func _refresh_suspect_buttons() -> void:
	for ch in _suspect_tabs_box.get_children():
		_suspect_tabs_box.remove_child(ch)
		ch.queue_free()
	var i18n := get_node_or_null("/root/I18n")
	if not _suspect_list.is_empty():
		var id := str(_suspect_list[_active_suspect_idx].id)
		var portrait := preload("res://scripts/ui/dossier_art.gd").print_for(id, Vector2(162,216))
		portrait.size_flags_horizontal = SIZE_SHRINK_CENTER
		_suspect_tabs_box.add_child(portrait)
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
			var sdate := str(st.get("source_date", ""))
			if not sdate.is_empty():
				_stmt_counter_lbl.text += "  ·  " + sdate
			var txt := str(i18n.t(str(st.get("text_key", "")))) if i18n != null else ""
			var items: Array = gs.case_state.testimony.get(st.id, [])
			var requirement: String = gs.case_state.interview_requirement(st.id)
			if not requirement.is_empty():
				_feedback_lbl.modulate = Color("d8c9a9")
				_feedback_lbl.text = i18n.t(requirement)
			elif not items.is_empty():
				if st.routes.has(items):
					_feedback(st.get("confirmed_key","interrog.corroborated") if st.outcome == "corroboration" else "interrog.once", items[0], st.reply)
				else:
					_feedback("interrog.partial", items[0], "")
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
				b.set_meta("source",cid)
				b.set_meta("caption",ctitle)
				b.custom_minimum_size.y = 42
				b.text = ctitle
				b.pressed.connect(func() -> void: present_evidence(cid))
				_evidence_box.add_child(b)

	_mark_sources()


static func get_action_label_key(suspect_def: Dictionary) -> String:
	return "interrog.listen_archive" if bool(suspect_def.get("archived", false)) else "interrog.sources"


func _mark_sources() -> void:
	if _suspect_list.is_empty():
		return
	var suspect: Dictionary = _suspect_list[_active_suspect_idx]
	var line: Dictionary = suspect.statements[_active_stmt_idx]
	var st: CaseState = get_node("/root/GameSession").case_state
	var items: Array = st.testimony.get(line.id,[])
	var i18n := get_node("/root/I18n")
	_sources_lbl.text = i18n.t(get_action_label_key(suspect))+"    /    %02d" % st.discovered_clues.size()
	_record_lbl.text = ""
	if not items.is_empty():
		_record_lbl.text = i18n.t("interrog.entered" if st.confirmed_statement(line.id) else "interrog.pending")
	for b in _evidence_box.get_children():
		if b is Button and b.has_meta("source"):
			var used := items.has(b.get_meta("source"))
			b.text = ("✓   " if used else "") + str(b.get_meta("caption"))
			b.modulate = Color("9ae5ce") if used else Color.WHITE
