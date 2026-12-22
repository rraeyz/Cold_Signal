class_name EvidenceBoardUI
extends Control

## 2D Corkboard Evidence Board, 2D Suspect Police Dossiers, and 3-Question Final Report.
## Features draggable clue & real-PNG photo cards, freeform red string (`board_links`),
## progressive verification badges (UV/EMF/PHOTO), and live contradiction hints.

signal closed()

var _title_lbl: Label = null
var _tab_container: TabContainer = null
var _close_btn: Button = null

# Corkboard tab widgets
var _cork_canvas: Control = null
var _link_btn: Button = null
var _clear_links_btn: Button = null
var _empty_lbl: Label = null
var _detail_title: Label = null
var _detail_body: RichTextLabel = null
var _card_nodes: Dictionary = {} # card_id -> Control
var _link_mode: bool = false
var _link_first_card: String = ""
var _dragging_card_id: String = ""
var _drag_offset: Vector2 = Vector2.ZERO

# Suspects tab widgets
var _suspects_box: VBoxContainer = null

# Final Report tab widgets
var _report_scroll_box: VBoxContainer = null
var _report_error_box: PanelContainer = null
var _report_error_lbl: RichTextLabel = null
var _submit_btn: Button = null
var _question_widgets: Dictionary = {} # qid -> {option_btn: OptionButton, checks: Dictionary[cid -> CheckBox], count_lbl: Label}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()

	if has_node("/root/I18n"):
		get_node("/root/I18n").locale_changed.connect(func(_l: String) -> void:
			if visible:
				rebuild_all()
			else:
				_refresh_static_labels()
		)
	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		gs.clue_discovered.connect(func(_c: String, _n: bool, _b: String, _ba: bool) -> void:
			if visible:
				rebuild_all()
		)
		gs.photo_recorded.connect(func(_p: Dictionary) -> void:
			if visible:
				rebuild_all()
		)


func toggle_board() -> void:
	if visible:
		close_board()
	else:
		open_board()


func open_board() -> void:
	visible = true
	rebuild_all()


func close_board() -> void:
	if not visible:
		return
	visible = false
	_link_mode = false
	_link_first_card = ""
	_dragging_card_id = ""
	closed.emit()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.04, 0.06, 0.94)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	margin.add_child(root_vbox)

	# Header bar.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.custom_minimum_size = Vector2(130, 36)
	_close_btn.pressed.connect(close_board)
	header.add_child(_close_btn)

	# 3-Tab workspace: Corkboard | Police Dossiers | Final Report.
	_tab_container = TabContainer.new()
	_tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(_tab_container)

	_build_corkboard_tab()
	_build_suspects_tab()
	_build_report_tab()
	_refresh_static_labels()


