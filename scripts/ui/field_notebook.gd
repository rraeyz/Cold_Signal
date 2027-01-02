class_name FieldNotebookOverlay
extends PanelContainer

## Quick Field Notebook (`J` key) side-drawer:
## Lets detectives jot rapid field notes onto the Evidence Board, inspect captured
## EVP transcripts, and request 3-Tier Spoiler-Free Progressive Hints (`H`) without
## opening the full Corkboard.

signal closed()
signal replay_voice
var _listen := Button.new()
var _leaf := Label.new()
var _opening: Tween
const MONO := preload("res://assets/fonts/LiberationMono-Regular.ttf")
const BOLD := preload("res://assets/fonts/LiberationMono-Bold.ttf")

var is_open: bool = false
var album := preload("res://scripts/ui/print_album.gd").new()
var _album_button := Button.new()
var _pair := preload("res://scripts/ui/source_pair.gd").new()
var _compare_button := Button.new()
var _hint_stage := ""
var _pages := VBoxContainer.new()
var _awaiting_reply := false
var current_hint_tier: int = 0

var _samples := VBoxContainer.new()
var _deck := AudioStreamPlayer.new()
var _title_lbl: Label = null
var _note_input: LineEdit = null
var _add_btn: Button = null
var _ash := VBoxContainer.new()
var _diagram := preload("res://scripts/ui/ash_diagram.gd").new()
var _ash_label := Label.new()
var _west := Button.new()
var _east := Button.new()
var _goals: ObjectiveRules
var _comparison := VBoxContainer.new()
var _question := Label.new()
var _minutes := LineEdit.new()
var _verify := Button.new()
var _match_echo_btn := Button.new()
var _echo_row := HBoxContainer.new()
var _echo_line := Label.new()
var _notes_log: RichTextLabel = null
var _hint_btn: Button = null
var _hint_lbl: Label = null
var _close_btn: Button = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	anchor_left = 0.505
	anchor_right = 0.98
	anchor_top = 0.055
	anchor_bottom = 0.945
	visible = false
	var cover := StyleBoxFlat.new()
	cover.bg_color = Color("29241d")
	cover.set_content_margin_all(8.)
	cover.shadow_size = 18
	cover.shadow_offset = Vector2(-6,7)
	add_theme_stylebox_override("panel",cover)
	_build_ui()
	resized.connect(queue_redraw)


func _draw() -> void:
	var r := Rect2(Vector2(14,8),size-Vector2(23,18))
	draw_rect(r,Color("d3c49f"))
	draw_rect(Rect2(28,10,5,size.y-18),Color("58463530"))
	draw_line(Vector2(46,12),Vector2(46,size.y-10),Color("ac503c88"),1.)
	for i in range(38,int(size.y)-30,36):
		draw_circle(Vector2(26,i),5.,Color("382f22"))
		draw_line(Vector2(3,i+2),Vector2(26,i+2),Color("140e09aa"),5.)
		draw_line(Vector2(3,i),Vector2(26,i),Color("847869"),4.)
		draw_line(Vector2(4,i-1),Vector2(26,i-1),Color("dfd6c3"),1.)
	draw_line(Vector2(51,59),Vector2(size.x-25,59),Color("934936"),2.)



