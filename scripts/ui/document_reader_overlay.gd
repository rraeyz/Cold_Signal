class_name DocumentReaderOverlay
extends Control
## Vector paper drawn in a clipped viewport. The same UV rectangles drive
## rendering and hit testing, independent of window size and zoom.

signal closed()
signal hotspot_verified(clue_id: String, hotspot_id: String)

const MISSING_PHOTO := preload("res://assets/dossiers/mert.webp")
var verified_hotspots := {}
var active_clue_id := ""
var _docs_data := {}
var _paper := Control.new()
var _header := Label.new()
var _note := Label.new()
var _progress := Label.new()
var _help := Label.new()
var _list := Button.new()
var _light := CheckButton.new()
signal archive_requested(id: String)
var _archive := Button.new()
var _close := Button.new()
var _actions := VBoxContainer.new()
var _zoom := 1.0
var _pan := Vector2.ZERO
var _drag := false
var _start := Vector2.ZERO
var _origin := Vector2.ZERO
var _hover := ""
var _record_note := ""
var _buttons := {}
var _dispatch := VBoxContainer.new()
var _wait_token := 0
var _shift := HBoxContainer.new()
var _slip := Button.new()
var _compare := Button.new()
var _turn := Button.new()
var _rooms := VBoxContainer.new()
var _survey := false
var _carbon := CarbonOverlay.new()
const LEDGER := "clue_k2_inventory_ledger"
const PLAN := {
	"physician_office":Rect2(-2.25,-6.25,4.5,4),
	"archive_storage":Rect2(2.25,-6.25,4,4),
	"hydrotherapy":Rect2(-4,-2.25,2.5,3.2),
	"intake_corridor":Rect2(-1.5,-2.25,3,4.5),
	"observation_ward":Rect2(1.5,-2.25,4.5,4.5)
}
const REPORT := "clue_k2_fire_report"
const MANIFEST := "clue_k2_salvage_manifest"
const SURVEYS := [REPORT,"clue_k2_doctor_notes","clue_k2_obs_mirror"]
const COMPLEX_PAPERS := ["clue_cx_hub_brief", "clue_cx_serial_manifest"]
const COMPLEX_DOCUMENTS := ["clue_cx_keycard_log", "clue_cx_ward_chart"] + COMPLEX_PAPERS
const WARD_DOCUMENTS := SURVEYS + CaseState.SHIPPING_RECORDS


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/interrogations.json"))
	_docs_data = data.documents
	_build_ui()
	get_node("/root/GameSession").ui_force_close_requested.connect(func(_reason: String) -> void: close_document())
	var i18n := get_node_or_null("/root/I18n")
	if i18n != null and not i18n.locale_changed.is_connected(_on_locale_changed):
		i18n.locale_changed.connect(_on_locale_changed)


func _exit_tree() -> void:
	var i18n := get_node_or_null("/root/I18n")
	if i18n != null and i18n.locale_changed.is_connected(_on_locale_changed):
		i18n.locale_changed.disconnect(_on_locale_changed)


func _on_locale_changed(_loc: String) -> void:
	if not visible or active_clue_id.is_empty() or not _docs_data.has(active_clue_id):
		return
	var doc: Dictionary = _docs_data[active_clue_id]
	_header.text = _t(doc.header_key)
	if not _record_note.is_empty():
		_note.text = _t(_record_note)
	_list.text = _t("doc.lines")
	_slip.text = _t("paper.warning")
	_help.text = _t("doc.help")
	_light.text = _t("doc.tools")
	_close.text = _t("menu.back")
	_compare.text = _t("cargo.match" if active_clue_id == MANIFEST else "doc.clock")
	_update_marks()


