class_name Interactable
extends StaticBody3D

## Generic interactive target (layer 2 Interactables) for clues, hinged doors,
## sliding drawers, electrical breaker box, and 104.7 MHz radio transceiver.

signal interacted(interactable: Interactable, result: Dictionary)

@export_enum("clue", "door", "drawer", "breaker", "radio", "radio_plug", "faucet", "light_switch", "keypad_safe", "cassette", "command_hub", "dispatch", "search_prop") var kind: String = "clue"
@export var source_id := ""
@export var target_id: String = ""
@export var inspect_3d: bool = false
@export var pivot_node_path: NodePath
@export var open_angle_deg: float = 88.0
@export var peek_angle_deg: float = 20.0
@export var slide_offset: Vector3 = Vector3(0.0, 0.0, 0.42)
@export var requires_uv_badge: bool = false
@export var is_locked: bool = false
@export var lock_code: String = ""

var _is_open: bool = false
var _is_peeking: bool = false
var _searched: bool = false
var _closed_transform: Transform3D = Transform3D.IDENTITY
var _pivot_node: Node3D = null
signal travel_changed(fraction: float)
signal handling(fraction: float)

# Instrument readings arrive from the UV cone, shutter or field meter.
const INSTRUMENTS := {
	"clue_tut_uv":"uv_toggle","clue_cx_salt_threshold":"uv_toggle",
	"clue_tut_camera":"tool_2","clue_cx_mirror_echo":"tool_2",
	"clue_tut_emf":"tool_3","clue_cx_cursed_relic":"tool_3"
}

const KEEPSAKES := {"search_bedroom_wardrobe":"letters","search_living_tv_cabinet":"static","search_study_bookshelf":"sleeve"}
var travel := 0.0
var blocked := false
var handles: Array[Node3D] = []
var handle_axis := Vector3.BACK
var _session_state: CaseState
var _goal := 0.0
var _speed := 0.0
var _quiet := false
var _handle_time := 1.0
var _probe: PhysicsShapeQueryParameters3D
var _probe_offset: Transform3D


func _ready() -> void:
	set_physics_process(false)
	collision_layer = 2
	collision_mask = 0
	if not pivot_node_path.is_empty():
		_pivot_node = get_node_or_null(pivot_node_path) as Node3D
		if _pivot_node != null:
			_closed_transform = _pivot_node.transform
	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		if kind in ["door", "drawer"]:
			_session_state = gs.case_state
			if kind == "door":
				gs.door_changed.connect(_on_door_changed)
			else:
				gs.drawer_changed.connect(_on_drawer_changed)
			restore_from_state()


func bind_pivot(node: Node3D) -> void:
	if node != _pivot_node:
		_pivot_node = node
		_closed_transform = node.transform
	restore_from_state()


func restore_from_state() -> void:
	if _pivot_node == null or _session_state == null:
		return
	var record: Dictionary = _session_state.mechanisms.get(target_id, {})
	_goal = float(record.get("target", 0.0))
	_is_open = _goal == 1.0
	_is_peeking = _goal > 0.0 and not _is_open
	_quiet = record.get("quiet", false)
	blocked = false
	_speed = 0.0
	_handle_time = 1.0
	_pose_handles()
	_apply_pose(float(record.get("progress", 0.0)))
	# The next physics frame performs the normal swept collision check.
	set_physics_process(travel != _goal)


# Only opt in for leaves with a direct pivot -> body -> shape hierarchy.
func guard_motion(shape: CollisionShape3D, ignore: Array[RID] = []) -> void:
	var box := BoxShape3D.new()
	box.size = (shape.shape as BoxShape3D).size - Vector3(0.004, 0.012, 0.004)
	_probe = PhysicsShapeQueryParameters3D.new()
	_probe.shape = box
	_probe.collision_mask = 1 | 4
	var excluded := ignore.duplicate()
	excluded.append(get_rid())
	_probe.exclude = excluded
	_probe_offset = transform * shape.transform


func bind_parcel(parcel: Node3D) -> void:
	_session_state = get_node("/root/GameSession").case_state
	slide_offset = Vector3(0,0,.30)
	travel_changed.connect(parcel.set_travel)
	guard_motion(get_child(0) as CollisionShape3D)
	if not _session_state.mechanisms.has(target_id) and (_session_state.is_clue_discovered(target_id) or _session_state.observations.has("brass_seen")):
		# Already examined in a save made before the cloth mechanism existed.
		_session_state.request_motion(target_id,"parcel",1.)
		_session_state.record_travel(target_id,1.)
	bind_pivot(parcel)
	get_node("/root/GameSession").state_changed.connect(_on_parcel_command)


