class_name EvidenceBoardUI
extends Control

## 2D Corkboard Evidence Board, 2D Suspect Police Dossiers, Final Report, and Field Log.
## Features draggable clue cards, real-PNG photo cards + Forensic High-Contrast Lightbox,
## draggable detective sticky notes, freeform red string (`board_links`), Auto-Arrange,
## progressive verification badges (UV/EMF/PHOTO), Bureau Field Tips, and live EN/TR i18n.

signal closed()
signal review_requested()

var _review := Button.new()
signal interrogation_requested()
signal document_requested(clue_id: String)

var _title_lbl: Label = null
const FilmArchive := preload("res://scripts/ui/film_archive.gd")
var _films := FilmArchive.new()
var _films_btn := Button.new()
var _tab_container: TabContainer = null
var _interrog_btn: Button = null
var _report_jump_btn: Button = null
var _close_btn: Button = null

# Corkboard tab widgets
var _view: Control
var _selected_id := ""
var _next_card: Button
var _delete_note: Button
var _drag_origin := Vector2.ZERO
var _panning := false
var _pan_origin := Vector2.ZERO
var _cork_canvas: Control = null
var _more := Button.new()
var _link_btn: Button = null
var _clear_links_btn: Button = null
var _undo_links_btn: Button = null
var _arrange_btn: Button = null
var _search_input: LineEdit = null
var _zoom_out_btn: Button = null
var _zoom_lbl: Label = null
var _zoom_in_btn: Button = null
var _zoom_reset_btn: Button = null
var _string_color_select: OptionButton = null
var _list_view_btn: Button = null
var _list_view_root: VBoxContainer = null
var _list_items: ItemList = null
var _list_target_opt: OptionButton = null
var _list_link_btn: Button = null
var _list_view_active: bool = false
var _locked_questions: Dictionary = {}
var _last_cleared_links: Array = []
var _note_input: LineEdit = null
var _add_note_btn: Button = null
var _empty_lbl: Label = null
var _detail_title: Label = null
const ALBUM := preload("res://scripts/ui/print_album.gd")
var _cover := TextureRect.new()
var _detail_body: RichTextLabel = null
var _open_doc_btn: Button = null
var _link_note_box: VBoxContainer = null
var _link_note_lbl: Label = null
var _link_select: OptionButton = null
var _link_note_input: LineEdit = null
var _link_note_save_btn: Button = null
var _selected_detail_clue: String = ""
var _card_nodes: Dictionary = {} # card_id -> Control
var _relation := OptionButton.new()
var _last_failure := ""
var _link_mode: bool = false
var _link_first_card: String = ""
var _dragging_card_id: String = ""
var _drag_offset: Vector2 = Vector2.ZERO

# Forensic Photo Lightbox modal
var _lightbox_root: Control = null
var _lightbox_tex: TextureRect = null
var _lightbox_shader: ShaderMaterial = null
var _lightbox_meta_lbl: Label = null
var _lightbox_enhance_btn: Button = null
var _lightbox_inspect_btn: Button = null
var _lightbox_close_btn: Button = null
var _lightbox_photo_id: String = ""
var _lightbox_enhanced: bool = false
var _lightbox_filter_mode: int = 0 # 0=Normal, 1=HighContrast, 2=Negative, 3=UVBoost

# Suspects tab widgets
var _suspects_box: VBoxContainer = null

# Final Report tab widgets
var _report_scroll_box: VBoxContainer = null
var _report_error_box: PanelContainer = null
var _report_error_lbl: RichTextLabel = null
var _rescue_review := VBoxContainer.new()
var _review_text := Label.new()
var _review_route := Button.new()
var _review_finish := Button.new()
var _submit_btn: Button = null
var _squad_note := Label.new()
var _confirm_squad := Button.new()
var _question_widgets: Dictionary = {}

# Field Log tab widgets
var _log_box: VBoxContainer = null
var _tip_btn: Button = null
var _tip_lbl: Label = null
var _replay_btn: Button = null
var _radio_log_lbl: RichTextLabel = null

# Timeline Reconstruction tab widgets
var _timeline_box: VBoxContainer = null
var _timeline_status_lbl: Label = null
var _timeline_verify_btn: Button = null
var _timeline_order: Array[Dictionary] = []
var timeline_verified: bool = false


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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


func open_board(from_field := false) -> void:
	visible = true
	if _lightbox_root != null:
		_lightbox_root.visible = false
	rebuild_all()
	var gs := get_node_or_null("/root/GameSession")
	if from_field and gs != null and gs.case_state != null and not gs.case_state.report_submitted:
		if DeductionEngine.is_ready_to_deduce(gs.case_data, gs.case_state):
			_tab_container.current_tab = 2


func close_board() -> void:
	if _films.visible:
		_films.dismiss()
	if not visible:
		return
	_cancel_drag()
	visible = false
	if _lightbox_root != null:
		_lightbox_root.visible = false
	_link_mode = false
	_link_first_card = ""
	_dragging_card_id = ""
	closed.emit()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("101514fa")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	margin.add_child(root_vbox)

	# Header bar.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header)

	_title_lbl = Label.new()
	_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.add_theme_font_override("font",preload("res://assets/fonts/LiberationMono-Bold.ttf"))
	_title_lbl.add_theme_color_override("font_color", Color("e4cca3"))
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_lbl)

	_interrog_btn = Button.new()
	_interrog_btn.custom_minimum_size = Vector2(210, 36)
	_interrog_btn.modulate = Color(1.0, 0.88, 0.56)
	_interrog_btn.pressed.connect(func() -> void:
		close_board()
		interrogation_requested.emit()
	)
	header.add_child(_interrog_btn)
	header.add_child(_films_btn)
	_films_btn.pressed.connect(_films.present)

	_report_jump_btn = Button.new()
	_report_jump_btn.name = "FinalReportJumpBtn"
	_report_jump_btn.custom_minimum_size = Vector2(180, 36)
	_report_jump_btn.pressed.connect(func() -> void:
		if _tab_container != null and _tab_container.get_tab_count() > 2:
			_tab_container.current_tab = 2
	)
	header.add_child(_report_jump_btn)
	header.add_child(_review)
	_review.pressed.connect(func() -> void: review_requested.emit())

	_close_btn = Button.new()
	_close_btn.custom_minimum_size = Vector2(130, 36)
	_close_btn.pressed.connect(close_board)
	header.add_child(_close_btn)

	# 5-Tab workspace: Corkboard | Police Dossiers | Final Report | Field Log | Timeline.
	_tab_container = TabContainer.new()
	_tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(_tab_container)
	_folder_tabs(header)

	_build_corkboard_tab()
	_build_suspects_tab()
	_build_report_tab()
	_build_field_log_tab()
	_build_timeline_tab()
	_build_photo_lightbox()
	add_child(_films)
	_films.visibility_changed.connect(func() -> void: margin.visible = not _films.visible)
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

	# Toolbar: Red String Mode | Clear | Auto-Arrange | Sticky Note creator.
	var toolbar := HFlowContainer.new()
	toolbar.add_theme_constant_override("separation", 8)
	left_col.add_child(toolbar)

	_link_btn = Button.new()
	_link_btn.custom_minimum_size = Vector2(110, 34)
	_link_btn.pressed.connect(_on_toggle_link_mode)
	toolbar.add_child(_link_btn)
	toolbar.add_child(_relation)

	_clear_links_btn = Button.new()
	_clear_links_btn.custom_minimum_size = Vector2(110, 34)
	_clear_links_btn.pressed.connect(func() -> void:
		var gs := get_node_or_null("/root/GameSession")
		if gs != null and gs.case_state != null:
			if not gs.case_state.board_links.is_empty():
				_last_cleared_links = gs.case_state.board_links.duplicate(true)
				if _undo_links_btn != null:
					_undo_links_btn.disabled = false
			gs.dispatch({"type": "clear_links"})
			_rebuild_report_form()
			_cork_canvas.queue_redraw()
	)
	toolbar.add_child(_clear_links_btn)

	_undo_links_btn = Button.new()
	_undo_links_btn.custom_minimum_size = Vector2(96, 34)
	_undo_links_btn.disabled = true
	_undo_links_btn.pressed.connect(func() -> void:
		var gs := get_node_or_null("/root/GameSession")
		if gs != null and not _last_cleared_links.is_empty():
			var res: Dictionary = gs.dispatch({"type": "restore_links", "links": _last_cleared_links})
			if bool(res.get("ok", false)):
				_last_cleared_links.clear()
				_undo_links_btn.disabled = true
				_rebuild_report_form()
				_cork_canvas.queue_redraw()
	)
	toolbar.add_child(_undo_links_btn)

	_arrange_btn = Button.new()
	_arrange_btn.custom_minimum_size = Vector2(112, 34)
	_arrange_btn.pressed.connect(func() -> void:
		var gs := get_node_or_null("/root/GameSession")
		if gs != null:
			gs.dispatch({"type": "auto_arrange_board"})
			_rebuild_corkboard_cards()
			_fit_board()
	)
	toolbar.add_child(_arrange_btn)

	_search_input = LineEdit.new()
	_search_input.custom_minimum_size = Vector2(150, 34)
	_search_input.clear_button_enabled = true
	_search_input.text_changed.connect(func(q: String) -> void: apply_search_filter(q))
	toolbar.add_child(_search_input)

	_zoom_out_btn = Button.new()
	_zoom_out_btn.text = "−"
	_zoom_out_btn.custom_minimum_size = Vector2(32, 34)
	_zoom_out_btn.pressed.connect(func() -> void: set_board_zoom(board_zoom - 0.15))
	toolbar.add_child(_zoom_out_btn)

	_zoom_lbl = Label.new()
	_zoom_lbl.text = "100%"
	_zoom_lbl.custom_minimum_size = Vector2(46, 34)
	_zoom_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_zoom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toolbar.add_child(_zoom_lbl)

	_zoom_in_btn = Button.new()
	_zoom_in_btn.text = "+"
	_zoom_in_btn.custom_minimum_size = Vector2(32, 34)
	_zoom_in_btn.pressed.connect(func() -> void: set_board_zoom(board_zoom + 0.15))
	toolbar.add_child(_zoom_in_btn)

	_zoom_reset_btn = Button.new()
	_zoom_reset_btn.custom_minimum_size = Vector2(54, 34)
	_zoom_reset_btn.pressed.connect(func() -> void: _fit_board())
	toolbar.add_child(_zoom_reset_btn)

	_string_color_select = OptionButton.new()
	_string_color_select.custom_minimum_size = Vector2(96, 34)
	_string_color_select.item_selected.connect(func(idx: int) -> void:
		var col := str(_string_color_select.get_item_metadata(idx))
		set_string_color(col)
		_cork_canvas.queue_redraw()
	)
	toolbar.add_child(_string_color_select)

	_list_view_btn = Button.new()
	_list_view_btn.custom_minimum_size = Vector2(104, 34)
	_list_view_btn.pressed.connect(func() -> void: toggle_list_view(not _list_view_active))
	toolbar.add_child(_list_view_btn)

	_note_input = LineEdit.new()
	_note_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note_input.custom_minimum_size = Vector2(140, 34)
	toolbar.add_child(_note_input)

	_add_note_btn = Button.new()
	_add_note_btn.custom_minimum_size = Vector2(124, 34)
	_add_note_btn.pressed.connect(_on_add_sticky_note)
	toolbar.add_child(_add_note_btn)
	_note_input.text_submitted.connect(func(_line: String) -> void: _on_add_sticky_note())
	_more.toggle_mode = true
	toolbar.add_child(_more)
	var secondary := HFlowContainer.new()
	secondary.add_theme_constant_override("separation",8)
	left_col.add_child(secondary)
	for control in [_search_input,_arrange_btn,_zoom_out_btn,_zoom_lbl,_zoom_in_btn,_zoom_reset_btn,_string_color_select,_list_view_btn,_clear_links_btn,_undo_links_btn]:
		control.reparent(secondary)
	_more.toggled.connect(secondary.set_visible)
	secondary.hide()

	# Corkboard surface with custom red-string drawing.
	var cork_panel := PanelContainer.new()
	cork_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cork_panel.clip_contents = true
	var cork_style := StyleBoxFlat.new()
	cork_style.bg_color = Color("3d352b")
	cork_style.border_color = Color(0.11, 0.08, 0.05, 1.0)
	cork_style.set_border_width_all(4)
	cork_panel.add_theme_stylebox_override("panel", cork_style)
	left_col.add_child(cork_panel)

	_view = Control.new()
	_view.name = "BoardViewport"
	_view.clip_contents = true
	cork_panel.add_child(_view)
	var fibre := TextureRect.new()
	fibre.texture = preload("res://assets/original/hydro_noise.png")
	fibre.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fibre.stretch_mode = TextureRect.STRETCH_TILE
	fibre.modulate = Color("dcc99e28")
	fibre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.add_child(fibre)
	fibre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.resized.connect(_fit_board.call_deferred)
	_cork_canvas = Control.new()
	_cork_canvas.name = "BoardWorld"
	_cork_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cork_canvas.draw.connect(_on_cork_draw)
	_view.add_child(_cork_canvas)

	_list_view_root = VBoxContainer.new()
	_list_view_root.name = "AccessibleListView"
	_list_view_root.visible = false
	_list_view_root.add_theme_constant_override("separation", 8)
	cork_panel.add_child(_list_view_root)

	_list_items = ItemList.new()
	_list_items.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_items.item_selected.connect(func(idx: int) -> void:
		var cid := str(_list_items.get_item_metadata(idx))
		if not cid.is_empty():
			_show_card_detail(cid)
	)
	_list_view_root.add_child(_list_items)

	var list_link_row := HBoxContainer.new()
	list_link_row.add_theme_constant_override("separation", 8)
	_list_view_root.add_child(list_link_row)

	_list_target_opt = OptionButton.new()
	_list_target_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_link_row.add_child(_list_target_opt)

	_list_link_btn = Button.new()
	_list_link_btn.custom_minimum_size = Vector2(150, 34)
	_list_link_btn.pressed.connect(_on_list_toggle_link)
	list_link_row.add_child(_list_link_btn)

	_empty_lbl = Label.new()
	_empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty_lbl.add_theme_font_size_override("font_size", 16)
	_empty_lbl.modulate = Color(0.94, 0.88, 0.74, 0.92)
	_view.add_child(_empty_lbl)
	_empty_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_empty_lbl.offset_left = 48
	_empty_lbl.offset_right = -48

	# Right dossier detail inspector pane.
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size.x = 300
	right_panel.size_flags_stretch_ratio = 1.0
	var r_style := StyleBoxFlat.new()
	r_style.bg_color = Color("232622")
	r_style.border_color = Color("82694a")
	r_style.border_width_top = 2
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
	_cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cover.custom_minimum_size.y = 134
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rv.add_child(_cover)
	_detail_title.add_theme_font_override("font",preload("res://assets/fonts/LiberationMono-Bold.ttf"))
	_detail_title.add_theme_color_override("font_color",Color("e8d2ab"))
	_detail_body = RichTextLabel.new()
	_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_body.add_theme_font_size_override("normal_font_size", 17)
	_detail_body.add_theme_color_override("default_color",Color("e3d7bd"))
	_detail_body.add_theme_constant_override("line_separation",5)
	rv.add_child(_detail_body)

	_open_doc_btn = Button.new()
	_open_doc_btn.custom_minimum_size = Vector2(0, 36)
	_open_doc_btn.visible = false
	_open_doc_btn.modulate = Color(0.96, 0.84, 0.56)
	_open_doc_btn.pressed.connect(func() -> void:
		if not _selected_detail_clue.is_empty():
			document_requested.emit(_selected_detail_clue)
	)
	rv.add_child(_open_doc_btn)

	_delete_note = Button.new()
	_delete_note.hide()
	_delete_note.pressed.connect(func() -> void:
		if _selected_id.begins_with("note:"):
			get_node("/root/GameSession").dispatch({"type":"delete_note", "note_id":_selected_id.trim_prefix("note:")})
			_rebuild_corkboard_cards()
	)
	rv.add_child(_delete_note)
	_link_note_box = VBoxContainer.new()
	_link_note_box.name = "LinkNoteEditor"
	_link_note_box.visible = false
	_link_note_box.add_theme_constant_override("separation", 6)
	rv.add_child(_link_note_box)
	_link_note_box.add_child(HSeparator.new())
	_link_note_lbl = Label.new()
	_link_note_lbl.add_theme_font_size_override("font_size", 13)
	_link_note_lbl.modulate = Color(0.92, 0.78, 0.46)
	_link_note_box.add_child(_link_note_lbl)
	_link_select = OptionButton.new()
	_link_select.fit_to_longest_item = false
	_link_select.item_selected.connect(_on_link_select_changed)
	_link_note_box.add_child(_link_select)
	_link_note_input = LineEdit.new()
	_link_note_input.max_length = 240
	_link_note_input.text_submitted.connect(func(_t: String) -> void: _save_selected_link_note())
	_link_note_box.add_child(_link_note_input)
	_link_note_save_btn = Button.new()
	_link_note_save_btn.custom_minimum_size = Vector2(0, 32)
	_link_note_save_btn.pressed.connect(_save_selected_link_note)
	_link_note_box.add_child(_link_note_save_btn)

	_next_card = Button.new()
	_next_card.pressed.connect(_focus_next_card)
	rv.add_child(_next_card)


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


