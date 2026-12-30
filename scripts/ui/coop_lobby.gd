class_name CoopLobbyOverlay
extends PanelContainer

## Zero-Cost 4-Player Listen-Server Co-op Lobby UI (1 Host + 3 Clients).
## Features:
## - 1-Click Host Game (port 40314, zero dedicated server needed)
## - Automatic LAN / Radmin VPN / ZeroTier Room Discovery list
## - Manual IP:Port Join
## - 4-Player Squad Roster + 4 Specialist Role pickers

signal closed()
signal launch_requested()

var is_open: bool = false
var _title_lbl: Label = null
var _status_lbl: Label = null
var _name_input: LineEdit = null
var _ip_input: LineEdit = null
var _port_input: LineEdit = null
var _role_opt: OptionButton = null
var _roster_lbl: RichTextLabel = null
var _lan_box: VBoxContainer = null
var _host_btn: Button = null
var _join_btn: Button = null
var _launch_btn: Button = null
var _mission := OptionButton.new()
var _resume := Button.new()
var _close_btn: Button = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(760, 560)
	visible = false
	_build_ui()


func _build_ui() -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 18)
	m.add_theme_constant_override("margin_bottom", 18)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.modulate = Color(0.95, 0.78, 0.42)
	head.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.pressed.connect(close_lobby)
	head.add_child(_close_btn)

	_status_lbl = Label.new()
	_status_lbl.modulate = Color(0.65, 0.85, 1.0)
	v.add_child(_status_lbl)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	v.add_child(row1)
	_name_input = LineEdit.new()
	_name_input.text = "Detective-1"
	_name_input.placeholder_text = "Agent Name"
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_child(_name_input)

	_role_opt = OptionButton.new()
	_role_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for rid in ["bureau_lead", "signal_analyst", "forensic_photographer", "field_technician"]:
		_role_opt.add_item(rid.replace("_", " ").capitalize())
		_role_opt.set_item_metadata(_role_opt.item_count - 1, rid)
	_role_opt.item_selected.connect(func(idx: int) -> void:
		var cn := get_node_or_null("/root/CoopNet")
		if cn != null:
			cn.set_local_role(str(_role_opt.get_item_metadata(idx)))
	)
	row1.add_child(_role_opt)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	v.add_child(row2)
	_ip_input = LineEdit.new()
	_ip_input.text = "127.0.0.1"
	_ip_input.placeholder_text = "Host IP (LAN / Radmin / ZeroTier)"
	_ip_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(_ip_input)

	_port_input = LineEdit.new()
	_port_input.text = str(CoopNetwork.DEFAULT_PORT)
	_port_input.custom_minimum_size = Vector2(90, 0)
	row2.add_child(_port_input)

	_host_btn = Button.new()
	_host_btn.pressed.connect(_on_host_pressed)
	row2.add_child(_host_btn)

	_join_btn = Button.new()
	_join_btn.pressed.connect(_on_join_pressed)
	row2.add_child(_join_btn)

	v.add_child(HSeparator.new())

	_roster_lbl = RichTextLabel.new()
	_roster_lbl.bbcode_enabled = true
	_roster_lbl.custom_minimum_size = Vector2(0, 140)
	v.add_child(_roster_lbl)

	var lan_title := Label.new()
	lan_title.text = "Auto-Discovered LAN / Virtual-LAN Rooms (ZeroTier / Radmin VPN):"
	lan_title.add_theme_font_size_override("font_size", 13)
	lan_title.modulate = Color(0.75, 0.85, 0.95)
	v.add_child(lan_title)

	_lan_box = VBoxContainer.new()
	_lan_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_lan_box)

	var actions := HBoxContainer.new()
	v.add_child(actions)
	_mission.add_item("Karasu")
	_mission.add_item("Training")
	_mission.item_selected.connect(_select_mission)
	_mission.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(_mission)
	_resume.disabled = true
	_resume.pressed.connect(func() -> void:
		if not get_node("/root/CoopNet").deploy(true):
			_status_lbl.text = get_node("/root/I18n").t("coop.load_error")
	)
	actions.add_child(_resume)
	_launch_btn = Button.new()
	_launch_btn.custom_minimum_size = Vector2(0, 42)
	_launch_btn.disabled = true
	_launch_btn.pressed.connect(func() -> void: get_node("/root/CoopNet").deploy())
	get_node("/root/CoopNet").deployed.connect(_deploy)
	get_node("/root/CoopNet").connection_status_changed.connect(_connection)
	actions.add_child(_launch_btn)


