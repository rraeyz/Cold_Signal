class_name DevConsoleOverlay
extends PanelContainer

## F9 Developer Telemetry & Fast-Test Console.
## Shows live FPS, node count, active room, ambient temperature, active shadow count,
## TensionDirector phase/score, plus 1-click QA shortcuts for rapid local RTX playtesting.

signal closed()

var is_open: bool = false
var _world_ref: Node3D = null
var _player_ref: Node3D = null
var _stats_lbl: RichTextLabel = null
var _log_lbl: Label = null
var _update_accum: float = 0.0


func _ready() -> void:
	BureauTheme.apply_to(self)
	anchor_left = 0.02
	anchor_right = 0.42
	anchor_top = 0.04
	anchor_bottom = 0.56
	visible = false
	_build_ui()


func bind_context(player: Node3D, world: Node3D) -> void:
	_player_ref = player
	_world_ref = world


func _build_ui() -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	m.add_child(v)

	var title := Label.new()
	title.text = "COLD SIGNAL — F9 DEV TELEMETRY & QA CONSOLE"
	title.modulate = Color(0.45, 0.95, 0.72)
	v.add_child(title)

	_stats_lbl = RichTextLabel.new()
	_stats_lbl.bbcode_enabled = true
	_stats_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_stats_lbl)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	v.add_child(grid)

	_add_cmd(grid, "Toggle Power", func() -> void: execute_command("toggle_power"))
	_add_cmd(grid, "Discover All Clues", func() -> void: execute_command("discover_all"))
	_add_cmd(grid, "Trigger 03:14 Surge", func() -> void: execute_command("trigger_surge"))
	_add_cmd(grid, "Calm Tension -> 0", func() -> void: execute_command("reset_tension"))
	_add_cmd(grid, "Dump Diagnostics", func() -> void: execute_command("dump_diag"))
	_add_cmd(grid, "Close (F9)", close_console)

	_log_lbl = Label.new()
	_log_lbl.modulate = Color(0.95, 0.82, 0.52)
	v.add_child(_log_lbl)


func _add_cmd(parent: Node, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	parent.add_child(b)


func toggle_console() -> void:
	if is_open:
		close_console()
	else:
		open_console()


func open_console() -> void:
	is_open = true
	visible = true
	refresh_telemetry()


func close_console() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	closed.emit()


func execute_command(cmd: String) -> String:
	var gs := get_node_or_null("/root/GameSession")
	match cmd:
		"toggle_power":
			if gs != null and gs.case_state != null:
				gs.dispatch({"type": "set_power_on", "on": not bool(gs.case_state.power_on)})
				_log_lbl.text = "Power toggled -> %s" % str(gs.case_state.power_on)
		"discover_all":
			if gs != null and gs.case_data != null:
				for c in gs.case_data.clues:
					gs.dispatch({"type": "discover_clue", "clue_id": str(c["id"])})
				_log_lbl.text = "Discovered all %d clues" % gs.case_data.clues.size()
		"trigger_surge":
			if gs != null:
				gs.dispatch({"type": "trigger_surge"})
				_log_lbl.text = "Triggered 03:14 Surge"
		"reset_tension":
			if gs != null and gs.case_state != null:
				gs.case_state.tension = 0.0
				var state: CaseState = gs.case_state
				if state.tension_director.restore_power:
					state.power_on = true
					gs.power_changed.emit(true)
				state.tension_director.restore_power = false
				state.tension_director.recording = false
				state.tension_director.recorded = 0.
				state.tension_director.story_pending = false
				state.surge_active = false
				state.surge_timer = 0.
				state.tension_phase = TensionDirector.PHASE_BUILD_UP
				_log_lbl.text = "Tension reset to 0"
		"dump_diag":
			var res := ErrorReportManager.write_diagnostic_report({"source": "dev_console"})
			_log_lbl.text = "Diagnostics written: %s" % str(res.get("path", ""))
		_:
			_log_lbl.text = "Unknown command: %s" % cmd
	refresh_telemetry()
	return _log_lbl.text


func refresh_telemetry() -> void:
	if _stats_lbl == null:
		return
	var fps := Engine.get_frames_per_second()
	var nodes := get_tree().get_node_count() if is_inside_tree() else 0
	var room := "unknown"
	var temp := 15.0
	if _world_ref != null and _player_ref != null:
		if _world_ref.has_method("get_room_id_at"):
			room = str(_world_ref.call("get_room_id_at", _player_ref.global_position))
		if _world_ref.has_method("get_ambient_temperature_c"):
			temp = float(_world_ref.call("get_ambient_temperature_c", _player_ref.global_position))
	var gs := get_node_or_null("/root/GameSession")
	var cid := str(gs.active_case_id) if gs != null else "none"
	var tens := float(gs.case_state.tension) if (gs != null and gs.case_state != null) else 0.0
	var phase := str(gs.case_state.tension_phase) if (gs != null and gs.case_state != null) else "BUILD_UP"
	_stats_lbl.text = "[b]FPS:[/b] %d | [b]Nodes:[/b] %d\n[b]Case:[/b] %s | [b]Room:[/b] %s (%.1fC)\n[b]Tension:[/b] %.1f (%s)" % [
		fps, nodes, cid, room, temp, tens, phase
	]


func _process(delta: float) -> void:
	if not is_open:
		return
	_update_accum += delta
	if _update_accum >= 0.25:
		_update_accum = 0.0
		refresh_telemetry()
