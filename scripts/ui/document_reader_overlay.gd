class_name DocumentReaderOverlay
extends Control
## Vector paper drawn in a clipped viewport. The same UV rectangles drive
## rendering and hit testing, independent of window size and zoom.

signal closed()
signal hotspot_verified(clue_id: String, hotspot_id: String)

var verified_hotspots := {}
var active_clue_id := ""
var _docs_data := {}
var _paper := Control.new()
var _header := Label.new()
var _note := Label.new()
var _progress := Label.new()
var _help := Label.new()
var _light := CheckButton.new()
var _close := Button.new()
var _actions := VBoxContainer.new()
var _zoom := 1.0
var _pan := Vector2.ZERO
var _drag := false
var _start := Vector2.ZERO
var _origin := Vector2.ZERO
var _hover := ""
var _buttons := {}
var _compare := Button.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/interrogations.json"))
	_docs_data = data.documents
	_build_ui()
	get_node("/root/GameSession").ui_force_close_requested.connect(func(_reason: String) -> void: close_document())


func has_document(clue_id: String) -> bool:
	return _docs_data.has(clue_id)


func open_document(cid: String) -> bool:
	if not has_document(cid):
		return false
	var gs := get_node("/root/GameSession")
	var st: CaseState = gs.case_state
	if st == null or (not st.is_clue_discovered(cid) and st.reading_document != cid):
		return false
	if visible and cid != active_clue_id:
		return false
	_compare.set_pressed_no_signal(false)
	_compare.text = _t("doc.clock")
	active_clue_id = cid
	verified_hotspots.clear()
	_note.text = ""
	_zoom = 1.0
	_pan = Vector2.ZERO
	_hover = ""
	_drag = false
	_light.button_pressed = false
	var doc: Dictionary = _docs_data[cid]
	_header.text = _t(doc.header_key)
	_help.text = _t("doc.help")
	_light.text = _t("doc.tools")
	_close.text = _t("menu.back")
	for button in _buttons.values():
		button.free()
	_buttons.clear()
	for hs in doc.hotspots:
		var key := str(hs.id)
		if st.observations.has(key) or st.is_clue_discovered(cid):
			verified_hotspots[key] = true
		var btn := Button.new()
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size.y = 48
		btn.pressed.connect(click_hotspot.bind(key))
		btn.focus_entered.connect(_focus_line.bind(key))
		_actions.add_child(btn)
		_buttons[key] = btn
	show()
	_update_marks()
	_buttons.values()[0].grab_focus()
	return true


func _focus_line(key: String) -> void:
	_hover = key
	_paper.queue_redraw()


func close_document() -> void:
	if not visible:
		return
	var gs := get_node("/root/GameSession")
	if gs.case_state != null and gs.case_state.reading_document == active_clue_id:
		gs.dispatch({"type":"close_document"})
	active_clue_id = ""
	hide()
	closed.emit()


func click_hotspot(key: String) -> bool:
	if not visible or not _buttons.has(key):
		return false
	var gs := get_node("/root/GameSession")
	if active_clue_id == "clue_police_file" and _compare.button_pressed:
		var match_result: Dictionary = gs.dispatch({"type":"compare_call","source":key})
		if not match_result.ok:
			_note.text = _t("doc.mismatch")
			return false
		_compare.set_pressed_no_signal(false)
		_update_marks()
		_note.text = _t("doc.matched")
		_close.grab_focus()
		return true
	if EvidenceRules.DOCUMENTS.has(active_clue_id) and not gs.case_state.is_clue_discovered(active_clue_id):
		var res: Dictionary = gs.dispatch({"type":"inspect_hotspot","source":key,"clue_id":active_clue_id})
		if not res.ok:
			return false
	for hs in _docs_data[active_clue_id].hotspots:
		if hs.id == key:
			_note.text = _t(hs.note_key)
			if not verified_hotspots.has(key):
				verified_hotspots[key] = true
				gs.play_ui_sound("ui_click")
				hotspot_verified.emit(active_clue_id, key)
			_update_marks()
			return true
	return false