static func check_partial_code_selection(selected_text: String) -> String:
	var norm := selected_text.strip_edges().to_upper().replace(" ", "").replace("-", "").replace("–", "")
	if norm.contains("78") and not norm.contains("KS"):
		return "doc.hs.ks78.digits_only"
	return ""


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
	active_clue_id = cid
	_record_note = ""
	_dispatch.hide()
	_wait_token += 1
	_shift.hide()
	_slip.visible = cid == "clue_k2_evac_order"
	_turn.visible = cid in SURVEYS or cid==LEDGER
	_set_survey(false)
	_compare.set_pressed_no_signal(false)
	_list.visible = not _reading()
	_compare.text = _t("cargo.match" if cid==MANIFEST else "doc.clock")
	verified_hotspots.clear()
	_note.text = _t("story.hint") if cid==MANIFEST and st.story.get("custody")=="sealed" else ""
	_zoom = 1.0
	_pan = Vector2.ZERO
	_hover = ""
	_drag = false
	_light.button_pressed = false
	var doc: Dictionary = _docs_data[cid]
	_header.text = _t(doc.header_key)
	_list.text = _t("doc.lines")
	_slip.text = _t("paper.warning")
	_help.text = _t("doc.help")
	_light.text = _t("doc.tools")
	_close.text = _t("menu.back")
	for button in _buttons.values():
		button.free()
	_buttons.clear()
	for hs in doc.hotspots:
		var key := str(hs.id)
		if st.observations.has(key) or (not CaseState.TOWER_PAIRS.has(cid) and cid != CaseState.SLIP and cid not in WARD_DOCUMENTS and cid not in COMPLEX_DOCUMENTS and st.is_clue_discovered(cid)):
			verified_hotspots[key] = true
		var btn := Button.new()
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size.y = 48
		btn.pressed.connect(click_hotspot.bind(key))
		btn.focus_entered.connect(_focus_line.bind(key))
		_actions.add_child(btn)
		_buttons[key] = btn
	# Read ordinary papers as a whole. The receipt still has a concealed impression.
	if cid in EvidenceRules.DOCUMENTS and not st.is_clue_discovered(cid):
		for hs in doc.hotspots:
			if hs.id!="hs_ks78" and not st.observations.has(hs.id):
				gs.dispatch({"type":"inspect_hotspot","source":hs.id,"clue_id":cid})
	_list.set_pressed_no_signal(false)
	_actions.hide()
	show()
	_update_marks()
	_close.grab_focus()
	# Fade the newly opened page in. Keep the hit area and zoom stable.
	if not get_node("/root/GameSession").settings.get("steady_lights",false):
		_paper.modulate.a = .2
		_paper.create_tween().tween_property(_paper,"modulate:a",1.,.15)
	if CaseState.TOWER_PAIRS.has(cid):
		_show_pair(st)
	if cid == CaseState.SLIP and st.traced_call:
		_route_controls(st)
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
	_wait_token += 1
	active_clue_id = ""
	hide()
	closed.emit()


func click_hotspot(key: String) -> bool:
	if visible and _survey:
		return active_clue_id != LEDGER and _pin_room(key)
	if not visible or not _buttons.has(key):
		return false
	var gs := get_node("/root/GameSession")
	if CaseState.TOWER_PAIRS.has(active_clue_id):
		var response: Dictionary = gs.dispatch({"type":"match_tower","sheet":active_clue_id,"row":key})
		_show_pair(gs.case_state, not response.ok)
		return response.ok
	if active_clue_id == CaseState.SLIP:
		if not gs.dispatch({"type":"trace_call","origin":key}).ok:
			_note.text = _t("relay.retry")
			return false
		_route_controls(gs.case_state)
		return true
	if active_clue_id == MANIFEST and _compare.button_pressed:
		var response: Dictionary = gs.dispatch({"type":"match_shipment","source":key})
		if not response.ok:
			_note.text = _t("cargo.mismatch")
			return false
		_compare.button_pressed = false
		verified_hotspots[key] = true
		_hover = key
		_update_marks()
		_note.text = _t("cargo."+key)
		_close.grab_focus()
		return true
	if active_clue_id == "clue_police_file" and _compare.button_pressed:
		var match_result: Dictionary = gs.dispatch({"type":"compare_call","source":key})
		if not match_result.ok:
			_note.text = _t("doc.mismatch")
			return false
		_compare.button_pressed = false
		_update_marks()
		_note.text = _t("doc.matched")
		_close.grab_focus()
		return true
	_shift.hide()
	if key=="k2_shift":
		verified_hotspots[key] = true
		_update_marks()
		_shift.visible = gs.case_state.can_date_warning()
		_note.text = _t("shift.correct" if gs.case_state.attendant_cleared else ("shift.ask" if _shift.visible else "shift.note"))
		if _shift.visible:
			_shift.get_child(1).grab_focus()
		return true
	if EvidenceRules.DOCUMENTS.has(active_clue_id) and not gs.case_state.is_clue_discovered(active_clue_id):
		var res: Dictionary = gs.dispatch({"type":"inspect_hotspot","source":key,"clue_id":active_clue_id})
		if not res.ok:
			return false
	for hs in _docs_data[active_clue_id].hotspots:
		if hs.id == key:
			if active_clue_id in COMPLEX_DOCUMENTS:
				_record_note = hs.note_key
			_note.text = _t(hs.note_key)
			if not verified_hotspots.has(key):
				verified_hotspots[key] = true
				gs.play_ui_sound("ui_click")
				hotspot_verified.emit(active_clue_id, key)
			_update_marks()
			return true
	return false