func _build_corkboard_tab() -> void:
	var tab := HBoxContainer.new()
	tab.name = "CorkboardTab"
	tab.add_theme_constant_override("separation", 14)
	_tab_container.add_child(tab)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 2.6
	left_col.add_theme_constant_override("separation", 8)
	tab.add_child(left_col)

	# Toolbar for Red String mode.
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 10)
	left_col.add_child(toolbar)

	_link_btn = Button.new()
	_link_btn.custom_minimum_size = Vector2(240, 34)
	_link_btn.pressed.connect(_on_toggle_link_mode)
	toolbar.add_child(_link_btn)

	_clear_links_btn = Button.new()
	_clear_links_btn.custom_minimum_size = Vector2(140, 34)
	_clear_links_btn.pressed.connect(func() -> void:
		var gs := get_node_or_null("/root/GameSession")
		if gs != null:
			gs.dispatch({"type": "clear_links"})
			_cork_canvas.queue_redraw()
	)
	toolbar.add_child(_clear_links_btn)

	# Corkboard surface with custom red-string drawing.
	var cork_panel := PanelContainer.new()
	cork_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cork_panel.clip_contents = true
	var cork_style := StyleBoxFlat.new()
	cork_style.bg_color = Color(0.24, 0.17, 0.11, 1.0)
	cork_style.border_color = Color(0.11, 0.08, 0.05, 1.0)
	cork_style.set_border_width_all(4)
	cork_panel.add_theme_stylebox_override("panel", cork_style)
	left_col.add_child(cork_panel)

	_cork_canvas = Control.new()
	_cork_canvas.name = "CorkCanvas"
	_cork_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cork_canvas.draw.connect(_on_cork_draw)
	cork_panel.add_child(_cork_canvas)

	_empty_lbl = Label.new()
	_empty_lbl.set_anchors_preset(Control.PRESET_CENTER)
	_empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_lbl.modulate = Color(0.88, 0.80, 0.68, 0.85)
	_cork_canvas.add_child(_empty_lbl)

	# Right dossier detail inspector pane.
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 1.0
	var r_style := StyleBoxFlat.new()
	r_style.bg_color = Color(0.08, 0.09, 0.12, 0.95)
	r_style.set_corner_radius_all(4)
	right_panel.add_theme_stylebox_override("panel", r_style)
	tab.add_child(right_panel)

	var rm := MarginContainer.new()
	rm.add_theme_constant_override("margin_left", 16)
	rm.add_theme_constant_override("margin_right", 16)
	rm.add_theme_constant_override("margin_top", 16)
	rm.add_theme_constant_override("margin_bottom", 16)
	right_panel.add_child(rm)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	rm.add_child(rv)

	_detail_title = Label.new()
	_detail_title.add_theme_font_size_override("font_size", 18)
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_detail_title)
	rv.add_child(HSeparator.new())

	_detail_body = RichTextLabel.new()
	_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_body.add_theme_font_size_override("normal_font_size", 15)
	rv.add_child(_detail_body)


func _build_suspects_tab() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "SuspectsTab"
	_tab_container.add_child(scroll)

	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 18)
	m.add_theme_constant_override("margin_bottom", 18)
	scroll.add_child(m)

	_suspects_box = VBoxContainer.new()
	_suspects_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_suspects_box.add_theme_constant_override("separation", 16)
	m.add_child(_suspects_box)


func _build_report_tab() -> void:
	var outer := VBoxContainer.new()
	outer.name = "ReportTab"
	outer.add_theme_constant_override("separation", 12)
	_tab_container.add_child(outer)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)

	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	scroll.add_child(m)

	_report_scroll_box = VBoxContainer.new()
	_report_scroll_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_report_scroll_box.add_theme_constant_override("separation", 18)
	m.add_child(_report_scroll_box)

	_report_error_box = PanelContainer.new()
	_report_error_box.visible = false
	var err_style := StyleBoxFlat.new()
	err_style.bg_color = Color(0.32, 0.06, 0.08, 0.92)
	err_style.border_color = Color(0.95, 0.35, 0.35, 0.95)
	err_style.set_border_width_all(2)
	err_style.set_corner_radius_all(4)
	_report_error_box.add_theme_stylebox_override("panel", err_style)
	outer.add_child(_report_error_box)

	_report_error_lbl = RichTextLabel.new()
	_report_error_lbl.fit_content = true
	_report_error_lbl.custom_minimum_size = Vector2(0, 64)
	_report_error_lbl.add_theme_font_size_override("normal_font_size", 15)
	_report_error_box.add_child(_report_error_lbl)

	_submit_btn = Button.new()
	_submit_btn.name = "SubmitReportBtn"
	_submit_btn.custom_minimum_size = Vector2(0, 44)
	_submit_btn.pressed.connect(_on_submit_report)
	outer.add_child(_submit_btn)


