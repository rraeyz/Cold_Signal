class_name InvestigationHUD
extends CanvasLayer

## Clean 2D Detective HUD: dynamic crosshair, [E] interact prompt, always-active Flashlight
## indicator, 3-tool bar, 5-LED EMF meter, Camera counter, timed 104.7 MHz radio subtitles,
## Surge alert banner, and clue/badge discovery toasts. 100% localized via I18n.

var _crosshair: ColorRect = null
var _ring := Control.new()
var _progress := 0.
var _prompt_lbl: Label = null
var _flashlight_lbl: Label = null
var _power_lbl: Label = null
var _clues_lbl: Label = null
var _board_hint_lbl: Label = null
var _slate: VBoxContainer
var _entrance_age := 0.
var _gear_time := 9.
var _snapshot: PanelContainer
var _tool_labels: Array[Label] = []
var _emf_box: HBoxContainer = null
var _emf_leds: Array[ColorRect] = []
var _emf_text: Label = null
var _cam_status_lbl: Label = null
var _surge_banner: PanelContainer = null
var _surge_lbl: Label = null
var _toast_lbl: Label = null
var _subtitle_panel: PanelContainer = null
var _subtitle_lbl: Label = null
var _room_watch_lbl: Label = null
var _cold_spot_lbl: Label = null

var _active_tool: int = FPSController.TOOL_INSPECT
var _flashlight_on: bool = true
var _uv_mode: bool = false
var _emf_level: int = 1
var _current_room_id: String = "hallway"
var _current_temp_c: float = 16.8
var _toast_timer: float = 0.0

var _radio_playing: bool = false
var _radio_elapsed: float = 0.0
var _radio_duration := 10.2
var _radio_lines: Array = []

var _goals: ObjectiveRules
var _objective_card: PanelContainer = null
var _objective_card_style: StyleBoxFlat = null
var _objective_tag_lbl: Label = null
var _objective_lbl: Label = null
var _objective_report_lbl: Label = null
var _narrative_panel: PanelContainer = null
var _narrative_tag_lbl: Label = null
var _narrative_lbl: Label = null
var _narrative_timer: float = 0.0
var _narrative_duration: float = 6.5
var _narrative_queue: Array[Dictionary] = []
var _opening_mode := false
var _status_widgets: Array[Control] = []
var _polaroid_panel: PanelContainer = null
var _polaroid_tex: TextureRect = null
var _polaroid_lbl: Label = null
var _polaroid_timer: float = 0.0
var _polaroid_total: float = 4.2
var _player_ref: FPSController = null
var _watch_elapsed: float = 0.0


func _ready() -> void:
	layer = 10
	_build_hud()
	_connect_signals()
	refresh_all()


