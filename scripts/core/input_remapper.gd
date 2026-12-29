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


static func rebind_action_key(action_name: String, keycode: int) -> bool:
	if not InputMap.has_action(action_name) or keycode <= 0:
		return false
	# Remove existing keyboard events while preserving gamepad / mouse bindings.
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey:
			InputMap.action_erase_event(action_name, ev)
	var kev := InputEventKey.new()
	kev.physical_keycode = keycode as Key
	kev.keycode = keycode as Key
	InputMap.action_add_event(action_name, kev)
	return true


static func get_action_key_label(action_name: String) -> String:
	if not InputMap.has_action(action_name):
		return "?"
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey:
			var k := ev as InputEventKey
			var code := k.physical_keycode if k.physical_keycode != 0 else k.keycode
			return OS.get_keycode_string(code)
	return "?"


static func export_keybinds() -> Dictionary:
	var out: Dictionary = {}
	for act in REMAPPABLE_ACTIONS:
		if not InputMap.has_action(act):
			continue
		for ev in InputMap.action_get_events(act):
			if ev is InputEventKey:
				var k := ev as InputEventKey
				out[act] = int(k.physical_keycode if k.physical_keycode != 0 else k.keycode)
				break
	return out


static func apply_keybinds(binds: Dictionary) -> void:
	for act_v in binds.keys():
		var act := str(act_v)
		if REMAPPABLE_ACTIONS.has(act):
			rebind_action_key(act, int(binds[act_v]))


static func reset_defaults() -> Dictionary:
	for act in DEFAULT_KEYS.keys():
		rebind_action_key(str(act), int(DEFAULT_KEYS[act]))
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
