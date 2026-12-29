class_name OverlayRouter
extends Node

## Modal controls live in a single CanvasLayer. Only the front control should
## receive pointer events or shortcuts. Preserve underlying editor state.
signal changed
var stack: Array[Control] = []
var _panels := {}
var _previous := {}
var _shield := Control.new()


func mount(layer: CanvasLayer) -> void:
	_shield.name = "ModalShield"
	layer.add_child(_shield)
	_shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shield.mouse_filter = Control.MOUSE_FILTER_STOP
	_shield.hide()


func register(panel: Control, back: Callable, shortcut := KEY_NONE, hide_hud := true) -> void:
	if panel == null or _panels.has(panel):
		return
	_panels[panel] = {"back":back,"key":shortcut,"hide_hud":hide_hud,"mode":panel.process_mode}
	panel.visibility_changed.connect(_visibility.bind(panel))
	if panel.visible:
		_visibility(panel)


func _visibility(panel: Control) -> void:
	if not is_inside_tree() or not panel.is_inside_tree():
		return
	var focus := get_viewport().gui_get_focus_owner()
	var restore: Control
	if panel.visible:
		if panel in stack:
			return
		_previous[panel] = focus
		if focus != null and not panel.is_ancestor_of(focus):
			focus.release_focus()
		stack.append(panel)
	else:
		if panel not in stack:
			return
		if panel == stack.back() and is_instance_valid(_previous.get(panel)):
			restore = _previous[panel]
		stack.erase(panel)
		_previous.erase(panel)
		panel.process_mode = _panels[panel].mode
	_shield.visible = not stack.is_empty()
	for item in stack:
		item.process_mode = _panels[item].mode if item == stack.back() else Node.PROCESS_MODE_DISABLED
	if not stack.is_empty():
		_shield.move_to_front()
		stack.back().move_to_front()
		if restore != null and restore.is_visible_in_tree() and stack.back().is_ancestor_of(restore):
			restore.grab_focus()
	changed.emit()


func hides_hud() -> bool:
	return not stack.is_empty() and _panels[stack.back()].hide_hud


func _input(event: InputEvent) -> void:
	if stack.is_empty() or not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
		return
	var top: Control = stack.back()
	if top is PauseMenu and top.capturing_key():
		return
	var policy: Dictionary = _panels[top]
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		if event.is_action_pressed("pause_menu"):
			focus.release_focus()
			get_viewport().set_input_as_handled()
		return
	# Board owns its lightbox, link and drag cancellation. Keypad consumes digits.
	if top is EvidenceBoardUI or top is KeypadOverlay or not policy.back.is_valid():
		return
	if event.is_action_pressed("pause_menu") or (event is InputEventKey and policy.key!=KEY_NONE and event.keycode==policy.key):
		get_viewport().set_input_as_handled()
		policy.back.call()