func _build_hud() -> void:
	var root_ctl := Control.new()
	root_ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctl)

	# Top-left Diegetic Field Watch: Current Room | 03:14 | Ambient Temperature (°C).
	var top_left_box := VBoxContainer.new()
	top_left_box.anchor_left = 0.02
	top_left_box.anchor_top = 0.025
	top_left_box.anchor_right = 0.38
	top_left_box.anchor_bottom = 0.14
	top_left_box.add_theme_constant_override("separation", 4)
	root_ctl.add_child(top_left_box)

	_room_watch_lbl = Label.new()
	_room_watch_lbl.name = "RoomWatchLabel"
	_room_watch_lbl.add_theme_font_size_override("font_size", 15)
	_room_watch_lbl.modulate = Color(0.84, 0.90, 0.96, 0.92)
	top_left_box.add_child(_room_watch_lbl)

	_cold_spot_lbl = Label.new()
	_cold_spot_lbl.name = "ColdSpotLabel"
	_cold_spot_lbl.add_theme_font_size_override("font_size", 13)
	_cold_spot_lbl.modulate = Color(0.55, 0.85, 1.0, 0.95)
	_cold_spot_lbl.visible = false
	top_left_box.add_child(_cold_spot_lbl)

	# Top-right High-Contrast Bureau Objective Card + Final Report CTA.
	_objective_card = PanelContainer.new()
	_objective_card.name = "ObjectiveTrackerCard"
	_objective_card.anchor_left = 0.62
	_objective_card.anchor_right = 0.98
	_objective_card.anchor_top = 0.025
	_objective_card.anchor_bottom = 0.025
	_objective_card.grow_vertical = Control.GROW_DIRECTION_END
	_objective_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_objective_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective_card_style = StyleBoxFlat.new()
	_objective_card_style.bg_color = Color(0.068, 0.060, 0.052, 0.86)
	_objective_card_style.border_color = Color(0.76, 0.58, 0.28, 0.88)
	_objective_card_style.set_border_width_all(1)
	_objective_card_style.border_width_right = 3
	_objective_card_style.set_corner_radius_all(3)
	_objective_card_style.content_margin_left = 14
	_objective_card_style.content_margin_right = 14
	_objective_card_style.content_margin_top = 9
	_objective_card_style.content_margin_bottom = 9
	_objective_card.add_theme_stylebox_override("panel", _objective_card_style)
	root_ctl.add_child(_objective_card)

	var obj_v := VBoxContainer.new()
	obj_v.add_theme_constant_override("separation", 4)
	obj_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective_card.add_child(obj_v)

	_objective_tag_lbl = Label.new()
	_objective_tag_lbl.name = "ObjectiveTagLabel"
	_objective_tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_objective_tag_lbl.add_theme_font_size_override("font_size", 11)
	_objective_tag_lbl.modulate = Color(0.90, 0.72, 0.38, 0.94)
	_objective_tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_v.add_child(_objective_tag_lbl)

	_objective_lbl = Label.new()
	_objective_lbl.name = "ObjectiveTrackerLabel"
	_objective_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_objective_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_lbl.add_theme_font_size_override("font_size", 16)
	_objective_lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84, 1.0))
	_objective_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.82))
	_objective_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_objective_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_objective_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_v.add_child(_objective_lbl)

	_objective_report_lbl = Label.new()
	_objective_report_lbl.name = "ObjectiveReportCTA"
	_objective_report_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_objective_report_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_report_lbl.add_theme_font_size_override("font_size", 12)
	_objective_report_lbl.modulate = Color(0.76, 0.78, 0.72, 0.90)
	_objective_report_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_v.add_child(_objective_report_lbl)

	# Bottom-right MADiSON-style 2.5s Polaroid Development Reveal card.
	_polaroid_panel = PanelContainer.new()
	_polaroid_panel.name = "PolaroidRevealCard"
	_polaroid_panel.anchor_left = 0.78
	_polaroid_panel.anchor_right = 0.98
	_polaroid_panel.anchor_top = 0.62
	_polaroid_panel.anchor_bottom = 0.86
	_polaroid_panel.visible = false
	var p_style := StyleBoxFlat.new()
	p_style.bg_color = Color(0.92, 0.90, 0.85, 0.96)
	p_style.set_border_width_all(2)
	p_style.border_color = Color(0.18, 0.20, 0.24, 0.9)
	p_style.content_margin_left = 8
	p_style.content_margin_right = 8
	p_style.content_margin_top = 8
	p_style.content_margin_bottom = 14
	_polaroid_panel.add_theme_stylebox_override("panel", p_style)
	root_ctl.add_child(_polaroid_panel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	_polaroid_panel.add_child(pv)

	_polaroid_tex = TextureRect.new()
	_polaroid_tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_polaroid_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_polaroid_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pv.add_child(_polaroid_tex)

	_polaroid_lbl = Label.new()
	_polaroid_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_polaroid_lbl.add_theme_font_size_override("font_size", 11)
	_polaroid_lbl.modulate = Color(0.12, 0.14, 0.18)
	pv.add_child(_polaroid_lbl)

	# Dynamic center crosshair.
	_crosshair = ColorRect.new()
	_crosshair.name = "Crosshair"
	_crosshair.size = Vector2(5, 5)
	_crosshair.color = Color(0.88, 0.92, 0.96, 0.85)
	_crosshair.anchor_left = 0.5
	_crosshair.anchor_top = 0.5
	_crosshair.anchor_right = 0.5
	_crosshair.anchor_bottom = 0.5
	_crosshair.offset_left = -2.5
	_crosshair.offset_top = -2.5
	_crosshair.offset_right = 2.5
	_crosshair.offset_bottom = 2.5
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctl.add_child(_crosshair)

	# Center-bottom interact prompt.
	_prompt_lbl = Label.new()
	_prompt_lbl.name = "InteractPrompt"
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.anchor_left = 0.25
	_prompt_lbl.anchor_right = 0.75
	_prompt_lbl.anchor_top = 0.56
	_prompt_lbl.anchor_bottom = 0.62
	_prompt_lbl.add_theme_font_size_override("font_size", 18)
	_prompt_lbl.add_theme_constant_override("outline_size", 5)
	_prompt_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.95))
	_prompt_lbl.modulate = Color(0.95, 0.92, 0.80)
	_prompt_lbl.visible = false
	root_ctl.add_child(_prompt_lbl)
	_prompt_lbl.anchor_left = .10
	_prompt_lbl.anchor_right = .90
	_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_ctl.add_child(_ring)
	_ring.set_anchors_preset(Control.PRESET_CENTER)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_examination)

	# Top-center Surge Warning Banner.
	_surge_banner = PanelContainer.new()
	_surge_banner.name = "SurgeBanner"
	_surge_banner.anchor_left = 0.18
	_surge_banner.anchor_right = 0.82
	_surge_banner.anchor_top = 0.04
	_surge_banner.anchor_bottom = 0.11
	_surge_banner.visible = false
	var sb_style := StyleBoxFlat.new()
	sb_style.bg_color = Color("131711ce")
	sb_style.border_color = Color("b77b52")
	sb_style.border_width_left = 3
	sb_style.set_content_margin_all(7.)
	_surge_banner.add_theme_stylebox_override("panel", sb_style)
	root_ctl.add_child(_surge_banner)

	_surge_lbl = Label.new()
	_surge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_surge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_surge_lbl.add_theme_font_size_override("font_size", 18)
	_surge_lbl.modulate = Color("e4c592")
	_surge_lbl.add_theme_font_override("font",preload("res://assets/fonts/LiberationMono-Bold.ttf"))
	_surge_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_surge_banner.add_child(_surge_lbl)

	# Top-center Toast message.
	_toast_lbl = Label.new()
	_toast_lbl.name = "ToastLabel"
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.anchor_left = 0.15
	_toast_lbl.anchor_right = 0.85
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_lbl.anchor_top = 0.18
	_toast_lbl.anchor_bottom = 0.19
	_toast_lbl.add_theme_font_size_override("font_size", 17)
	_toast_lbl.modulate = Color(0.72, 0.95, 0.86)
	_toast_lbl.visible = false
	root_ctl.add_child(_toast_lbl)

	# Leave the sightline and the status stack clear.
	_narrative_panel = PanelContainer.new()
	_narrative_panel.name = "NarrativeBeatPanel"
	_narrative_panel.anchor_left = 0.16
	_narrative_panel.anchor_right = 0.84
	_narrative_panel.anchor_top = 0.76
	_narrative_panel.anchor_bottom = 0.76
	_narrative_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_narrative_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_narrative_panel.visible = false
	var nb_style := StyleBoxFlat.new()
	nb_style.bg_color = Color(0.042, 0.038, 0.033, 0.92)
	nb_style.border_color = Color(0.84, 0.62, 0.28, 0.78)
	nb_style.border_width_top = 2
	nb_style.border_width_bottom = 2
	nb_style.border_width_left = 0
	nb_style.border_width_right = 0
	nb_style.content_margin_left = 26
	nb_style.content_margin_right = 26
	nb_style.content_margin_top = 12
	nb_style.content_margin_bottom = 14
	_narrative_panel.add_theme_stylebox_override("panel", nb_style)
	root_ctl.add_child(_narrative_panel)

	var nb_v := VBoxContainer.new()
	nb_v.add_theme_constant_override("separation", 5)
	nb_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_narrative_panel.add_child(nb_v)

	_narrative_tag_lbl = Label.new()
	_narrative_tag_lbl.name = "NarrativeBeatTag"
	_narrative_tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_narrative_tag_lbl.add_theme_font_size_override("font_size", 12)
	_narrative_tag_lbl.modulate = Color(0.92, 0.72, 0.36, 0.96)
	_narrative_tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nb_v.add_child(_narrative_tag_lbl)

	_narrative_lbl = Label.new()
	_narrative_lbl.name = "NarrativeBeatBody"
	_narrative_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_narrative_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_narrative_lbl.add_theme_font_size_override("font_size", 20)
	_narrative_lbl.add_theme_color_override("font_color", Color(0.98, 0.95, 0.87, 1.0))
	_narrative_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.88))
	_narrative_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_narrative_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_narrative_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nb_v.add_child(_narrative_lbl)

	# Radio Transcript Subtitle Panel (bottom-center).
	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.name = "RadioSubtitlePanel"
	_subtitle_panel.anchor_left = 0.24
	_subtitle_panel.anchor_right = 0.76
	_subtitle_panel.anchor_top = 0.78
	_subtitle_panel.anchor_bottom = 0.85
	_subtitle_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_subtitle_panel.visible = false
	var sub_style := StyleBoxFlat.new()
	sub_style.bg_color = Color(0.03, 0.04, 0.06, 0.84)
	sub_style.set_corner_radius_all(4)
	_subtitle_panel.add_theme_stylebox_override("panel", sub_style)
	root_ctl.add_child(_subtitle_panel)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_lbl.add_theme_font_size_override("font_size", 16)
	_subtitle_lbl.modulate = Color(0.86, 0.94, 1.0)
	_subtitle_panel.add_child(_subtitle_lbl)

	# Bottom-left status stack (Flashlight, Power, Clues, Tab hint).
	var bl := VBoxContainer.new()
	bl.anchor_left = 0.02
	bl.anchor_top = 0.78
	bl.anchor_right = 0.34
	bl.anchor_bottom = 0.97
	bl.add_theme_constant_override("separation", 5)
	root_ctl.add_child(bl)
	_status_widgets.append(bl)

	_flashlight_lbl = Label.new()
	_flashlight_lbl.add_theme_font_size_override("font_size", 15)
	bl.add_child(_flashlight_lbl)

	_power_lbl = Label.new()
	_power_lbl.add_theme_font_size_override("font_size", 14)
	bl.add_child(_power_lbl)

	_clues_lbl = Label.new()
	_clues_lbl.add_theme_font_size_override("font_size", 15)
	_clues_lbl.modulate = Color(0.95, 0.88, 0.68)
	bl.add_child(_clues_lbl)

	_board_hint_lbl = Label.new()
	_board_hint_lbl.add_theme_font_size_override("font_size", 13)
	_board_hint_lbl.modulate = Color(0.68, 0.76, 0.86)
	bl.add_child(_board_hint_lbl)

	# Bottom-center Tool Selector + EMF 5-LED Bar + Camera status.
	var br := VBoxContainer.new()
	br.anchor_left = 0.33
	br.anchor_top = 0.74
	br.anchor_right = 0.67
	br.anchor_bottom = 0.97
	br.alignment = BoxContainer.ALIGNMENT_END
	br.add_theme_constant_override("separation", 6)
	root_ctl.add_child(br)
	_status_widgets.append(br)

	# 5-LED EMF Meter widget.
	var emf_panel := HBoxContainer.new()
	emf_panel.name = "EMFMeterHUD"
	emf_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	emf_panel.add_theme_constant_override("separation", 6)
	br.add_child(emf_panel)
	_emf_box = emf_panel

	_emf_text = Label.new()
	_emf_text.add_theme_font_size_override("font_size", 14)
	emf_panel.add_child(_emf_text)

	for i in range(5):
		var led := ColorRect.new()
		led.custom_minimum_size = Vector2(20, 14)
		led.color = Color(0.15, 0.17, 0.20, 0.9)
		emf_panel.add_child(led)
		_emf_leds.append(led)

	_cam_status_lbl = Label.new()
	_cam_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cam_status_lbl.add_theme_font_size_override("font_size", 14)
	_cam_status_lbl.modulate = Color(0.75, 0.92, 0.85)
	br.add_child(_cam_status_lbl)

	var tools_row := HBoxContainer.new()
	tools_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tools_row.add_theme_constant_override("separation", 12)
	br.add_child(tools_row)

	for _t in range(3):
		var tl := Label.new()
		tl.add_theme_font_size_override("font_size", 14)
		tools_row.add_child(tl)
		_tool_labels.append(tl)