func _refresh_static_labels() -> void:
	var i18n := get_node_or_null("/root/I18n")
	if i18n == null:
		return
	_title_lbl.text = i18n.t("board.title")
	_close_btn.text = i18n.t("board.close")
	_tab_container.set_tab_title(0, i18n.t("board.tab_board"))
	_tab_container.set_tab_title(1, i18n.t("board.tab_suspects"))
	_tab_container.set_tab_title(2, i18n.t("board.tab_report"))
	_link_btn.text = i18n.t("board.link_mode_on" if _link_mode else "board.link_mode")
	_clear_links_btn.text = i18n.t("board.clear_links")
	_empty_lbl.text = i18n.t("board.no_clues")
	_submit_btn.text = i18n.t("report.submit")


func rebuild_all() -> void:
	_refresh_static_labels()
	_rebuild_corkboard_cards()
	_rebuild_suspects()
	_rebuild_report_form()


func _rebuild_corkboard_cards() -> void:
	for k in _card_nodes.keys():
		var n: Control = _card_nodes[k] as Control
		if is_instance_valid(n):
			n.queue_free()
	_card_nodes.clear()

	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null or gs.case_data == null or gs.case_state == null or i18n == null:
		return

	var state: CaseState = gs.case_state
	var cd: CaseData = gs.case_data

	var total_cards := 0
	for cid in state.discovered_clues.keys():
		var cdef := cd.get_clue(str(cid))
		if cdef.is_empty():
			continue
		var card := _create_clue_card(str(cid), cdef, state.get_clue_badges(str(cid)), i18n)
		var pos_dict: Dictionary = state.board_cards.get(str(cid), {"x": 40.0 + float(total_cards) * 28.0, "y": 40.0})
		card.position = Vector2(clampf(float(pos_dict.get("x", 40.0)), 8.0, 740.0), clampf(float(pos_dict.get("y", 40.0)), 8.0, 440.0))
		_cork_canvas.add_child(card)
		_card_nodes[str(cid)] = card
		total_cards += 1

	# Real PNG Photo Cards!
	for p in state.photos:
		var photo_rec: Dictionary = p as Dictionary
		var pid := str(photo_rec.get("id", ""))
		var card_id := "photo:%s" % pid
		var pcard := _create_photo_card(card_id, photo_rec, i18n)
		var pos_dict: Dictionary = state.board_cards.get(card_id, {"x": 580.0, "y": 30.0 + float(total_cards) * 24.0})
		pcard.position = Vector2(clampf(float(pos_dict.get("x", 580.0)), 8.0, 740.0), clampf(float(pos_dict.get("y", 30.0)), 8.0, 440.0))
		_cork_canvas.add_child(pcard)
		_card_nodes[card_id] = pcard
		total_cards += 1

	_empty_lbl.visible = total_cards == 0
	_cork_canvas.queue_redraw()


func _create_clue_card(cid: String, cdef: Dictionary, badges: Array, i18n: Node) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Card_%s" % cid
	card.custom_minimum_size = Vector2(205, 118)
	card.size = Vector2(205, 118)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.92, 0.89, 0.80, 1.0)
	style.border_color = Color(0.32, 0.24, 0.16, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	card.add_theme_stylebox_override("panel", style)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 8)
	m.add_theme_constant_override("margin_right", 8)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(m)

	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	m.add_child(v)

	var t := Label.new()
	t.text = i18n.t(str(cdef.get("title_key", cid)))
	t.add_theme_font_size_override("font_size", 13)
	t.modulate = Color(0.10, 0.08, 0.06)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)

	var s := Label.new()
	s.text = i18n.t(str(cdef.get("summary_key", "")))
	s.add_theme_font_size_override("font_size", 11)
	s.modulate = Color(0.24, 0.22, 0.20)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.clip_text = false
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(s)

	if not badges.is_empty():
		var badge_parts: PackedStringArray = []
		for b in badges:
			var bkey := "board.badge_%s" % str(b).to_lower()
			var label_txt: String = i18n.t(bkey) if i18n.has_key(bkey) else str(b).to_upper()
			badge_parts.append("[%s]" % label_txt)
		var bl := Label.new()
		bl.text = " ".join(badge_parts)
		bl.add_theme_font_size_override("font_size", 11)
		bl.modulate = Color(0.55, 0.12, 0.58)
		bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(bl)

	card.gui_input.connect(_on_card_gui_input.bind(cid, card))
	return card