var _sheet_no := 0
var _sheet_index := HBoxContainer.new()
var _sheets: Array[Control] = []
var _sheet_scroll := ScrollContainer.new()


func _show_sheet(index: int, animate := true) -> void:
	_sheet_no = clampi(index,0,maxi(0,_sheets.size()-1))
	for i in _sheets.size():
		_sheets[i].visible = i == _sheet_no
		_sheet_index.get_child(i).set_pressed_no_signal(i == _sheet_no)
	_sheet_scroll.scroll_vertical = 0
	if animate and not _sheets.is_empty():
		var page := _sheets[_sheet_no]
		page.modulate.a = .42
		page.create_tween().tween_property(page,"modulate:a",1.,.16)


func _sheet_tab(id: String, number: int, complete: bool) -> void:
	var button := Button.new()
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(98,36)
	button.add_theme_font_override("font",preload("res://assets/fonts/LiberationMono-Bold.ttf"))
	button.pressed.connect(_show_sheet.bind(number))
	_sheet_index.add_child(button)
	_update_tab(button,number,complete)
	_question_widgets[id]["tab"] = button


func _update_tab(button: Button, index: int, complete: bool) -> void:
	button.text = "%02d    %s" % [index+1,"■" if complete else "□"]


func _build_report_tab() -> void:
	var outer := VBoxContainer.new()
	outer.name = "ReportTab"
	outer.add_theme_constant_override("separation", 12)
	_tab_container.add_child(outer)

	_sheet_index.add_theme_constant_override("separation",6)
	outer.add_child(_sheet_index)
	var scroll := _sheet_scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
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

	_rescue_review.hide()
	_review_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_review_text.modulate = Color("e4c28c")
	_rescue_review.add_child(_review_text)
	for button in [_review_route,_review_finish]:
		button.custom_minimum_size.y = 42
		_rescue_review.add_child(button)
	_review_route.pressed.connect(_return_to_search)
	_review_finish.pressed.connect(_on_submit_report.bind(true))
	outer.add_child(_rescue_review)
	_submit_btn = Button.new()
	_submit_btn.name = "SubmitReportBtn"
	_submit_btn.custom_minimum_size = Vector2(0, 44)
	_submit_btn.pressed.connect(_on_submit_report)
	_squad_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_squad_note.modulate = Color("e4c28c")
	_squad_note.hide()
	outer.add_child(_squad_note)
	outer.add_child(_submit_btn)
	_confirm_squad.custom_minimum_size.y = 44
	_confirm_squad.hide()
	_confirm_squad.pressed.connect(_on_submit_report.bind(false,true))
	outer.add_child(_confirm_squad)
	get_node("/root/CoopNet").review_changed.connect(_refresh_squad_report)


func _build_field_log_tab() -> void:
	var outer := VBoxContainer.new()
	outer.name = "FieldLogTab"
	outer.add_theme_constant_override("separation", 12)
	_tab_container.add_child(outer)

	var m := MarginContainer.new()
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 16)
	m.add_theme_constant_override("margin_bottom", 16)
	outer.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)

	# Bureau Field Tip helper row.
	var tip_row := HBoxContainer.new()
	tip_row.add_theme_constant_override("separation", 12)
	v.add_child(tip_row)

	_tip_btn = Button.new()
	_tip_btn.custom_minimum_size = Vector2(240, 38)
	_tip_btn.pressed.connect(_on_request_field_tip)
	tip_row.add_child(_tip_btn)

	_replay_btn = Button.new()
	_replay_btn.custom_minimum_size = Vector2(240, 38)
	_replay_btn.pressed.connect(_on_replay_radio_transcript)
	tip_row.add_child(_replay_btn)

	_tip_lbl = Label.new()
	_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_lbl.modulate = Color(0.95, 0.88, 0.62)
	v.add_child(_tip_lbl)

	_radio_log_lbl = RichTextLabel.new()
	_radio_log_lbl.fit_content = true
	_radio_log_lbl.visible = false
	_radio_log_lbl.add_theme_font_size_override("normal_font_size", 14)
	v.add_child(_radio_log_lbl)

	v.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)

	_log_box = VBoxContainer.new()
	_log_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_log_box)


