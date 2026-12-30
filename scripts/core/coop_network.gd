class_name CoopNetwork
extends Node

## Zero-Cost 4-Player Listen-Server Co-op Networking (`ENetMultiplayerPeer`).
## 1 Host + up to 3 Clients = 4 Players Max (no dedicated server rental needed!).
## Supports:
## - UDP LAN / Virtual-LAN (Radmin VPN / ZeroTier) Auto-Discovery on port 40315
## - Karasu evidence, badge and door replication with late-join recovery
## - 4 Specialist Co-op Roles (Signal Analyst, Forensic Photographer, Field Technician, Bureau Lead)
## - 3D Tactical Pings & Quick Radio Comms (`Q` / `F1-F4`)

signal review_changed
signal deployed
signal squad_changed(peers: Dictionary)
signal lan_rooms_updated(rooms: Array)
signal ping_received(peer_id: int, world_pos: Vector3, message: String, color: Color)
signal remote_pose_received(peer_id: int, pos: Vector3, yaw: float, flashlight_on: bool, uv_mode: bool)
signal connection_status_changed(status: String)

const MAX_PLAYERS := 4
const DEFAULT_PORT := 40314
const LAN_DISCOVERY_PORT := 40315

const PLAYER_COLORS: Array[Color] = [
	Color("#4da6ff"), # Agent 1 (Blue)
	Color("#f5b841"), # Agent 2 (Amber)
	Color("#4be07a"), # Agent 3 (Green)
	Color("#b47bff"), # Agent 4 (Purple)
]

const SPECIALIST_ROLES: Dictionary = {
	"standard": {
		"name_key": "role.standard",
		"emf_range_mult": 1.0,
		"flash_cooldown_mult": 1.0,
		"uv_angle_bonus": 0.0,
		"max_markers": 6,
		"ping_ttl_mult": 1.0,
	},
	"signal_analyst": {
		"name_key": "role.signal_analyst",
		"emf_range_mult": 1.25,
		"flash_cooldown_mult": 1.0,
		"uv_angle_bonus": 0.0,
		"max_markers": 6,
		"ping_ttl_mult": 1.0,
	},
	"forensic_photographer": {
		"name_key": "role.forensic_photographer",
		"emf_range_mult": 1.0,
		"flash_cooldown_mult": 0.65,
		"uv_angle_bonus": 6.0,
		"max_markers": 6,
		"ping_ttl_mult": 1.0,
	},
	"field_technician": {
		"name_key": "role.field_technician",
		"emf_range_mult": 1.0,
		"flash_cooldown_mult": 1.0,
		"uv_angle_bonus": 0.0,
		"max_markers": 8,
		"ping_ttl_mult": 1.0,
	},
	"bureau_lead": {
		"name_key": "role.bureau_lead",
		"emf_range_mult": 1.0,
		"flash_cooldown_mult": 1.0,
		"uv_angle_bonus": 0.0,
		"max_markers": 6,
		"ping_ttl_mult": 1.5,
	},
}

const QUICK_RADIO_COMMS: Array[String] = [
	"ping.look_here",
	"ping.emf_5",
	"ping.breaker_surge",
	"ping.checking_board",
]

var is_active: bool = false
var is_host: bool = false
var local_name: String = "Agent-1"
var local_role: String = "standard"
var active_port: int = DEFAULT_PORT
var squad_peers: Dictionary = {} # peer_id -> {name, role, color_idx, ready, pos, yaw}
var discovered_lan_rooms: Dictionary = {} # "ip:port" -> {host_name, ip, port, players, max_players, case_id, seen_at}

var _enet_peer: ENetMultiplayerPeer = null
var _udp_broadcaster: PacketPeerUDP = null
var _udp_listener: PacketPeerUDP = null
var _lan_timer: float = 0.0
const COMPLEX := "case_complex_karasu"
const TRAINING := "case_00_tutorial"
var selected_case := COMPLEX
const DOORS := ["door_wing_apt","door_wing_ward","door_wing_gen","door_relay_vault",
	"shortcut_bath_isolation","shortcut_study_ward"]
var review_revision := 0
var review_answers := {}
var objections := {}
var deployed_state: CaseState
var _receiving := false
@onready var _session := get_node("/root/GameSession")


