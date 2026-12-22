class_name Interactable
extends StaticBody3D

## Generic interactive target (layer 2 Interactables) for clues, hinged doors,
## sliding drawers, electrical breaker box, and 104.7 MHz radio transceiver.

signal interacted(interactable: Interactable, result: Dictionary)

@export_enum("clue", "door", "drawer", "breaker", "radio", "faucet", "light_switch", "keypad_safe", "cassette", "command_hub") var kind: String = "clue"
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
var _closed_transform: Transform3D = Transform3D.IDENTITY
var _pivot_node: Node3D = null
var _tween: Tween = null


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	if not pivot_node_path.is_empty():
		_pivot_node = get_node_or_null(pivot_node_path) as Node3D
		if _pivot_node != null:
			_closed_transform = _pivot_node.transform
	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		if kind == "door":
			gs.door_changed.connect(_on_door_changed)
			if gs.case_state != null and gs.case_state.is_door_open(target_id):
				set_open_visual(true, true)
		elif kind == "drawer":
			gs.drawer_changed.connect(_on_drawer_changed)
			if gs.case_state != null and gs.case_state.is_drawer_open(target_id):
				set_open_visual(true, true)


func bind_pivot(node: Node3D) -> void:
	_pivot_node = node
	if _pivot_node != null:
		_closed_transform = _pivot_node.transform


func get_prompt_text() -> String:
	var i18n := get_node_or_null("/root/I18n")
	var gs := get_node_or_null("/root/GameSession")
	if i18n == null:
		return "[E] %s" % target_id

	match kind:
		"door":
			if is_locked:
				return i18n.t("hud.interact_prompt", {"action": i18n.t("hud.door_locked")})
			var key := "hud.interact_close_door" if _is_open else "hud.interact_open_door"
			return i18n.t("hud.interact_prompt", {"action": i18n.t(key)})
		"drawer":
			var key := "hud.interact_close_drawer" if _is_open else "hud.interact_open_drawer"
			return i18n.t("hud.interact_prompt", {"action": i18n.t(key)})
		"breaker":
			var p_on: bool = gs != null and gs.case_state != null and bool(gs.case_state.power_on)
			var key := "hud.interact_breaker_off" if p_on else "hud.interact_breaker_on"
			return i18n.t("hud.interact_prompt", {"action": i18n.t(key)})
		"radio":
			return i18n.t("hud.interact_prompt", {"action": i18n.t("hud.interact_play_radio")})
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
		_:
			var title := target_id
			if gs != null and gs.case_data != null:
				var cdef: Dictionary = gs.case_data.get_clue(target_id)
				if cdef.has("title_key"):
					title = i18n.t(str(cdef["title_key"]))
			return i18n.t("hud.interact_prompt", {"action": i18n.t("hud.interact_examine", {"title": title})})


func interact(context: Dictionary = {}) -> Dictionary:
	var gs := get_node_or_null("/root/GameSession")
	var res: Dictionary = {"ok": false}
	if gs == null:
		return res

	match kind:
		"door":
			if is_locked:
				res = {"ok": false, "locked": true, "door_id": target_id}
				interacted.emit(self, res)
				return res
			var peek: bool = bool(context.get("peek_mode", false))
			if peek and not _is_open:
				_is_peeking = not _is_peeking
				set_open_visual(_is_peeking, false, true)
				res = {"ok": true, "door_id": target_id, "peek": _is_peeking, "quiet": true}
			else:
				_is_peeking = false
				var next_open := not _is_open
				res = gs.dispatch({"type": "set_door_open", "door_id": target_id, "open": next_open})
				res["loud"] = true
		"drawer":
			var next_open := not _is_open
			res = gs.dispatch({"type": "set_drawer_open", "drawer_id": target_id, "open": next_open})
		"breaker":
			if bool(context.get("open_panel", false)):
				res = {"ok": true, "open_breaker_panel": true, "target_id": target_id}
			else:
				var cur_on: bool = gs.case_state != null and bool(gs.case_state.power_on)
				res = gs.dispatch({"type": "set_power_on", "on": not cur_on})
		"radio":
			res = gs.dispatch({"type": "discover_clue", "clue_id": target_id})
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
		"clue":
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
		set_open_visual(is_open, false, false)


func set_open_visual(open: bool, instant: bool = false, is_peek: bool = false) -> void:
	_is_open = open and not is_peek
	if _pivot_node == null:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()

	var target_xform := _closed_transform
	if kind == "door":
		if open:
			var ang := peek_angle_deg if is_peek else open_angle_deg
			target_xform = _closed_transform.rotated_local(Vector3.UP, deg_to_rad(ang))
	elif kind == "drawer":
		if open:
			target_xform = _closed_transform.translated_local(slide_offset)

	if instant or not is_inside_tree():
		_pivot_node.transform = target_xform
		return

	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_CUBIC)
	_tween.set_ease(Tween.EASE_OUT)
	_tween.tween_property(_pivot_node, "transform", target_xform, 0.72 if is_peek else 0.42)