func _on_parcel_command(command: String, _result: Dictionary) -> void:
	if command == "pull_parcel":
		restore_from_state()


func covered() -> bool:
	return kind == "parcel" and travel < 1.


func instrument_hint() -> String:
	if not INSTRUMENTS.has(target_id):
		return ""
	var gs := get_node("/root/GameSession")
	if gs.case_state == null or gs.case_state.is_clue_discovered(target_id):
		return ""
	var action: String = INSTRUMENTS[target_id]
	return get_node("/root/I18n").t("field.require."+action,{"key":InputRemapper.get_action_key_label(action)})


func hold_seconds() -> float:
	if kind=="search_prop" and target_id.begins_with("search_") and not _searched:
		return .72
	if not instrument_hint().is_empty():
		return 0.
	if kind not in ["radio","parcel","clue"] or covered() or target_id == EvidenceRules.MIRROR:
		return 0.
	var gs := get_node_or_null("/root/GameSession")
	if gs == null or gs.case_state == null or gs.case_state.is_clue_discovered(target_id):
		return 0.
	if not source_id.is_empty() and gs.case_state.observations.has(source_id):
		return 0.
	return .75 if kind == "radio" else .52


func get_prompt_text() -> String:
	var hint := instrument_hint()
	if not hint.is_empty():
		return hint
	var text := _prompt()
	var key := InputRemapper.get_action_key_label("interact")
	if hold_seconds() > 0.:
		key = get_node("/root/I18n").t("field.hold", {"key": key})
	return text.replace("[E]", "[" + key + "]")


func _prompt() -> String:
	var i18n := get_node_or_null("/root/I18n")
	var gs := get_node_or_null("/root/GameSession")
	if i18n == null:
		return "[E] %s" % target_id

	if covered():
		var key := "parcel.back" if blocked else ("parcel.moving" if _goal > 0 else "parcel.pull")
		return i18n.t("hud.interact_prompt",{"action":i18n.t(key)}) if _goal == 0 else i18n.t(key)
	match kind:
		"door":
			if is_locked:
				if target_id in ["door_wing_gen","door_relay_vault"]:
					return i18n.t("hud.cx_find_log")
				if target_id in ["shortcut_bath_isolation","shortcut_study_ward"]:
					return i18n.t("hud.cx_find_chart")
				return i18n.t("hud.interact_prompt", {"action": i18n.t("hud.door_locked")})
			var key := "hud.interact_close_door" if _is_open else "hud.interact_open_door"
			return i18n.t("hud.interact_prompt", {"action": i18n.t(key)})
		"drawer":
			if is_locked:
				return i18n.t("hud.interact_prompt", {"action": i18n.t("hud.interact_keypad")})
			var key := "hud.interact_close_drawer" if _is_open else "hud.interact_open_drawer"
			return i18n.t("hud.interact_prompt", {"action": i18n.t(key)})
		"breaker":
			var p_on: bool = gs != null and gs.case_state != null and bool(gs.case_state.power_on)
			var key := "hud.interact_breaker_off" if p_on else "hud.interact_breaker_on"
			return i18n.t("hud.interact_prompt", {"action": i18n.t(key)})
		"radio_plug":
			var key := "supply.remove" if gs.case_state.radio_test.connected else "supply.connect"
			return i18n.t("hud.interact_prompt", {"action":i18n.t(key)})
		"radio":
			var task := str({
				"clue_k2_ward_broadcast":"field.ward",
				"clue_cx_relay_log":"field.log",
				"clue_k3_relay_tape":"field.console",
				"clue_tut_radio":"field.calibrate"
			}.get(target_id,"hud.interact_play_radio"))
			return i18n.t("hud.interact_prompt", {"action": i18n.t(task)})
		"faucet":
			return i18n.t("hud.interact_prompt", {"action": i18n.t("hud.interact_faucet")})
		"light_switch":
			return i18n.t("hud.interact_prompt", {"action": i18n.t("hud.interact_light_switch")})
		"keypad_safe":
			return i18n.t("hud.interact_prompt", {"action": i18n.t("hud.interact_keypad")})
		"cassette":
			return i18n.t("hud.interact_prompt", {"action": i18n.t("hud.interact_cassette")})
		"command_hub":
			return i18n.t("hud.interact_prompt", {"action": i18n.t("hud.interact_command_hub")})
		"search_prop":
			var label := str(i18n.t("search.%s.name" % target_id))
			if KEEPSAKES.has(target_id):
				_searched = gs.case_state.board_cards.has("note:print_"+KEEPSAKES[target_id])
			var action_key := "search.prompt_checked" if _searched else "search.prompt_open"
			return i18n.t("hud.interact_prompt", {"action": i18n.t(action_key, {"name": label})})
		_:
			var title := target_id
			if gs != null and gs.case_data != null:
				var cdef: Dictionary = gs.case_data.get_clue(target_id)
				if target_id == EvidenceRules.SALT and gs.case_data.rules_version == 2 and not gs.case_state.is_clue_discovered(target_id):
					return i18n.t("hud.interact_prompt",{"action":i18n.t("observe.salt")})
				if target_id == EvidenceRules.MIRROR and gs.case_data.rules_version == 2 and not gs.case_state.is_clue_discovered(target_id):
					return i18n.t("observe.mirror")
				if EvidenceRules.DOCUMENTS.has(target_id):
					title = i18n.t("doc." + str({"clue_eviction_note":"eviction","clue_police_file":"police","clue_receipt":"receipt","clue_notebook":"notebook","clue_burnt_clipping":"clipping"}[target_id]) + ".header")
				elif not source_id.is_empty() and gs.case_state != null and not gs.case_state.is_clue_discovered(target_id):
					title = i18n.t("observe.dial")
				elif cdef.has("title_key"):
					title = i18n.t(str(cdef["title_key"]))
			return i18n.t("hud.interact_prompt", {"action": i18n.t("hud.interact_examine", {"title": title})})