func _build_photo_lightbox() -> void:
	_lightbox_root = ColorRect.new()
	_lightbox_root.name = "PhotoLightbox"
	_lightbox_root.color = Color(0.01, 0.015, 0.025, 0.95)
	_lightbox_root.visible = false
	add_child(_lightbox_root)
	_lightbox_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	_lightbox_root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 520)
	center.add_child(panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 20)
	m.add_theme_constant_override("margin_right", 20)
	m.add_theme_constant_override("margin_top", 18)
	m.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	_lightbox_meta_lbl = Label.new()
	_lightbox_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lightbox_meta_lbl.add_theme_font_size_override("font_size", 16)
	v.add_child(_lightbox_meta_lbl)

	_lightbox_tex = TextureRect.new()
	_lightbox_tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lightbox_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lightbox_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var sh := load("res://shaders/photo_enhance.gdshader") as Shader
	_lightbox_shader = ShaderMaterial.new()
	_lightbox_shader.shader = sh
	_apply_lightbox_filter()
	_lightbox_tex.material = _lightbox_shader
	_lightbox_tex.mouse_filter = Control.MOUSE_FILTER_STOP
	_lightbox_tex.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_lightbox_tex.gui_input.connect(_magnify)
	_lightbox_tex.mouse_exited.connect(func(): _lightbox_shader.set_shader_parameter("zoom",1.))
	v.add_child(_lightbox_tex)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)

	_lightbox_enhance_btn = Button.new()
	_lightbox_enhance_btn.custom_minimum_size = Vector2(280, 38)
	_lightbox_enhance_btn.pressed.connect(func() -> void:
		_lightbox_filter_mode = (_lightbox_filter_mode + 1) % 4
		_lightbox_enhanced = _lightbox_filter_mode > 0
		_apply_lightbox_filter()
		_refresh_static_labels()
	)
	row.add_child(_lightbox_enhance_btn)

	_lightbox_inspect_btn = Button.new()
	_lightbox_inspect_btn.custom_minimum_size = Vector2(210, 38)
	_lightbox_inspect_btn.pressed.connect(func() -> void:
		var gs := get_node_or_null("/root/GameSession")
		if gs != null and not _lightbox_photo_id.is_empty():
			var res: Dictionary = gs.dispatch({"type": "inspect_photo", "photo_id": _lightbox_photo_id})
			if bool(res.get("ok", false)):
				gs.play_ui_sound("ui_pin_card")
				_refresh_static_labels()
	)
	row.add_child(_lightbox_inspect_btn)

	_lightbox_close_btn = Button.new()
	_lightbox_close_btn.custom_minimum_size = Vector2(160, 38)
	_lightbox_close_btn.pressed.connect(func() -> void: _lightbox_root.visible = false)
	row.add_child(_lightbox_close_btn)


func _magnify(event: InputEvent) -> void:
	if not event is InputEventMouse or not _lightbox_tex.texture:
		return
	var mouse := event as InputEventMouse
	if not (mouse.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_lightbox_shader.set_shader_parameter("zoom",1.)
		return
	var area := _lightbox_tex.size
	var image := _lightbox_tex.texture.get_size()
	var ratio := area/image
	var fitted := image*minf(ratio.x,ratio.y)
	var uv := (mouse.position-(area-fitted)*.5)/fitted
	_lightbox_shader.set_shader_parameter("focus",uv.clamp(Vector2.ZERO,Vector2.ONE))
	_lightbox_shader.set_shader_parameter("zoom",3.)


func _apply_lightbox_filter() -> void:
	_lightbox_shader.set_shader_parameter("process_mode",_lightbox_filter_mode)
	_lightbox_shader.set_shader_parameter("zoom",1.)


func _build_timeline_tab() -> void:
	var tab := MarginContainer.new()
	tab.name = "TimelineTab"
	tab.add_theme_constant_override("margin_left", 24)
	tab.add_theme_constant_override("margin_right", 24)
	tab.add_theme_constant_override("margin_top", 18)
	tab.add_theme_constant_override("margin_bottom", 18)
	_tab_container.add_child(tab)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	tab.add_child(v)

	var intro := Label.new()
	intro.name = "TimelineIntro"
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 15)
	intro.modulate = Color(0.84, 0.89, 0.96)
	v.add_child(intro)

	_timeline_box = VBoxContainer.new()
	_timeline_box.add_theme_constant_override("separation", 8)
	v.add_child(_timeline_box)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 14)
	v.add_child(footer)

	_timeline_verify_btn = Button.new()
	_timeline_verify_btn.custom_minimum_size = Vector2(240, 40)
	_timeline_verify_btn.pressed.connect(validate_timeline)
	footer.add_child(_timeline_verify_btn)

	_timeline_status_lbl = Label.new()
	_timeline_status_lbl.add_theme_font_size_override("font_size", 15)
	footer.add_child(_timeline_status_lbl)

	_init_timeline_data()


func _init_timeline_data() -> void:
	_timeline_order.clear()
	var gs := get_node("/root/GameSession")
	if gs.case_data == null or gs.case_state == null:
		return
	var events: Array = gs.case_data.chronology
	timeline_verified = gs.case_state.timeline_verified
	if not gs.case_state.timeline_ids.is_empty():
		for id in gs.case_state.timeline_ids:
			for event in events:
				if event.id == id:
					_timeline_order.append(event)
	elif events.size() == 4:
		for index in [2, 0, 3, 1]:
			_timeline_order.append(events[index])


func _submit_order(verify: bool) -> Dictionary:
	var ids := _timeline_order.map(func(event: Dictionary) -> String: return event.id)
	return get_node("/root/GameSession").dispatch({"type":"order_timeline","ids":ids,"verify":verify})


func move_timeline_item(index: int, delta_i: int) -> void:
	var nxt := index + delta_i
	if index < 0 or index >= _timeline_order.size() or nxt < 0 or nxt >= _timeline_order.size():
		return
	var tmp: Dictionary = _timeline_order[index]
	_timeline_order[index] = _timeline_order[nxt]
	_timeline_order[nxt] = tmp
	if not _submit_order(false).ok:
		_init_timeline_data()
	else:
		timeline_verified = false
	_timeline_status_lbl.text = ""
	_rebuild_timeline()


func validate_timeline() -> bool:
	var i18n := get_node_or_null("/root/I18n")
	var result := _submit_order(true)
	var ok := bool(result.get("verified", false))
	timeline_verified = ok
	if _timeline_status_lbl != null:
		if ok:
			_timeline_status_lbl.modulate = Color(0.42, 0.94, 0.56)
			_timeline_status_lbl.text = str(i18n.t("timeline.verified")) if i18n != null else "Timeline verified!"
		else:
			_timeline_status_lbl.modulate = Color(0.96, 0.45, 0.42)
			_timeline_status_lbl.text = str(i18n.t("timeline.wrong")) if i18n != null else "Chronological mismatch — re-check dates."
	_rebuild_timeline()
	return ok


func _rebuild_timeline() -> void:
	if _timeline_box == null:
		return
	for ch in _timeline_box.get_children():
		ch.queue_free()
	var i18n := get_node_or_null("/root/I18n")
	if _timeline_order.is_empty():
		_init_timeline_data()
	var state: CaseState = get_node("/root/GameSession").case_state
	var complete := state != null and not _timeline_order.is_empty()
	for entry in _timeline_order:
		complete = complete and state.is_clue_discovered(entry.clue_id)
	_timeline_verify_btn.disabled = not complete
	if not complete:
		_timeline_status_lbl.text = i18n.t("timeline.missing")
	elif timeline_verified:
		_timeline_status_lbl.text = i18n.t("timeline.verified")
	elif _timeline_status_lbl.text != i18n.t("timeline.wrong"):
		_timeline_status_lbl.text = ""
	for i in range(_timeline_order.size()):
		var ev: Dictionary = _timeline_order[i]
		var card := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.10, 0.14, 0.12, 0.95) if timeline_verified else Color(0.10, 0.12, 0.16, 0.95)
		st.border_color = Color(0.38, 0.85, 0.50, 0.9) if timeline_verified else Color(0.45, 0.36, 0.24, 0.8)
		st.set_border_width_all(2)
		st.set_corner_radius_all(4)
		st.set_content_margin_all(10)
		card.add_theme_stylebox_override("panel", st)

		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		card.add_child(h)

		var num := Label.new()
		num.text = "#%d" % (i + 1)
		num.add_theme_font_size_override("font_size", 18)
		num.modulate = Color(0.96, 0.78, 0.36)
		h.add_child(num)

		var txt := Label.new()
		var dstr := str(i18n.t(str(ev.get("date_key", "")))) if i18n != null else ""
		var lstr := str(i18n.t(str(ev.get("label_key", "")))) if i18n != null else ""
		txt.text = "%s  —  %s" % [dstr, lstr] if state != null and state.is_clue_discovered(ev.clue_id) else "— — —"
		txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.add_theme_font_size_override("font_size", 15)
		h.add_child(txt)

		var up := Button.new()
		up.text = "▲"
		up.disabled = not complete or i == 0
		var idx_u := i
		up.pressed.connect(func() -> void: move_timeline_item(idx_u, -1))
		h.add_child(up)

		var dn := Button.new()
		dn.text = "▼"
		dn.disabled = not complete or i == _timeline_order.size() - 1
		var idx_d := i
		dn.pressed.connect(func() -> void: move_timeline_item(idx_d, 1))
		h.add_child(dn)

		_timeline_box.add_child(card)


func _refresh_static_labels() -> void:
	_films.sync(_films_btn)
	var i18n := get_node_or_null("/root/I18n")
	var gs := get_node_or_null("/root/GameSession")
	if i18n == null:
		return
	var case_title: String = str(i18n.t(gs.case_data.title_key)) if (gs != null and gs.case_data != null and not gs.case_data.title_key.is_empty()) else str(i18n.t("board.title"))
	_title_lbl.tooltip_text = case_title
	_title_lbl.text = case_title.to_upper()
	if _interrog_btn != null:
		_interrog_btn.visible = gs != null and gs.case_data != null and not gs.case_data.interviews.is_empty()
		_interrog_btn.text = str(i18n.t("interrog.open_btn"))
	var ready_for_report := false
	var found_count := 0
	var total_clues := 10
	if gs != null and gs.case_data != null and gs.case_state != null:
		found_count = gs.case_state.get_discovered_clue_count()
		total_clues = gs.case_data.clues.size()
		ready_for_report = not gs.case_state.report_submitted and DeductionEngine.is_ready_to_deduce(gs.case_data, gs.case_state)
	if _report_jump_btn != null:
		_report_jump_btn.text = i18n.t("board.report_jump_ready" if ready_for_report else "board.report_jump")
		_report_jump_btn.modulate = Color.WHITE if ready_for_report else Color("dfd4bc")
	_review.visible = gs!=null and gs.active_case_id=="case_01_4b" and gs.case_state!=null and gs.case_state.report_submitted
	_review.text = i18n.t("file.reopen")
	_close_btn.text = i18n.t("board.close", {"board": InputRemapper.get_action_key_label("evidence_board").to_upper()})
	_tab_container.set_tab_title(0, i18n.t("board.tab_board"))
	_tab_container.set_tab_title(1, i18n.t("board.tab_suspects"))
	_tab_container.set_tab_title(2, ("★ " + i18n.t("board.tab_report")) if ready_for_report else i18n.t("board.tab_report"))
	_tab_container.set_tab_title(3, i18n.t("board.tab_log"))
	if _tab_container.get_tab_count() >= 5:
		_tab_container.set_tab_hidden(4, gs == null or gs.case_data == null or gs.case_data.chronology.is_empty())
		_tab_container.set_tab_title(4, i18n.t("board.tab_timeline"))
	if _timeline_verify_btn != null:
		_timeline_verify_btn.text = i18n.t("timeline.verify_btn")
	_relation.visible = gs != null and gs.case_data != null and gs.case_data.rules_version == 2
	if _relation.visible:
		_fill_relations(_relation, str(_relation.get_selected_metadata()) if _relation.item_count > 0 else "", true)
	_more.text = i18n.t("board.tools")
	_link_btn.text = i18n.t("board.link_mode_on" if _link_mode else "board.link_mode")
	_clear_links_btn.text = i18n.t("board.clear_links")
	if _undo_links_btn != null:
		_undo_links_btn.text = i18n.t("board.undo_links")
		_undo_links_btn.disabled = _last_cleared_links.is_empty()
	_arrange_btn.text = i18n.t("board.auto_arrange")
	if _search_input != null:
		_search_input.placeholder_text = i18n.t("board.search_placeholder")
	if _zoom_reset_btn != null:
		_zoom_reset_btn.text = i18n.t("board.zoom_reset")
	if _string_color_select != null:
		_string_color_select.clear()
		var colors := [["red", "board.string_red"], ["blue", "board.string_blue"], ["yellow", "board.string_yellow"]]
		for idx in range(colors.size()):
			_string_color_select.add_item(i18n.t(colors[idx][1]))
			_string_color_select.set_item_metadata(idx, colors[idx][0])
			if colors[idx][0] == active_string_color:
				_string_color_select.select(idx)
	if _list_view_btn != null:
		_list_view_btn.text = i18n.t("board.cork_view" if _list_view_active else "board.list_view")
	if _list_link_btn != null:
		_list_link_btn.text = i18n.t("board.list_link_btn")
	_note_input.placeholder_text = i18n.t("board.note_placeholder")
	_delete_note.text = i18n.t("board.delete_note")
	if _link_note_lbl != null:
		_link_note_lbl.text = i18n.t("board.link_note_label")
	if _link_note_input != null:
		_link_note_input.placeholder_text = i18n.t("board.link_note_placeholder")
	if _link_note_save_btn != null:
		_link_note_save_btn.text = i18n.t("board.link_note_save")
	_next_card.text = i18n.t("board.next_card")
	_add_note_btn.text = i18n.t("board.add_note")
	_empty_lbl.text = i18n.t("board.empty_guide", {"found": found_count, "total": total_clues})
	_refresh_squad_report()
	_tip_btn.text = i18n.t("board.field_tip_btn")
	_replay_btn.text = i18n.t("board.replay_radio")
	var fkeys := ["board.photo_enhance", "board.photo_enhance_on", "board.photo_filter_neg", "board.photo_filter_uv"]
	_lightbox_enhance_btn.text = i18n.t(fkeys[_lightbox_filter_mode % fkeys.size()])
	if _lightbox_inspect_btn != null:
		var is_inspected: bool = gs != null and gs.case_state != null and not _lightbox_photo_id.is_empty() and gs.case_state.inspected_photos.has(_lightbox_photo_id)
		_lightbox_inspect_btn.text = i18n.t("board.photo_inspected" if is_inspected else "board.photo_inspect_btn")
		_lightbox_inspect_btn.disabled = is_inspected
	_lightbox_close_btn.text = i18n.t("menu.back")