func _connect_signals() -> void:
	if has_node("/root/I18n"):
		get_node("/root/I18n").locale_changed.connect(func(_l: String) -> void: refresh_all())
	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		gs.toast_requested.connect(show_toast)
		gs.state_changed.connect(func(action: String, result: Dictionary) -> void:
			if action in ["add_note","record_photo","match_tower","relay_test","date_order","trace_call","dispatch_team","operator_reply","date_warning","trace_ash","match_ash","align_carbon","match_shipment","locate_fire","verify_ward_gap","set_radio_plug","present_evidence","set_door_open","load_case","submit_report"] or (action == "observe_source" and result.get("fresh", false)):
				refresh_all()
		)
		gs.clue_discovered.connect(_on_clue_discovered)
		gs.photo_recorded.connect(_on_photo_recorded)
		gs.power_changed.connect(func(_p: bool) -> void: refresh_all())
		gs.surge_started.connect(_on_surge_started)
		gs.surge_resolved.connect(_on_surge_resolved)


func _draw_examination() -> void:
	if _progress <= 0.:
		return
	_ring.draw_arc(Vector2.ZERO,20.,0.,TAU,64,Color("081015c0"),6.,true)
	_ring.draw_arc(Vector2.ZERO,20.,-PI*.5,TAU*_progress-PI*.5,64,Color("ffcd75"),3.5,true)