func _create_photo_card(card_id: String, photo_rec: Dictionary, i18n: Node) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Card_%s" % card_id.replace(":", "_")
	card.custom_minimum_size = Vector2(180, 148)
	card.size = Vector2(180, 148)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.95, 0.95, 0.93, 1.0)
	style.border_color = Color(0.18, 0.18, 0.20, 1.0)
	style.set_border_width_all(2)
	card.add_theme_stylebox_override("panel", style)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 6)
	m.add_theme_constant_override("margin_right", 6)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 6)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(m)

	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	m.add_child(v)

	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(164, 92)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var abs_p := ProjectSettings.globalize_path(str(photo_rec.get("path", "")))
	if FileAccess.file_exists(abs_p):
		var img := Image.new()
		if img.load(abs_p) == OK:
			tr.texture = ImageTexture.create_from_image(img)
	v.add_child(tr)

	var cap := Label.new()
	var cap_key := str(photo_rec.get("caption_key", ""))
	cap.text = i18n.t(cap_key) if not cap_key.is_empty() else str(photo_rec.get("id", "PHOTO"))
	cap.add_theme_font_size_override("font_size", 11)
	cap.modulate = Color(0.12, 0.12, 0.12)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(cap)

	if bool(photo_rec.get("has_silhouette", false)):
		var sil := Label.new()
		sil.text = i18n.t("board.photo_silhouette")
		sil.add_theme_font_size_override("font_size", 10)
		sil.modulate = Color(0.75, 0.10, 0.12)
		sil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(sil)

	card.gui_input.connect(_on_card_gui_input.bind(card_id, card))
	return card


func _on_card_gui_input(event: InputEvent, card_id: String, card: Control) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_show_card_detail(card_id)
				if _link_mode:
					_handle_link_click(card_id)
				else:
					_dragging_card_id = card_id
					_drag_offset = mb.position
			else:
				if _dragging_card_id == card_id:
					_dragging_card_id = ""
					var gs := get_node_or_null("/root/GameSession")
					if gs != null:
						gs.dispatch({"type": "pin_card", "card_id": card_id, "x": card.position.x, "y": card.position.y})
						gs.play_ui_sound("ui_pin_card")
	elif event is InputEventMouseMotion and _dragging_card_id == card_id:
		var mm := event as InputEventMouseMotion
		var next_pos := card.position + (mm.position - _drag_offset)
		var max_x := maxf(20.0, _cork_canvas.size.x - card.size.x - 8.0)
		var max_y := maxf(20.0, _cork_canvas.size.y - card.size.y - 8.0)
		card.position = Vector2(clampf(next_pos.x, 6.0, max_x), clampf(next_pos.y, 6.0, max_y))
		_cork_canvas.queue_redraw()


func _handle_link_click(card_id: String) -> void:
	if _link_first_card.is_empty():
		_link_first_card = card_id
		return
	if _link_first_card == card_id:
		_link_first_card = ""
		return
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		gs.dispatch({"type": "toggle_link", "from": _link_first_card, "to": card_id})
		gs.play_ui_sound("ui_pin_card")
	_link_first_card = ""
	_cork_canvas.queue_redraw()


func _on_toggle_link_mode() -> void:
	_link_mode = not _link_mode
	_link_first_card = ""
	_refresh_static_labels()


func _on_cork_draw() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs == null or gs.case_state == null:
		return
	# Draw pushpins & crimson red strings connecting linked cards.
	for link in gs.case_state.board_links:
		var a := str(link.get("from", ""))
		var b := str(link.get("to", ""))
		if _card_nodes.has(a) and _card_nodes.has(b):
			var ca: Control = _card_nodes[a] as Control
			var cb: Control = _card_nodes[b] as Control
			var pa := ca.position + Vector2(ca.size.x * 0.5, 10.0)
			var pb := cb.position + Vector2(cb.size.x * 0.5, 10.0)
			_cork_canvas.draw_line(pa, pb, Color(0.82, 0.12, 0.14, 0.92), 2.5, true)
			_cork_canvas.draw_circle(pa, 5.0, Color(0.95, 0.22, 0.20))
			_cork_canvas.draw_circle(pb, 5.0, Color(0.95, 0.22, 0.20))


