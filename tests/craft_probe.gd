extends SceneTree

var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  [PASS] ", msg)
	else:
		_failures += 1
		push_error("FAIL: " + msg)
		print("  [FAIL] ", msg)


func _wall_aabbs(world: Node) -> Array[Dictionary]:
	var arch := world.find_child("Architecture", true, false)
	var out: Array[Dictionary] = []
	if arch == null:
		return out
	for child in arch.get_children():
		if child is StaticBody3D and child.name.begins_with("Wall_"):
			for sub in child.get_children():
				if sub is MeshInstance3D and sub.mesh is BoxMesh:
					var sz: Vector3 = (sub.mesh as BoxMesh).size
					var pos: Vector3 = (child as Node3D).position + (sub as Node3D).position
					out.append({
						"name": child.name,
						"min": pos - sz * 0.5,
						"max": pos + sz * 0.5,
					})
	return out


func _find_overlaps(boxes: Array[Dictionary]) -> Array[String]:
	var hits: Array[String] = []
	for i in range(boxes.size()):
		var a: Dictionary = boxes[i]
		var a_min: Vector3 = a.min
		var a_max: Vector3 = a.max
		for j in range(i + 1, boxes.size()):
			var b: Dictionary = boxes[j]
			var b_min: Vector3 = b.min
			var b_max: Vector3 = b.max
			var ox := minf(a_max.x, b_max.x) - maxf(a_min.x, b_min.x)
			var oy := minf(a_max.y, b_max.y) - maxf(a_min.y, b_min.y)
			var oz := minf(a_max.z, b_max.z) - maxf(a_min.z, b_min.z)
			if ox > 0.002 and oy > 0.002 and oz > 0.002:
				hits.append("%s x %s (%.3f, %.3f, %.3f)" % [a.name, b.name, ox, oy, oz])
	return hits


func _collect_texts(node: Node, out: Array[String]) -> void:
	if node is TabContainer:
		var tc := node as TabContainer
		for i in tc.get_tab_count():
			out.append(tc.get_tab_title(i))
	elif node is Label:
		out.append((node as Label).text)
	elif node is Button:
		out.append((node as Button).text)
	for ch in node.get_children():
		_collect_texts(ch, out)


