class_name CoopSyncBridge
extends RefCounted

## Phase-3-ready deterministic Co-op Action Log & Checksum Synchronization Bridge.
## Wraps `CaseState.apply_action()` with SHA-256 state hashing, ordered packet replication,
## desync detection, and authoritative snapshot recovery. Zero Node3D dependencies.

var state: CaseState = null
var is_host: bool = true
var action_log: Array[Dictionary] = []


func _init(p_state: CaseState, p_is_host: bool = true) -> void:
	state = p_state
	is_host = p_is_host


static func compute_state_hash(target_state: CaseState) -> String:
	if target_state == null:
		return ""
	var canonical := JSON.stringify(target_state.serialize())
	return canonical.sha256_text()


func submit_host_action(peer_id: int, action: Dictionary) -> Dictionary:
	if not is_host or state == null:
		return {"ok": false, "error": "not_host"}
	var res := state.apply_action(action)
	if not bool(res.get("ok", false)):
		return {"ok": false, "error": str(res.get("error", "action_failed")), "result": res}
	var packet := {
		"seq": state.action_seq,
		"peer_id": peer_id,
		"action": action.duplicate(true),
		"state_hash": compute_state_hash(state),
	}
	action_log.append(packet)
	return {"ok": true, "packet": packet, "result": res}


func apply_remote_packet(packet: Dictionary) -> Dictionary:
	if state == null:
		return {"ok": false, "in_sync": false, "error": "null_state"}
	var expected_seq := int(packet.get("seq", -1))
	if expected_seq != state.action_seq + 1:
		return {
			"ok": false,
			"in_sync": false,
			"needs_snapshot": true,
			"error": "seq_mismatch:%d!=%d" % [expected_seq, state.action_seq + 1],
		}
	var act: Dictionary = packet.get("action", {}) as Dictionary
	var res := state.apply_action(act)
	if not bool(res.get("ok", false)):
		return {"ok": false, "in_sync": false, "needs_snapshot": true, "error": str(res.get("error", "replay_failed"))}

	var local_hash := compute_state_hash(state)
	var host_hash := str(packet.get("state_hash", ""))
	var in_sync := local_hash == host_hash
	if in_sync:
		action_log.append(packet.duplicate(true))
	return {
		"ok": in_sync,
		"in_sync": in_sync,
		"needs_snapshot": not in_sync,
		"local_hash": local_hash,
		"host_hash": host_hash,
	}


func export_full_snapshot() -> Dictionary:
	return {
		"seq": state.action_seq,
		"state_hash": compute_state_hash(state),
		"snapshot": state.serialize(),
	}


func apply_full_snapshot(payload: Dictionary) -> bool:
	if state == null:
		return false
	var snap: Dictionary = payload.get("snapshot", {}) as Dictionary
	if not state.deserialize(snap):
		return false
	return compute_state_hash(state) == str(payload.get("state_hash", ""))