func _show_card_detail(card_id: String) -> void:
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null or gs.case_data == null or i18n == null:
		return
	if card_id.begins_with("photo:"):
		_detail_title.text = card_id
		_detail_body.text = i18n.t("board.photos_header", {"count": gs.case_state.photos.size()})
		return
	var cdef: Dictionary = gs.case_data.get_clue(card_id)
	if not cdef.is_empty():
		_detail_title.text = i18n.t(str(cdef.get("title_key", card_id)))
		_detail_body.text = i18n.t(str(cdef.get("detail_key", "")))


func _rebuild_suspects() -> void:
	for ch in _suspects_box.get_children():
		ch.queue_free()
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null or gs.case_data == null or i18n == null:
		return

	# Case 4B incident brief header.
	var brief := Label.new()
	brief.text = "%s\n%s" % [i18n.t(gs.case_data.subtitle_key), i18n.t(gs.case_data.summary_key)]
	brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brief.add_theme_font_size_override("font_size", 15)
	_suspects_box.add_child(brief)

	for s in gs.case_data.suspects:
		var panel := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.11, 0.13, 0.17, 0.96)
		st.border_color = Color(0.35, 0.40, 0.48, 0.85)
		st.set_border_width_all(1)
		st.set_corner_radius_all(4)
		panel.add_theme_stylebox_override("panel", st)
		_suspects_box.add_child(panel)

		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 18)
		m.add_theme_constant_override("margin_right", 18)
		m.add_theme_constant_override("margin_top", 14)
		m.add_theme_constant_override("margin_bottom", 14)
		panel.add_child(m)

		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		m.add_child(v)

		var name_lbl := Label.new()
		name_lbl.text = "%s — %s" % [str(s["name"]), i18n.t(str(s["role_key"]))]
		name_lbl.add_theme_font_size_override("font_size", 18)
		name_lbl.modulate = Color(0.95, 0.86, 0.65)
		v.add_child(name_lbl)

		var stmt := Label.new()
		stmt.text = i18n.t(str(s["statement_key"]))
		stmt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(stmt)

		var alibi := Label.new()
		alibi.text = i18n.t(str(s["alibi_key"]))
		alibi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		alibi.modulate = Color(0.68, 0.80, 0.92)
		v.add_child(alibi)