func bind_player(player: FPSController) -> void:
	if player == null:
		return
	_player_ref = player
	player.examination_changed.connect(func(progress: float) -> void:
		_progress = progress
		_preview_print(player.current_interactable,progress)
		_ring.queue_redraw()
	)
	player.tool_changed.connect(func(tid: int) -> void:
		_gear_time = 3.5
		_active_tool = tid
		refresh_all()
	)
	player.flashlight_changed.connect(func(is_on: bool, is_uv: bool) -> void:
		_gear_time = 3.5
		_flashlight_on = is_on
		_uv_mode = is_uv
		refresh_all()
	)
	player.emf_updated.connect(func(lvl: int) -> void:
		_emf_level = lvl
		_update_emf_leds()
	)
	player.hover_prompt_changed.connect(func(text: String, has_target: bool) -> void:
		_prompt_lbl.text = text
		_prompt_lbl.visible = has_target and not text.is_empty()
		_crosshair.color = Color(0.98, 0.84, 0.45, 0.95) if has_target else Color(0.88, 0.92, 0.96, 0.78)
		var sz := 9.0 if has_target else 5.0
		_crosshair.offset_left = -sz * 0.5
		_crosshair.offset_top = -sz * 0.5
		_crosshair.offset_right = sz * 0.5
		_crosshair.offset_bottom = sz * 0.5
	)


func stop_radio_transcript() -> void:
	_radio_playing = false
	_subtitle_panel.visible = false


func start_radio_transcript(clue_id: String = "clue_radio_tape") -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs == null or gs.case_data == null:
		return
	var cdef: Dictionary = gs.case_data.get_clue(clue_id)
	_radio_lines = cdef.get("transcript_lines", []) as Array
	_radio_duration = ExperimentTape.LENGTH if clue_id == "clue_radio_tape" else 10.2
	_radio_elapsed = 0.0
	_subtitle_lbl.text = ""
	_subtitle_lbl.add_theme_font_size_override("font_size", 22 if gs.settings.get("large_subtitles", false) else 16)
	_radio_playing = not _radio_lines.is_empty()
	_subtitle_panel.visible = _radio_playing


func show_toast(msg: String, is_alert: bool = false) -> void:
	_toast_lbl.text = msg
	_toast_lbl.modulate = Color(1.0, 0.52, 0.45) if is_alert else Color("e8d7bb")
	_toast_lbl.visible = true
	_toast_timer = clampf(1.1+float(msg.length())/16.,2.1,7.5)


func show_narrative_beat(tag_text: String, body_text: String, duration: float = 6.5) -> void:
	if _narrative_panel == null or body_text.is_empty():
		return
	var entry := {"tag": tag_text, "body": body_text, "duration": maxf(3.0, duration)}
	if _narrative_timer > 0.0 and _narrative_panel.visible:
		if _narrative_queue.size() < 2:
			_narrative_queue.append(entry)
		return
	_start_narrative_entry(entry)