func _ready() -> void:
	_session.clue_discovered.connect(_share_clue)
	_session.door_changed.connect(_share_door)
	_session.state_changed.connect(_share_power)
	_session.state_changed.connect(_answer_changed)
	_session.report_evaluated.connect(_send_verdict)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func host_listen_server(port: int = DEFAULT_PORT, host_display_name: String = "Host-Agent", role: String = "bureau_lead") -> int:
	disconnect_session()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	_enet_peer = peer
	is_active = true
	is_host = true
	active_port = port
	local_name = host_display_name
	local_role = role if SPECIALIST_ROLES.has(role) else "bureau_lead"

	squad_peers.clear()
	squad_peers[1] = {
		"peer_id": 1,
		"name": local_name,
		"role": local_role,
		"color_idx": 0,
		"ready": true,
	}
	_start_lan_broadcast()
	squad_changed.emit(squad_peers.duplicate(true))
	connection_status_changed.emit("hosting:%d" % port)
	return OK


func join_listen_server(ip: String, port: int = DEFAULT_PORT, player_name: String = "Field-Agent", role: String = "signal_analyst") -> int:
	disconnect_session()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	_enet_peer = peer
	is_active = true
	is_host = false
	active_port = port
	local_name = player_name
	local_role = role if SPECIALIST_ROLES.has(role) else "signal_analyst"
	connection_status_changed.emit("connecting:%s:%d" % [ip, port])
	return OK


func disconnect_session() -> void:
	_stop_lan_sockets()
	if _enet_peer != null:
		_enet_peer.close()
		_enet_peer = null
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer = null
	is_active = false
	is_host = false
	squad_peers.clear()
	deployed_state = null
	review_revision = 0
	review_answers.clear()
	objections.clear()
	review_changed.emit()
	squad_changed.emit({})
	connection_status_changed.emit("offline")


func get_role_perks(role_id: String = "") -> Dictionary:
	var rid := local_role if role_id.is_empty() else role_id
	return SPECIALIST_ROLES.get(rid, SPECIALIST_ROLES["standard"])


func get_peer_color(peer_id: int) -> Color:
	var p: Dictionary = squad_peers.get(peer_id, {})
	var idx := clampi(int(p.get("color_idx", 0)), 0, PLAYER_COLORS.size() - 1)
	return PLAYER_COLORS[idx]


func set_local_role(role_id: String) -> void:
	if not SPECIALIST_ROLES.has(role_id):
		return
	local_role = role_id
	if not is_active:
		return
	if _enet_peer.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED:
		return
	var my_id := multiplayer.get_unique_id()
	if is_host:
		if squad_peers.has(my_id):
			squad_peers[my_id]["role"] = role_id
			_rpc_sync_squad.rpc(squad_peers,selected_case)
			squad_changed.emit(squad_peers.duplicate(true))
	else:
		_rpc_register_client.rpc_id(1, local_name, local_role)


func send_tactical_ping(world_pos: Vector3, comm_idx: int = 0) -> void:
	var key := QUICK_RADIO_COMMS[clampi(comm_idx, 0, QUICK_RADIO_COMMS.size() - 1)]
	var i18n := get_node_or_null("/root/I18n")
	var msg := str(i18n.call("t", key)) if i18n != null else key
	var my_id := multiplayer.get_unique_id() if is_active else 1
	var col := get_peer_color(my_id)
	ping_received.emit(my_id, world_pos, msg, col)
	if is_active:
		_rpc_receive_ping.rpc(my_id, world_pos, msg)


func broadcast_local_pose(pos: Vector3, yaw: float, flash_on: bool, uv_on: bool) -> void:
	if not is_active:
		return
	_rpc_receive_pose.rpc(multiplayer.get_unique_id(), pos, yaw, flash_on, uv_on)


# ==============================================================================
# LAN / VIRTUAL-LAN UDP AUTO-DISCOVERY (RADMIN VPN / ZEROTIER / LOCAL LAN)
# ==============================================================================

func start_lan_discovery_listener() -> bool:
	if _udp_listener != null:
		return true
	_udp_listener = PacketPeerUDP.new()
	var err := _udp_listener.bind(LAN_DISCOVERY_PORT)
	if err != OK:
		_udp_listener = null
		return false
	return true


func _start_lan_broadcast() -> void:
	_udp_broadcaster = PacketPeerUDP.new()
	_udp_broadcaster.set_broadcast_enabled(true)