func rebuild_all() -> void:
	_refresh_static_labels()
	_rebuild_corkboard_cards()
	_rebuild_suspects()
	_rebuild_report_form()
	_rebuild_field_log()
	_rebuild_timeline()


func _rebuild_corkboard_cards() -> void:
	var gs := get_node("/root/GameSession")
	var i18n := get_node("/root/I18n")
	var state: CaseState = gs.case_state
	if state == null:
		return
	var entries := {}
	for id in state.discovered_clues:
		entries[id] = gs.case_data.get_clue(id)
	for photo in state.photos:
		entries["photo:%s" % photo.id] = photo
	for note in state.board_notes:
		entries["note:%s" % note.id] = note
	for id in _card_nodes.keys():
		if not entries.has(id):
			_remove_card(id)
			if id == _link_first_card:
				_link_first_card = ""
			if id == _selected_id:
				_select_none()
	for id: String in entries:
		var data: Dictionary = entries[id]
		var badges := state.get_clue_badges(id)
		var stamp := hash([i18n.get_locale(), data, badges])
		var card: Control = _card_nodes.get(id)
		if card != null and card.get_meta("stamp") != stamp:
			_remove_card(id)
			card = null
		if card == null:
			if id.begins_with("photo:"):
				card = _create_photo_card(id, data, i18n)
			elif id.begins_with("note:"):
				card = _create_note_card(id, data)
			else:
				card = _create_clue_card(id, data, badges, i18n)
			card.set_meta("stamp", stamp)
			_cork_canvas.add_child(card)
			_card_nodes[id] = card
		var pos: Dictionary = state.board_cards.get(id, {})
		if id != _dragging_card_id:
			card.position = Vector2(pos.get("x", 20), pos.get("y", 20))
	_next_card.disabled = entries.is_empty()
	_empty_lbl.visible = entries.is_empty()
	if entries.has(_selected_id):
		_show_card_detail(_selected_id, entries[_selected_id])
	_measure_world()
	if _selected_id.is_empty():
		_detail_title.text = i18n.t("leaf."+state.case_id) if state.case_id in ObjectiveRules.CASES else i18n.t("board.controls_title")
		_cover.texture = ALBUM.ART.texture(state.case_id)
		_cover.visible = _cover.texture != null and get_viewport_rect().size.y >= 650
		_detail_body.text = i18n.t("board.controls")
		if state.case_id in ObjectiveRules.CASES and state.case_id != "case_00_tutorial" and not state.report_submitted:
			_detail_body.text = i18n.t(FieldNotebookOverlay.question_key(state))+"\n\n"+_detail_body.text
	_cork_canvas.queue_redraw()


func _remove_card(id: String) -> void:
	var card: Control = _card_nodes[id]
	_card_nodes.erase(id)
	_cork_canvas.remove_child(card)
	card.queue_free()
	if id == _dragging_card_id:
		_dragging_card_id = ""


func _select_none() -> void:
	if _card_nodes.has(_selected_id):
		_card_nodes[_selected_id].self_modulate = Color.WHITE
	_delete_note.hide()
	_selected_id = ""
	_selected_detail_clue = ""
	_detail_body.text = ""
	_detail_title.text = ""
	_open_doc_btn.hide()


func _paper_finish(card: PanelContainer, style: StyleBoxFlat, note: bool, method := "") -> void:
	var ink := Color("824235")
	if method=="play_audio":
		style.bg_color = Color("c6d4c8")
		ink = Color("294e47")
	elif method.begins_with("uv") or method.contains("photo"):
		style.bg_color = Color("d3d9e1")
		ink = Color("384766")
	elif method in ["read","drawer_read"]:
		style.bg_color = Color("e2ceaa")
		ink = Color("714427")
	style.set_border_width_all(0)
	style.set_corner_radius_all(1)
	style.shadow_size = 5
	style.shadow_offset = Vector2(2,4)
	style.shadow_color = Color("100d0a8f")
	card.draw.connect(func() -> void:
		var width := card.size.x
		if note:
			for y in range(35,int(card.size.y),18):
				card.draw_line(Vector2(5,y),Vector2(width-5,y),Color("3f686746"),1.)
			card.draw_line(Vector2(14,0),Vector2(14,card.size.y),Color("ab46385a"),1.)
			card.draw_rect(Rect2(width*.5-27,-6,54,15),Color("ddcd99ca"))
		else:
			card.draw_rect(Rect2(0,0,width,4),ink)
			var mark := Vector2(width-54,8)
			if method=="play_audio":
				card.draw_rect(Rect2(mark,Vector2(24,15)),ink,false,1.6)
				for x in [6,18]:
					card.draw_circle(mark+Vector2(x,6),3.,ink,false,1.25,true)
				card.draw_line(mark+Vector2(6,12),mark+Vector2(18,12),ink,1.4)
			elif method.begins_with("uv") or method.contains("photo"):
				card.draw_rect(Rect2(mark+Vector2(0,3),Vector2(23,12)),ink,false,1.6)
				card.draw_rect(Rect2(mark+Vector2(7,0),Vector2(9,3)),ink)
				card.draw_circle(mark+Vector2(11,9),4.,ink,false,1.4,true)
			elif method in ["read","drawer_read"]:
				card.draw_rect(Rect2(mark,Vector2(18,15)),ink,false,1.4)
				for y in [4,7,10]:
					card.draw_line(mark+Vector2(3,y),mark+Vector2(14,y),ink,1.)
			card.draw_line(Vector2(9,27),Vector2(width-9,27),Color("91534380"))
			var pin := Vector2(width-17,12)
			card.draw_circle(pin+Vector2(1,2),5.,Color("2b180c71"))
			card.draw_circle(pin,5.,Color("963a2a"))
			card.draw_circle(pin-Vector2(1,1),2.,Color("db8466"))
	)


func _create_clue_card(cid: String, cdef: Dictionary, badges: Array, i18n: Node) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Card_%s" % cid
	card.custom_minimum_size = Vector2(205, 154)
	card.size = Vector2(205, 154)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.92, 0.89, 0.80, 1.0)
	style.border_color = Color(0.32, 0.24, 0.16, 1.0)
	style.set_border_width_all(2)
	_paper_finish(card,style,false,str(cdef.get("method","")))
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
	t.add_theme_font_size_override("font_size", 15)
	t.modulate = Color(0.10, 0.08, 0.06)
	t.size.x = 185
	t.max_lines_visible = 2
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ref := Label.new()
	var gs := get_node("/root/GameSession")
	ref.text = "CS   /   %03d" % (gs.case_state.discovered_clues.keys().find(cid)+1)
	ref.add_theme_font_override("font",preload("res://assets/fonts/LiberationMono-Bold.ttf"))
	ref.add_theme_font_size_override("font_size",12)
	ref.add_theme_color_override("font_color",Color("843d2e"))
	ref.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ref)
	t.add_theme_font_override("font",preload("res://assets/fonts/LiberationSans-Bold.ttf"))
	v.add_child(t)

	var s := Label.new()
	s.text = i18n.t(str(cdef.get("summary_key", "")))
	s.add_theme_font_size_override("font_size", 13)
	s.modulate = Color(0.24, 0.22, 0.20)
	s.size.x = 185
	s.max_lines_visible = 3
	s.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(s)
	var place: Dictionary = gs.case_data.get_room(str(cdef.get("room","")))
	if badges.is_empty() and not place.is_empty():
		var source := Label.new()
		source.text = i18n.t(place.name_key)
		source.size_flags_vertical = Control.SIZE_EXPAND_FILL
		source.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		source.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		source.add_theme_font_override("font",preload("res://assets/fonts/LiberationMono-Regular.ttf"))
		source.add_theme_font_size_override("font_size",12)
		source.add_theme_color_override("font_color",Color("514638"))
		source.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(source)
	if not badges.is_empty():
		var badge_parts: PackedStringArray = []
		for b in badges:
			var bkey := "board.badge_%s" % str(b).to_lower()
			var label_txt: String = i18n.t(bkey) if i18n.has_key(bkey) else str(b).to_upper()
			badge_parts.append("[%s]" % label_txt)
		var bl := Label.new()
		bl.text = " ".join(badge_parts)
		bl.add_theme_font_size_override("font_size", 11)
		bl.modulate = Color("674333")
		bl.size.x = 185
		bl.max_lines_visible = 2
		bl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(bl)

	card.gui_input.connect(_on_card_gui_input.bind(cid, card, {}))
	return card