func _build_ui() -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 47)
	m.add_theme_constant_override("margin_right", 18)
	m.add_theme_constant_override("margin_top", 16)
	m.add_theme_constant_override("margin_bottom", 16)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.add_theme_font_override("font",BOLD)
	_title_lbl.add_theme_color_override("font_color",Color("342d25"))
	_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.pressed.connect(close_notebook)
	_compare_button.toggle_mode = true
	head.add_child(_compare_button)
	_compare_button.toggled.connect(_spread)
	head.add_child(_close_btn)

	_album_button.toggle_mode = true
	head.add_child(_album_button)
	_album_button.toggled.connect(func(on: bool) -> void:
		if on:
			_compare_button.button_pressed = false
		_compare_button.disabled = on
		album.visible = on
		_pages.visible = not on
	)
	album.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(album)
	album.knock_requested.connect(_answer)
	_leaf.add_theme_font_override("font",BOLD)
	_leaf.add_theme_font_size_override("font_size",14)
	_leaf.add_theme_color_override("font_color",Color("823a2d"))
	v.add_child(_leaf)
	_pages.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(_pages)
	v.add_child(_pair)
	_pair.hide()
	v = _pages
	var add_row := HBoxContainer.new()
	add_row.add_theme_constant_override("separation", 6)

	_note_input = LineEdit.new()
	_note_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note_input.text_submitted.connect(func(_t: String) -> void: _on_add_note())
	add_row.add_child(_note_input)

	_add_btn = Button.new()
	_add_btn.pressed.connect(_on_add_note)
	add_row.add_child(_add_btn)

	v.add_child(_listen)
	_listen.pressed.connect(func() -> void:
		close_notebook()
		replay_voice.emit()
	)
	v.add_child(_samples)
	_deck.bus = &"Room_Dry"
	_deck.volume_db = -5.
	add_child(_deck)
	v.add_child(_comparison)
	_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_comparison.add_child(_question)
	var answer := HBoxContainer.new()
	_comparison.add_child(answer)
	_minutes.max_length = 3
	_minutes.size_flags_horizontal = SIZE_EXPAND_FILL
	answer.add_child(_minutes)
	answer.add_child(_verify)
	_minutes.text_submitted.connect(func(_value: String) -> void: _compare_interval())
	_verify.pressed.connect(_compare_interval)
	_match_echo_btn.visible = false
	_match_echo_btn.toggle_mode = true
	_match_echo_btn.toggled.connect(_toggle_echo)
	v.add_child(_match_echo_btn)
	_echo_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_echo_line)
	v.add_child(_echo_row)
	for id in ["door","bed","radio"]:
		var source := Button.new()
		source.name = id
		source.size_flags_horizontal = SIZE_EXPAND_FILL
		source.pressed.connect(_place_echo.bind(id))
		_echo_row.add_child(source)
	_toggle_echo(false)
	v.add_child(_ash)
	_ash_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ash.add_child(_ash_label)
	var map_row := HBoxContainer.new()
	_ash.add_child(map_row)
	_diagram.custom_minimum_size = Vector2(78,144)
	_diagram.size_flags_horizontal = SIZE_EXPAND_FILL
	map_row.add_child(_west)
	map_row.add_child(_diagram)
	map_row.add_child(_east)
	_west.pressed.connect(_mark_direction.bind("hydro"))
	_east.pressed.connect(_mark_direction.bind("intake"))
	_notes_log = RichTextLabel.new()
	_notes_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_notes_log.bbcode_enabled = true
	_notes_log.meta_clicked.connect(_reopen_pair)
	_notes_log.add_theme_font_override("normal_font",MONO)
	_notes_log.add_theme_font_override("italics_font",BOLD)
	_notes_log.add_theme_font_override("bold_font",BOLD)
	_notes_log.add_theme_font_size_override("normal_font_size",16)
	_notes_log.add_theme_color_override("default_color",Color("252c32"))
	_notes_log.add_theme_constant_override("line_separation",5)
	v.add_child(_notes_log)
	_pages.get_parent().add_child(add_row)

	v.add_child(HSeparator.new())

	_hint_btn = Button.new()
	_hint_btn.custom_minimum_size = Vector2(0, 36)
	_hint_btn.pressed.connect(request_next_hint)
	v.add_child(_hint_btn)

	_hint_lbl = Label.new()
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.add_theme_font_size_override("font_size", 13)
	for item in [_hint_lbl,_question,_echo_line,_ash_label]:
		item.add_theme_color_override("font_color",Color("562e23"))
	v.add_child(_hint_lbl)


func toggle_notebook() -> void:
	if is_open:
		close_notebook()
	else:
		open_notebook()


func _toggle_echo(on: bool) -> void:
	_echo_line.visible = on
	_echo_row.visible = on
	if on:
		var lang := get_node("/root/I18n")
		_echo_line.text = lang.t("echo.where")
		for choice in _echo_row.get_children():
			choice.text = lang.t("echo."+str(choice.name))


func _place_echo(source: String) -> void:
	if not is_open or not _echo_row.is_visible_in_tree():
		return
	var gs := get_node("/root/GameSession")
	var result: Dictionary = gs.dispatch({"type":"match_archive_echo","source":source})
	if result.ok:
		gs.play_ui_sound("ui_pin_card")
		refresh_notes()
	elif source in ["door","radio"]:
		_echo_line.text = get_node("/root/I18n").t("echo.wrong."+source)