func _stop_lan_sockets() -> void:
	if _udp_broadcaster != null:
		_udp_broadcaster.close()
		_udp_broadcaster = null
	if _udp_listener != null:
		_udp_listener.close()
		_udp_listener = null


func _process(delta: float) -> void:
	if is_host and _udp_broadcaster != null:
		_lan_timer += delta
		if _lan_timer >= 1.5:
			_lan_timer = 0.0
			var cid := selected_case
			var payload := JSON.stringify({
				"game": "cold_signal",
				"host_name": local_name,
				"port": active_port,
				"players": squad_peers.size(),
				"max_players": MAX_PLAYERS,
				"case_id": cid,
			})
			_udp_broadcaster.set_dest_address("255.255.255.255", LAN_DISCOVERY_PORT)
			_udp_broadcaster.put_packet(payload.to_utf8_buffer())

	if _udp_listener != null:
		var updated := false
		while _udp_listener.get_available_packet_count() > 0:
			var pkt := _udp_listener.get_packet().get_string_from_utf8()
			var src_ip := _udp_listener.get_packet_ip()
			var parsed: Variant = JSON.parse_string(pkt)
			if parsed is Dictionary and str((parsed as Dictionary).get("game", "")) == "cold_signal":
				var d := parsed as Dictionary
				var key := "%s:%d" % [src_ip, int(d.get("port", DEFAULT_PORT))]
				d["ip"] = src_ip
				d["seen_at"] = Time.get_ticks_msec()
				discovered_lan_rooms[key] = d
				updated = true
		if updated:
			lan_rooms_updated.emit(discovered_lan_rooms.values())


# ==============================================================================
# MULTIPLAYER CALLBACKS & HOST-AUTHORITATIVE RPCs
# ==============================================================================

