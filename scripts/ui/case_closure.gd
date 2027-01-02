class_name CaseClosureScreen
extends Control

## Official Case 4B Closure & S/A/B Evaluation Rank screen.

signal ending_committed(run: Dictionary)

var bench: CustodyBench
var _exhibit := ReportExhibit.new()
var _return := Button.new()
var _report: CenterContainer
var _title_lbl: Label = null
var _rank_lbl: Label = null
var _summary_lbl: Label = null
var _stats_lbl: Label = null
var _again_btn: Button = null
var _ticket: Control
var _choices := VBoxContainer.new()
var _next: Button
var _lift := 0.0
var _export_btn: Button
var _menu_btn: Button = null
var _last_result: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	if has_node("/root/I18n"):
		get_node("/root/I18n").locale_changed.connect(func(_l: String) -> void:
			if visible:
				show_result(_last_result)
		)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.05, 0.96)
	add_child(bg)

	var center := CenterContainer.new()
	_report = center
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation",0)
	center.add_child(spread)
	spread.add_child(_exhibit)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 380)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.10, 0.14, 0.98)
	st.border_color = Color(0.75, 0.62, 0.34, 0.95)
	st.border_width_top = 5
	st.set_corner_radius_all(0)
	panel.add_theme_stylebox_override("panel", st)
	spread.add_child(panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 32)
	m.add_theme_constant_override("margin_right", 32)
	m.add_theme_constant_override("margin_top", 28)
	m.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 11)
	m.add_child(v)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 28)
	v.add_child(_title_lbl)

	_rank_lbl = Label.new()
	_rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rank_lbl.add_theme_font_size_override("font_size", 22)
	v.add_child(_rank_lbl)

	_summary_lbl = Label.new()
	_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_lbl.add_theme_font_size_override("font_size", 16)
	v.add_child(_summary_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.add_theme_font_size_override("font_size", 15)
	_stats_lbl.modulate = Color(0.76, 0.86, 0.95)
	v.add_child(_stats_lbl)

	_ticket = Control.new()
	_ticket.custom_minimum_size.y = 88
	_ticket.draw.connect(_draw_return)
	v.add_child(_ticket)

	v.add_child(_choices)
	for id in ["sealed","sampled","go_public","seal_file"]:
		var button := Button.new()
		button.name = id
		button.custom_minimum_size.y = 42
		button.pressed.connect(_choose.bind(id))
		_choices.add_child(button)
	_next = Button.new()
	_next.custom_minimum_size.y = 42
	_next.pressed.connect(_enter_tower)
	v.add_child(_next)

	_export_btn = Button.new()
	_export_btn.pressed.connect(_export_report)
	v.add_child(_export_btn)

	v.add_child(_return)
	_return.pressed.connect(hide)
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	v.add_child(btn_row)

	_again_btn = Button.new()
	_again_btn.custom_minimum_size = Vector2(200, 42)
	_again_btn.pressed.connect(func() -> void:
		if has_node("/root/GameSession"):
			var gs := get_node("/root/GameSession")
			gs.deploy_investigation(str(gs.active_case_id))
		get_tree().change_scene_to_file("res://scenes/game/case_4b_main.tscn")
	)
	btn_row.add_child(_again_btn)

	_menu_btn = Button.new()
	_menu_btn.custom_minimum_size = Vector2(200, 42)
	_menu_btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	)
	btn_row.add_child(_menu_btn)


func _draw_return() -> void:
	var t := _ticket
	var w := t.size.x
	var font := get_theme_default_font()
	var i18n := get_node("/root/I18n")
	var ink := Color("263751")
	t.draw_rect(Rect2(0,0,w,88),Color("c7c6ad"))
	for x in range(10,int(w),16):
		t.draw_circle(Vector2(x,6),2,Color("282d34"))
	for y in [34,56,78]:
		t.draw_line(Vector2(18,y),Vector2(w-18,y),Color(0.25,0.26,0.37,0.28))
	t.draw_line(Vector2(200,12),Vector2(200,82),Color("9e6257"))
	var code: String = i18n.t("timeline.return")
	t.draw_set_transform(Vector2(185,0),-0.035,Vector2(-1,1))
	t.draw_string(font,Vector2(0,55),code,HORIZONTAL_ALIGNMENT_CENTER,160,21,ink)
	t.draw_set_transform(Vector2.ZERO)
	t.draw_string(font,Vector2(205,33),i18n.t("timeline.operator"),HORIZONTAL_ALIGNMENT_CENTER,w-216,15,ink)
	t.draw_string(font,Vector2(205,69),code,HORIZONTAL_ALIGNMENT_CENTER,w-216,23,ink)
	var edge := w*(1.0-_lift)
	if edge > 0:
		t.draw_rect(Rect2(0,0,edge,88),Color("885539"))
		t.draw_rect(Rect2(maxf(0,edge-8),0,minf(edge,8),88),Color("53372d"))
		if edge > 160:
			t.draw_string(font,Vector2(22,53),"B4    /    017",HORIZONTAL_ALIGNMENT_LEFT,135,20,Color("ebdfc2"))


func _enter_tower() -> void:
	var gs := get_node("/root/GameSession")
	if gs.active_case_id != "case_02_karasu" or not gs.case_state.report_submitted:
		return
	if gs.advance_story():
		get_tree().change_scene_to_file("res://scenes/game/case_4b_main.tscn")