func contact_distance() -> float:
	match kind:
		"door": return 1.70
		"drawer": return 1.35
		"parcel": return 1.92
		"search_prop": return 1.75
		"clue": return 2.15 if target_id == "clue_salt_line" else 1.55
		_: return 1.65


func interact(context: Dictionary = {}) -> Dictionary:
	var gs := get_node_or_null("/root/GameSession")
	var res: Dictionary = {"ok": false}
	if gs == null:
		return res

	var hint := instrument_hint()
	if not hint.is_empty():
		gs.toast_requested.emit(hint,false)
		return {"ok":false,"error":"instrument_required"}
	match kind:
		"door":
			if is_locked:
				res = {"ok": false, "locked": true, "door_id": target_id}
				interacted.emit(self, res)
				return res
			var peek: bool = bool(context.get("peek_mode", false))
			if peek:
				_is_peeking = not _is_peeking or _is_open
				set_open_visual(_is_peeking, false, true)
				res = {"ok": true, "door_id": target_id, "peek": _is_peeking, "quiet": true}
			else:
				_is_peeking = false
				var next_open := not _is_open
				res = gs.dispatch({"type": "set_door_open", "door_id": target_id, "open": next_open})
				res["loud"] = true
		"drawer":
			if is_locked:
				res = {"ok":true, "open_keypad":true, "target_id":target_id}
				interacted.emit(self, res)
				return res
			var next_open := not _is_open
			res = gs.dispatch({"type": "set_drawer_open", "drawer_id": target_id, "open": next_open})
		"breaker":
			if bool(context.get("open_panel", false)):
				res = {"ok": true, "open_breaker_panel": true, "target_id": target_id}
			else:
				var cur_on: bool = gs.case_state != null and bool(gs.case_state.power_on)
				res = gs.dispatch({"type": "set_power_on", "on": not cur_on})
		"radio_plug":
			res = gs.dispatch({"type":"set_radio_plug","connected":not gs.case_state.radio_test.connected})
		"radio":
			if gs.case_data.rules_version == 2 or target_id in ["clue_k2_ward_broadcast","clue_cx_relay_log"]:
				res = {"ok":true, "clue_id":target_id}
			else:
				res = gs.dispatch({"type":"discover_clue", "clue_id":target_id})
			res["play_radio"] = true
		"faucet":
			_is_open = not _is_open
			res = {"ok": true, "faucet_on": _is_open, "target_id": target_id}
		"light_switch":
			_is_open = not _is_open
			res = {"ok": true, "switch_on": _is_open, "room_id": target_id}
		"keypad_safe":
			res = {"ok": true, "open_keypad": true, "target_id": target_id, "lock_code": lock_code}
		"cassette":
			res = {"ok": true, "collect_cassette": target_id}
		"command_hub":
			res = {"ok": true, "open_command_hub": true}
		"search_prop":
			_searched = true
			var note_key := "search.%s.note" % target_id
			var i18n := get_node_or_null("/root/I18n")
			if KEEPSAKES.has(target_id):
				var code: String = KEEPSAKES[target_id]
				var note_id := "print_"+code
				if not gs.case_state.board_cards.has("note:"+note_id):
					gs.dispatch({"type":"add_note","note_id":note_id,"text":i18n.t("keepsake.sealed")})
					if preload("res://scripts/ui/print_album.gd").complete(gs.case_state):
						_knocks(gs.case_state)
				gs.toast_requested.emit(i18n.t("keepsake.filed",{"key":"J"}),false)
			elif i18n != null:
				gs.toast_requested.emit(str(i18n.t(note_key)), false)
			if gs.load_audio_stream_safe("sfx_wood_knock") != null:
				gs.play_ui_sound("sfx_wood_knock")
			else:
				gs.play_ui_sound("ui_click")
			res = {"ok": true, "searched": true, "target_id": target_id, "note_key": note_key}
		"parcel","clue":
			if covered():
				if _goal != 0:
					return {"ok":false,"error":"motion_pending"}
				return gs.dispatch({"type":"pull_parcel"})
			if gs.case_data.rules_version == 2 and EvidenceRules.DOCUMENTS.has(target_id):
				if collision_layer == 0:
					return {"ok":false, "error":"hidden_document"}
				res = gs.dispatch({"type":"observe_source", "source":EvidenceRules.DOCUMENTS[target_id], "clue_id":target_id})
				res["read_document"] = res.ok
				interacted.emit(self, res)
				return res
			if not source_id.is_empty():
				res = gs.dispatch({"type":"observe_source", "source":source_id, "clue_id":target_id})
				if res.get("fresh", false) and not gs.case_state.is_clue_discovered(target_id):
					gs.toast_requested.emit(get_node("/root/I18n").field_observation(source_id, gs.settings.get("guided_play", false)), false)
				interacted.emit(self, res)
				return res
			if target_id == EvidenceRules.BRASS and gs.case_data.rules_version == 2:
				res = gs.dispatch({"type":"observe_source","source":"brass_seen","clue_id":target_id})
				res["open_inspect_3d"] = inspect_3d
				interacted.emit(self,res)
				return res
			if target_id == EvidenceRules.SALT and gs.case_data.rules_version == 2:
				if context.get("salt_drag",false):
					return gs.dispatch({"type":"trace_salt","clue_id":target_id})
				if not gs.case_state.is_clue_discovered(target_id):
					gs.toast_requested.emit(get_node("/root/I18n").field_observation("salt_hint", gs.settings.get("guided_play", false)),false)
				return {"ok":true,"type":"look_at_salt","clue_id":target_id}
			if target_id == EvidenceRules.MIRROR and gs.case_data.rules_version == 2:
				if not gs.case_state.is_clue_discovered(target_id):
					gs.toast_requested.emit(get_node("/root/I18n").field_observation("mirror_hint", gs.settings.get("guided_play", false)), false)
				return {"ok":true,"type":"look_at_mirror","clue_id":target_id}
			var badge := ""
			if bool(context.get("uv_active", false)):
				badge = "uv"
			elif bool(context.get("emf_active", false)):
				badge = "emf"
			res = gs.dispatch({"type": "discover_clue", "clue_id": target_id, "badge": badge})
			res["open_inspect_3d"] = inspect_3d
			res["clue_id"] = target_id

	interacted.emit(self, res)
	return res