func _start_narrative_entry(entry: Dictionary) -> void:
	if _narrative_panel == null or _narrative_lbl == null:
		return
	var gs := get_node_or_null("/root/GameSession")
	var large_sub: bool = gs != null and bool(gs.settings.get("large_subtitles", false))
	_narrative_lbl.add_theme_font_size_override("font_size", 24 if large_sub else 20)
	if _narrative_tag_lbl != null:
		_narrative_tag_lbl.text = str(entry.get("tag", ""))
		_narrative_tag_lbl.visible = not _narrative_tag_lbl.text.is_empty()
	_narrative_lbl.text = str(entry.get("body", ""))
	_narrative_duration = float(entry.get("duration", 6.5))
	_narrative_timer = _narrative_duration
	_narrative_panel.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_narrative_panel.visible = true


func update_room_and_temp(room_id: String, temp_c: float) -> void:
	_current_room_id = room_id
	_current_temp_c = temp_c
	_refresh_room_watch()


func _refresh_room_watch() -> void:
	var i18n := get_node_or_null("/root/I18n")
	var gs := get_node_or_null("/root/GameSession")
	if i18n == null or _room_watch_lbl == null:
		return
	var room_name := _current_room_id
	var active_cid := str(gs.active_case_id) if gs != null else "case_01_4b"
	if active_cid == "case_01_4b" and _current_room_id == "landing":
		room_name = i18n.t("room.entry_landing")
	elif gs != null and gs.case_data != null:
		var rdef: Dictionary = gs.case_data.get_room(_current_room_id)
		if rdef.has("name_key"):
			room_name = i18n.t(str(rdef["name_key"]))
	var temp_str := "%.1f" % _current_temp_c
	if active_cid == "case_01_4b":
		# Time anomaly inside Apartment 4B: clock stays trapped at 03:14 (briefly glitches to 03:15).
		var glitch := fmod(_watch_elapsed, 15.0) > 14.65
		var base_txt := str(i18n.t("hud.room_clock", {"room": room_name, "temp": temp_str}))
		_room_watch_lbl.text = base_txt.replace("03:14", "03:15") if glitch else base_txt
	else:
		# Live ticking operational clock in other maps (03:14:00 -> 03:14:01 -> ...).
		var total_s := 3 * 3600 + 14 * 60 + int(_watch_elapsed)
		var hh := (total_s / 3600) % 24
		var mm := (total_s / 60) % 60
		var ss := total_s % 60
		var live_clock := "%02d:%02d:%02d" % [hh, mm, ss]
		_room_watch_lbl.text = "%s  |  %s  |  %s°C" % [room_name, live_clock, temp_str]
	var is_cold := _current_temp_c <= 4.0
	_cold_spot_lbl.visible = is_cold
	if is_cold:
		_cold_spot_lbl.text = i18n.t("hud.cold_spot", {"temp": temp_str})


func set_opening_mode(enabled: bool) -> void:
	_opening_mode = enabled
	for widget in _status_widgets:
		widget.visible = not enabled
	refresh_all()


func refresh_all() -> void:
	if not is_inside_tree():
		return
	var i18n := get_node_or_null("/root/I18n")
	var gs := get_node_or_null("/root/GameSession")
	if i18n == null:
		return
	_refresh_room_watch()

	if not _flashlight_on:
		_flashlight_lbl.text = i18n.t("hud.flashlight_off")
		_flashlight_lbl.modulate = Color(0.55, 0.58, 0.64)
	elif _uv_mode:
		_flashlight_lbl.text = i18n.t("hud.flashlight_uv")
		_flashlight_lbl.modulate = Color(0.78, 0.52, 1.0)
	else:
		_flashlight_lbl.text = i18n.t("hud.flashlight_normal")
		_flashlight_lbl.modulate = Color(0.98, 0.92, 0.78)

	var powered: bool = gs != null and gs.case_state != null and bool(gs.case_state.power_on)
	_power_lbl.text = i18n.t("hud.power_on" if powered else "hud.power_off")
	_power_lbl.modulate = Color(0.45, 0.92, 0.55) if powered else Color(0.92, 0.42, 0.38)

	var found: int = gs.case_state.get_discovered_clue_count() if (gs != null and gs.case_state != null) else 0
	var total: int = gs.case_data.clues.size() if (gs != null and gs.case_data != null) else 10
	_clues_lbl.text = i18n.t("hud.clues_count", {"found": found, "total": total})
	_board_hint_lbl.text = i18n.t("hud.board_hint", {"board": InputRemapper.get_action_key_label("evidence_board").to_upper()})

	var keys := ["hud.tool_inspect", "hud.tool_camera", "hud.tool_emf"]
	for i in range(3):
		_tool_labels[i].text = i18n.t(keys[i])
		var selected := (i + 1) == _active_tool
		_tool_labels[i].modulate = Color(1.0, 0.94, 0.72) if selected else Color(0.48, 0.52, 0.58)

	_emf_box.visible = _active_tool == FPSController.TOOL_EMF
	_cam_status_lbl.visible = _active_tool == FPSController.TOOL_CAMERA
	_cam_status_lbl.text = i18n.t("hud.camera_ready")
	_surge_lbl.text = i18n.t("hud.surge_warning")
	_update_objective_tracker(i18n, gs, found, total)
	_update_emf_leds()