func open_lobby() -> void:
	is_open = true
	visible = true
	var cn := get_node_or_null("/root/CoopNet")
	if cn != null:
		if not cn.squad_changed.is_connected(_refresh_roster):
			cn.squad_changed.connect(_refresh_roster)
		if not cn.lan_rooms_updated.is_connected(_refresh_lan_rooms):
			cn.lan_rooms_updated.connect(_refresh_lan_rooms)
		cn.start_lan_discovery_listener()
		_select_mission(_mission.selected)
		_refresh_roster(cn.squad_peers)
	_refresh_labels()


func _select_mission(index: int) -> void:
	var cn := get_node("/root/CoopNet")
	cn.choose_mission(CoopNetwork.COMPLEX if index==0 else CoopNetwork.TRAINING)


func _connection(status: String) -> void:
	if is_open and status in ["failed","connected","disconnected"]:
		_status_lbl.text = get_node("/root/I18n").t("coop."+status)


func _deploy() -> void:
	if is_open:
		is_open = false
		visible = false
		launch_requested.emit()


func close_lobby() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	get_node("/root/CoopNet").disconnect_session()
	closed.emit()


func _refresh_labels() -> void:
	var i18n := get_node_or_null("/root/I18n")
	_mission.set_item_text(0,i18n.t("coop.complex"))
	_mission.set_item_text(1,i18n.t("coop.training"))
	_resume.text = i18n.t("coop.resume")
	_title_lbl.text = str(i18n.call("t", "coop.title")) if i18n != null else "4-PLAYER CO-OP LOBBY (HOST = SERVER)"
	_host_btn.text = str(i18n.call("t", "coop.host_btn")) if i18n != null else "Host Room (Max 4)"
	_join_btn.text = str(i18n.call("t", "coop.join_btn")) if i18n != null else "Join IP"
	_launch_btn.text = str(i18n.call("t", "coop.launch_btn")) if i18n != null else "Deploy Squad to Karasu Complex"
	_close_btn.text = str(i18n.call("t", "ui.close")) if i18n != null else "Close"


func _on_host_pressed() -> void:
	var cn := get_node_or_null("/root/CoopNet")
	if cn == null:
		return
	var port := int(_port_input.text) if _port_input.text.is_valid_int() else CoopNetwork.DEFAULT_PORT
	var role := str(_role_opt.get_item_metadata(_role_opt.selected))
	var err: int = cn.host_listen_server(port, _name_input.text.strip_edges(), role)
	_status_lbl.text = "Hosting on UDP %d (share LAN / Radmin / ZeroTier IP)" % port if err == OK else "Host failed (err %d)" % err


func _on_join_pressed() -> void:
	var cn := get_node_or_null("/root/CoopNet")
	if cn == null:
		return
	var port := int(_port_input.text) if _port_input.text.is_valid_int() else CoopNetwork.DEFAULT_PORT
	var role := str(_role_opt.get_item_metadata(_role_opt.selected))
	var err: int = cn.join_listen_server(_ip_input.text.strip_edges(), port, _name_input.text.strip_edges(), role)
	_status_lbl.text = "Connecting to %s:%d..." % [_ip_input.text.strip_edges(), port] if err == OK else "Join failed (err %d)" % err


func _refresh_roster(peers: Dictionary) -> void:
	var cn := get_node("/root/CoopNet")
	_launch_btn.disabled = not cn.is_host
	_mission.disabled = cn.is_active and not cn.is_host
	_mission.select(1 if cn.selected_case==CoopNetwork.TRAINING else 0)
	_resume.disabled = not cn.is_host or not get_node("/root/SaveManager").has_save(get_node("/root/GameSession").squad_path(cn.selected_case))
	var lines: Array[String] = ["[b]Squad Roster (%d / %d):[/b]" % [peers.size(), CoopNetwork.MAX_PLAYERS]]
	for pid in peers.keys():
		var p: Dictionary = peers[pid]
		var tag := " [HOST]" if int(pid) == 1 else ""
		lines.append("• %s%s — Role: [color=#f2c265]%s[/color]" % [str(p.get("name", "Agent")).replace("[","[lb]"), tag, str(p.get("role", "standard"))])
	_roster_lbl.text = "\n".join(lines)


func _refresh_lan_rooms(rooms: Array) -> void:
	for ch in _lan_box.get_children():
		ch.queue_free()
	for r_v in rooms:
		var r: Dictionary = r_v
		var btn := Button.new()
		btn.text = "%s (%s:%d) — %d/%d players" % [str(r.get("host_name", "Host")), str(r.get("ip", "")), int(r.get("port", 40314)), int(r.get("players", 1)), int(r.get("max_players", 4))]
		btn.pressed.connect(func() -> void:
			_ip_input.text = str(r.get("ip", "127.0.0.1"))
			_port_input.text = str(int(r.get("port", 40314)))
			_on_join_pressed()
		)
		_lan_box.add_child(btn)