func _route_controls(state: CaseState) -> void:
	verified_hotspots = {"B-17":true,"R-09":true}
	_update_marks()
	_dispatch.visible = state.rescue != "confirmed"
	var pending := state.rescue=="team_sent"
	for button in _dispatch.get_children():
		button.visible = (button.name=="listen")==pending
		button.text = _t("relay."+str(button.name))
		button.disabled = false
	_note.text = _t("relay.choose" if state.rescue=="unresolved" else "relay."+state.rescue)
	if _dispatch.visible:
		_dispatch.get_child(2 if pending else 0).grab_focus()
	else:
		_close.grab_focus()


func _dispatch_action(entrance: String) -> void:
	if not visible or active_clue_id != CaseState.SLIP:
		return
	var gs := get_node("/root/GameSession")
	var state: CaseState = gs.case_state
	if entrance=="listen":
		var token := _wait_token
		var request := state.dispatch_request_id
		_dispatch.get_child(2).disabled = true
		_note.text = _t("relay.waiting")
		await get_tree().create_timer(3.2,false).timeout
		if token != _wait_token or state != gs.case_state:
			return
		if not gs.dispatch({"type":"operator_reply","request_id":request}).ok:
			return
	elif not gs.dispatch({"type":"dispatch_team","entrance":entrance}).ok:
		_note.text = _t("relay.wrong")
		return
	_route_controls(state)


func _date_warning(time: String) -> void:
	if not visible or not _shift.visible:
		return
	var gs := get_node("/root/GameSession")
	if not gs.dispatch({"type":"date_warning","time":time}).ok:
		_note.text = _t("shift.retry")
		return
	_shift.hide()
	_note.text = _t("shift.correct")
	_close.grab_focus()


func _update_marks() -> void:
	var st: CaseState = get_node("/root/GameSession").case_state
	_archive.visible = st.is_clue_discovered(active_clue_id) and preload("res://scripts/ui/film_archive.gd").available(active_clue_id)
	_archive.text = _t("film.open")
	_compare.visible = (active_clue_id == "clue_police_file" and st.can_compare_call()) or (active_clue_id == MANIFEST and st.can_match_shipment())
	if active_clue_id == MANIFEST and not st.shipment_proof.is_empty():
		verified_hotspots[st.shipment_proof] = true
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
	return get_node("/root/I18n").field_text(key)