func _update_objective_tracker(i18n: Node, gs: Node, found: int, total: int) -> void:
	if _objective_lbl == null:
		return
	var show_obj: bool = true
	if gs != null:
		show_obj = bool(gs.settings.get("show_objectives", true))
	_objective_lbl.visible = show_obj
	if _objective_card != null:
		_objective_card.visible = show_obj
	if not show_obj:
		return
	if _objective_tag_lbl != null:
		if gs != null and gs.active_case_id in ObjectiveRules.CASES:
			_objective_tag_lbl.text = i18n.t("aim." + gs.active_case_id) + "    /    %02d · %02d" % [found,total]
		else:
			_objective_tag_lbl.text = i18n.t("hud.objective_tag", {"found": found, "total": total})
	var report_ready := false
	var report_submitted := false
	if gs != null and gs.case_data != null and gs.case_state != null:
		report_submitted = bool(gs.case_state.report_submitted)
		report_ready = not report_submitted and DeductionEngine.is_ready_to_deduce(gs.case_data, gs.case_state)
	var minimal: bool = gs != null and gs.active_case_id!="case_00_tutorial" and not gs.settings.get("guided_play",false)
	if _objective_card:
		var compact := minimal and not report_ready
		_objective_card.anchor_left = .98 if compact else .62
		_objective_card.offset_left = 0.
		_objective_card.offset_bottom = 0.
		_objective_tag_lbl.add_theme_font_size_override("font_size",14 if compact else 11)
	if _objective_card and minimal:
		_objective_card.visible = not report_submitted
		_objective_lbl.visible = report_ready
		_objective_tag_lbl.text = i18n.t("aim."+gs.active_case_id)
	if _objective_report_lbl != null:
		var bindings := {
			"board": InputRemapper.get_action_key_label("evidence_board").to_upper(),
			"inspect": InputRemapper.get_action_key_label("interact"),
			"uv": InputRemapper.get_action_key_label("uv_toggle"),
		}
		_objective_report_lbl.visible = not report_submitted and (report_ready or (not _opening_mode and (gs.active_case_id=="case_00_tutorial" or gs.settings.get("guided_play",false))))
		if report_ready:
			_objective_report_lbl.text = i18n.t("hud.report_cta_ready", bindings)
			_objective_report_lbl.modulate = Color(1.0, 0.86, 0.42, 1.0)
			if _objective_card_style != null:
				_objective_card_style.border_color = Color(0.98, 0.78, 0.32, 1.0)
		elif found >= 3:
			_objective_report_lbl.text = i18n.t("hud.report_cta_progress", bindings)
			_objective_report_lbl.modulate = Color(0.92, 0.82, 0.56, 0.94)
			if _objective_card_style != null:
				_objective_card_style.border_color = Color(0.80, 0.62, 0.30, 0.90)
		else:
			_objective_report_lbl.text = i18n.t("hud.report_cta_early", bindings)
			_objective_report_lbl.modulate = Color(0.76, 0.76, 0.70, 0.88)
			if _objective_card_style != null:
				_objective_card_style.border_color = Color(0.66, 0.52, 0.28, 0.82)
		if not report_ready and not gs.settings.get("mutator_no_map",false):
			_objective_report_lbl.text += "   " + i18n.t("map.shortcut")
	var p_on: bool = gs != null and gs.case_state != null and bool(gs.case_state.power_on)
	if gs != null and gs.case_state != null and gs.active_case_id in ObjectiveRules.CASES:
		var state: CaseState = gs.case_state
		if _goals == null or _goals.loaded_case != state.case_id:
			_goals = ObjectiveRules.new()
			_goals.load_rules(state,i18n)
		var eval_res: Dictionary = _goals.evaluate(state)
		_goals.sync_insights(state, eval_res)
		if report_ready:
			_objective_lbl.text = i18n.t("opening.report")
			return
		var leads: Array = eval_res.leads
		if not leads.is_empty() or state.case_id == "case_01_4b":
			_objective_lbl.text = i18n.t(leads[0] if not leads.is_empty() else "opening.trace")
			return
	if not p_on and found < 2:
		_objective_lbl.text = str(i18n.call("t", "hud.objective_breaker"))
	elif found < maxi(4, int(total * 0.6)):
		_objective_lbl.text = str(i18n.call("t", "hud.objective_gather", {"found": found, "total": total}))
	else:
		_objective_lbl.text = str(i18n.call("t", "hud.objective_board"))


func _update_emf_leds() -> void:
	var i18n := get_node_or_null("/root/I18n")
	if i18n != null:
		_emf_text.text = i18n.t("hud.emf_label", {"level": _emf_level})
	var gs := get_node_or_null("/root/GameSession")
	var cb_mode: bool = gs != null and bool(gs.settings.get("colorblind_emf", false))
	var palette := [
		Color(0.22, 0.85, 0.42),
		Color(0.65, 0.90, 0.25),
		Color(0.96, 0.82, 0.22),
		Color(0.98, 0.48, 0.16),
		Color(1.0, 0.14, 0.16),
	]
	if cb_mode:
		# Okabe-Ito colorblind-safe sequential palette (sky blue -> cyan -> yellow -> orange -> magenta).
		palette = [
			Color(0.34, 0.71, 0.91),
			Color(0.00, 0.62, 0.45),
			Color(0.94, 0.89, 0.26),
			Color(0.90, 0.62, 0.00),
			Color(0.80, 0.47, 0.65),
		]
	for i in range(_emf_leds.size()):
		if i < _emf_level:
			_emf_leds[i].color = palette[i]
		else:
			_emf_leds[i].color = Color(0.14, 0.16, 0.19, 0.85)