func _on_door_changed(door_id: String, is_open: bool) -> void:
	if kind == "door" and door_id == target_id:
		_is_peeking = false
		set_open_visual(is_open, false, false)


func _on_drawer_changed(drawer_id: String, is_open: bool) -> void:
	if kind == "drawer" and drawer_id == target_id:
		is_locked = false
		set_open_visual(is_open, false, false)


func set_open_visual(open: bool, instant: bool = false, is_peek: bool = false) -> void:
	_is_open = open and not is_peek
	if _pivot_node == null:
		return
	_quiet = is_peek
	_goal = 1.0 if open else 0.0
	if open and is_peek:
		_goal = minf(1.0, absf(peek_angle_deg) / maxf(0.01, absf(open_angle_deg)))
	if _session_state != null:
		var saved: Dictionary = _session_state.mechanisms.get(target_id, {})
		if saved.get("target") != _goal or saved.get("quiet") != _quiet:
			_session_state.request_motion(target_id, kind, _goal, _quiet)
		_session_state.record_travel(target_id, travel)
	blocked = false
	if instant or not is_inside_tree():
		_speed = 0.0
		_handle_time = 1.0
		_pose_handles()
		_apply_pose(_goal)
		set_physics_process(false)
		return
	if kind == "door" and travel == 0.0 and open:
		_handle_time = 0.0
	set_physics_process(true)