func _build_ui() -> void:
	BureauTheme.apply_to(self)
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
	scroll.custom_minimum_size.x = 285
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
	_note.custom_minimum_size.y = 32
	_help.modulate = Color("a2b0b7")
	_help.add_theme_font_size_override("font_size", 14)
	_actions.add_theme_constant_override("separation", 8)
	_carbon.feedback.connect(func(key: String) -> void:
		_note.text = _t(key)
		_paper.queue_redraw()
		if key=="carbon.done":
			_turn.grab_focus()
	)
	_slip.pressed.connect(func() -> void: click_hotspot("k2_shift"))
	_turn.pressed.connect(func() -> void: _set_survey(not _survey))
	for id in PLAN:
		var choice := Button.new()
		choice.name = id
		choice.pressed.connect(_pin_room.bind(id))
		choice.focus_entered.connect(_focus_line.bind(id))
		choice.mouse_entered.connect(_focus_line.bind(id))
		_rooms.add_child(choice)
	for id in ["tank","adjacent","listen"]:
		var button := Button.new()
		button.name = id
		button.custom_minimum_size.y = 46
		button.pressed.connect(_dispatch_action.bind(id))
		_dispatch.add_child(button)
	for time in ["03:13","03:14","04:10"]:
		var choice := Button.new()
		choice.text = time
		choice.size_flags_horizontal = SIZE_EXPAND_FILL
		choice.custom_minimum_size.y = 42
		choice.pressed.connect(_date_warning.bind(time))
		_shift.add_child(choice)
	_compare.toggle_mode = true
	_compare.toggled.connect(func(on: bool) -> void:
		_list.visible = not _reading()
		_actions.visible = _list.visible and _list.button_pressed
		_paper.queue_redraw()
		_note.text = _t("cargo.pick" if active_clue_id==MANIFEST else "doc.pick_time") if on else ""
		if on and _actions.visible:
			_buttons.values()[0].grab_focus()
	)
	_list.toggle_mode = true
	_list.toggled.connect(func(on: bool) -> void:
		_actions.visible = on
		if on:
			_buttons.values()[0].grab_focus()
		else:
			_focus_line("")
	)
	for item in [_header, _progress, _list, _actions, _compare, _turn, _rooms, _carbon, _note, _slip, _shift, _dispatch, _light, _help, _archive, _close]:
		side.add_child(item)
	_light.toggled.connect(func(_v: bool) -> void: _paper.queue_redraw())
	_archive.pressed.connect(func() -> void: archive_requested.emit(active_clue_id))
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


func _reading() -> bool:
	if _survey or _compare.button_pressed:
		return false
	return active_clue_id in COMPLEX_DOCUMENTS or active_clue_id in WARD_DOCUMENTS or (active_clue_id in EvidenceRules.DOCUMENTS and active_clue_id != "clue_receipt")