func _update_marks() -> void:
	_compare.visible = active_clue_id == "clue_police_file" and get_node("/root/GameSession").case_state.can_compare_call()
	for hs in _docs_data[active_clue_id].hotspots:
		var marked := verified_hotspots.has(hs.id)
		var caption: String = "doc.margin" if hs.id == "hs_ks78" and not marked else hs.label_key
		_buttons[hs.id].text = ("✓   " if marked else "") + _t(caption)
	_progress.text = "%02d   /   %02d" % [verified_hotspots.size(), _buttons.size()]
	if verified_hotspots.size() == _buttons.size():
		_progress.text += "     " + _t("doc.complete")
		var state: CaseState = get_node("/root/GameSession").case_state
		if active_clue_id in ["clue_eviction_note", "clue_police_file"] and state.is_clue_discovered("clue_eviction_note") and state.is_clue_discovered("clue_police_file"):
			_note.text = _t("doc.compare")
	_paper.queue_redraw()


func _t(key: String) -> String:
	return get_node("/root/I18n").t(key)


func _build_ui() -> void:
	var shade := ColorRect.new()
	shade.color = Color("0b1015f6")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var row := HBoxContainer.new()
	add_child(row)
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left = 32
	row.offset_right = -48
	row.offset_top = 32
	row.offset_bottom = -32
	row.add_theme_constant_override("separation", 34)
	_paper.size_flags_horizontal = SIZE_EXPAND_FILL
	_paper.clip_contents = true
	row.add_child(_paper)
	_paper.draw.connect(_draw_page)
	_paper.gui_input.connect(_paper_input)
	_paper.resized.connect(_constrain)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 360
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	row.add_child(scroll)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 18)
	scroll.add_child(side)
	for lbl in [_header, _progress, _note, _help]:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_header.add_theme_font_size_override("font_size", 23)
	_progress.modulate = Color("9bc9b8")
	_note.modulate = Color("e4c28c")
	_note.custom_minimum_size.y = 92
	_help.modulate = Color("a2b0b7")
	_help.add_theme_font_size_override("font_size", 14)
	_actions.add_theme_constant_override("separation", 8)
	_compare.toggle_mode = true
	_compare.toggled.connect(func(on: bool) -> void:
		_note.text = _t("doc.pick_time") if on else ""
		if on:
			_buttons.values()[0].grab_focus()
	)
	for item in [_header, _progress, _actions, _compare, _note, _light, _help, _close]:
		side.add_child(item)
	_light.toggled.connect(func(_v: bool) -> void: _paper.queue_redraw())
	_close.pressed.connect(close_document)


func _page_rect() -> Rect2:
	var ratio := 0.82
	match active_clue_id:
		"clue_receipt": ratio = 0.73
		"clue_burnt_clipping": ratio = 1.04
	var h := minf(_paper.size.y, _paper.size.x / ratio) * _zoom
	var extent := Vector2(h * ratio, h)
	return Rect2((_paper.size - extent) * 0.5 + _pan, extent)


func _constrain() -> void:
	var limit := ((_page_rect().size - _paper.size) * 0.5).max(Vector2.ZERO)
	_pan = _pan.clamp(-limit, limit)
	_paper.queue_redraw()


func _line_rect(hs: Dictionary) -> Rect2:
	var r: Array = hs.get("rect", [0.08, 0.66, 0.84, 0.14])
	return Rect2(r[0], r[1], r[2], r[3])


func _at(point: Vector2) -> String:
	var page := _page_rect()
	if not page.has_point(point) or not _paper.get_rect().has_area():
		return ""
	var uv := (point - page.position) / page.size
	for hs in _docs_data[active_clue_id].hotspots:
		if _line_rect(hs).has_point(uv):
			return hs.id
	return ""


func _paper_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_start = event.position
				_origin = _pan
				_drag = true
			elif _drag:
				_drag = false
				if _start.distance_to(event.position) < 5:
					click_hotspot(_at(event.position))
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var before := _page_rect()
			var anchor: Vector2 = (event.position - before.position) / before.size
			_zoom = clampf(_zoom * (1.2 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2), 1.0, 3.0)
			var after := _page_rect()
			_pan += event.position - after.position - anchor * after.size
			_constrain()
		_paper.accept_event()
	elif event is InputEventMouseMotion:
		if _drag:
			_pan = _origin + event.position - _start
			_constrain()
		else:
			_focus_line(_at(event.position))


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_L:
		_light.button_pressed = not _light.button_pressed
		get_viewport().set_input_as_handled()


