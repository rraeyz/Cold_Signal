class_name CoopNetwork
extends Node

## Zero-Cost 4-Player Listen-Server Co-op Networking (`ENetMultiplayerPeer`).
## 1 Host + up to 3 Clients = 4 Players Max (no dedicated server rental needed!).
## Supports:
## - UDP LAN / Virtual-LAN (Radmin VPN / ZeroTier) Auto-Discovery on port 40315
## - Host-Authoritative CaseState RPC replication + SHA-256 parity + Late-Join full snapshots
## - 4 Specialist Co-op Roles (Signal Analyst, Forensic Photographer, Field Technician, Bureau Lead)
## - 3D Tactical Pings & Quick Radio Comms (`Q` / `F1-F4`)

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
var _sync_bridge: CoopSyncBridge = null


func _ready() -> void:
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
	_init_sync_bridge(true)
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
	_init_sync_bridge(false)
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
	_sync_bridge = null
	connection_status_changed.emit("offline")


func _init_sync_bridge(host_flag: bool) -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		gs.ensure_active_case()
		if gs.case_state != null:
			_sync_bridge = CoopSyncBridge.new(gs.case_state, host_flag)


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
	var my_id := multiplayer.get_unique_id()
	if is_host:
		if squad_peers.has(my_id):
			squad_peers[my_id]["role"] = role_id
			_rpc_sync_squad.rpc(squad_peers)
			squad_changed.emit(squad_peers.duplicate(true))
	else:
		_rpc_register_client.rpc_id(1, local_name, local_role)


func broadcast_game_action(action: Dictionary) -> void:
	if not is_active:
		return
	if is_host:
		_host_process_action(1, action)
	else:
		_rpc_client_submit_action.rpc_id(1, action)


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
			var gs := get_node_or_null("/root/GameSession")
			var cid: String = str(gs.active_case_id) if gs != null else "case_01_4b"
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
	var color_idx := squad_peers.size() % PLAYER_COLORS.size()
	squad_peers[peer_id] = {
		"peer_id": peer_id,
		"name": "Agent-%d" % (squad_peers.size() + 1),
		"role": "signal_analyst",
		"color_idx": color_idx,
		"ready": true,
	}
	_rpc_sync_squad.rpc(squad_peers)
	squad_changed.emit(squad_peers.duplicate(true))
	# Late-Join / Reconnect full authoritative snapshot sync!
	if _sync_bridge != null:
		_rpc_apply_full_snapshot.rpc_id(peer_id, _sync_bridge.export_full_snapshot())


func _on_peer_disconnected(peer_id: int) -> void:
	if squad_peers.has(peer_id):
		squad_peers.erase(peer_id)
		if is_host:
			_rpc_sync_squad.rpc(squad_peers)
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
		_rpc_sync_squad.rpc(squad_peers)
		squad_changed.emit(squad_peers.duplicate(true))


@rpc("authority", "reliable")
func _rpc_sync_squad(peers: Dictionary) -> void:
	squad_peers = peers.duplicate(true)
	squad_changed.emit(squad_peers.duplicate(true))


@rpc("any_peer", "reliable")
func _rpc_client_submit_action(action: Dictionary) -> void:
	if not is_host:
		return
	_host_process_action(multiplayer.get_remote_sender_id(), action)


func _host_process_action(sender_peer: int, action: Dictionary) -> void:
	if _sync_bridge == null:
		return
	var res := _sync_bridge.submit_host_action(sender_peer, action)
	if bool(res.get("ok", false)):
		_rpc_apply_action_packet.rpc(res["packet"] as Dictionary)


@rpc("authority", "reliable")
func _rpc_apply_action_packet(packet: Dictionary) -> void:
	if is_host or _sync_bridge == null:
		return
	var res := _sync_bridge.apply_remote_packet(packet)
	if bool(res.get("needs_snapshot", false)):
		_rpc_request_snapshot.rpc_id(1)


@rpc("any_peer", "reliable")
func _rpc_request_snapshot() -> void:
	if is_host and _sync_bridge != null:
		var sender := multiplayer.get_remote_sender_id()
		_rpc_apply_full_snapshot.rpc_id(sender, _sync_bridge.export_full_snapshot())


@rpc("authority", "reliable")
func _rpc_apply_full_snapshot(snap: Dictionary) -> void:
	if not is_host and _sync_bridge != null:
		_sync_bridge.apply_full_snapshot(snap)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_receive_ping(peer_id: int, world_pos: Vector3, msg: String) -> void:
	ping_received.emit(peer_id, world_pos, msg, get_peer_color(peer_id))


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _rpc_receive_pose(peer_id: int, pos: Vector3, yaw: float, flash_on: bool, uv_on: bool) -> void:
	remote_pose_received.emit(peer_id, pos, yaw, flash_on, uv_on)