func _on_clue_discovered(clue_id: String, newly_discovered: bool, badge: String, badge_added: bool) -> void:
	refresh_all()
	var i18n := get_node_or_null("/root/I18n")
	var gs := get_node_or_null("/root/GameSession")
	if i18n == null or gs == null or gs.case_data == null:
		return
	var cdef: Dictionary = gs.case_data.get_clue(clue_id)
	var title: String = i18n.t(str(cdef.get("title_key", clue_id)))
	if newly_discovered:
		if preload("res://scripts/ui/film_archive.gd").available(clue_id):
			show_toast(i18n.t("film.found", {"title": title, "board": InputRemapper.get_action_key_label("evidence_board")}), false)
		else:
			show_toast(i18n.t("hud.clue_discovered", {"title": title}), false)
	elif badge_added:
		show_toast(i18n.t("hud.badge_unlocked", {"badge": badge.to_upper(), "title": title}), false)


func _on_photo_recorded(photo: Dictionary) -> void:
	refresh_all()
	var i18n := get_node_or_null("/root/I18n")
	var gs := get_node_or_null("/root/GameSession")
	if i18n != null and gs != null and gs.case_state != null:
		show_toast(i18n.t("hud.camera_captured", {"count": gs.case_state.photos.size()}), false)
	# MADiSON-style 2.5s Polaroid dark-to-clear development reveal.
	if _polaroid_panel != null and _polaroid_tex != null:
		var path := str(photo.get("path", ""))
		if not path.is_empty():
			var img := Image.new()
			if img.load(ProjectSettings.globalize_path(path)) == OK:
				_polaroid_tex.texture = ImageTexture.create_from_image(img)
		_polaroid_tex.modulate = Color(0.05, 0.05, 0.06, 1.0)
		var q := str(photo.get("framing_quality", "CLEAR"))
		_polaroid_lbl.text = "%s [%s]" % [str(i18n.call("t", "hud.polaroid_developing")) if i18n != null else "DEVELOPING...", q]
		_polaroid_panel.visible = true
		_polaroid_timer = _polaroid_total


func _on_surge_started() -> void:
	_surge_banner.visible = true
	refresh_all()


func _on_surge_resolved(outcome: String) -> void:
	_surge_banner.visible = false
	var i18n := get_node_or_null("/root/I18n")
	if i18n != null:
		var key := "hud.surge_survived" if outcome == "survived" else "hud.surge_blackout"
		show_toast(i18n.t(key), outcome == "blackout")
	refresh_all()


func _process(delta: float) -> void:
	var session := get_node_or_null("/root/GameSession")
	if session!=null and session.case_state!=null:
		if not _opening_mode and not (_player_ref and _player_ref.ui_locked):
			_gear_time = maxf(0.,_gear_time-delta)
		var full: bool = session.active_case_id=="case_00_tutorial" or session.settings.get("guided_play",false)
		_entrance(delta,session,full)
		var opacity := 1. if full else minf(_gear_time*2.,1.)
		_flashlight_lbl.get_parent().modulate.a = opacity
		_tool_labels[0].get_parent().modulate.a = opacity
		var st: CaseState = session.case_state
		_surge_banner.visible = st.surge_active or st.tension_phase==TensionDirector.PHASE_WARNING
		if _surge_banner.visible:
			var key := "hud.surge_prepare" if not st.surge_active else "hud.surge_warning"
			if st.surge_active and not full:
				key = "hud.hum" if not _player_ref or _player_ref.flashlight_on else "hud.hum_quiet"
			_surge_banner.anchor_left = .18 if full else .35
			_surge_banner.anchor_right = .82 if full else .65
			if st.tension_director.recording:
				key = "hud.surge_record"
			_surge_lbl.text = get_node("/root/I18n").t(key)+"    %02d" % ceili(st.surge_timer)
	_watch_elapsed += delta
	if _toast_timer > 0.0:
		var blocked := _radio_playing or _narrative_timer>0. or _opening_mode or (_player_ref!=null and _player_ref.ui_locked)
		_toast_lbl.visible = not blocked
		if not blocked:
			_toast_timer -= delta
			_toast_lbl.modulate.a = smoothstep(0.,.35,_toast_timer)
		if _toast_timer <= 0.0:
			_toast_lbl.visible = false

	if _narrative_timer > 0.0 and _narrative_panel != null:
		if _player_ref==null or not _player_ref.ui_locked:
			_narrative_timer -= delta
		if _surge_banner.visible or (_player_ref!=null and _player_ref.ui_locked):
			_narrative_panel.visible = false
		else:
			_narrative_panel.visible = true
			var elapsed_n := _narrative_duration - _narrative_timer
			var alpha := 1.0
			if elapsed_n < 0.35:
				alpha = clampf(elapsed_n / 0.35, 0.0, 1.0)
			elif _narrative_timer < 0.75:
				alpha = clampf(_narrative_timer / 0.75, 0.0, 1.0)
			_narrative_panel.modulate = Color(1.0, 1.0, 1.0, alpha)
		if _narrative_timer <= 0.0:
			_narrative_panel.visible = false
			if not _narrative_queue.is_empty():
				var next_entry: Dictionary = _narrative_queue.pop_front()
				_start_narrative_entry(next_entry)

	if _polaroid_timer > 0.0:
		_polaroid_timer -= delta
		var elapsed := _polaroid_total - _polaroid_timer
		var dev := clampf(elapsed / 2.5, 0.0, 1.0)
		if _polaroid_tex != null:
			var b := lerpf(0.05, 1.0, dev * dev)
			_polaroid_tex.modulate = Color(b, b, b, 1.0)
		if _polaroid_timer <= 0.0 and _polaroid_panel != null:
			_polaroid_panel.visible = false

	if _radio_playing:
		_radio_elapsed += delta
		var i18n := get_node_or_null("/root/I18n")
		var active_key := ""
		for line in _radio_lines:
			if _radio_elapsed >= float(line.get("t", 0.0)):
				active_key = str(line.get("text_key", ""))
		if i18n != null and not active_key.is_empty():
			_subtitle_lbl.text = i18n.t(active_key)
		if _radio_elapsed >= _radio_duration:
			_radio_playing = false
			_subtitle_panel.visible = false