func _rebuild_report_form() -> void:
	for ch in _report_scroll_box.get_children():
		ch.queue_free()
	_question_widgets.clear()
	_report_error_box.visible = false

	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null or gs.case_data == null or gs.case_state == null or i18n == null:
		return

	var title := Label.new()
	title.text = "%s\n%s" % [i18n.t("report.title"), i18n.t("report.subtitle")]
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 16)
	_report_scroll_box.add_child(title)

	var discovered_ids: Array = gs.case_state.discovered_clues.keys()
	discovered_ids.sort()

	for q in gs.case_data.final_questions:
		var qid := str(q["id"])
		var saved_ans: Dictionary = gs.case_state.report_answers.get(qid, {})
		var saved_opt := str(saved_ans.get("option", ""))
		var saved_ev: Array = saved_ans.get("evidence", []) as Array

		var q_panel := PanelContainer.new()
		var qst := StyleBoxFlat.new()
		qst.bg_color = Color(0.10, 0.12, 0.16, 0.95)
		qst.border_color = Color(0.28, 0.34, 0.44, 0.85)
		qst.set_border_width_all(1)
		qst.set_corner_radius_all(4)
		q_panel.add_theme_stylebox_override("panel", qst)
		_report_scroll_box.add_child(q_panel)

		var qm := MarginContainer.new()
		qm.add_theme_constant_override("margin_left", 16)
		qm.add_theme_constant_override("margin_right", 16)
		qm.add_theme_constant_override("margin_top", 12)
		qm.add_theme_constant_override("margin_bottom", 12)
		q_panel.add_child(qm)

		var qv := VBoxContainer.new()
		qv.add_theme_constant_override("separation", 8)
		qm.add_child(qv)

		var plbl := Label.new()
		plbl.text = i18n.t(str(q["prompt_key"]))
		plbl.add_theme_font_size_override("font_size", 16)
		plbl.modulate = Color(0.96, 0.90, 0.72)
		qv.add_child(plbl)

		var opt_btn := OptionButton.new()
		opt_btn.add_item("—", 0)
		opt_btn.set_item_metadata(0, "")
		var sel_idx := 0
		var opts: Array = q.get("options", []) as Array
		for i in range(opts.size()):
			var oid := str(opts[i]["id"])
			opt_btn.add_item(i18n.t(str(opts[i]["label_key"])), i + 1)
			opt_btn.set_item_metadata(i + 1, oid)
			if oid == saved_opt:
				sel_idx = i + 1
		opt_btn.select(sel_idx)
		opt_btn.item_selected.connect(func(_idx: int) -> void: _sync_question_to_state(qid))
		qv.add_child(opt_btn)

		var count_lbl := Label.new()
		count_lbl.text = i18n.t("report.evidence_selected", {"count": saved_ev.size()})
		count_lbl.add_theme_font_size_override("font_size", 13)
		count_lbl.modulate = Color(0.72, 0.82, 0.92)
		qv.add_child(count_lbl)

		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 4)
		qv.add_child(grid)

		var checks: Dictionary = {}
		for cid_v in discovered_ids:
			var cid := str(cid_v)
			var cdef: Dictionary = gs.case_data.get_clue(cid)
			var cb := CheckBox.new()
			cb.text = i18n.t(str(cdef.get("title_key", cid)))
			cb.button_pressed = saved_ev.has(cid)
			cb.toggled.connect(func(_pressed: bool) -> void: _sync_question_to_state(qid))
			grid.add_child(cb)
			checks[cid] = cb

		_question_widgets[qid] = {
			"option_btn": opt_btn,
			"checks": checks,
			"count_lbl": count_lbl,
		}


func _sync_question_to_state(qid: String) -> void:
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null or not _question_widgets.has(qid):
		return
	var w: Dictionary = _question_widgets[qid]
	var opt_btn: OptionButton = w["option_btn"] as OptionButton
	var opt_id := str(opt_btn.get_item_metadata(opt_btn.selected))
	var checks: Dictionary = w["checks"] as Dictionary
	var ev: Array[String] = []
	for cid in checks.keys():
		if (checks[cid] as CheckBox).button_pressed:
			ev.append(str(cid))
	if i18n != null:
		(w["count_lbl"] as Label).text = i18n.t("report.evidence_selected", {"count": ev.size()})
	gs.dispatch({"type": "set_answer", "question_id": qid, "option": opt_id, "evidence": ev})


func _on_submit_report() -> void:
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null:
		return
	for qid in _question_widgets.keys():
		_sync_question_to_state(str(qid))

	var res: Dictionary = gs.dispatch({"type": "submit_report"})
	var eval: Dictionary = res.get("result", {}) as Dictionary
	if bool(eval.get("accepted", false)):
		gs.play_ui_sound("ui_report_success")
		_report_error_box.visible = false
	else:
		gs.play_ui_sound("ui_report_error")
		_report_error_box.visible = true
		var lines: PackedStringArray = []
		if i18n != null:
			lines.append(i18n.t("report.rejected_title"))
			for hk in eval.get("hints", []):
				lines.append("• " + i18n.t(str(hk)))
		_report_error_lbl.text = "\n".join(lines)