func _pose_handles() -> void:
	var press := smoothstep(0.0, 0.13, _handle_time) * (1.0 - smoothstep(0.15, 0.39, _handle_time))
	for handle in handles:
		handle.basis = Basis(handle_axis, deg_to_rad(24.0) * press)


func _pose_at(value: float) -> Transform3D:
	if kind == "door":
		return _closed_transform.rotated_local(Vector3.UP, deg_to_rad(open_angle_deg * value))
	return _closed_transform.translated_local(slide_offset * value)


func _apply_pose(value: float) -> void:
	travel = value
	if _session_state != null:
		_session_state.record_travel(target_id, travel)
	_pivot_node.transform = _pose_at(value)
	travel_changed.emit(value)


func _physics_process(delta: float) -> void:
	if _handle_time < 0.39:
		_handle_time += delta
		_pose_handles()
		if _handle_time < 0.1:
			return
	if travel == _goal:
		if _handle_time >= 0.39:
			set_physics_process(false)
		return
	# Accelerate and brake in normalized travel units. Keep velocity on reversal.
	var span := maxf(1.0, absf(open_angle_deg))
	var limit := (30.0 if _quiet else 108.0) / span
	var accel := 340.0 / span
	if kind == "parcel":
		limit = 1.38
		accel = 5.5
	elif kind == "drawer":
		limit = 2.35 if _goal > 0.0 else 2.85
		accel = 16.0
	# On restart, check a complete sweep interval first. Otherwise resetting
	# velocity after each blocked frame lets the parcel creep forward.
	if kind == "parcel" and is_zero_approx(_speed) and _probe != null:
		var ahead := move_toward(travel,_goal,.01/slide_offset.length())
		_probe.transform = _pivot_node.get_parent_node_3d().global_transform * _pose_at(ahead) * _probe_offset
		if not get_world_3d().direct_space_state.intersect_shape(_probe,1).is_empty():
			blocked = true
			return
	var remaining := _goal - travel
	var desired := signf(remaining) * minf(limit, sqrt(2.0 * accel * absf(remaining)))
	_speed = move_toward(_speed, desired, accel * delta)
	var step := _speed * delta
	if step * remaining >= 0.0 and absf(step) >= absf(remaining):
		step = remaining
	var start := travel
	var end := clampf(start + step, 0.0, 1.0)
	# Sweep in <=1 degree or <=1 cm increments even at low physics rates.
	var subdivisions := maxi(1, ceili(absf(end - start) * (span if kind == "door" else slide_offset.length() * 100.0)))
	for i in range(1, subdivisions + 1):
		var next := end if i == subdivisions else lerpf(start, end, float(i) / subdivisions)
		if _probe != null:
			_probe.transform = _pivot_node.get_parent_node_3d().global_transform * _pose_at(next) * _probe_offset
			if not get_world_3d().direct_space_state.intersect_shape(_probe, 1).is_empty():
				# Hold the last safe pose and resume when the obstruction clears.
				blocked = true
				_speed = 0.0
				return
		blocked = false
		_apply_pose(next)
	if travel == _goal:
		_speed = 0.0

func _knocks(state: CaseState) -> void:
	var session := get_node("/root/GameSession")
	await get_tree().create_timer(1.8,false).timeout
	if state != session.case_state:
		return
	session.toast_requested.emit(get_node("/root/I18n").t("keepsake.answer"),false)
	var stream: AudioStream = session.load_audio_stream_safe("sfx_wood_knock")
	if stream == null:
		return
	var sound := AudioStreamPlayer3D.new()
	sound.stream = stream
	sound.bus = &"Room_Dry"
	add_child(sound)
	sound.play()
	await get_tree().create_timer(.43,false).timeout
	sound.finished.connect(sound.queue_free,CONNECT_ONE_SHOT)
	sound.play()
