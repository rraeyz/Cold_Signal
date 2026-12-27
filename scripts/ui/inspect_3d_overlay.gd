class_name Inspect3DOverlay
extends Control

## 3D rotatable evidence inspection overlay with dedicated SubViewport, studio lighting,
## AssetSlot preview, mouse drag rotation, scroll zoom, and bilingual clue dossier text.

signal closed()

var is_open: bool = false
var hotspot_btn := Button.new()
var _current_clue_id: String = ""
var _dragging: bool = false
var _zoom_z: float = 1.05

var _title_lbl: Label = null
var _detail_lbl: RichTextLabel = null
var _hint_lbl: Label = null
var _close_btn: Button = null
var _pivot: Node3D = null
var _inspect_cam: Camera3D = null
var _sub_vp: SubViewport = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()

	if has_node("/root/I18n"):
		get_node("/root/I18n").locale_changed.connect(func(_l: String) -> void: _refresh_text())
	if has_node("/root/GameSession"):
		get_node("/root/GameSession").ui_force_close_requested.connect(func(_r: String) -> void:
			if is_open:
				close_overlay()
		)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.03, 0.05, 0.86)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 28)
	margin.add_child(hbox)

	# Left 3D rotatable inspection viewport.
	var vp_frame := PanelContainer.new()
	vp_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vp_frame.size_flags_stretch_ratio = 1.4
	hbox.add_child(vp_frame)

	var vpc := SubViewportContainer.new()
	vpc.stretch = true
	vpc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp_frame.add_child(vpc)

	_sub_vp = SubViewport.new()
	_sub_vp.own_world_3d = true
	_sub_vp.transparent_bg = false
	_sub_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	vpc.add_child(_sub_vp)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.05, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.72)
	env.ambient_light_energy = 0.65
	env_node.environment = env
	_sub_vp.add_child(env_node)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-35, 35, 0)
	key_light.light_color = Color("#ffe6c4")
	key_light.light_energy = 1.8
	_sub_vp.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(-15, -140, 0)
	rim_light.light_color = Color("#7fb3ff")
	rim_light.light_energy = 1.1
	_sub_vp.add_child(rim_light)

	_inspect_cam = Camera3D.new()
	_inspect_cam.position = Vector3(0.0, 0.08, _zoom_z)
	_inspect_cam.fov = 42.0
	_sub_vp.add_child(_inspect_cam)

	_pivot = Node3D.new()
	_pivot.name = "InspectPivot"
	_sub_vp.add_child(_pivot)

	# Right evidence detail card.
	var info_panel := PanelContainer.new()
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_panel.size_flags_stretch_ratio = 1.0
	hbox.add_child(info_panel)

	var info_margin := MarginContainer.new()
	info_margin.add_theme_constant_override("margin_left", 24)
	info_margin.add_theme_constant_override("margin_right", 24)
	info_margin.add_theme_constant_override("margin_top", 24)
	info_margin.add_theme_constant_override("margin_bottom", 24)
	info_panel.add_child(info_margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	info_margin.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_title_lbl)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	_detail_lbl = RichTextLabel.new()
	_detail_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_lbl.fit_content = false
	_detail_lbl.add_theme_font_size_override("normal_font_size", 16)
	vbox.add_child(_detail_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.add_theme_font_size_override("font_size", 13)
	_hint_lbl.modulate = Color(0.70, 0.78, 0.88)
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_hint_lbl)

	hotspot_btn.name = "ForensicHotspotBtn"
	hotspot_btn.visible = false
	hotspot_btn.custom_minimum_size = Vector2(0, 34)
	hotspot_btn.pressed.connect(inspect_forensic_hotspot)
	vbox.add_child(hotspot_btn)

	_close_btn = Button.new()
	_close_btn.name = "CloseInspectBtn"
	_close_btn.custom_minimum_size = Vector2(0, 40)
	_close_btn.pressed.connect(close_overlay)
	vbox.add_child(_close_btn)


