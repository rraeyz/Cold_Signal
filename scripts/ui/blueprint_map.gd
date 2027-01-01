class_name BlueprintMapOverlay
extends PanelContainer

## Live Architectural Blueprint Map (`M` key) supporting every Cold Signal map
## (Case 00 Training, Case 01 Apartment 4B, Case 02 Karasu Ward 4, Case 03 Relay Tower,
## and the 16-room Karasu Complex Mega-Map).
## Displays: Fog-of-War room reveal, breaker LED, IR cold-spot thermal rings,
## crime-scene markers (`G`), 3D pings (`Q`), and up to 4 colored Co-op player arrows!

signal closed()
signal report_requested()
signal guide_requested()
var _guide := Button.new()

const Route := preload("res://scripts/ui/field_route.gd")
var route := Route.new()
var _guided := false
var _lead: Label
var _report: Button
const GOLD := Color("f6c066")
const MINT := Color("75edda")

var is_open: bool = false
var visited_rooms: Dictionary = {} # room_id -> true
var active_pings: Array[Dictionary] = [] # [{pos: Vector3, label: String, color: Color, ttl: float}]
var remote_players: Dictionary = {} # peer_id -> {name, pos: Vector3, yaw: float, color: Color}

var _title_lbl: Label = null
var _legend_lbl: Label = null
var _canvas: Control = null
var _close_btn: Button = null
var _player_ref: Node3D = null
var _world_ref: Node3D = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(760, 560)
	visible = false
	_build_ui()


func _build_ui() -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 20)
	m.add_theme_constant_override("margin_right", 20)
	m.add_theme_constant_override("margin_top", 16)
	m.add_theme_constant_override("margin_bottom", 16)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.modulate = Color(0.56, 0.84, 1.0)
	head.add_child(_title_lbl)

	_report = Button.new()
	_report.pressed.connect(func() -> void:
		close_map()
		report_requested.emit()
	)
	head.add_child(_report)
	_guide.pressed.connect(func() -> void:
		close_map()
		guide_requested.emit()
	)
	head.add_child(_guide)
	_close_btn = Button.new()
	_close_btn.pressed.connect(close_map)
	head.add_child(_close_btn)

	_lead = Label.new()
	_lead.custom_minimum_size.x = 700
	_lead.size.x = 700
	_lead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lead.add_theme_font_size_override("font_size",15)
	_lead.modulate = GOLD
	v.add_child(_lead)
	_canvas = Control.new()
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.custom_minimum_size = Vector2(700, 420)
	_canvas.draw.connect(_on_draw_blueprint)
	v.add_child(_canvas)

	_legend_lbl = Label.new()
	_legend_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legend_lbl.add_theme_font_size_override("font_size", 12)
	_legend_lbl.modulate = Color(0.72, 0.82, 0.92)
	v.add_child(_legend_lbl)


func bind_context(player: Node3D, world: Node3D) -> void:
	_player_ref = player
	_world_ref = world


func mark_room_visited(room_id: String) -> void:
	if not room_id.is_empty():
		visited_rooms[room_id] = true


func add_ping(world_pos: Vector3, label: String, color: Color = Color(1.0, 0.82, 0.25)) -> void:
	active_pings.append({"pos": world_pos, "label": label, "color": color, "ttl": 18.0})
	if active_pings.size() > 12:
		active_pings.pop_front()
	if _canvas != null:
		_canvas.queue_redraw()


func update_remote_player(peer_id: int, pname: String, pos: Vector3, yaw: float, color: Color) -> void:
	remote_players[peer_id] = {"name": pname, "pos": pos, "yaw": yaw, "color": color}
	if is_open and _canvas != null:
		_canvas.queue_redraw()


func toggle_map() -> void:
	if is_open:
		close_map()
	else:
		open_map()


func open_map() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs != null and bool(gs.settings.get("mutator_no_map", false)):
		return
	route = Route.new()
	if _world_ref != null and _player_ref != null and gs != null and gs.case_state != null:
		route.build(_world_ref,_player_ref.global_position,gs.case_state,get_node("/root/I18n"))
		mark_room_visited(route.current)
	is_open = true
	visible = true
	_refresh_labels()
	size = Vector2(780,580)
	position = (get_viewport_rect().size - size)*.5
	if _canvas != null:
		_canvas.queue_redraw()