func _answer() -> void:
	var gs := get_node("/root/GameSession")
	var state: CaseState = gs.case_state
	if _awaiting_reply or not album.complete(state) or state.board_cards.has("note:answer_4b"):
		return
	_awaiting_reply = true
	close_notebook()
	gs.play_ui_sound("sfx_wood_knock")
	await get_tree().create_timer(9.,false).timeout
	_awaiting_reply = false
	if gs.case_state != state or state.report_submitted:
		return
	gs.play_ui_sound("sfx_wood_knock")
	var line: String = get_node("/root/I18n").t("keepsake.echo")
	gs.dispatch({"type":"add_note","note_id":"answer_4b","text":line})
	gs.toast_requested.emit(line,false)
	if is_open:
		refresh_notes()


func _spread(on: bool) -> void:
	anchor_left = .02 if on else .505
	offset_left = 0.
	offset_right = 0.
	_pages.visible = not on
	_pair.visible = on
	_album_button.disabled = on
	_compare_button.text = get_node("/root/I18n").t("folio.back" if on else "folio.compare")
	if on:
		_pair.bind_sources(get_node("/root/GameSession").case_state)


func open_notebook() -> void:
	_compare_button.button_pressed = false
	_hint_lbl.text = ""
	_hint_stage = ""
	_album_button.button_pressed = false
	is_open = true
	_minutes.clear()
	visible = true
	refresh_notes()
	_notes_log.scroll_to_line(0)
	if _opening and _opening.is_valid():
		_opening.kill()
	pivot_offset = Vector2(size.x,size.y*.9)
	rotation = 0.
	scale = Vector2.ONE
	if not get_node("/root/GameSession").settings.get("steady_lights",false):
		_opening = create_tween().set_parallel()
		_opening.tween_property(self,"rotation",0.,.22).from(.055).set_trans(Tween.TRANS_SINE)
		_opening.tween_property(self,"scale",Vector2.ONE,.22).from(Vector2(.94,.94)).set_trans(Tween.TRANS_SINE)


func close_notebook() -> void:
	if not is_open:
		return
	_deck.stop()
	is_open = false
	visible = false
	closed.emit()


func _reopen_pair(link: Variant) -> void:
	var gs := get_node("/root/GameSession")
	var index := str(link).to_int()
	if index<0 or index>=gs.case_state.board_notes.size():
		return
	var sources: Variant = gs.case_state.board_notes[index].get("sources")
	if gs.case_state.valid_pair(sources):
		_compare_button.button_pressed = true
		_pair.restore_pair(sources)


func _on_add_note() -> void:
	var txt := _note_input.text.strip_edges()
	if txt.is_empty():
		return
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		var action := {"type":"add_note","text":txt}
		if _pair.visible:
			action.sources = _pair.current()
		if not gs.dispatch(action).ok:
			return
	_note_input.text = ""
	refresh_notes()
	if _pair.visible:
		_compare_button.button_pressed = false
	# Rich text wraps only after the two sheets have collapsed to drawer width.
	_reveal_entry()


func _reveal_entry() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_open and _pages.visible:
		var bar := _notes_log.get_v_scroll_bar()
		bar.value = bar.max_value


var _dispatch := DispatchHintService.new()


func request_next_hint() -> String:
	var gs := get_node("/root/GameSession")
	if gs.case_state != null and not gs.case_state.field_question().is_empty():
		return field_hint()
	if gs.case_data != null and gs.case_data.rules_version == 2:
		var hint := _dispatch.request(gs.case_data,gs.case_state)
		var text: String = get_node("/root/I18n").t(hint.key)
		_hint_lbl.text = text
		return text
	current_hint_tier = (current_hint_tier % 3) + 1
	var hint_text := get_progressive_hint(current_hint_tier)
	if _hint_lbl != null:
		_hint_lbl.text = hint_text
	return hint_text


func field_hint() -> String:
	var key: String = get_node("/root/GameSession").case_state.field_question()
	var trn := get_node("/root/I18n")
	if key!=_hint_stage:
		current_hint_tier = 0
		_hint_stage = key
	current_hint_tier = mini(current_hint_tier+1,2)
	_hint_lbl.text = trn.t(key if current_hint_tier==1 else "method."+key)
	_hint_btn.text = trn.t("folio.method" if current_hint_tier==1 else "folio.repeat")
	return _hint_lbl.text