func _at(point: Vector2) -> String:
	var page := _page_rect()
	if _reading() or not page.has_point(point) or not _paper.get_rect().has_area():
		return ""
	if _survey:
		if active_clue_id==LEDGER:
			return ""
		for id in PLAN:
			if _room_box(id,page).has_point(point):
				return id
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
	var px := maxi(1,size_px)
	while px > 10 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > box.size.x:
		px -= 1
	_paper.draw_string(font, Vector2(box.position.x, box.get_center().y + px * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, box.size.x, px, color)


func _draw_page() -> void:
	if active_clue_id.is_empty():
		return
	var doc: Dictionary = _docs_data[active_clue_id]
	var page := _page_rect()
	if page.size.y < 64.0:
		return
	var paper := Color("e1d7bc")
	var ink := Color("292724")
	var red := Color("883b2a")
	match active_clue_id:
		"clue_burnt_clipping": paper = Color("b9a481")
		"clue_cx_keycard_log": paper = Color("d6e0d7")
		"clue_cx_ward_chart": paper = Color("e5ce9f")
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
	if active_clue_id in ["clue_cx_keycard_log","clue_cx_ward_chart"]:
		var log_page := active_clue_id == "clue_cx_keycard_log"
		for i in 18:
			if log_page:
				for edge in [.054,.946]:
					_paper.draw_circle(Vector2(x+w*edge,y+h*(.08+.049*i)),w*.009,Color("574d42"))
			else:
				var row := y+h*(.315+i*.033)
				_paper.draw_line(Vector2(x+w*.045,row),Vector2(x+w*.955,row),Color("6547322c"),1.)
		if log_page:
			for i in 63:
				_paper.draw_rect(Rect2(x+w*(.09+i*.008),y+h*.849,w*(.002+.004*absf(sin(i*43.))),h*.061),ink)
		else:
			for radius in [.089,.078]:
				_paper.draw_arc(Vector2(x+w*.78,y+h*.85),w*radius,0,TAU,64,red,1.5*_zoom,true)
			_ink("1978",Rect2(x+w*.724,y+h*.823,w*.12,h*.055),int(h*.032),red)
			for i in 64:
				var a := Vector2(x+w*(.10+.008*i),y+h*(.86+.036*sin(i*.84)*cos(i*.37)))
				var b := Vector2(x+w*(.10+.008*(i+1)),y+h*(.86+.036*sin((i+1)*.84)*cos((i+1)*.37)))
				_paper.draw_line(a,b,Color("253e58"),1.4*_zoom,true)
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
	if _survey:
		if active_clue_id==LEDGER:
			_carbon.draw_sheet(_paper,page)
			return
		_draw_plan(page)
		return
	if active_clue_id==CaseState.SLIP:
		_draw_roof(page)
	if CaseState.TOWER_PAIRS.has(active_clue_id):
		_draw_pair(page)
	var header_width := w * .84
	if active_clue_id == "clue_police_file":
		header_width = w * .64
		var photo := Rect2(x+w*.74, y+h*.066, h*.15, h*.20)
		_paper.draw_rect(photo.grow(h*.01), Color("fcf6e3"))
		_paper.draw_texture_rect(MISSING_PHOTO, photo, false)
	_ink(doc.get("code", "4B   /   12 XI"),Rect2(x+w*.08,y+h*.058,header_width,h*.05),int(h*.027),red)
	_ink(_t(doc.header_key),Rect2(x+w*.08,y+h*.12,header_width,h*.06),int(h*.038),ink)
	_ink(_t(doc.body_key),Rect2(x+w*.08,y+h*.20,header_width,h*.07),int(h*.028),ink)
	_paper.draw_line(Vector2(x+w*.08,y+h*.29),Vector2(x+w*.92,y+h*.29),ink,2*_zoom)
	if _reading():
		var face := preload("res://assets/fonts/LiberationMono-Regular.ttf")
		var prose := _t("paper."+active_clue_id)
		var px := maxi(1,roundi(h*.024))
		var available := .46 if active_clue_id in ["clue_cx_keycard_log","clue_cx_ward_chart"] else .56
		while px>1 and face.get_multiline_string_size(prose,HORIZONTAL_ALIGNMENT_LEFT,w*.82,px).y>h*available:
			px -= 1
		_paper.draw_multiline_string(face,Vector2(x+w*.09,y+h*.35),prose,HORIZONTAL_ALIGNMENT_LEFT,w*.82,px,-1,Color("253043"))
		return
	for hs in doc.hotspots:
		var uv := _line_rect(hs)
		var box := Rect2(page.position+uv.position*page.size,uv.size*page.size)
		var marked := verified_hotspots.has(hs.id) and active_clue_id not in EvidenceRules.DOCUMENTS
		if _hover == hs.id:
			_paper.draw_rect(box, Color("f4ac412e"))
		var faded: bool = hs.id == "hs_ks78" and not _light.button_pressed and not verified_hotspots.has(hs.id)
		_ink(_t(hs.label_key),box.grow(-w*.016),int(h*.031), Color("878379") if faded else Color("293f59"))
		_paper.draw_line(Vector2(box.position.x,box.end.y),box.end,red if marked else Color("795d4d77"),(3 if marked else 1)*_zoom)

func _set_survey(enabled: bool) -> void:
	_survey = enabled
	_hover = ""
	_drag = false
	_zoom = 1.
	_pan = Vector2.ZERO
	_list.visible = not enabled and not _reading()
	_actions.visible = _list.visible and _list.button_pressed
	_rooms.visible = enabled and active_clue_id!=LEDGER
	_carbon.visible = enabled and active_clue_id==LEDGER
	_progress.hide()
	_turn.text = _t("fire.back" if enabled else "fire.flip")
	_header.text = _t("fire.survey" if enabled else _docs_data[active_clue_id].header_key)
	_note.text = ""
	if active_clue_id==LEDGER:
		_turn.text = _t("fire.back" if enabled else "carbon.open")
		if enabled:
			_header.text = _t("carbon.title")
			_carbon.refresh()
			if not _carbon.buttons.rotate.disabled:
				_carbon.buttons.rotate.grab_focus()
		_paper.queue_redraw()
		return
	if enabled:
		var gs := get_node("/root/GameSession")
		var route: String = gs.case_state.fire_origin_route
		_note.text = _t("fire.pick" if route.is_empty() else "fire.finding."+route)
		var index := 0
		for id in PLAN:
			index += 1
			var choice := _rooms.get_node(id) as Button
			choice.text = "%02d    %s" % [index,_t(gs.case_data.get_room(id).name_key)]
			choice.disabled = not route.is_empty()
		if route.is_empty():
			_rooms.get_child(0).grab_focus()
	_paper.queue_redraw()


func _pin_room(id: String) -> bool:
	if not visible or not _survey or not PLAN.has(id):
		return false
	var gs := get_node("/root/GameSession")
	var st: CaseState = gs.case_state
	if not st.fire_origin_route.is_empty():
		return false
	if CaseState.fire_route(st.discovered_clues).is_empty():
		_note.text = _t("fire.missing")
		return false
	var result: Dictionary = gs.dispatch({"type":"locate_fire","room":id})
	if not result.ok:
		_note.text = _t("fire.wrong")
		return false
	_set_survey(true)
	_turn.grab_focus()
	return true


func _room_box(id: String, page: Rect2) -> Rect2:
	var room: Rect2 = PLAN[id]
	var scale_m := page.size.x*.82/10.25
	var start := page.position + page.size*Vector2(.09,.3)
	return Rect2(start+(room.position+Vector2(4,6.25))*scale_m,room.size*scale_m)


func _draw_plan(page: Rect2) -> void:
	var blue := Color("264253")
	var mark := Color("943728")
	var w := page.size.x
	var h := page.size.y
	var x := page.position.x
	var y := page.position.y
	var state: CaseState = get_node("/root/GameSession").case_state
	_ink("B4      /      14 XI 1978                                      02 / 02",Rect2(x+w*.08,y+h*.065,w*.84,h*.04),int(h*.025),mark)
	_ink(_t("fire.survey"),Rect2(x+w*.08,y+h*.12,w*.84,h*.05),int(h*.035),blue)
	var sub := "fire.second" if active_clue_id==REPORT else _docs_data[active_clue_id].body_key as String
	_ink(_t(sub),Rect2(x+w*.08,y+h*.185,w*.84,h*.07),int(h*.026),blue)
	for i in 21:
		var at := Vector2(x+w*.09,y+h*.27)
		_paper.draw_line(at+Vector2.RIGHT*w*.041*i,at+Vector2(w*.041*i,h*.62),Color("33567422"),_zoom)
		_paper.draw_line(at+Vector2.DOWN*h*.031*i,at+Vector2(w*.82,h*.031*i),Color("33567422"),_zoom)
	var index := 0
	for id in PLAN:
		index += 1
		var box := _room_box(id,page)
		if id == _hover:
			_paper.draw_rect(box,Color("cf9b4466"))
		_paper.draw_rect(box,blue,false,2.5*_zoom)
		_ink("%02d"%index,Rect2(box.get_center()-Vector2(w*.038,h*.028),Vector2(w*.09,h*.056)),int(h*.045),blue)
		if id=="hydrotherapy" and not state.fire_origin_route.is_empty():
			_paper.draw_arc(box.get_center(),w*.085,0.,TAU,48,mark,3.*_zoom,true)
	# Intake threshold, office, hydrotherapy, observation and archive doors.
	var start := _room_box("hydrotherapy",page).position
	var unit := w*.82/10.25
	for door: Vector3 in [Vector3(2.5,1.45,1),Vector3(5.5,2.25,1),Vector3(4.,0.,0),Vector3(8.,0.,0)]:
		var center := start+Vector2(door.x,door.y)*unit
		var axis := Vector2.DOWN if door.z>0 else Vector2.RIGHT
		_paper.draw_line(center-axis*.5*unit,center+axis*.5*unit,Color("e1d7bc"),4.*_zoom)
		_paper.draw_line(center-axis*.5*unit,center-axis*.5*unit+axis.rotated(PI/2.)*unit,blue,_zoom)
	var origin := Vector2(x+w*.11,y+h*.91)
	_paper.draw_line(origin,origin+Vector2.RIGHT*unit*2.,blue,2.*_zoom)
	for i in 3:
		var tick := origin+Vector2.RIGHT*unit*i
		_paper.draw_line(tick-Vector2.DOWN*4.*_zoom,tick+Vector2.DOWN*4.*_zoom,blue,_zoom)
	_ink("2 m",Rect2(origin+Vector2(unit*2.2,-.02*h),Vector2(w*.2,h*.04)),int(h*.022),blue)


func _draw_roof(page: Rect2) -> void:
	var blue := Color("284663")
	var rust := Color("973e2e")
	var w := page.size.x
	var h := page.size.y
	var state: CaseState = get_node("/root/GameSession").case_state
	var sheet := Rect2(page.position+page.size*Vector2(.07,.59),page.size*Vector2(.86,.33))
	_paper.draw_rect(sheet,blue,false,2*_zoom)
	for i in 2:
		var x := sheet.position.x+w*(.04+.43*i)
		var y := sheet.position.y
		var width := w*.35
		var col := rust if i==1 and state.traced_call else blue
		_ink(_t("relay.water" if i==0 else "relay.service"),Rect2(x,y+.02*h,width,.06*h),int(h*.027),col)
		_paper.draw_rect(Rect2(x,y+.09*h,width,.145*h),col,false,2*_zoom)
		for k in range(1,9):
			var a := Vector2(x+k*width/9,y+.09*h)
			_paper.draw_line(a,a+Vector2.DOWN*.145*h,col,_zoom)
		_ink("A" if i==0 else "B",Rect2(x,y+.24*h,width,.062*h),int(h*.036),col)
		if i==1 and state.rescue!="unresolved":
			_paper.draw_arc(Vector2(x+.027*w,y+.272*h),w*.049,0,TAU,36,rust,2*_zoom,true)


func _show_pair(st: CaseState, wrong := false) -> void:
	var pair: Dictionary = CaseState.TOWER_PAIRS[active_clue_id]
	var done := st.tower_matches.has(active_clue_id)
	if done:
		verified_hotspots[pair.answer] = true
		if _actions.visible:
			_buttons[pair.answer].grab_focus()
		_hover = pair.answer
	_update_marks()
	_progress.text = "01   /   01" if done else "00   /   01"
	var suffix := ".question"
	if done:
		suffix = ".done"
	elif not st.is_clue_discovered(pair.source):
		suffix = ".need"
	elif wrong:
		suffix = ".wrong"
	_note.text = _t(pair.fact+suffix)


func _draw_pair(page: Rect2) -> void:
	var pair: Dictionary = CaseState.TOWER_PAIRS[active_clue_id]
	var st: CaseState = get_node("/root/GameSession").case_state
	var ink := Color("304555")
	var accent := Color("973f28")
	var w := page.size.x
	var h := page.size.y
	var origin := page.position + Vector2(w*.08,h*.63)
	var stroke := maxf(1.5,w*.005)
	_paper.draw_rect(Rect2(origin,Vector2(w*.84,h*.29)),ink,false,stroke)
	if active_clue_id == CaseState.ORDER:
		for branch in 2:
			var base := origin + Vector2(w*.14,h*(.06+.09*branch))
			_ink("AB"[branch],Rect2(base-Vector2(w*.09,h*.03),Vector2(w*.08,h*.06)),int(.037*h),ink)
			for side in [0,1]:
				var end := base + Vector2(w*(.21+side*.17),0)
				_paper.draw_line(end,base+Vector2(w*side*.62,0),ink,stroke)
				_paper.draw_circle(end,stroke*2.4,ink)
			_paper.draw_line(base+Vector2(.21*w,0),base+Vector2(.38*w,-h*.04 if branch==0 else 0.0),accent,stroke*1.4)
	else:
		for part in 2:
			var center := origin + Vector2(w*(.2+.43*part),h*.102)
			_ink("0"+str(part+1),Rect2(center-Vector2(.17*w,.045*h),Vector2(.08*w,.09*h)),int(h*.032),ink)
			if part==0:
				for sign_y in [-1,1]:
					var y: float = sign_y*h*.05
					_paper.draw_line(center+Vector2(-.064*w,y),center+Vector2(.064*w,y),ink,stroke*2)
				_paper.draw_line(center-Vector2(0,h*.05),center+Vector2(0,h*.05),ink,stroke*4)
			else:
				for turn in 8:
					_paper.draw_arc(center+Vector2((turn-3.5)*w*.022,0),.049*w,0,TAU,32,accent,stroke,true)
	var label := _t(pair.fact+".source" if st.is_clue_discovered(pair.source) else pair.fact+".need")
	_ink(label,Rect2(origin+Vector2(.036*w,.20*h),Vector2(.77*w,.072*h)),int(h*.028),accent)


func back() -> void:
	if _zoom>1.:
		_zoom = 1.
		_pan = Vector2.ZERO
		_drag = false
		_paper.queue_redraw()
	elif _survey:
		_set_survey(false)
	else:
		close_document()
