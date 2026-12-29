class_name InputRemapper
extends RefCounted

## Full Runtime Keybind Remapping + Default Reset + Complete Gamepad Action Mapping.

const REMAPPABLE_ACTIONS: Array[String] = [
	"move_forward",
	"move_back",
	"move_left",
	"move_right",
	"sprint",
	"crouch",
	"interact",
	"flashlight_toggle",
	"uv_toggle",
	"tool_1",
	"tool_2",
	"tool_3",
	"evidence_board",
]

const DEFAULT_KEYS: Dictionary = {
	"move_forward": KEY_W,
	"move_back": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"sprint": KEY_SHIFT,
	"crouch": KEY_C,
	"interact": KEY_E,
	"flashlight_toggle": KEY_F,
	"uv_toggle": KEY_U,
	"tool_1": KEY_1,
	"tool_2": KEY_2,
	"tool_3": KEY_3,
	"evidence_board": KEY_TAB,
}

const SECONDARY_DEFAULT_KEYS: Dictionary = {
	"crouch": [KEY_CTRL],
}

const GAMEPAD_BUTTON_MAP: Dictionary = {
	"interact": JOY_BUTTON_A,
	"crouch": JOY_BUTTON_B,
	"flashlight_toggle": JOY_BUTTON_X,
	"uv_toggle": JOY_BUTTON_Y,
	"sprint": JOY_BUTTON_LEFT_STICK,
	"tool_1": JOY_BUTTON_DPAD_LEFT,
	"tool_2": JOY_BUTTON_DPAD_UP,
	"tool_3": JOY_BUTTON_DPAD_RIGHT,
	"evidence_board": JOY_BUTTON_BACK,
	"pause_menu": JOY_BUTTON_START,
}


static func rebind_action_key(action_name: String, keycode: int, extra_keys: Array = []) -> bool:
	if not InputMap.has_action(action_name) or keycode <= 0:
		return false
	# Remove existing keyboard events while preserving gamepad / mouse bindings.
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey:
			InputMap.action_erase_event(action_name, ev)
	var all_keys: Array[int] = [keycode]
	for ek_v in extra_keys:
		var ek := int(ek_v)
		if ek > 0 and not all_keys.has(ek):
			all_keys.append(ek)
	for code in all_keys:
		var kev := InputEventKey.new()
		kev.physical_keycode = code as Key
		kev.keycode = code as Key
		InputMap.action_add_event(action_name, kev)
	return true


static func get_action_key_label(action_name: String) -> String:
	if not InputMap.has_action(action_name):
		return "?"
	var labels: Array[String] = []
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey:
			var k := ev as InputEventKey
			var code := k.physical_keycode if k.physical_keycode != 0 else k.keycode
			var text := OS.get_keycode_string(code)
			if not text.is_empty() and not labels.has(text):
				labels.append(text)
	return " / ".join(labels) if not labels.is_empty() else "?"


static func export_keybinds() -> Dictionary:
	var out: Dictionary = {}
	for act in REMAPPABLE_ACTIONS:
		if not InputMap.has_action(act):
			continue
		var codes: Array[int] = []
		for ev in InputMap.action_get_events(act):
			if ev is InputEventKey:
				var k := ev as InputEventKey
				var code := int(k.physical_keycode if k.physical_keycode != 0 else k.keycode)
				if code > 0 and not codes.has(code):
					codes.append(code)
		if codes.size() == 1:
			out[act] = codes[0]
		elif codes.size() > 1:
			out[act] = codes
	return out


static func apply_keybinds(binds: Dictionary) -> void:
	for act_v in binds.keys():
		var act := str(act_v)
		if not REMAPPABLE_ACTIONS.has(act):
			continue
		var raw: Variant = binds[act_v]
		if raw is Array:
			var arr := raw as Array
			if not arr.is_empty():
				rebind_action_key(act, int(arr[0]), arr.slice(1))
		else:
			var primary := int(raw)
			var extras: Array = SECONDARY_DEFAULT_KEYS.get(act, []) if primary == int(DEFAULT_KEYS.get(act, 0)) else []
			rebind_action_key(act, primary, extras)


static func reset_defaults() -> Dictionary:
	for act in DEFAULT_KEYS.keys():
		var act_name := str(act)
		rebind_action_key(act_name, int(DEFAULT_KEYS[act]), SECONDARY_DEFAULT_KEYS.get(act_name, []))
	ensure_gamepad_mappings()
	return export_keybinds()


static func ensure_gamepad_mappings() -> int:
	var added := 0
	for act in GAMEPAD_BUTTON_MAP.keys():
		var action_name := str(act)
		if not InputMap.has_action(action_name):
			continue
		var btn_idx: int = int(GAMEPAD_BUTTON_MAP[act])
		var exists := false
		for ev in InputMap.action_get_events(action_name):
			if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == btn_idx:
				exists = true
				break
		if not exists:
			var jb := InputEventJoypadButton.new()
			jb.button_index = btn_idx as JoyButton
			InputMap.action_add_event(action_name, jb)
			added += 1

	# Right trigger -> primary_action (SLR camera shutter)
	if InputMap.has_action("primary_action"):
		var has_rt := false
		for ev in InputMap.action_get_events("primary_action"):
			if ev is InputEventJoypadMotion and (ev as InputEventJoypadMotion).axis == JOY_AXIS_TRIGGER_RIGHT:
				has_rt = true
				break
		if not has_rt:
			var jm := InputEventJoypadMotion.new()
			jm.axis = JOY_AXIS_TRIGGER_RIGHT
			jm.axis_value = 0.6
			InputMap.action_add_event("primary_action", jm)
			added += 1
	return added


static func conflicts(action: String, key: int) -> bool:
	if key in [KEY_I,KEY_J,KEY_K,KEY_M,KEY_H,KEY_Q,KEY_X,KEY_V,KEY_G,KEY_R,KEY_SPACE,KEY_F1,KEY_F2,KEY_F3,KEY_F4,KEY_F9]:
		return true
	for other in InputMap.get_actions():
		if other==action or other.begins_with("ui_"):
			continue
		for event in InputMap.action_get_events(other):
			if event is InputEventKey and key in [event.physical_keycode,event.keycode]:
				return true
	return false