func get_progressive_hint(tier: int) -> String:
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null or gs.case_data == null or gs.case_state == null:
		return "Explore rooms and inspect clues with [E]."
	if gs.case_data.rules_version == 2:
		return i18n.t(DispatchHintService.get_next_hint(gs.case_data,gs.case_state,Vector3.ZERO,tier).key)
	if DeductionEngine.is_ready_to_deduce(gs.case_data, gs.case_state):
		return i18n.t("hint.ready_for_report")
	var missing_clue: Dictionary = {}
	for c in gs.case_data.clues:
		if not gs.case_state.is_clue_discovered(str(c["id"])):
			missing_clue = c as Dictionary
			break
	if missing_clue.is_empty():
		return i18n.t(DispatchHintService.get_next_hint(gs.case_data, gs.case_state).key)

	var room := str(missing_clue.get("room", "hallway"))
	var method := str(missing_clue.get("method", "inspect"))
	var title := str(i18n.call("t", str(missing_clue.get("title_key", "")))) if i18n != null else str(missing_clue.get("id", ""))
	if tier == 1:
		return str(i18n.call("t", "hint.tier1", {"count": gs.case_data.clues.size() - gs.case_state.discovered_clues.size()})) if i18n != null else "[Tier 1] Unverified evidence remains in the scene."
	elif tier == 2:
		return str(i18n.call("t", "hint.tier2", {"room": room})) if i18n != null else "[Tier 2] Search carefully in: %s" % room
	else:
		return str(i18n.call("t", "hint.tier3", {"room": room, "title": title, "method": method})) if i18n != null else "[Tier 3] In %s, examine '%s' (%s)." % [room, title, method]


func _compare_interval() -> void:
	if not is_open or not _comparison.visible:
		return
	var answer := _minutes.text.strip_edges()
	var gs := get_node("/root/GameSession")
	if not answer.is_valid_int() or not gs.dispatch({"type":"verify_ward_gap","minutes":int(answer)}).ok:
		_question.text = get_node("/root/I18n").t("ward.retry")
		_minutes.select_all()
		_minutes.grab_focus()
		return
	refresh_notes()
	_close_btn.grab_focus()


func _mark_direction(toward: String) -> void:
	if not is_open or not _ash.visible:
		return
	var gs := get_node("/root/GameSession")
	if gs.dispatch({"type":"match_ash","toward":toward}).ok:
		refresh_notes()
		_close_btn.grab_focus()
	else:
		_ash_label.text = get_node("/root/I18n").t("ash.wrong")


func _show_trace(state: CaseState, i18n: Node) -> void:
	_ash.visible = state.case_id=="case_02_karasu" and not state.ash_verified and state.is_clue_discovered("clue_k2_quarantine_line")
	if not _ash.visible:
		return
	var ready := state.ash_views.has_all(CaseState.ASH_VIEWS)
	_diagram.get_parent().visible = ready
	_east.text = i18n.t("ash.intake")
	_west.text = i18n.t("ash.hydro")
	_ash_label.text = i18n.t("ash.toward")
	if not ready:
		var labels: Array[String] = []
		for key in CaseState.ASH_VIEWS:
			labels.append(("✓ " if state.ash_views.has(key) else "□ ")+i18n.t("ash.foot" if key=="sole" else "ash."+key))
		_ash_label.text = "   ".join(labels)