func close_map() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	closed.emit()


func _refresh_labels() -> void:
	var i18n := get_node_or_null("/root/I18n")
	_title_lbl.text = str(i18n.call("t", "map.title")) if i18n != null else "ARCHITECTURAL BLUEPRINT MAP [M]"
	var gs := get_node("/root/GameSession")
	_guided = gs.active_case_id=="case_00_tutorial" or gs.settings.get("guided_play",false)
	_lead.visible = _guided or route.ready
	_lead.text = i18n.t(route.lead) if route.lead != "" else ""
	_report.text = i18n.t("map.report")
	_report.visible = route.ready
	_guide.text = i18n.t("map.guide")
	_guide.visible = not route.ready and route.steps.size()>1
	_legend_lbl.text = i18n.t("map.legend" if _guided else "map.plain")
	_close_btn.text = str(i18n.call("t", "ui.close")) if i18n != null else "Close"


func _process(delta: float) -> void:
	for i in range(active_pings.size() - 1, -1, -1):
		active_pings[i]["ttl"] = float(active_pings[i]["ttl"]) - delta
		if float(active_pings[i]["ttl"]) <= 0.0:
			active_pings.remove_at(i)
	if is_open and _canvas != null:
		_canvas.queue_redraw()


func _get_room_rects() -> Array[Dictionary]:
	return route.rooms


func _color(id: String) -> Color:
	if _guided and id==route.target:
		return GOLD
	if id==route.current or (_guided and id in route.steps):
		return MINT
	return Color("c3daeb") if visited_rooms.has(id) else Color("839eb6")