func _preview_print(target: Interactable, progress: float) -> void:
	if _snapshot and progress <= 0.:
		var photo := _snapshot
		_snapshot = null
		var tuck := photo.create_tween().set_parallel()
		tuck.tween_property(photo,"position:y",get_viewport().get_visible_rect().size.y+80.,.27).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tuck.tween_property(photo,"rotation",.35,.27)
		tuck.chain().tween_callback(photo.queue_free)
		return
	if not target or progress <= 0. or not Interactable.KEEPSAKES.has(target.target_id):
		return
	if not _snapshot:
		var album := preload("res://scripts/ui/print_album.gd")
		var code: String = Interactable.KEEPSAKES[target.target_id]
		_snapshot = PanelContainer.new()
		_snapshot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var paper := StyleBoxFlat.new()
		paper.bg_color = Color("dfcfa8")
		paper.set_content_margin_all(7.)
		paper.content_margin_bottom = 22.
		paper.shadow_size = 6
		_snapshot.add_theme_stylebox_override("panel",paper)
		_snapshot.add_child(album.ART.print_for(album.PRINTS[code],Vector2(165,124)))
		add_child(_snapshot)
	var screen := get_viewport().get_visible_rect().size
	_snapshot.position = screen*Vector2(.58,1.-.42*sqrt(progress))
	_snapshot.rotation = -.23 + .18*progress
	_snapshot.modulate.a = minf(progress*4.,1.)


func _entrance(dt: float, session: Node, full: bool) -> void:
	if full or session.free_roam or session.case_state.report_submitted:
		_objective_card.modulate.a = 1.
		if _slate:
			_slate.hide()
		return
	# The report remains available even after the location caption fades.
	_objective_card.modulate.a = 1. if _objective_report_lbl.visible else 0.
	if _entrance_age>=9. or session.start_reason!=session.StartReason.NEW:
		return
	if _opening_mode or _narrative_timer>0. or _radio_playing or _surge_banner.visible or (_player_ref and _player_ref.ui_locked):
		if _slate:
			_slate.hide()
		return
	if not _slate:
		var language := get_node("/root/I18n")
		var location: String = session.active_case_id
		if not language.has_key("arrival."+location):
			_entrance_age = 9.
			return
		_slate = VBoxContainer.new()
		_slate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_slate)
		_slate.anchor_left = .06
		_slate.anchor_right = .50
		_slate.anchor_top = .27
		_slate.add_theme_constant_override("separation",9)
		var binding := InputRemapper.get_action_key_label("evidence_board").to_upper()
		var run: Dictionary = session.case_state.story
		var intro := location
		if location=="case_02_karasu" and run.get("double_exposed",false):
			intro = "follow"
		if location=="case_03_relay" and run.get("observation","")!="":
			intro = run.observation
		var lines := [language.t("leaf."+location),language.t("arrival."+intro),language.t("arrival.tools") % binding]
		for i in 3:
			var line := Label.new()
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.add_theme_font_override("font",preload("res://assets/fonts/LiberationSans-Regular.ttf") if i==1 else preload("res://assets/fonts/LiberationMono-Bold.ttf"))
			line.add_theme_font_size_override("font_size",[17,24,15][i])
			line.add_theme_color_override("font_color",[Color("dfb584"),Color("fff3df"),Color("e2d5bf")][i])
			line.add_theme_color_override("font_outline_color",Color(0.,0.,0.,.82))
			line.add_theme_constant_override("outline_size",5)
			line.text = lines[i]
			_slate.add_child(line)
	_slate.show()
	_entrance_age += dt
	_slate.modulate.a = smoothstep(0.,.8,_entrance_age)*(1.-smoothstep(7.,9.,_entrance_age))
	if _entrance_age>=9.:
		_slate.queue_free()
		_slate = null