func refresh_notes() -> void:
	var i18n := get_node_or_null("/root/I18n")
	_title_lbl.text = str(i18n.call("t", "notebook.title")) if i18n != null else "FIELD NOTEBOOK [J]"
	_close_btn.text = str(i18n.call("t", "ui.close")) if i18n != null else "Close"
	_add_btn.text = str(i18n.call("t", "notebook.add")) if i18n != null else "+ Pin"
	_hint_btn.text = str(i18n.call("t", "notebook.hint_btn")) if i18n != null else "Request Spoiler-Free Hint (Tier 1 -> 3)"

	var lines: Array[String] = []
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and gs.case_state != null:
		_compare_button.visible = gs.case_state.get_discovered_clue_count()>=2
		if not _compare_button.visible:
			_compare_button.button_pressed = false
		_compare_button.text = i18n.t("folio.back" if _pair.visible else "folio.compare")
		if _hint_stage!=gs.case_state.field_question():
			_hint_stage = ""
			_hint_lbl.text = ""
		elif not _hint_stage.is_empty():
			_hint_btn.text = i18n.t("folio.method" if current_hint_tier==1 else "folio.repeat")
		_leaf.text = i18n.t("leaf."+gs.active_case_id)+"     /     %02d" % gs.case_state.get_discovered_clue_count()
		_note_input.placeholder_text = i18n.t("leaf.note")
		if gs.active_case_id in ObjectiveRules.CASES and (not gs.settings.get("guided_play",false) or not gs.case_state.field_question().is_empty()) and not gs.case_state.report_submitted:
			lines.append("[i]"+i18n.field_text(question_key(gs.case_state))+"[/i]")
			lines.append("")
		var field_question := preload("res://scripts/game/night_watch.gd").question(gs.case_state)
		if gs.case_state.field_question().is_empty() and not field_question.is_empty() and not gs.free_roam and not gs.squad_save and not get_node("/root/CoopNet").is_active:
			lines.append(i18n.t(field_question))
			lines.append("")
		var reel := preload("res://scripts/game/field_recording.gd").available(gs.case_state)
		_listen.visible = not reel.is_empty() and not gs.free_roam and not gs.case_state.report_submitted
		_listen.visible = _listen.visible and (gs.settings.get("field_voice",true) or gs.settings.get("speech_text",true))
		_listen.text = i18n.t("reel.replay" if gs.settings.get("field_voice",true) else "reel.read")
		album.collect(gs.case_state)
		_album_button.visible = not album.codes.is_empty()
		_album_button.text = i18n.t("keepsake.album")+"  %02d" % album.codes.size()
		album.reply.visible = album.reply.visible and not _awaiting_reply
		if album.codes.is_empty():
			_album_button.button_pressed = false
		_show_trace(gs.case_state,i18n)
		_show_samples(gs.case_state,i18n)
		_comparison.visible = gs.case_state.can_time_seal()
		_question.text = i18n.t("ward.interval")
		_minutes.placeholder_text = i18n.t("ward.minutes")
		_verify.text = i18n.t("ward.verify")
		var can_match_echo: bool = gs.active_case_id == "case_01_4b" and gs.case_state.is_clue_discovered("clue_radio_tape") and gs.case_state.is_clue_discovered("clue_notebook") and gs.case_state.radio_test.origin.is_empty() and not gs.case_state.observations.has("archive_echo_matched")
		if not can_match_echo:
			_match_echo_btn.button_pressed = false
		if gs.case_state.observations.has("archive_echo_matched"):
			lines.append(i18n.t("echo.found"))
		_match_echo_btn.visible = can_match_echo
		_match_echo_btn.text = i18n.t("notebook.match_echo")
		if gs.active_case_id in ObjectiveRules.CASES and gs.settings.get("show_objectives", true) and (gs.active_case_id=="case_00_tutorial" or gs.settings.get("guided_play",false)):
			if _goals == null or _goals.loaded_case != gs.active_case_id:
				_goals = ObjectiveRules.new()
				_goals.load_rules(gs.case_state,i18n)
			var eval_res: Dictionary = _goals.evaluate(gs.case_state)
			_goals.sync_insights(gs.case_state, eval_res)
			for key in eval_res.leads:
				if (key == "goal.interval" and _comparison.visible) or (key == "ash.mark" and _ash.visible):
					continue
				var lead: String = i18n.t(key).replace("[","[lb]")
				lines.append("[b]◆  " + lead + "[/b]" if lines.is_empty() else "  ◇  " + lead)
			if not lines.is_empty() and not gs.case_state.board_notes.is_empty():
				lines.append("")
		if gs.active_case_id=="case_03_relay" or (gs.active_case_id=="case_02_karasu" and gs.case_state.report_submitted):
			lines.append(i18n.t("timeline.return"))
		if gs.active_case_id=="case_03_relay" and gs.case_state.relay_test.isolated:
			lines.append(i18n.t("deck.found" if gs.case_state.relay_test.verified else "deck.isolated"))
		if gs.active_case_id=="case_03_relay" and gs.case_state.traced_call:
			lines.append(i18n.t("relay."+gs.case_state.rescue))
		if gs.active_case_id=="case_02_karasu":
			if gs.case_state.ash_verified:
				lines.append(i18n.t("ash.done"))
			if gs.case_state.carbon.verified:
				lines.append(i18n.t("carbon.done"))
			elif gs.case_state.is_clue_discovered("clue_k2_melted_clock") and gs.case_state.is_clue_discovered("clue_k2_ward_broadcast"):
				lines.append(i18n.t("carbon.backup"))
		if gs.case_state.attendant_cleared:
			lines.append(i18n.t("shift.correct"))
		if not gs.case_state.shipment_proof.is_empty():
			lines.append(i18n.t("cargo."+gs.case_state.shipment_proof))
		if not gs.case_state.fire_origin_route.is_empty():
			lines.append(i18n.t("fire.finding."+gs.case_state.fire_origin_route))
		if gs.case_state.ward_gap_verified:
			lines.append(i18n.t("ward.gap"))
		if gs.case_state.is_clue_discovered("clue_stopped_clocks"):
			lines.append(i18n.t("doc.matched"))
		for insight_key in gs.case_state.resolved_insights:
			var text_line: String = i18n.t(str(insight_key)).replace("[", "[lb]")
			lines.append("✓ " + text_line)
		var sm := get_node_or_null("/root/SaveManager")
		if sm != null:
			var ng_lines: Array[String] = StoryRun.second_run_notes(sm.load_profile(), gs.case_state, i18n)
			if not ng_lines.is_empty():
				lines.append("")
				for ng_l in ng_lines:
					lines.append("[i]" + ng_l.replace("[", "[lb]") + "[/i]")
		for idx in gs.case_state.board_notes.size():
			var n: Dictionary = gs.case_state.board_notes[idx]
			if str(n.id).begins_with("print_") and album.PRINTS.has(str(n.id).trim_prefix("print_")):
				continue
			lines.append("• " + str(n.get("text", "")).replace("[","[lb]"))
			if gs.case_state.valid_pair(n.get("sources")):
				var names := _pair.citation(n.sources).replace("[","[lb]")
				lines.append("[color=#793f31][url=%d]%s[/url][/color]" % [idx,names])
	if gs!=null and gs.case_state!=null and gs.case_state.field_work and not gs.case_state.report_submitted and DeductionEngine.is_ready_to_deduce(gs.case_data,gs.case_state):
		lines.push_front("[b]"+i18n.t("folio.ready")+"[/b]")
	if lines.is_empty():
		lines.append("[i]" + i18n.t("goal.empty") + "[/i]")
	_notes_log.text = "\n".join(lines)


