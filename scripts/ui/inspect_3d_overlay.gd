class_name Inspect3DOverlay
extends Control

## 3D rotatable evidence inspection overlay with dedicated SubViewport, studio lighting,
## AssetSlot preview, mouse drag rotation, scroll zoom, and bilingual clue dossier text.

signal closed()
signal film_requested(id: String)

var film_btn := Button.new()

var is_open: bool = false
var hotspot_btn := Button.new()
var _current_clue_id: String = ""
var _dragging: bool = false
var _stamp: Label3D
var _key_light: DirectionalLight3D
var _preview: SubViewportContainer
var _base_depth := 0.0
var _zoom_z: float = 1.05

var _print: Node3D
var _stamp_id := Label.new()
var _location := TextureRect.new()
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
	_preview = vpc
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
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var studio := ProceduralSkyMaterial.new()
	studio.sky_top_color = Color("#516175")
	studio.sky_horizon_color = Color("#ffeacd")
	studio.ground_horizon_color = studio.sky_horizon_color
	studio.ground_bottom_color = Color("#28222a")
	env.sky = Sky.new()
	env.sky.sky_material = studio
	env_node.environment = env
	_sub_vp.add_child(env_node)

	var key_light := DirectionalLight3D.new()
	_key_light = key_light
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
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Color("ded3b6")
	sheet.border_color = Color("873b2c")
	sheet.border_width_top = 6
	sheet.shadow_size = 12
	info_panel.add_theme_stylebox_override("panel",sheet)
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

	_stamp_id.add_theme_font_override("font",preload("res://assets/fonts/LiberationMono-Bold.ttf"))
	_stamp_id.add_theme_color_override("font_color",Color("80382c"))
	vbox.add_child(_stamp_id)
	_location.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_location.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_location.custom_minimum_size.y = 142
	_location.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_location)
	_title_lbl = Label.new()
	_title_lbl.add_theme_color_override("font_color",Color("24251e"))
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_title_lbl)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	_detail_lbl = RichTextLabel.new()
	_detail_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_lbl.fit_content = false
	_detail_lbl.bbcode_enabled = true
	_detail_lbl.add_theme_font_size_override("normal_font_size", 16)
	_detail_lbl.add_theme_font_override("normal_font",preload("res://assets/fonts/LiberationMono-Regular.ttf"))
	_detail_lbl.add_theme_constant_override("line_separation",4)
	_detail_lbl.add_theme_color_override("default_color",Color("212c30"))
	vbox.add_child(_detail_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.add_theme_font_size_override("font_size", 13)
	_hint_lbl.add_theme_color_override("font_color",Color("664839"))
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_hint_lbl)

	hotspot_btn.name = "ForensicHotspotBtn"
	hotspot_btn.visible = false
	hotspot_btn.custom_minimum_size = Vector2(0, 34)
	hotspot_btn.pressed.connect(align_base)
	vbox.add_child(hotspot_btn)
	film_btn.hide()
	film_btn.custom_minimum_size.y = 38
	film_btn.pressed.connect(func() -> void: film_requested.emit(_current_clue_id))
	vbox.add_child(film_btn)

	_close_btn = Button.new()
	_close_btn.name = "CloseInspectBtn"
	_close_btn.custom_minimum_size = Vector2(0, 40)
	_close_btn.pressed.connect(close_overlay)
	vbox.add_child(_close_btn)


func _mount_stamp(slot: AssetSlot) -> void:
	var bounds := AssetSlot.model_bounds(slot)
	slot.position = -bounds.get_center()
	_base_depth = bounds.size.y * 0.5
	var mount := Node3D.new()
	mount.position.y = -_base_depth
	mount.rotation.x = PI / 2
	_pivot.add_child(mount)
	# Blackened brass inset. Keep its scale relative to the imported foot.
	var radius := minf(bounds.size.z * .39, .043)
	var disk := CylinderMesh.new()
	disk.top_radius = radius
	disk.bottom_radius = radius * .97
	disk.height = .0015
	var plate := MeshInstance3D.new()
	plate.mesh = disk
	plate.rotation.x = PI / 2
	var patina := StandardMaterial3D.new()
	patina.albedo_color = Color("#886138")
	patina.metallic = .36
	patina.roughness = .63
	plate.material_override = patina
	mount.add_child(plate)
	for size in [.94, .81]:
		var edge := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.outer_radius = radius * size
		ring.inner_radius = ring.outer_radius - .0018
		edge.mesh = ring
		edge.rotation.x = PI / 2
		edge.material_override = patina
		mount.add_child(edge)
	_stamp = Label3D.new()
	_stamp.text = "KS-78"
	_stamp.font_size = 96
	_stamp.pixel_size = radius / 210
	_stamp.modulate = Color("#25170e")
	_stamp.outline_size = 2
	_stamp.outline_modulate = Color("#c99d62")
	_stamp.double_sided = false
	_stamp.position.z = .00095
	mount.add_child(_stamp)
	_update_stamp()


func _update_stamp() -> bool:
	if not is_open or _current_clue_id != "clue_cursed_candle" or not is_instance_valid(_stamp):
		return false
	var normal := _stamp.global_basis.z.normalized()
	var eye := _stamp.global_position.direction_to(_inspect_cam.global_position)
	var incidence := normal.dot(_key_light.global_basis.z)
	_stamp.visible = normal.dot(eye) > .78 and incidence > .24 and _key_light.is_visible_in_tree() and _key_light.light_energy > 0
	return _stamp.visible