func _ink(text: String, box: Rect2, size_px: int, color: Color) -> void:
	var font := get_theme_default_font()
	var px := size_px
	while px > 10 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > box.size.x:
		px -= 1
	_paper.draw_string(font, Vector2(box.position.x, box.get_center().y + px * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, box.size.x, px, color)


func _draw_page() -> void:
	if active_clue_id.is_empty():
		return
	var doc: Dictionary = _docs_data[active_clue_id]
	var page := _page_rect()
	var paper := Color("e1d7bc")
	var ink := Color("292724")
	var red := Color("883b2a")
	match active_clue_id:
		"clue_burnt_clipping": paper = Color("b9a481")
		"clue_receipt": paper = Color("ebe3c9")
		"clue_notebook": paper = Color("c6d1c9")
	_paper.draw_rect(page, paper)
	var x := page.position.x
	var y := page.position.y
	var w := page.size.x
	var h := page.size.y
	# Subtle fibre and fold variation in page coordinates, stable while panning.
	for i in 120:
		var start := Vector2(x + w * fmod(i * 0.618, .97), y + h * fmod(i * 0.387, .99))
		_paper.draw_line(start, start + Vector2(w*.013, h*.0008), Color("65473214"), _zoom)
	if active_clue_id == "clue_receipt":
		for i in 38:
			_paper.draw_line(Vector2(x+w*(.08+i*.022), y+h*.82),Vector2(x+w*(.093+i*.022), y+h*.82),ink,_zoom)
		for i in 43:
			var pos := Vector2(x+w*(.09+i*.009),y+h*.858)
			_paper.draw_line(pos,pos+Vector2.DOWN*h*.055,ink,_zoom*(1+i%3))
	elif active_clue_id == "clue_eviction_note":
		_paper.draw_line(Vector2(x+w*.08,y+h*.85),Vector2(x+w*.92,y+h*.85),red,3*_zoom)
	if active_clue_id == "clue_notebook":
		for i in range(1, 27):
			_paper.draw_line(Vector2(x, y+h*i/27), Vector2(x+w, y+h*i/27), Color("70879966"), _zoom)
		_paper.draw_line(Vector2(x+w*.06,y), Vector2(x+w*.06,y+h), Color("ab454488"), _zoom)
	if active_clue_id == "clue_burnt_clipping":
		for i in 48:
			_paper.draw_circle(Vector2(x+i*w/47, y+h), h*(.01+.014*absf(sin(i*13.1))), Color("412719"))
	if _light.button_pressed:
		for i in 64:
			_paper.draw_rect(Rect2(x+i*w/64,y,w/64+1,h),Color(0.23,0.13,0.06,0.35*i/64))
	_paper.draw_rect(page.grow(-w*.035), Color("6c574b"), false, _zoom)
	_ink(doc.get("code", "4B   /   12 XI"),Rect2(x+w*.08,y+h*.058,w*.84,h*.05),int(h*.027),red)
	_ink(_t(doc.header_key),Rect2(x+w*.08,y+h*.12,w*.84,h*.06),int(h*.038),ink)
	_ink(_t(doc.body_key),Rect2(x+w*.08,y+h*.20,w*.84,h*.07),int(h*.028),ink)
	_paper.draw_line(Vector2(x+w*.08,y+h*.29),Vector2(x+w*.92,y+h*.29),ink,2*_zoom)
	for hs in doc.hotspots:
		var uv := _line_rect(hs)
		var box := Rect2(page.position+uv.position*page.size,uv.size*page.size)
		var marked := verified_hotspots.has(hs.id)
		if _hover == hs.id:
			_paper.draw_rect(box, Color("f4ac412e"))
		var faded: bool = hs.id == "hs_ks78" and not _light.button_pressed and not marked
		_ink(_t(hs.label_key),box.grow(-w*.016),int(h*.031), Color("878379") if faded else Color("293f59"))
		_paper.draw_line(Vector2(box.position.x,box.end.y),box.end,red if marked else Color("795d4d77"),(3 if marked else 1)*_zoom)