func _run() -> void:
	print("=== Cold Signal Craft Regression Probe ===")
	var gs := root.get_node("/root/GameSession")
	var i18n := root.get_node("/root/I18n")

	# 1. Wall zero-overlap & clean prop mounts in Apartment 4B and Ward 4
	gs.start_case_by_id("case_01_4b")
	var apt_scene := load("res://scenes/world/apartment_4b.tscn") as PackedScene
	var apt := apt_scene.instantiate()
	root.add_child(apt)
	await physics_frame
	var overlaps_4b := _find_overlaps(_wall_aabbs(apt))
	_check(overlaps_4b.is_empty(), "Apartment 4B has zero overlapping wall boxes (found %d: %s)" % [overlaps_4b.size(), ", ".join(overlaps_4b.slice(0, 4))])

	var has_bad_pipes := false
	for slot in apt.asset_slots:
		if slot.asset_id == "modular_pipes":
			has_bad_pipes = true
	_check(not has_bad_pipes, "Apartment 4B does not mount raw multi-piece modular_pipes kit")

	var breaker := apt.find_child("BreakerBox", true, false) as Node3D
	_check(breaker != null and breaker.position.x >= -1.125, "Hallway BreakerBox mounts flush on east wall face without embedding (x=%.3f)" % (breaker.position.x if breaker != null else -99.0))
	apt.queue_free()
	await process_frame

	gs.start_case_by_id("case_02_karasu")
	var ward_scene := load("res://scenes/world/karasu_ward4.tscn") as PackedScene
	var ward := ward_scene.instantiate()
	root.add_child(ward)
	await physics_frame
	var overlaps_ward := _find_overlaps(_wall_aabbs(ward))
	_check(overlaps_ward.is_empty(), "Karasu Ward 4 has zero overlapping wall boxes (found %d: %s)" % [overlaps_ward.size(), ", ".join(overlaps_ward.slice(0, 4))])
	ward.queue_free()
	await process_frame

	# 2. Fullscreen preservation & Window Mode control
	var gm_script: Script = GraphicsManager
	var has_resolver := gm_script.get_script_method_list().any(func(m: Dictionary) -> bool: return str(m.get("name", "")) == "resolve_target_window_mode")
	_check(has_resolver, "GraphicsManager exposes resolve_target_window_mode()")
	if has_resolver:
		var preserved: int = int(gm_script.call("resolve_target_window_mode", {"window_mode": "windowed"}, DisplayServer.WINDOW_MODE_FULLSCREEN, false))
		_check(preserved == DisplayServer.WINDOW_MODE_FULLSCREEN, "Non-explicit settings apply preserves user Fullscreen mode")
		var explicit_win: int = int(gm_script.call("resolve_target_window_mode", {"window_mode": "windowed"}, DisplayServer.WINDOW_MODE_FULLSCREEN, true))
		_check(explicit_win == DisplayServer.WINDOW_MODE_WINDOWED, "Explicit window_mode change switches to windowed")
		var explicit_fs: int = int(gm_script.call("resolve_target_window_mode", {"window_mode": "fullscreen"}, DisplayServer.WINDOW_MODE_WINDOWED, true))
		_check(explicit_fs == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN, "Explicit fullscreen selection targets exclusive fullscreen")

	# 3. Ctrl crouch preservation & full keybind remapping
	InputRemapper.reset_defaults()
	var exported := InputRemapper.export_keybinds()
	InputRemapper.apply_keybinds(exported)
	var crouch_keys: Array[int] = []
	for ev in InputMap.action_get_events("crouch"):
		if ev is InputEventKey:
			var k := ev as InputEventKey
			crouch_keys.append(int(k.physical_keycode if k.physical_keycode != 0 else k.keycode))
	_check(crouch_keys.has(KEY_C) and crouch_keys.has(KEY_CTRL), "Crouch keeps both C and Ctrl after export/apply round-trip (%s)" % str(crouch_keys))

	var rebind_ctrl := InputRemapper.rebind_action_key("crouch", KEY_CTRL)
	_check(rebind_ctrl and InputRemapper.get_action_key_label("crouch") == OS.get_keycode_string(KEY_CTRL), "Rebinding crouch to Ctrl succeeds")
	InputRemapper.reset_defaults()

	# 4. SettingsPanel Window Mode + Turkish localization + keybinds
	i18n.set_locale("tr")
	var sp := SettingsPanel.new()
	root.add_child(sp)
	await process_frame
	_check(sp.get("_window_mode_opt") != null, "SettingsPanel exposes Window Mode selector")
	_check(sp._keybind_btns.has("move_forward") and sp._keybind_btns.has("crouch") and sp._keybind_btns.has("tool_1"), "SettingsPanel exposes movement, crouch, and tool keybinds")

	var texts: Array[String] = []
	_collect_texts(sp, texts)
	var joined := "\n".join(texts)
	var forbidden_en := [
		"Display", "Audio", "Controls", "Difficulty",
		"Gamma / Brightness", "Graphics Preset", "Atmosphere Profile", "FPS Cap",
		"VSync Enabled", "SFX Volume", "UI Volume", "Voice / Radio",
		"Invert Mouse Y", "Toggle Crouch", "Head Bobbing", "Reduced Film Grain",
		"Colorblind EMF", "Live Objective Tracker", "Speedrun Timer",
		"Keybind Remapping", "Reset Defaults", "Difficulty Mode", "Total Case Score Multiplier",
	]
	var leaked: Array[String] = []
	for word in forbidden_en:
		if joined.contains(word):
			leaked.append(word)
	_check(leaked.is_empty(), "Turkish SettingsPanel has zero untranslated English labels (leaked: %s)" % ", ".join(leaked.slice(0, 6)))
	sp.queue_free()
	await process_frame

	# 5. Focus-out while Evidence Board is open must NOT open PauseMenu (Wayland dropdown fix)
	gs.start_case_by_id("case_01_4b")
	root.disable_3d = true
	var game := (load("res://scenes/game/case_4b_main.tscn") as PackedScene).instantiate() as Case4BMain
	root.add_child(game)
	await physics_frame
	await physics_frame
	var board := game.evidence_board as EvidenceBoardUI
	board.open_board()
	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_check(not game.pause_menu.visible, "Window focus-out while EvidenceBoard is open does not slam PauseMenu over dropdowns")
	game.free()
	await process_frame

	print("failures: %d" % _failures)
	quit(1 if _failures > 0 else 0)