func _show_samples(state: CaseState, i18n: Node) -> void:
	for row in _samples.get_children():
		_samples.remove_child(row)
		row.queue_free()
	var entries := state.tension_director.samples
	_samples.visible = not entries.is_empty()
	for idx in entries.size():
		var kind: String = entries[idx]
		var row := Button.new()
		row.text = "▶  %02d    %s" % [idx+1,i18n.t("receiver."+kind)]
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.pressed.connect(_replay.bind(kind))
		_samples.add_child(row)


func _replay(kind: String) -> void:
	_deck.stream = WorldEventPlayer.CLIPS[kind]
	_deck.play()


static func question_key(state: CaseState) -> String:
	var pending := state.field_question()
	if not pending.is_empty():
		return pending
	match state.case_id:
		"case_00_tutorial":
			return "leaf.intake"
		"case_01_4b":
			if state.is_clue_discovered("clue_radio_tape") and state.is_clue_discovered("clue_police_file"):
				return "leaf.flat"
		"case_02_karasu":
			if state.ward_gap_verified:
				return "leaf.ward"
		"case_03_relay":
			if state.rescue=="confirmed":
				return "leaf.safe"
			if state.rescue=="team_sent":
				return "leaf.sent"
			if state.relay_test.verified:
				return "leaf.relay"
		"case_complex_karasu":
			if state.board_cards.has("note:double_bed"):
				return "leaf.complex"
	return "journal."+state.case_id