func _on_draw_blueprint() -> void:
	var sz := _canvas.size
	_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.035, 0.075, 0.145, 1.0))

	# Subtle blueprint grid lines.
	var grid_col := Color(0.14, 0.28, 0.46, 0.35)
	var step := 28.0
	var gx := 0.0
	while gx < sz.x:
		_canvas.draw_line(Vector2(gx, 0.0), Vector2(gx, sz.y), grid_col, 1.0)
		gx += step
	var gy := 0.0
	while gy < sz.y:
		_canvas.draw_line(Vector2(0.0, gy), Vector2(sz.x, gy), grid_col, 1.0)
		gy += step

	var rooms := _get_room_rects()
	if rooms.is_empty():
		return
	var font := get_theme_default_font()
	var index_x := sz.x-233.
	_canvas.draw_rect(Rect2(index_x,0,233,sz.y),Color("0f1c28"))
	sz.x = index_x
	var min_x := 9999.0
	var max_x := -9999.0
	var min_z := 9999.0
	var max_z := -9999.0
	for r in rooms:
		var rc: Rect2 = r["rect"]
		min_x = minf(min_x, rc.position.x)
		max_x = maxf(max_x, rc.end.x)
		min_z = minf(min_z, rc.position.y)
		max_z = maxf(max_z, rc.end.y)

	var pad := 14.0
	var span_x := maxf(1.0, max_x - min_x)
	var span_z := maxf(1.0, max_z - min_z)
	var scale := minf((sz.x - pad * 2.0) / span_x, (sz.y - pad * 2.0) / span_z)
	var ox := (sz.x - span_x * scale) * 0.5 - min_x * scale
	var oy := (sz.y - span_z * scale) * 0.5 - min_z * scale

	var to_px := func(wx: float, wz: float) -> Vector2:
		return Vector2(ox + wx * scale, oy + wz * scale)

	# Draw rooms with Fog-of-War reveal state.
	for r in rooms:
		var rid: String = str(r["id"])
		var rc: Rect2 = r["rect"]
		var p0: Vector2 = to_px.call(rc.position.x, rc.position.y)
		var p1: Vector2 = to_px.call(rc.end.x, rc.end.y)
		var draw_r := Rect2(p0, p1 - p0)
		var seen: bool = visited_rooms.has(rid) or visited_rooms.is_empty()
		var fill := Color(0.10, 0.22, 0.36, 0.85) if seen else Color(0.05, 0.09, 0.16, 0.90)
		_canvas.draw_rect(draw_r, fill, true)
		_canvas.draw_rect(draw_r, Color(0.52, 0.80, 1.0, 0.92 if seen else 0.35), false, 2.0)

	# The route is a sequence of doors, not a straight line through furniture.
	for gate in route.gates:
		var at: Vector2 = to_px.call(gate.point.x,gate.point.y)
		var step_a := route.steps.find(gate.a)
		var step_b := route.steps.find(gate.b)
		var via := _guided and step_a>=0 and step_b>=0 and absi(step_a-step_b)==1
		_canvas.draw_circle(at,6.,Color("0b1a29"))
		if gate.locked:
			_canvas.draw_line(at-Vector2(3,3),at+Vector2(3,3),Color.SALMON,2)
			_canvas.draw_line(at-Vector2(3,-3),at+Vector2(3,-3),Color.SALMON,2)
		else:
			_canvas.draw_circle(at,4.5 if via else 2.5,MINT if via else Color("91abc2"))
	var row := minf(31.,(sz.y-12.)/rooms.size())
	for i in rooms.size():
		var room := rooms[i]
		var center: Vector2 = room.rect.get_center()
		var at: Vector2 = to_px.call(center.x,center.y)
		var tone := _color(room.id)
		var number := "%02d" % (i+1)
		var y := 7.+i*row
		if room.id==route.current or (_guided and room.id==route.target):
			_canvas.draw_rect(Rect2(index_x,y,233,row),Color(tone,.14))
			_canvas.draw_rect(Rect2(index_x,y,3,row),tone)
		_canvas.draw_string(font,Vector2(index_x+10,y+row*.5+5),number+"   "+room.label,HORIZONTAL_ALIGNMENT_LEFT,216,13,tone)
		_canvas.draw_circle(at,11,Color("0b1824"))
		_canvas.draw_string(font,at+Vector2(-11,4),number,HORIZONTAL_ALIGNMENT_CENTER,22,12,tone)
		if _guided and room.id==route.target:
			_canvas.draw_arc(at,14,0,TAU,36,GOLD,2)
	# Draw forensic markers & cold-spot rings if player has ForensicTools.
	if _player_ref != null and _player_ref.get("forensic_tools") != null:
		var ft: ForensicTools = _player_ref.get("forensic_tools") as ForensicTools
		for cz in ft.cold_zones_found:
			var cp: Vector2 = to_px.call(cz.x, cz.z)
			_canvas.draw_arc(cp, 14.0, 0.0, TAU, 20, Color(0.38, 0.82, 1.0, 0.9), 2.5)
		for mk in ft.placed_markers:
			var arr: Array = mk.get("pos", [0, 0, 0])
			var mp: Vector2 = to_px.call(float(arr[0]), float(arr[2]))
			var mcol := Color(0.72, 0.45, 1.0) if bool(mk.get("uv_stick", false)) else Color(1.0, 0.86, 0.24)
			_canvas.draw_circle(mp, 5.0, mcol)

	# Draw active 3D pings.
	for ping in active_pings:
		var wp: Vector3 = ping["pos"]
		var pp: Vector2 = to_px.call(wp.x, wp.z)
		_canvas.draw_arc(pp, 10.0, 0.0, TAU, 16, ping["color"], 2.0)

	# Draw remote co-op squadmates.
	for pid in remote_players.keys():
		var rp: Dictionary = remote_players[pid]
		var rpos: Vector3 = rp["pos"]
		var rpt: Vector2 = to_px.call(rpos.x, rpos.z)
		_canvas.draw_circle(rpt, 6.0, rp["color"])

	# Draw local detective arrow.
	if _player_ref != null:
		var lp: Vector2 = to_px.call(_player_ref.global_position.x, _player_ref.global_position.z)
		_canvas.draw_circle(lp, 4.5, Color.WHITE)
		var fwd := -_player_ref.global_transform.basis.z
		var tip := lp + Vector2(fwd.x, fwd.z).normalized() * 14.0
		_canvas.draw_line(lp, tip, Color(1.0, 0.95, 0.65), 2.5)