func _create_photo_card(card_id: String, photo_rec: Dictionary, i18n: Node) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Card_%s" % card_id.replace(":", "_")
	card.custom_minimum_size = Vector2(180, 152)
	card.size = Vector2(180, 152)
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
	v.add_theme_constant_override("separation", 3)
	m.add_child(v)

	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(164, 92)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var abs_p := ProjectSettings.globalize_path(str(photo_rec.get("path", "")))
	if FileAccess.file_exists(abs_p):
		var img := Image.new()
		var thumb := abs_p.get_basename() + ".thumb.png"
		if (FileAccess.file_exists(thumb) and img.load(thumb) == OK) or img.load(abs_p) == OK:
			if img.get_width() > 192:
				img.resize(192, 108, Image.INTERPOLATE_BILINEAR)
			tr.texture = ImageTexture.create_from_image(img)
	v.add_child(tr)

	var cap := Label.new()
	var cap_key := str(photo_rec.get("caption_key", ""))
	cap.text = i18n.t(cap_key) if (not cap_key.is_empty() and i18n.has_key(cap_key)) else str(photo_rec.get("label", photo_rec.get("id", "")))
	if tr.texture == null:
		cap.text = i18n.t("board.photo_missing")
	cap.add_theme_font_size_override("font_size", 11)
	cap.modulate = Color(0.12, 0.12, 0.12)
	cap.size.x = 164
	cap.max_lines_visible = 2
	cap.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(cap)

	if get_node("/root/GameSession").settings.get("guided_play",false) and bool(photo_rec.get("has_silhouette", false)):
		var sil := Label.new()
		sil.text = i18n.t("board.photo_silhouette")
		sil.add_theme_font_size_override("font_size", 10)
		sil.modulate = Color(0.75, 0.10, 0.12)
		sil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(sil)

	card.gui_input.connect(_on_card_gui_input.bind(card_id, card, photo_rec))
	return card


func _create_note_card(card_id: String, note_rec: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Card_%s" % card_id.replace(":", "_")
	card.custom_minimum_size = Vector2(175, 92)
	card.size = Vector2(175, 92)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("dfd2ac")
	_paper_finish(card,style,true)
	card.add_theme_stylebox_override("panel", style)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 8)
	m.add_theme_constant_override("margin_right", 8)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(m)

	var code := card_id.trim_prefix("note:print_")
	if ALBUM.PRINTS.has(code):
		m.add_child(ALBUM.ART.print_for(ALBUM.PRINTS[code],Vector2(150,100)))
		card.gui_input.connect(_on_card_gui_input.bind(card_id,card,{}))
		return card
	var lbl := Label.new()
	m.add_theme_constant_override("margin_left",20)
	m.add_theme_constant_override("margin_top",15)
	lbl.text = str(note_rec.get("text", ""))
	lbl.add_theme_font_override("font",preload("res://assets/fonts/LiberationMono-Regular.ttf"))
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.modulate = Color(0.12, 0.10, 0.04)
	lbl.size.x = 155
	lbl.max_lines_visible = 7
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(lbl)

	card.gui_input.connect(_on_card_gui_input.bind(card_id, card, {}))
	return card


func open_photo_lightbox(photo_rec: Dictionary) -> void:
	if _lightbox_root == null or photo_rec.is_empty():
		return
	_lightbox_photo_id = str(photo_rec.get("id", ""))
	var i18n := get_node_or_null("/root/I18n")
	var gs := get_node_or_null("/root/GameSession")
	_lightbox_tex.texture = null
	var abs_p := ProjectSettings.globalize_path(str(photo_rec.get("path", "")))
	if FileAccess.file_exists(abs_p):
		var img := Image.new()
		if img.load(abs_p) == OK:
			_lightbox_tex.texture = ImageTexture.create_from_image(img)
	var cid := str(photo_rec.get("clue_id", ""))
	var room_txt := "-"
	if gs != null and gs.case_data != null and not cid.is_empty():
		var cdef: Dictionary = gs.case_data.get_clue(cid)
		var rdef: Dictionary = gs.case_data.get_room(str(cdef.get("room", "")))
		if i18n != null and rdef.has("name_key"):
			room_txt = i18n.t(str(rdef["name_key"]))
	var anom_txt := ""
	if i18n != null:
		anom_txt = i18n.t("board.yes" if bool(photo_rec.get("has_silhouette", false)) else "board.no")
		_lightbox_meta_lbl.text = i18n.t("board.photo_meta" if gs.settings.get("guided_play",false) else "plate.info", {
			"id": str(photo_rec.get("label", photo_rec.get("id", ""))),
			"room": room_txt,
			"anomaly": anom_txt,
		})
		if _lightbox_tex.texture == null:
			_lightbox_meta_lbl.text = i18n.t("board.photo_missing")
	_lightbox_enhanced = false
	_lightbox_filter_mode = 0
	_apply_lightbox_filter()
	_refresh_static_labels()
	_lightbox_root.visible = true


func _on_add_sticky_note() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs == null:
		return
	var txt := _note_input.text.strip_edges()
	if txt.is_empty():
		_note_input.grab_focus()
		return
	var result: Dictionary = gs.dispatch({"type": "add_note", "text": txt})
	if not result.get("ok", false):
		return
	gs.play_ui_sound("ui_pin_card")
	_note_input.text = ""
	_rebuild_corkboard_cards()
	_focus_card(result.card_id)


func _on_card_gui_input(event: InputEvent, card_id: String, card: Control, photo_rec: Dictionary) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.double_click and not photo_rec.is_empty():
				open_photo_lightbox(photo_rec)
				return
			if mb.pressed:
				_show_card_detail(card_id, photo_rec)
				if _link_mode:
					_handle_link_click(card_id)
				else:
					_dragging_card_id = card_id
					_drag_offset = card.get_transform() * mb.position - card.position
					_drag_origin = card.position
					card.move_to_front()
			else:
				if _dragging_card_id == card_id:
					_dragging_card_id = ""
					var gs := get_node_or_null("/root/GameSession")
					if gs != null:
						gs.dispatch({"type": "pin_card", "card_id": card_id, "x": card.position.x, "y": card.position.y})
						gs.play_ui_sound("ui_pin_card")
						_measure_world()
	elif event is InputEventMouseMotion and _dragging_card_id == card_id:
		var next_pos: Vector2 = card.get_transform() * event.position - _drag_offset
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
		var key := str(_relation.get_selected_metadata()) if _relation.visible else ""
		gs.dispatch({"type":"toggle_link", "from":_link_first_card, "to":card_id, "relation":key})
		_rebuild_report_form()
		gs.play_ui_sound("ui_pin_card")
	_link_first_card = ""
	_refresh_selected_card_links(card_id)
	_cork_canvas.queue_redraw()


func _on_toggle_link_mode() -> void:
	_link_mode = not _link_mode
	_link_first_card = ""
	_refresh_static_labels()


func get_link_badge_text(link: Dictionary) -> String:
	var free_note := str(link.get("note", "")).strip_edges()
	if not free_note.is_empty():
		return free_note if free_note.length() <= 34 else (free_note.left(33) + "…")
	var rel := str(link.get("relation", ""))
	if not rel.is_empty() and has_node("/root/I18n"):
		return str(get_node("/root/I18n").t("board.rel." + rel))
	return ""


func _card_short_label(card_id: String) -> String:
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs != null and gs.case_data != null and i18n != null:
		var cdef: Dictionary = gs.case_data.get_clue(card_id)
		if not cdef.is_empty():
			return str(i18n.t(str(cdef.get("title_key", card_id))))
	return card_id


func _refresh_selected_card_links(card_id: String) -> void:
	if _link_note_box == null or _link_select == null or _link_note_input == null:
		return
	var gs := get_node_or_null("/root/GameSession")
	if gs == null or gs.case_state == null or card_id.is_empty():
		_link_note_box.visible = false
		return
	_link_select.clear()
	for link_v in gs.case_state.board_links:
		var link: Dictionary = link_v as Dictionary
		var a := str(link.get("from", ""))
		var b := str(link.get("to", ""))
		if a == card_id or b == card_id:
			var other := b if a == card_id else a
			var idx := _link_select.item_count
			_link_select.add_item("↔ " + _card_short_label(other))
			_link_select.set_item_metadata(idx, {"from": a, "to": b})
	_link_note_box.visible = _link_select.item_count > 0
	if _link_note_box.visible:
		_link_select.select(0)
		_on_link_select_changed(0)


func _on_link_select_changed(index: int) -> void:
	if _link_select == null or _link_note_input == null or index < 0 or index >= _link_select.item_count:
		return
	var meta: Dictionary = _link_select.get_item_metadata(index) as Dictionary
	var gs := get_node_or_null("/root/GameSession")
	if gs == null or gs.case_state == null:
		return
	for link_v in gs.case_state.board_links:
		var link: Dictionary = link_v as Dictionary
		if str(link.get("from", "")) == str(meta.get("from", "")) and str(link.get("to", "")) == str(meta.get("to", "")):
			_link_note_input.text = str(link.get("note", ""))
			return
	_link_note_input.text = ""


func _save_selected_link_note() -> void:
	if _link_select == null or _link_note_input == null or _link_select.item_count <= 0:
		return
	var idx := maxi(0, _link_select.selected)
	var meta: Dictionary = _link_select.get_item_metadata(idx) as Dictionary
	var gs := get_node_or_null("/root/GameSession")
	if gs == null or meta.is_empty():
		return
	var res: Dictionary = gs.dispatch({
		"type": "set_link_note",
		"from": str(meta.get("from", "")),
		"to": str(meta.get("to", "")),
		"note": _link_note_input.text,
	})
	if bool(res.get("ok", false)):
		gs.play_ui_sound("ui_pin_card")
		_cork_canvas.queue_redraw()


func get_visible_drawn_links() -> Array:
	var gs := get_node_or_null("/root/GameSession")
	if gs == null or gs.case_state == null:
		return []
	var drawn: Array = []
	for link in gs.case_state.board_links:
		var a := str(link.get("from", ""))
		var b := str(link.get("to", ""))
		if _card_nodes.has(a) and _card_nodes.has(b):
			var ca: Control = _card_nodes[a] as Control
			var cb: Control = _card_nodes[b] as Control
			if ca != null and cb != null and ca.visible and cb.visible:
				drawn.append(link)
	return drawn


func _on_cork_draw() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs == null or gs.case_state == null:
		return
	var font := get_theme_default_font()
	var default_tint: Color = {"red": Color("d12532"), "blue": Color("4696d8"), "yellow": Color("e5bc44")}.get(active_string_color, Color("d12532"))
	for link in get_visible_drawn_links():
		var a := str(link.get("from", ""))
		var b := str(link.get("to", ""))
		var ca: Control = _card_nodes[a] as Control
		var cb: Control = _card_nodes[b] as Control
		var pa := ca.position + ca.size * 0.5
		var pb := cb.position + cb.size * 0.5
		var tint: Color = {"signal":Color("74b5cd"),"mark":Color("eab96b"),"statement":Color("f16b5b")}.get(link.get("relation",""), default_tint)
		var is_focus := (not _selected_id.is_empty()) and (a == _selected_id or b == _selected_id)
		_cork_canvas.draw_line(pa, pb, tint, 4.0 if is_focus else 2.5, true)
		_cork_canvas.draw_circle(pa, 5.5 if is_focus else 5.0, tint if is_focus else Color(0.95, 0.22, 0.20))
		_cork_canvas.draw_circle(pb, 5.5 if is_focus else 5.0, tint if is_focus else Color(0.95, 0.22, 0.20))
		var badge := get_link_badge_text(link)
		if not badge.is_empty() and font != null:
			var fsize := 12
			var tsz := font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
			var mid := (pa + pb) * 0.5
			var pad := Vector2(8.0, 4.0)
			var rect := Rect2(mid - (tsz + pad * 2.0) * 0.5, tsz + pad * 2.0)
			_cork_canvas.draw_rect(rect, Color(0.06, 0.055, 0.048, 0.92), true)
			_cork_canvas.draw_rect(rect, tint, false, 1.2)
			_cork_canvas.draw_string(font, Vector2(rect.position.x + pad.x, rect.position.y + pad.y + font.get_ascent(fsize)), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.95, 0.91, 0.80))