func _on_peer_connected(peer_id: int) -> void:
	if not is_host:
		return
	var color_idx := 0
	for idx in PLAYER_COLORS.size():
		if not squad_peers.values().any(func(member: Dictionary) -> bool: return member.color_idx==idx):
			color_idx = idx
			break
	squad_peers[peer_id] = {
		"peer_id": peer_id,
		"name": "Agent-%d" % (squad_peers.size() + 1),
		"role": "signal_analyst",
		"color_idx": color_idx,
		"ready": true,
	}
	_rpc_sync_squad.rpc(squad_peers,selected_case)
	squad_changed.emit(squad_peers.duplicate(true))
	if _in_case():
		_send_deployment(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	if squad_peers.has(peer_id):
		squad_peers.erase(peer_id)
		if is_host and objections.erase(peer_id):
			_publish_review()
		if is_host:
			_rpc_sync_squad.rpc(squad_peers,selected_case)
		squad_changed.emit(squad_peers.duplicate(true))


func _on_connected_to_server() -> void:
	connection_status_changed.emit("connected")
	_rpc_register_client.rpc_id(1, local_name, local_role)


func _on_connection_failed() -> void:
	disconnect_session()
	connection_status_changed.emit("failed")


func _on_server_disconnected() -> void:
	disconnect_session()
	connection_status_changed.emit("disconnected")


@rpc("any_peer", "reliable")
func _rpc_register_client(pname: String, prole: String) -> void:
	if not is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if squad_peers.has(sender):
		squad_peers[sender]["name"] = pname
		squad_peers[sender]["role"] = prole if SPECIALIST_ROLES.has(prole) else "signal_analyst"
		_rpc_sync_squad.rpc(squad_peers,selected_case)
		squad_changed.emit(squad_peers.duplicate(true))


@rpc("authority", "reliable")
func _rpc_sync_squad(peers: Dictionary, mission: String) -> void:
	selected_case = mission
	squad_peers = peers.duplicate(true)
	squad_changed.emit(squad_peers.duplicate(true))


func _in_case() -> bool:
	return is_active and deployed_state != null and deployed_state == _session.case_state


func choose_mission(mission: String) -> void:
	if mission not in [COMPLEX,TRAINING] or (is_active and not is_host) or _in_case():
		return
	selected_case = mission
	if is_host:
		_rpc_sync_squad.rpc(squad_peers,selected_case)
	squad_changed.emit(squad_peers.duplicate(true))


func deploy(resume := false) -> bool:
	if not is_host or _in_case() or selected_case not in [COMPLEX,TRAINING]:
		return false
	if resume:
		if not _session.resume_squad(selected_case):
			return false
	elif not _session.start_case_by_id(selected_case):
		return false
	_session.squad_save = true
	deployed_state = _session.case_state
	for peer in squad_peers:
		if peer != 1:
			_send_deployment(peer)
	deployed.emit()
	return true


# Only share investigation progress. Pose, photo paths and private notes stay local.
func _send_deployment(peer: int) -> void:
	var clues := {}
	for id in deployed_state.discovered_clues:
		clues[id] = deployed_state.get_clue_badges(id).duplicate()
	var opened: Array[String] = []
	for id in DOORS:
		if deployed_state.is_door_open(id):
			opened.append(id)
	_rpc_deploy.rpc_id(peer,deployed_state.case_id,clues,opened,deployed_state.power_on)
	if deployed_state.report_submitted:
		_rpc_verdict.rpc_id(peer,deployed_state.report_answers,deployed_state.report_result)
	elif not review_answers.is_empty():
		_rpc_review.rpc_id(peer,review_revision,review_answers,objections)


@rpc("authority","reliable")
func _rpc_deploy(id_case: String, clues: Dictionary, opened: Array, power: bool) -> void:
	if is_host or not is_active or _in_case() or id_case not in [COMPLEX,TRAINING]:
		return
	if not _session.start_case_by_id(id_case):
		return
	deployed_state = _session.case_state
	_session.squad_save = true
	_apply_power(power)
	for id in clues:
		_apply_clue(id,"")
		for badge in clues[id]:
			_apply_clue(id,badge)
	for id in opened:
		_apply_door(id,true)
	deployed.emit()


# Reviews are transient. Only the accepted answers and result enter a save.
func propose_report() -> bool:
	if not _in_case() or not is_host or deployed_state.report_submitted:
		return false
	if not DeductionEngine.evaluate(deployed_state.case_data,deployed_state).accepted:
		return false
	review_revision += 1
	review_answers = deployed_state.report_answers.duplicate(true)
	objections.clear()
	_publish_review()
	return true


func _answer_changed(kind: String, _result: Dictionary) -> void:
	if kind=="set_answer" and is_host and _in_case() and not review_answers.is_empty() and review_answers!=deployed_state.report_answers:
		review_answers.clear()
		objections.clear()
		review_revision += 1
		_publish_review()


func _publish_review() -> void:
	_rpc_review.rpc(review_revision,review_answers,objections)
	review_changed.emit()


@rpc("authority","reliable")
func _rpc_review(revision: int, answers: Dictionary, dissent: Dictionary) -> void:
	if not _in_case() or deployed_state.report_submitted or revision<review_revision:
		return
	var announce := revision!=review_revision and not answers.is_empty()
	review_revision = revision
	review_answers = answers
	objections = dissent
	review_changed.emit()
	if announce:
		_session.toast_requested.emit(get_node("/root/I18n").t("coop.review_notice"),false)


func toggle_objection() -> void:
	if _in_case() and not is_host and not review_answers.is_empty():
		_rpc_object.rpc_id(1,review_revision,not objections.has(multiplayer.get_unique_id()))


@rpc("any_peer","reliable")
func _rpc_object(revision: int, raised: bool) -> void:
	var peer := multiplayer.get_remote_sender_id()
	if not is_host or not _in_case() or not squad_peers.has(peer) or revision!=review_revision:
		return
	if review_answers.is_empty() or deployed_state.report_submitted:
		return
	if raised:
		objections[peer] = squad_peers[peer].name
	else:
		objections.erase(peer)
	_publish_review()


func can_confirm(revision: int) -> bool:
	return is_host and _in_case() and not deployed_state.report_submitted and revision==review_revision and not review_answers.is_empty() and review_answers==deployed_state.report_answers


func _send_verdict(result: Dictionary) -> void:
	if is_host and _in_case() and result.get("accepted",false):
		_rpc_verdict.rpc(deployed_state.report_answers,result)
		review_answers.clear()
		objections.clear()
		review_changed.emit()


@rpc("authority","reliable")
func _rpc_verdict(answers: Dictionary, result: Dictionary) -> void:
	if not _in_case() or is_host or deployed_state.report_submitted or not result.get("accepted",false):
		return
	deployed_state.report_answers = answers.duplicate(true)
	deployed_state.report_submitted = true
	deployed_state.report_result = result.duplicate(true)
	review_answers.clear()
	objections.clear()
	review_changed.emit()
	_session.state_changed.emit("submit_report",{"ok":true,"result":result})
	_session.ui_force_close_requested.emit("squad_report")
	_session.report_evaluated.emit(result)


func _share_clue(id: String, fresh: bool, badge: String, added: bool) -> void:
	if not _in_case() or _receiving or not (fresh or added):
		return
	if is_host:
		_rpc_clue.rpc(id,badge if added else "")
	else:
		_rpc_request_clue.rpc_id(1,id,badge if added else "")


func _apply_clue(id: String, badge: String) -> void:
	if not _in_case() or not deployed_state.case_data.has_clue(id):
		return
	if deployed_state.is_clue_discovered(id) and (badge.is_empty() or badge in deployed_state.get_clue_badges(id)):
		return
	_receiving = true
	var result: Dictionary = _session.dispatch({"type":"discover_clue","clue_id":id,"badge":badge})
	_receiving = false
	if is_host and result.ok:
		_share_clue(id,result.newly_discovered,badge,result.badge_added)


@rpc("any_peer","reliable")
func _rpc_request_clue(id: String, badge: String) -> void:
	if is_host and squad_peers.has(multiplayer.get_remote_sender_id()):
		_apply_clue(id,badge)


@rpc("authority","reliable")
func _rpc_clue(id: String, badge: String) -> void:
	_apply_clue(id,badge)


func _share_power(kind: String, result: Dictionary) -> void:
	if kind!="set_power_on" or not _in_case() or _receiving:
		return
	if is_host:
		_rpc_power.rpc(result.power_on)
	else:
		_rpc_request_power.rpc_id(1,result.power_on)


func _apply_power(on: bool) -> void:
	if not _in_case() or deployed_state.power_on==on:
		return
	_receiving = true
	_session.dispatch({"type":"set_power_on","on":on})
	_receiving = false


@rpc("any_peer","reliable")
func _rpc_request_power(on: bool) -> void:
	if is_host and _in_case() and squad_peers.has(multiplayer.get_remote_sender_id()):
		_apply_power(on)
		_rpc_power.rpc(deployed_state.power_on)


@rpc("authority","reliable")
func _rpc_power(on: bool) -> void:
	_apply_power(on)


func _share_door(id: String, opened: bool) -> void:
	if not _in_case() or _receiving or deployed_state.case_id!=COMPLEX or id not in DOORS:
		return
	if is_host:
		_rpc_door.rpc(id,opened)
	else:
		_rpc_request_door.rpc_id(1,id,opened)


func _apply_door(id: String, opened: bool) -> void:
	if not _in_case() or deployed_state.case_id!=COMPLEX or id not in DOORS or deployed_state.is_door_open(id)==opened:
		return
	_receiving = true
	_session.dispatch({"type":"set_door_open","door_id":id,"open":opened})
	_receiving = false


@rpc("any_peer","reliable")
func _rpc_request_door(id: String, opened: bool) -> void:
	if not is_host or not _in_case() or deployed_state.case_id!=COMPLEX or id not in DOORS or not squad_peers.has(multiplayer.get_remote_sender_id()):
		return
	var allowed := true
	if id in ["door_wing_gen","door_relay_vault"]:
		allowed = deployed_state.is_clue_discovered("clue_cx_keycard_log") or deployed_state.is_clue_discovered("clue_cx_relay_log")
	elif id.begins_with("shortcut_"):
		allowed = deployed_state.is_clue_discovered("clue_cx_ward_chart")
	if allowed:
		_apply_door(id,opened)
	_rpc_door.rpc(id,deployed_state.is_door_open(id))


@rpc("authority","reliable")
func _rpc_door(id: String, opened: bool) -> void:
	_apply_door(id,opened)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_receive_ping(peer_id: int, world_pos: Vector3, msg: String) -> void:
	ping_received.emit(peer_id, world_pos, msg, get_peer_color(peer_id))


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_receive_pose(peer_id: int, pos: Vector3, yaw: float, flash_on: bool, uv_on: bool) -> void:
	remote_pose_received.emit(peer_id, pos, yaw, flash_on, uv_on)