func _choose(id: String) -> void:
	var gs := get_node("/root/GameSession")
	if gs.active_case_id=="case_01_4b" and id in ["sealed","sampled"]:
		if is_instance_valid(bench):
			return
		_report.hide()
		bench = CustodyBench.new()
		bench.choice = id
		bench.cancelled.connect(_close_bench)
		bench.accepted.connect(_handoff)
		add_child(bench)
	elif gs.active_case_id=="case_03_relay" and gs.finalize_story(id):
		show_result(_last_result)
		ending_committed.emit(gs.case_state.story)
	else:
		_summary_lbl.text = get_node("/root/I18n").t("save.fail")


func _export_report() -> void:
	var gs := get_node("/root/GameSession")
	var choice: String = gs.case_state.story.get("final_choice","")
	var result := DossierExporter.export_case_dossier(gs.case_state,gs.case_data,choice if not choice.is_empty() else "pending")
	_export_btn.text = get_node("/root/I18n").t("closure.exported" if result.ok else "closure.write_error")
	if result.ok:
		_export_btn.tooltip_text = ProjectSettings.globalize_path("user://exports/")


func show_result(result: Dictionary) -> void:
	_last_result = result
	visible = true
	var i18n := get_node_or_null("/root/I18n")
	var gs := get_node_or_null("/root/GameSession")
	if i18n == null:
		return

	_return.visible = gs!=null and gs.active_case_id=="case_01_4b" and gs.case_state.report_submitted
	_return.text = i18n.t("file.return")
	_exhibit.visible = gs!=null and gs.case_state!=null and gs.case_state.report_submitted
	if _exhibit.visible:
		_exhibit.populate(gs.case_state)
	var rank := str(result.get("rank", "B"))
	if gs != null and gs.case_data != null and not gs.case_data.title_key.is_empty():
		_title_lbl.text = i18n.t(gs.case_data.title_key)
	else:
		_title_lbl.text = i18n.t("closure.title")
	_rank_lbl.text = i18n.t("closure.rank", {"rank": rank})
	match rank:
		"S":
			_rank_lbl.modulate = Color(1.0, 0.85, 0.35)
			_summary_lbl.text = i18n.t("closure.summary_s")
		"A":
			_rank_lbl.modulate = Color(0.75, 0.88, 1.0)
			_summary_lbl.text = i18n.t("closure.summary_a")
		_:
			_rank_lbl.modulate = Color(0.84, 0.68, 0.52)
			_summary_lbl.text = i18n.t("closure.summary_b")

	if gs != null and gs.case_state != null and not gs.case_state.radio_test.origin.is_empty():
		_summary_lbl.text += "\n" + i18n.t("supply.result", {"room":i18n.t("room." + gs.case_state.radio_test.origin)})
	if gs != null and gs.case_state != null and gs.case_data.statements.has("k_s2"):
		if gs.case_data.statements.k_s2.routes.has(gs.case_state.testimony.get("k_s2", [])):
			_summary_lbl.text += "\n" + i18n.t("closure.statement")
	if gs != null and gs.case_state != null and gs.case_state.attendant_cleared:
		_summary_lbl.text += "\n"+i18n.t("shift.correct")
	if gs != null and gs.active_case_id == "case_03_relay":
		_summary_lbl.text += "\n"+i18n.t("relay."+gs.case_state.rescue)
		if gs.case_state.confirmed_statement("n_return"):
			_summary_lbl.text += "\n"+i18n.t("interrog.n.finding")
	if gs != null and gs.case_state != null:
		var incident := preload("res://scripts/game/night_watch.gd").outcome(gs.case_state)
		if not incident.is_empty():
			_summary_lbl.text += "\n"+i18n.t("night.end."+incident)
	_stats_lbl.text = i18n.t("closure.stats", {
		"clues": int(result.get("clues_found", 0)),
		"total_clues": int(result.get("total_clues", 10)),
		"badges": int(result.get("badges_earned", 0)),
		"total_badges": int(result.get("total_badges", 6)),
		"photos": int(result.get("photos_taken", 0)),
		"surges": int(result.get("surges_survived", 0)),
	})
	var reveal: bool = gs != null and gs.active_case_id == "case_02_karasu" and gs.case_state.report_submitted
	_choices.hide()
	if gs != null and gs.case_state != null and gs.case_state.report_submitted:
		var run: Dictionary = gs.case_state.story
		var custody: bool = gs.active_case_id=="case_01_4b" and StoryRun.valid(run)
		var final := StoryRun.complete(run)
		_choices.visible = custody or (final and run.final_choice.is_empty())
		if _choices.visible:
			_summary_lbl.text += "\n"+i18n.t("story.custody" if custody else "story.review")
			for button in _choices.get_children():
				button.visible = (str(button.name) in StoryRun.CHOICES) != custody
				button.text = i18n.t("story."+str(button.name))
		elif final:
			_summary_lbl.text = StoryRun.epilogue(run,i18n)
	_next.visible = reveal
	_ticket.visible = reveal
	if reveal:
		_next.text = i18n.t("timeline.next")
		_ticket.queue_redraw()
		if _lift == 0.0:
			var tween := create_tween()
			tween.tween_method(func(progress: float) -> void:
				_lift = progress
				_ticket.queue_redraw()
			, 0.0, 1.0, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_export_btn.text = i18n.t("closure.export_btn")
	_again_btn.text = i18n.t("closure.play_again")
	_menu_btn.text = i18n.t("closure.main_menu")


func _close_bench() -> void:
	var option := bench.choice
	bench.hide()
	bench.queue_free()
	bench = null
	_report.show()
	_choices.get_node(option).grab_focus()


func _handoff(option: String) -> void:
	if get_node("/root/GameSession").advance_story(option):
		get_tree().change_scene_to_file("res://scenes/game/case_4b_main.tscn")
	else:
		_close_bench()
		_summary_lbl.text = get_node("/root/I18n").t("save.fail")