func _show_card_detail(card_id: String, photo_rec: Dictionary = {}) -> void:
	_select_none()
	_selected_id = card_id
	_cover.hide()
	_delete_note.visible = card_id.begins_with("note:") and not card_id.begins_with("note:print_") and card_id not in ["note:answer_4b","note:double_bed","note:induction","note:reference"] and not card_id.begins_with("note:night_")
	if _card_nodes.has(card_id):
		_card_nodes[card_id].self_modulate = Color(1.0, 0.86, 0.63)
	_refresh_selected_card_links(card_id)
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null or gs.case_data == null or i18n == null:
		return
	if card_id.begins_with("photo:"):
		_detail_title.text = i18n.t("board.photos_header", {"count": gs.case_state.photos.size()})
		_detail_body.text = "%s\n%s" % [str(photo_rec.get("id", card_id)), i18n.t("board.photo_zoom_hint")]
		return
	if card_id.begins_with("note:"):
		_detail_title.text = i18n.t("board.add_note")
		var code := card_id.trim_prefix("note:print_")
		if ALBUM.PRINTS.has(code):
			_detail_title.text = i18n.t("keepsake.sealed")
			_detail_body.text = i18n.t(ALBUM.note_key(code))
			return
		for n in gs.case_state.board_notes:
			if "note:%s" % str(n.get("id", "")) == card_id:
				_detail_body.text = str(n.get("text", ""))
				if gs.case_state.valid_pair(n.get("sources")):
					for cid in n.sources:
						_detail_body.text += "\n• " + i18n.field_text(gs.case_data.get_clue(cid).title_key)
				return
		return
	var cdef: Dictionary = gs.case_data.get_clue(card_id)
	if not cdef.is_empty():
		_detail_title.text = i18n.t(str(cdef.get("title_key", card_id)))
		_detail_body.text = i18n.t(str(cdef.get("detail_key", "")))
		_selected_detail_clue = card_id
		if _open_doc_btn != null:
			var doc_clues := DocumentReaderOverlay.WARD_DOCUMENTS + DocumentReaderOverlay.COMPLEX_DOCUMENTS + [CaseState.SLIP,RelayTest.TAPE] + CaseState.TOWER_PAIRS.keys() + EvidenceRules.DOCUMENTS.keys()
			if card_id == "clue_cursed_candle" and gs.case_state.stamp_seen:
				_detail_body.text += "\n\n" + i18n.t("inspect.hotspot_found")
			_open_doc_btn.visible = doc_clues.has(card_id)
			_open_doc_btn.text = i18n.t("deck.title") if card_id==RelayTest.TAPE else "🔍 " + str(i18n.t("doc.open_btn"))


func _rebuild_suspects() -> void:
	for ch in _suspects_box.get_children():
		ch.queue_free()
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null or gs.case_data == null or i18n == null:
		return

	var brief := Label.new()
	brief.text = "%s\n%s" % [i18n.t(gs.case_data.subtitle_key), i18n.t(gs.case_data.summary_key)]
	brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brief.add_theme_font_size_override("font_size", 15)
	_suspects_box.add_child(brief)
	if gs.active_case_id == "case_01_4b":
		var missing := HBoxContainer.new()
		missing.add_theme_constant_override("separation", 18)
		_suspects_box.add_child(missing)
		missing.add_child(preload("res://scripts/ui/dossier_art.gd").print_for("mert", Vector2(96,128)))
		var record := Label.new()
		record.text = i18n.t("doc.police.body")
		record.modulate = Color("f1ce94")
		record.add_theme_font_size_override("font_size", 19)
		record.size_flags_horizontal = SIZE_EXPAND_FILL
		record.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		missing.add_child(record)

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

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		m.add_child(row)
		row.add_child(preload("res://scripts/ui/dossier_art.gd").print_for(s.id, Vector2(105,140)))
		var v := VBoxContainer.new()
		v.size_flags_horizontal = SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 6)
		row.add_child(v)

		var name_lbl := Label.new()
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.text = "%s — %s" % [CaseData.display_name(s, i18n), i18n.t(str(s.get("role_key", "")))]
		name_lbl.add_theme_font_size_override("font_size", 18)
		name_lbl.modulate = Color(0.95, 0.86, 0.65)
		v.add_child(name_lbl)

		var stmt := Label.new()
		stmt.text = i18n.t(str(s.get("statement_key", "")))
		stmt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(stmt)

		var alibi := Label.new()
		alibi.text = i18n.t(str(s.get("alibi_key", "")))
		alibi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		alibi.modulate = Color(0.68, 0.80, 0.92)
		v.add_child(alibi)


func _build_order_review(gs: Node, i18n: Node) -> void:
	var note := Label.new()
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.text = i18n.t("proof.dated" if gs.case_state.order_dated else "proof.ask")
	_report_scroll_box.add_child(note)
	var row := HBoxContainer.new()
	row.visible = not gs.case_state.order_dated
	_report_scroll_box.add_child(row)
	for date in ["14.11.1978","09.11.2026","14.11.2026"]:
		var button := Button.new()
		button.text = date
		button.pressed.connect(func() -> void:
			var ok: bool = gs.dispatch({"type":"date_order","date":date}).ok
			note.text = i18n.t("proof.dated" if ok else "proof.wrong")
			row.visible = not ok
			if ok:
				_report_error_box.hide()
		)
		row.add_child(button)


func _build_ward_timeline(gs: Node, i18n: Node) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	_report_scroll_box.add_child(row)
	for event in CaseState.WARD_EVENTS:
		var label := Label.new()
		label.text = i18n.t("timeline."+event)
		row.add_child(label)
		var picker := OptionButton.new()
		picker.name = "Year_"+event
		picker.add_item("—")
		picker.set_item_disabled(0,true)
		for year in CaseState.WARD_YEARS:
			picker.add_item(year)
		picker.select(1+CaseState.WARD_YEARS.find(gs.case_state.ward_dates.get(event,"")))
		picker.item_selected.connect(func(index: int) -> void:
			if index > 0:
				gs.dispatch({"type":"date_ward_event","event":event,"year":CaseState.WARD_YEARS[index-1]})
		)
		row.add_child(picker)
	var interval := Label.new()
	interval.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	interval.text = i18n.t("ward.gap" if gs.case_state.ward_gap_verified else "goal.interval")
	interval.modulate = Color(0.86,0.76,0.52)
	_report_scroll_box.add_child(interval)


func _rebuild_report_form() -> void:
	_sheets.clear()
	for old in _sheet_index.get_children():
		_sheet_index.remove_child(old)
		old.queue_free()
	for ch in _report_scroll_box.get_children():
		ch.queue_free()
	_question_widgets.clear()
	_rescue_review.hide()
	_submit_btn.show()
	_report_error_box.visible = false

	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null or gs.case_data == null or gs.case_state == null or i18n == null:
		return

	var title := Label.new()
	title.text = i18n.t("report.title")+"    /    "+i18n.t("reason.subtitle" if gs.case_data.rules_version == 2 else "report.subtitle")
	title.add_theme_font_override("font",preload("res://assets/fonts/LiberationMono-Regular.ttf"))
	title.add_theme_color_override("font_color",Color("d3c2a3"))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 16)
	var pending: String = gs.case_state.field_question()
	if not pending.is_empty():
		title.text = i18n.t("report.title")+"   /   "+i18n.field_text(pending)
	_report_scroll_box.add_child(title)
	if gs.settings.get("show_objectives", true) and (gs.active_case_id=="case_00_tutorial" or gs.settings.get("guided_play",false)) and not gs.case_state.report_submitted and not DeductionEngine.is_ready_to_deduce(gs.case_data, gs.case_state):
		var tracker := ObjectiveRules.new()
		if tracker.load_rules(gs.case_state, i18n):
			var leads: Array = tracker.evaluate(gs.case_state).leads
			if not leads.is_empty():
				var next := Label.new()
				next.name = "NextLead"
				next.text = i18n.t("report.next", {"lead": i18n.t(leads.front())})
				next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				next.modulate = Color(1.0, 0.86, 0.48)
				_report_scroll_box.add_child(next)
	if gs.case_data.case_id == "case_02_karasu":
		_build_ward_timeline(gs,i18n)
	if gs.active_case_id=="case_03_relay" and gs.case_state.discovered_clues.has_all(["clue_k3_safe_manifest","clue_k3_burned_badge"]):
		_build_order_review(gs,i18n)

	var discovered_ids: Array = gs.case_state.discovered_clues.keys()
	discovered_ids.sort()

	for q in gs.case_data.final_questions:
		var qid := str(q["id"])
		var saved_ans: Dictionary = gs.case_state.report_answers.get(qid, {})
		var saved_opt := str(saved_ans.get("option", ""))
		var saved_ev: Array = saved_ans.get("evidence", []) as Array

		var q_panel := PanelContainer.new()
		var qst := StyleBoxFlat.new()
		_sheets.append(q_panel)
		qst.bg_color = Color("e1d7bb")
		qst.border_color = Color("97402c")
		qst.border_width_left = 7
		qst.shadow_color = Color("00000066")
		qst.shadow_size = 6
		q_panel.draw.connect(func() -> void:
			var w := q_panel.size.x
			for row in range(20,int(q_panel.size.y),24):
				q_panel.draw_line(Vector2(10,row),Vector2(w,row),Color("57513514"),1.)
			q_panel.draw_line(Vector2(38,0),Vector2(38,q_panel.size.y),Color("8f372c50"),1.)
		)
		q_panel.add_theme_stylebox_override("panel", qst)
		_report_scroll_box.add_child(q_panel)

		var qm := MarginContainer.new()
		qm.add_theme_constant_override("margin_left", 52)
		qm.add_theme_constant_override("margin_right", 16)
		qm.add_theme_constant_override("margin_top", 12)
		qm.add_theme_constant_override("margin_bottom", 12)
		q_panel.add_child(qm)

		var qv := VBoxContainer.new()
		qv.add_theme_constant_override("separation", 8)
		qm.add_child(qv)

		var qhdr := HBoxContainer.new()
		qv.add_child(qhdr)

		var plbl := Label.new()
		plbl.text = i18n.t(str(q["prompt_key"]))
		plbl.add_theme_font_size_override("font_size", 16)
		plbl.add_theme_font_override("font",preload("res://assets/fonts/LiberationMono-Bold.ttf"))
		plbl.add_theme_color_override("font_color",Color("2a2922"))
		plbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		plbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qhdr.add_child(plbl)

		var is_locked := is_question_locked(qid)
		var lock_chk := CheckBox.new()
		lock_chk.text = i18n.t("report.unlock_question" if is_locked else "report.lock_question")
		lock_chk.button_pressed = is_locked
		lock_chk.toggled.connect(func(pressed: bool) -> void: set_question_locked(qid, pressed))
		qhdr.add_child(lock_chk)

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
		opt_btn.disabled = is_locked
		opt_btn.item_selected.connect(func(_idx: int) -> void: _sync_question_to_state(qid))
		qv.add_child(opt_btn)
		var reasoning: OptionButton
		if q.has("relation"):
			reasoning = OptionButton.new()
			_fill_relations(reasoning, saved_ans.get("relation",""), false)
			reasoning.disabled = is_locked
			reasoning.item_selected.connect(func(_idx: int) -> void: _sync_question_to_state(qid))
			qv.add_child(reasoning)
			var pairs := OptionButton.new()
			pairs.add_item(i18n.t("reason.pair"))
			for link in gs.case_state.board_links:
				if not discovered_ids.has(link.from) or not discovered_ids.has(link.to):
					continue
				var a: String = i18n.t(gs.case_data.get_clue(link.from).title_key)
				var b: String = i18n.t(gs.case_data.get_clue(link.to).title_key)
				pairs.add_item(a + "   +   " + b)
				pairs.set_item_metadata(pairs.item_count-1,link)
			if pairs.item_count > 1:
				pairs.fit_to_longest_item = false
				pairs.disabled = is_locked
				pairs.item_selected.connect(func(idx: int) -> void:
					if idx > 0:
						_use_pair(qid, pairs.get_item_metadata(idx))
						pairs.select(0)
				)
				qv.add_child(pairs)
			else:
				pairs.free()

		var count_lbl := Label.new()
		count_lbl.text = i18n.t("report.evidence_selected", {"count": saved_ev.size()})
		count_lbl.add_theme_font_size_override("font_size", 13)
		count_lbl.add_theme_color_override("font_color",Color("853322"))
		count_lbl.add_theme_font_override("font",preload("res://assets/fonts/LiberationMono-Bold.ttf"))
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
			cb.disabled = is_locked
			cb.toggled.connect(func(_pressed: bool) -> void: _sync_question_to_state(qid))
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cb.custom_minimum_size.y = 35
			cb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			cb.tooltip_text = cb.text
			grid.add_child(cb)
			checks[cid] = cb

		_question_widgets[qid] = {
			"option_btn": opt_btn,
			"reason": reasoning,
			"checks": checks,
			"count_lbl": count_lbl,
			"lock_chk": lock_chk,
		}
		_sheet_tab(qid,_sheets.size()-1,sel_idx>0 and saved_ev.size()>=int(q.get("min_supporting",2)) and (reasoning==null or not str(saved_ans.get("relation","")).is_empty()))
		for control in [lock_chk]+checks.values():
			for mode in ["normal","hover","pressed","hover_pressed","disabled"]:
				var mark := StyleBoxFlat.new()
				mark.bg_color = Color("213d38") if mode in ["pressed","hover_pressed"] else (Color("c8b693") if mode=="hover" else Color("d6caad"))
				mark.set_content_margin_all(5.)
				control.add_theme_stylebox_override(mode,mark)
				control.add_theme_color_override("font_color" if mode=="normal" else "font_"+mode+"_color",Color("fff0ca") if mode in ["pressed","hover_pressed"] else Color("282520"))
	_show_sheet(_sheet_no,false)