func align_base() -> String:
	if not is_open or not is_instance_valid(_stamp):
		return ""
	_pivot.rotation = Vector3(-PI / 2, 0, 0)
	_zoom_z = _base_depth + .19
	_inspect_cam.position.z = _zoom_z
	return inspect_forensic_hotspot()


func inspect_forensic_hotspot() -> String:
	if not _update_stamp():
		return ""
	var gs := get_node("/root/GameSession")
	if not gs.case_state.stamp_seen and not gs.dispatch({"type":"inspect_stamp"}).ok:
		return ""
	_refresh_text()
	return get_node("/root/I18n").t("inspect.hotspot_found")


func open_for_clue(clue_id: String) -> void:
	_current_clue_id = clue_id
	is_open = true
	visible = true
	_stamp = null
	_print = null
	_dragging = false
	var candle := clue_id == "clue_cursed_candle"
	_zoom_z = .58 if candle else .95
	_pivot.rotation = Vector3(0.22, -0.45, 0.0)
	if _inspect_cam != null:
		_inspect_cam.position = Vector3(0, 0 if candle else .08, _zoom_z)

	for ch in _pivot.get_children():
		_pivot.remove_child(ch)
		ch.queue_free()

	var model_id := ""
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and gs.case_data != null:
		var cdef: Dictionary = gs.case_data.get_clue(clue_id)
		model_id = str(cdef.get("inspect_model", ""))

	if clue_id in ["clue_k3_burned_badge","clue_k3_copper_coil"]:
		preload("res://scripts/world/relay_evidence.gd").mount_preview(_pivot,clue_id)
		_pivot.rotation = Vector3(.025,-.16,0)
		_zoom_z = .72
		_inspect_cam.position = Vector3(0,0,_zoom_z)
	elif not model_id.is_empty():
		var slot := AssetSlot.new()
		slot.asset_id = model_id
		slot.expected_size_m = Vector3(0.32, 0.28, 0.24)
		slot.generate_collision = false
		slot.position = Vector3(0.0, -0.10, 0.0)
		if candle:
			slot.position = Vector3.ZERO
			slot.fit_scale_to_expected = true
		_pivot.add_child(slot)
		if clue_id == "clue_k2_melted_clock":
			preload("res://scripts/world/stopped_dials.gd").ward_clock(slot)
			_pivot.rotation = Vector3(.03,-.06,0)
			_zoom_z = .45
			_inspect_cam.position = Vector3(0,0,_zoom_z)
		if candle:
			_mount_stamp(slot)
	else:
		_print = preload("res://scripts/ui/exhibit_print.gd").new()
		_pivot.add_child(_print)
		_print.mount(clue_id,gs.active_case_id)
		_pivot.rotation = Vector3(.03,-.16,-.063)
		_inspect_cam.position.y = 0.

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
	film_btn.visible = _current_clue_id == RelayTest.REEL and gs != null and gs.case_state != null and gs.case_state.is_clue_discovered(_current_clue_id) and preload("res://scripts/ui/film_archive.gd").available(_current_clue_id)
	film_btn.text = i18n.t("film.project")
	_hint_lbl.text = i18n.t("inspect.hint")
	if _close_btn != null:
		_close_btn.text = i18n.t("menu.back")
	if _current_clue_id.is_empty() or gs == null or gs.case_data == null:
		_title_lbl.text = i18n.t("inspect.title")
		_detail_lbl.text = ""
		return
	var cdef: Dictionary = gs.case_data.get_clue(_current_clue_id)
	_location.texture = preload("res://scripts/ui/dossier_art.gd").texture(gs.active_case_id)
	_location.visible = _location.texture != null and get_viewport_rect().size.y>=680 and BureauTheme.text_scale<1.25
	_stamp_id.text = i18n.t("leaf.evidence",{"number":"%03d" % (gs.case_data.get_all_clue_ids().find(_current_clue_id)+1)}) + "   ·   " + i18n.t("leaf."+gs.active_case_id)
	_title_lbl.text = i18n.t(str(cdef.get("title_key", "inspect.title")))
	_detail_lbl.text = i18n.t(str(cdef.get("detail_key", "")))
	if is_instance_valid(_print):
		_print.heading.text = i18n.t("leaf."+gs.active_case_id)
		_print.serial.text = _title_lbl.text
		_print.reverse.text = i18n.t("leaf.manual" if _current_clue_id=="clue_tut_brief" else str(cdef.get("summary_key","")))
	if hotspot_btn.visible and gs.case_state != null and gs.case_state.stamp_seen:
		_detail_lbl.text += "\n\n[color=#733728]%s[/color]" % i18n.t("inspect.hotspot_found")
		if not gs.case_state.is_clue_discovered(_current_clue_id):
			_detail_lbl.text += "\n\n"+i18n.field_observation("brass_next", gs.settings.get("guided_play", false))


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed and _preview.get_global_rect().has_point(mb.position)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_z = clampf(_zoom_z - 0.1, _base_depth + .145 if _stamp else .45, 1.8)
			_inspect_cam.position.z = _zoom_z
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_z = clampf(_zoom_z + 0.1, _base_depth + .145 if _stamp else .45, 1.8)
			_inspect_cam.position.z = _zoom_z
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_pivot.rotate_y(mm.relative.x * 0.01)
		_pivot.rotate_x(mm.relative.y * 0.01)
		if _update_stamp() and not get_node("/root/GameSession").case_state.stamp_seen:
			inspect_forensic_hotspot()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if event.is_action_pressed("interact") or event.is_action_pressed("pause_menu"):
			get_viewport().set_input_as_handled()
			close_overlay()