func inspect_forensic_hotspot() -> String:
	if not is_open or _current_clue_id != "clue_cursed_candle":
		return ""
	var gs := get_node("/root/GameSession")
	if not gs.dispatch({"type":"inspect_stamp"}).ok:
		return ""
	if _pivot != null:
		_pivot.rotation = Vector3(-0.35, PI * 0.85, 0.0)
	var i18n := get_node_or_null("/root/I18n")
	var note := str(i18n.call("t", "inspect.hotspot_found")) if i18n != null else "FORENSIC DETAIL: Micro-stamped serial 'KS-78' + soot residue confirmed."
	if _detail_lbl != null and not _detail_lbl.text.contains(note):
		_detail_lbl.text += "\n\n[color=#f2c970]%s[/color]" % note
	return note


func open_for_clue(clue_id: String) -> void:
	_current_clue_id = clue_id
	is_open = true
	visible = true
	_zoom_z = 0.95
	_pivot.rotation = Vector3(0.22, -0.45, 0.0)
	if _inspect_cam != null:
		_inspect_cam.position = Vector3(0.0, 0.08, _zoom_z)

	for ch in _pivot.get_children():
		ch.queue_free()

	var model_id := ""
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and gs.case_data != null:
		var cdef: Dictionary = gs.case_data.get_clue(clue_id)
		model_id = str(cdef.get("inspect_model", ""))

	if not model_id.is_empty():
		var slot := AssetSlot.new()
		slot.asset_id = model_id
		slot.expected_size_m = Vector3(0.32, 0.28, 0.24)
		slot.generate_collision = false
		slot.position = Vector3(0.0, -0.10, 0.0)
		_pivot.add_child(slot)
	else:
		# Flat document / newspaper clipping inspect card (architectural paper plane, not furniture).
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.42, 0.54)
		mi.mesh = qm
		var mat := StandardMaterial3D.new()
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(0.76, 0.70, 0.56) if clue_id != "clue_burnt_clipping" else Color(0.42, 0.36, 0.28)
		mat.roughness = 0.92
		mi.material_override = mat
		_pivot.add_child(mi)

	_refresh_text()


func close_overlay() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	_dragging = false
	closed.emit()


func _refresh_text() -> void:
	var i18n := get_node_or_null("/root/I18n")
	var gs := get_node_or_null("/root/GameSession")
	if i18n == null:
		return
	hotspot_btn.visible = _current_clue_id == "clue_cursed_candle"
	hotspot_btn.text = i18n.t("inspect.base")
	_hint_lbl.text = i18n.t("inspect.hint")
	if _close_btn != null:
		_close_btn.text = i18n.t("menu.back")
	if _current_clue_id.is_empty() or gs == null or gs.case_data == null:
		_title_lbl.text = i18n.t("inspect.title")
		_detail_lbl.text = ""
		return
	var cdef: Dictionary = gs.case_data.get_clue(_current_clue_id)
	_title_lbl.text = i18n.t(str(cdef.get("title_key", "inspect.title")))
	_detail_lbl.text = i18n.t(str(cdef.get("detail_key", "")))
	if hotspot_btn.visible and gs.case_state != null and gs.case_state.stamp_seen:
		_detail_lbl.text += "\n\n[color=#f2c970]%s[/color]" % i18n.t("inspect.hotspot_found")


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_z = clampf(_zoom_z - 0.1, 0.45, 1.8)
			_inspect_cam.position.z = _zoom_z
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_z = clampf(_zoom_z + 0.1, 0.45, 1.8)
			_inspect_cam.position.z = _zoom_z
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_pivot.rotate_y(mm.relative.x * 0.01)
		_pivot.rotate_x(mm.relative.y * 0.01)
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if event.is_action_pressed("interact") or event.is_action_pressed("pause_menu"):
			get_viewport().set_input_as_handled()
			close_overlay()