func is_question_locked(qid: String) -> bool:
	return bool(_locked_questions.get(qid, false))


func set_question_locked(qid: String, locked: bool) -> void:
	_locked_questions[qid] = locked
	if not _question_widgets.has(qid):
		return
	var qw: Dictionary = _question_widgets[qid] as Dictionary
	if qw.get("option_btn") is OptionButton:
		(qw["option_btn"] as OptionButton).disabled = locked
	if qw.get("reason") is OptionButton:
		(qw["reason"] as OptionButton).disabled = locked
	for cb in (qw.get("checks", {}) as Dictionary).values():
		if cb is CheckBox:
			(cb as CheckBox).disabled = locked
	var i18n := get_node_or_null("/root/I18n")
	if qw.get("lock_chk") is CheckBox:
		var lchk := qw["lock_chk"] as CheckBox
		lchk.set_pressed_no_signal(locked)
		if i18n != null:
			lchk.text = i18n.t("report.unlock_question" if locked else "report.lock_question")


func toggle_list_view(enabled: bool) -> void:
	_list_view_active = enabled
	if _view != null:
		_view.visible = not enabled
	if _list_view_root != null:
		_list_view_root.visible = enabled
	if enabled:
		_rebuild_accessible_list()
	_refresh_static_labels()


func _card_label(cid: String) -> String:
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs != null and gs.case_data != null and i18n != null:
		var cdef: Dictionary = gs.case_data.get_clue(cid)
		if not cdef.is_empty():
			return str(i18n.t(str(cdef.get("title_key", cid))))
	if gs != null and gs.case_state != null and cid.begins_with("note:"):
		for n in gs.case_state.board_notes:
			if "note:%s" % str(n.get("id", "")) == cid:
				return str(n.get("text", cid)).left(48)
	return cid


func _rebuild_accessible_list() -> void:
	if _list_items == null or _list_target_opt == null:
		return
	_list_items.clear()
	_list_target_opt.clear()
	for cid_v in _card_nodes.keys():
		var cid := str(cid_v)
		var card: Control = _card_nodes[cid] as Control
		if card == null or not card.visible:
			continue
		var label: String = _card_label(cid)
		var idx := _list_items.add_item(label)
		_list_items.set_item_metadata(idx, cid)
		var tidx := _list_target_opt.item_count
		_list_target_opt.add_item(label)
		_list_target_opt.set_item_metadata(tidx, cid)


func _on_list_toggle_link() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs == null or _list_items == null or _list_target_opt == null:
		return
	var sel := _list_items.get_selected_items()
	if sel.is_empty() or _list_target_opt.selected < 0:
		return
	var a := str(_list_items.get_item_metadata(sel[0]))
	var b := str(_list_target_opt.get_item_metadata(_list_target_opt.selected))
	if a.is_empty() or b.is_empty() or a == b:
		return
	var rel := str(_relation.get_selected_metadata()) if _relation != null and _relation.visible and _relation.item_count > 0 else ""
	var res: Dictionary = gs.dispatch({"type": "toggle_link", "from": a, "to": b, "relation": rel})
	if bool(res.get("ok", false)):
		gs.play_ui_sound("ui_pin_card")
		_refresh_selected_card_links(a)
		_rebuild_report_form()
		_cork_canvas.queue_redraw()


func _rebuild_field_log() -> void:
	for ch in _log_box.get_children():
		ch.queue_free()
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null or gs.case_data == null or gs.case_state == null or i18n == null:
		return

	var discovered: Array = gs.case_state.discovered_clues.keys()
	discovered.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ta := float((gs.case_state.discovered_clues[a] as Dictionary).get("discovered_at", 0.0))
		var tb := float((gs.case_state.discovered_clues[b] as Dictionary).get("discovered_at", 0.0))
		return ta < tb
	)

	for cid_v in discovered:
		var cid := str(cid_v)
		var cdef: Dictionary = gs.case_data.get_clue(cid)
		var rdef: Dictionary = gs.case_data.get_room(str(cdef.get("room", "")))
		var rname: String = i18n.t(str(rdef.get("name_key", ""))) if rdef.has("name_key") else ""
		var entry_lbl := Label.new()
		entry_lbl.text = "• [%s] %s — %s" % [rname, i18n.t(str(cdef.get("title_key", cid))), i18n.t(str(cdef.get("summary_key", "")))]
		entry_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		entry_lbl.add_theme_font_size_override("font_size", 14)
		_log_box.add_child(entry_lbl)


func get_bureau_field_tip() -> String:
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null or gs.case_data == null or gs.case_state == null or i18n == null:
		return ""
	for c in gs.case_data.clues:
		var cid := str(c["id"])
		if not gs.case_state.is_clue_discovered(cid):
			var rdef: Dictionary = gs.case_data.get_room(str(c.get("room", "")))
			var rname: String = i18n.t(str(rdef.get("name_key", ""))) if rdef.has("name_key") else str(c.get("room", ""))
			return i18n.t("board.field_tip_next", {"room": rname})
	var tools := DeductionEngine.field_tools(gs.case_data,gs.case_state)
	if tools.x<tools.y:
		return i18n.t("board.field_tip_badges")
	return i18n.t("board.field_tip_all_found")


func _on_request_field_tip() -> void:
	_tip_lbl.text = get_bureau_field_tip()


func _on_replay_radio_transcript() -> void:
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null or gs.case_data == null or i18n == null:
		return
	var lines: PackedStringArray = []
	for c in gs.case_data.clues:
		if c.has("transcript_lines") and gs.case_state.is_clue_discovered(c.id):
			for tl in c["transcript_lines"]:
				lines.append(i18n.t(str(tl.get("text_key", ""))))
	_radio_log_lbl.text = "\n".join(lines)
	_radio_log_lbl.visible = not lines.is_empty()


func _fill_relations(menu: OptionButton, current: String, untyped: bool) -> void:
	var i18n := get_node("/root/I18n")
	menu.clear()
	for key in CaseState.RELATIONS:
		var label := str(key) if key != "" else ("free" if untyped else "select")
		menu.add_item(i18n.t("reason." + label))
		menu.set_item_metadata(menu.item_count-1, key)
		if key == current:
			menu.select(menu.item_count-1)


func _use_pair(qid: String, link: Dictionary) -> void:
	var w: Dictionary = _question_widgets[qid]
	for id in w.checks:
		w.checks[id].set_pressed_no_signal(id == link.from or id == link.to)
	w.reason.select(maxi(0,CaseState.RELATIONS.find(link.get("relation",""))))
	_sync_question_to_state(qid)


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
	var relation := str(w.reason.get_selected_metadata()) if w.reason != null else ""
	var index := _question_widgets.keys().find(qid)
	var question: Dictionary = gs.case_data.final_questions[index]
	_update_tab(w.tab,index,not opt_id.is_empty() and ev.size() >= int(question.get("min_supporting",2)) and (w.reason == null or not relation.is_empty()))
	gs.dispatch({"type":"set_answer", "question_id":qid, "option":opt_id, "evidence":ev, "relation":relation})


func _return_to_search() -> void:
	var state: CaseState = get_node("/root/GameSession").case_state
	close_board()
	if state.is_clue_discovered(CaseState.SLIP):
		document_requested.emit(CaseState.SLIP)


func _refresh_squad_report() -> void:
	var net := get_node("/root/CoopNet") as CoopNetwork
	var i18n := get_node("/root/I18n")
	_squad_note.hide()
	_confirm_squad.hide()
	_submit_btn.disabled = false
	_submit_btn.text = i18n.t("report.submit")
	if not net._in_case():
		return
	var pending := not net.review_answers.is_empty()
	var lines: Array[String] = []
	if net.deployed_state.report_submitted:
		_submit_btn.disabled = true
		return
	if net.is_host:
		_submit_btn.text = i18n.t("coop.propose")
		_submit_btn.disabled = pending
		_confirm_squad.visible = pending
		_confirm_squad.text = i18n.t("coop.override" if not net.objections.is_empty() else "coop.confirm")
	else:
		_submit_btn.disabled = not pending
		_submit_btn.text = i18n.t("coop.wait")
		if pending:
			_submit_btn.text = i18n.t("coop.withdraw" if net.objections.has(multiplayer.get_unique_id()) else "coop.object")
			lines.append(i18n.t("coop.proposal"))
			for question in net.deployed_state.case_data.final_questions:
				var answer: Dictionary = net.review_answers.get(question.id,{})
				for option in question.options:
					if option.id==answer.get("option",""):
						lines.append("• "+i18n.t(option.label_key))
	if pending:
		var names := ", ".join(net.objections.values())
		lines.append(i18n.t("coop.dissent",{"names":names}) if not names.is_empty() else i18n.t("coop.no_dissent"))
	_squad_note.text = "\n".join(lines)
	_squad_note.visible = not lines.is_empty()


func _on_submit_report(close_unconfirmed := false, confirm_squad := false) -> void:
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null:
		return
	var net := get_node("/root/CoopNet") as CoopNetwork
	if confirm_squad and not net._in_case():
		return
	if net._in_case() and not net.is_host:
		net.toggle_objection()
		return
	for qid in _question_widgets.keys():
		_sync_question_to_state(str(qid))

	var fingerprint := JSON.stringify([gs.case_state.field_question(),DeductionEngine.extra_facts(gs.case_state),gs.case_state.ward_dates,gs.case_state.ward_gap_verified,gs.case_state.report_answers,gs.case_state.discovered_clues.keys(),i18n.get_locale()])
	if _report_error_box.visible and _last_failure == fingerprint:
		return
	if gs.active_case_id=="case_03_relay" and not gs.case_state.report_submitted:
		var st: CaseState = gs.case_state
		var needs_review := st.rescue!="confirmed"
		var reviewed := close_unconfirmed and _rescue_review.visible
		_rescue_review.hide()
		_submit_btn.show()
		if DeductionEngine.evaluate(gs.case_data,st).accepted:
			_report_error_box.hide()
			# Write a playable checkpoint with the current evidence and rescue status,
			# before the immutable closure. Never replace a manual slot.
			if not gs.save_current_case():
				_report_error_lbl.text = i18n.t("save.fail")
				_report_error_box.show()
				_last_failure = ""
				return
			if needs_review and not reviewed:
				_submit_btn.hide()
				_review_text.text = i18n.t("relay."+st.rescue)+"  "+i18n.t("relay.saved")
				var route := "relay.seek"
				if st.is_clue_discovered(CaseState.SLIP):
					route = "relay.listen" if st.rescue=="team_sent" else "relay.route"
				_review_route.text = i18n.t(route)
				_review_finish.text = i18n.t("relay.early")
				_rescue_review.show()
				_review_route.grab_focus()
				return
	var action := {"type":"submit_report"}
	if net._in_case():
		if confirm_squad:
			if not net.can_confirm(net.review_revision):
				return
			action.review_revision = net.review_revision
		elif net.propose_report():
			_report_error_box.hide()
			return
		else:
			# Show ordinary deduction hints without submitting an unreviewed report.
			action.clear()
	var res: Dictionary = gs.dispatch(action) if not action.is_empty() else {"result":DeductionEngine.evaluate(gs.case_data,gs.case_state)}
	var eval: Dictionary = res.get("result", {}) as Dictionary
	if bool(eval.get("accepted", false)):
		gs.play_ui_sound("ui_report_success")
		_report_error_box.visible = false
	else:
		_last_failure = fingerprint
		gs.play_ui_sound("ui_report_error")
		_report_error_box.visible = true
		var lines: PackedStringArray = []
		if i18n != null:
			lines.append(i18n.t("report.rejected_title"))
			for hk in eval.get("hints", []):
				lines.append("• " + i18n.field_text(str(hk)))
				if str(hk).begins_with("work.") and not gs.settings.get("guided_play",false):
					break
		_report_error_lbl.text = "\n".join(lines)
		# Show Obra Dinn / Golden Idol partial lock-in progress so players know which answers are already verified!
		var partial := DeductionEngine.evaluate_partial(gs.case_data, gs.case_state)
		var locked_n: int = int(partial.get("locked_count", 0))
		var total_q: int = int(partial.get("total_questions", 3))
		if locked_n > 0:
			_report_error_lbl.text += "\n\n[color=#68e890]%s[/color]" % i18n.t("reason.valid",{"count":locked_n,"total":total_q})


var board_zoom: float = 1.0
var active_string_color: String = "red" # "red" (Contradiction) | "blue" (Forensic/Timeline) | "yellow" (Signal)
var search_filter_query: String = ""


func _focus_next_card() -> void:
	var ids := _card_nodes.keys()
	if ids.is_empty():
		return
	var id: String = ids[(ids.find(_selected_id) + 1) % ids.size()]
	_focus_card(id)


func _focus_card(id: String) -> void:
	var card: Control = _card_nodes[id]
	var photo := {}
	if id.begins_with("photo:"):
		for record in get_node("/root/GameSession").case_state.photos:
			if "photo:%s" % record.id == id:
				photo = record
				break
	_show_card_detail(id, photo)
	card.move_to_front()
	_cork_canvas.position = _view.size * 0.5 - card.get_rect().get_center() * board_zoom
	_limit_pan()


func _measure_world() -> void:
	var bounds := Vector2(1200, 760)
	for card: Control in _card_nodes.values():
		bounds = bounds.max(card.get_rect().end + Vector2(64, 64))
	_cork_canvas.size = bounds
	_limit_pan()


func _limit_pan() -> void:
	# Keep half a viewport of slack so edge cards can be centered and zoomed.
	var center := _view.size * 0.5
	_cork_canvas.position = _cork_canvas.position.clamp(center - _cork_canvas.size * board_zoom, center)


func _fit_board() -> void:
	if _view.size.x <= 0 or _view.size.y <= 0:
		return
	var content := Vector2(1, 1)
	for card: Control in _card_nodes.values():
		content = content.max(card.get_rect().end + Vector2(16, 16))
	var ratio := _view.size / content
	set_board_zoom(minf(1.0, minf(ratio.x, ratio.y)))
	_cork_canvas.position = Vector2.ZERO


func set_board_zoom(z: float, pivot := Vector2.ZERO) -> float:
	var anchor := (pivot - _cork_canvas.position) / board_zoom
	board_zoom = clampf(z, 0.6, 1.6)
	_cork_canvas.scale = Vector2.ONE * board_zoom
	_cork_canvas.position = pivot - anchor * board_zoom
	_limit_pan()
	if _zoom_lbl != null:
		_zoom_lbl.text = "%d%%" % roundi(board_zoom * 100.0)
	return board_zoom


func _cancel_drag() -> void:
	_panning = false
	if _card_nodes.has(_dragging_card_id):
		_card_nodes[_dragging_card_id].position = _drag_origin
		_cork_canvas.queue_redraw()
	_dragging_card_id = ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_cancel_drag()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _films.visible:
		if event.is_action_pressed("pause_menu") or event.is_action_pressed("evidence_board"):
			_films.dismiss()
			get_viewport().set_input_as_handled()
		return
	var editing_link_note := _link_note_input != null and _link_note_input.has_focus()
	var editing_search := _search_input != null and _search_input.has_focus()
	var typing_text := _note_input.has_focus() or editing_link_note or editing_search
	if event.is_action_pressed("pause_menu"):
		if _lightbox_root.visible:
			_lightbox_root.hide()
		elif editing_link_note:
			_link_note_input.release_focus()
		elif editing_search:
			_search_input.release_focus()
		elif _note_input.has_focus():
			_note_input.release_focus()
		elif _panning or not _dragging_card_id.is_empty():
			_cancel_drag()
		elif _link_mode:
			_on_toggle_link_mode()
		else:
			close_board()
	elif event.is_action_pressed("evidence_board") and not typing_text and not _lightbox_root.visible:
		close_board()
	elif not _view.is_visible_in_tree() or _lightbox_root.visible:
		return
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_N and not typing_text and _link_note_box != null and _link_note_box.visible:
		_link_note_input.grab_focus()
		_link_note_input.select_all()
	elif event is InputEventMouseMotion and _panning:
		_cork_canvas.position = _view.get_global_transform_with_canvas().affine_inverse() * event.position - _pan_origin
		_limit_pan()
	elif event is InputEventMouseButton:
		var pointer: Vector2 = _view.get_global_transform_with_canvas().affine_inverse() * event.position
		if event.button_index == MOUSE_BUTTON_MIDDLE and not event.pressed:
			_panning = false
		elif not Rect2(Vector2.ZERO, _view.size).has_point(pointer) or not event.pressed:
			return
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_panning = true
			_pan_origin = pointer - _cork_canvas.position
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			set_board_zoom(board_zoom + (0.1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -0.1), pointer)
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()


func set_string_color(col_name: String) -> String:
	if col_name in ["red", "blue", "yellow"]:
		active_string_color = col_name
	return active_string_color


func _card_search_haystack(cid: String) -> String:
	var parts: Array[String] = [cid.to_lower()]
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs != null and gs.case_data != null and i18n != null:
		var cdef: Dictionary = gs.case_data.get_clue(cid)
		if not cdef.is_empty():
			parts.append(str(i18n.t(str(cdef.get("title_key", "")))).to_lower())
			parts.append(str(i18n.t(str(cdef.get("summary_key", "")))).to_lower())
	if gs != null and gs.case_state != null and cid.begins_with("note:"):
		for n in gs.case_state.board_notes:
			if "note:%s" % str(n.get("id", "")) == cid:
				parts.append(str(n.get("text", "")).to_lower())
				break
	return " ".join(parts)


func apply_search_filter(query: String) -> int:
	search_filter_query = query.strip_edges().to_lower()
	var shown := 0
	for cid_v in _card_nodes.keys():
		var cid: String = str(cid_v)
		var card: Control = _card_nodes[cid] as Control
		if card == null:
			continue
		var matched := search_filter_query.is_empty() or _card_search_haystack(cid).contains(search_filter_query)
		card.visible = matched
		if matched:
			shown += 1
	if _cork_canvas != null:
		_cork_canvas.queue_redraw()
	return shown


func get_partial_lockin_status() -> Dictionary:
	var gs := get_node_or_null("/root/GameSession")
	if gs == null or gs.case_data == null or gs.case_state == null:
		return {"locked_count": 0, "total_questions": 0, "ready_to_deduce": false}
	return DeductionEngine.evaluate_partial(gs.case_data, gs.case_state)


func _folder_tabs(header: HBoxContainer) -> void:
	var typewriter := preload("res://assets/fonts/LiberationMono-Bold.ttf")
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("ddcca9")
	paper.set_content_margin_all(8.)
	paper.content_margin_left = 15.
	paper.content_margin_right = 15.
	paper.corner_radius_top_left = 4
	paper.corner_radius_top_right = 4
	var back := paper.duplicate() as StyleBoxFlat
	back.bg_color = Color("343530")
	var over := paper.duplicate() as StyleBoxFlat
	over.bg_color = Color("514b3c")
	var desk := StyleBoxFlat.new()
	desk.bg_color = Color("191d1b")
	desk.border_width_top = 2
	desk.border_color = paper.bg_color
	desk.set_content_margin_all(10.)
	_tab_container.add_theme_stylebox_override("panel",desk)
	_tab_container.add_theme_stylebox_override("tab_selected",paper)
	_tab_container.add_theme_stylebox_override("tab_unselected",back)
	_tab_container.add_theme_stylebox_override("tab_hovered",over)
	_tab_container.add_theme_color_override("font_selected_color",Color("241f19"))
	_tab_container.add_theme_color_override("font_unselected_color",Color("e3dac4"))
	_tab_container.add_theme_color_override("font_hovered_color",Color("fff6de"))
	_tab_container.add_theme_font_override("font",typewriter)
	_tab_container.add_theme_font_size_override("font_size",15)
	_tab_container.get_tab_bar().add_theme_constant_override("h_separation",5)
	var stamp := StyleBoxFlat.new()
	stamp.bg_color = Color("87382c")
	stamp.border_color = Color("bf7052")
	stamp.set_border_width_all(1)
	stamp.content_margin_left = 10.
	stamp.content_margin_right = 10.
	for action in header.get_children():
		if action is Button:
			action.add_theme_stylebox_override("normal",stamp if action==_report_jump_btn else StyleBoxEmpty.new())
			action.add_theme_color_override("font_color",Color("fff0d6"))
			action.add_theme_font_override("font",typewriter)
			action.add_theme_font_size_override("font_size",14)
