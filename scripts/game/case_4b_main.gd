class_name Case4BMain
extends Node3D

## Playable Investigation Scene controller uniting Apartment4B, FPSController,
## TensionFX, InvestigationHUD, Inspect3DOverlay, and (plugged in M4)
## EvidenceBoardUI, PauseMenu, and CaseClosureScreen.

var apartment: Node3D = null
var player: FPSController = null
var tension_fx: TensionFX = null
var hud: InvestigationHUD = null
var inspect_overlay: Inspect3DOverlay = null
var radio_tuner: RadioTunerOverlay = null
var evidence_board: Control = null
var pause_menu: Control = null
var closure_screen: Control = null

var _ui_layer: CanvasLayer = null


func _ready() -> void:
	if has_node("/root/GameSession"):
		get_node("/root/GameSession").ensure_active_case()

	# 1. Active Case 3D world (supports multi-case worlds!).
	var world_scene_path := "res://scenes/world/apartment_4b.tscn"
	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		if gs.has_method("get_active_world_scene_path"):
			world_scene_path = str(gs.call("get_active_world_scene_path"))
	var apt_scene := load(world_scene_path) as PackedScene
	apartment = apt_scene.instantiate() as Node3D
	add_child(apartment)

	# 2. FPS Detective Player.
	player = FPSController.new()
	player.name = "FPSPlayer"
	add_child(player)

	# 3. Post-process TensionFX.
	tension_fx = TensionFX.new()
	tension_fx.name = "TensionFX"
	add_child(tension_fx)

	# 4. Investigation HUD.
	hud = InvestigationHUD.new()
	hud.name = "InvestigationHUD"
	add_child(hud)
	hud.bind_player(player)

	# 5. Overlay UI Layer (Inspect 3D + Analog Radio Tuner + Evidence Board / Pause / Closure).
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "OverlayLayer"
	_ui_layer.layer = 20
	add_child(_ui_layer)

	inspect_overlay = Inspect3DOverlay.new()
	inspect_overlay.name = "Inspect3DOverlay"
	_ui_layer.add_child(inspect_overlay)
	inspect_overlay.closed.connect(_sync_input_lock)

	radio_tuner = RadioTunerOverlay.new()
	radio_tuner.name = "RadioTunerOverlay"
	_ui_layer.add_child(radio_tuner)
	radio_tuner.closed.connect(_sync_input_lock)
	radio_tuner.tape_playback_requested.connect(func(clue_id: String) -> void:
		hud.start_radio_transcript(clue_id)
		if apartment != null and apartment.has_method("play_radio_tape_audio"):
			apartment.call("play_radio_tape_audio")
	)

	var briefing := CaseBriefingOverlay.new()
	briefing.name = "CaseBriefingOverlay"
	_ui_layer.add_child(briefing)
	briefing.briefing_finished.connect(func(_leads: Array) -> void: _sync_input_lock())
	set_meta("briefing_overlay", briefing)

	var breaker_panel := BreakerPanelOverlay.new()
	breaker_panel.name = "BreakerPanelOverlay"
	_ui_layer.add_child(breaker_panel)
	breaker_panel.closed.connect(_sync_input_lock)
	set_meta("breaker_panel", breaker_panel)

	var keypad := KeypadOverlay.new()
	keypad.name = "KeypadOverlay"
	_ui_layer.add_child(keypad)
	keypad.closed.connect(_sync_input_lock)
	set_meta("keypad_overlay", keypad)

	var bmap := BlueprintMapOverlay.new()
	bmap.name = "BlueprintMapOverlay"
	_ui_layer.add_child(bmap)
	bmap.bind_context(player, apartment)
	bmap.closed.connect(_sync_input_lock)
	set_meta("blueprint_map", bmap)

	var nb := FieldNotebookOverlay.new()
	nb.name = "FieldNotebookOverlay"
	_ui_layer.add_child(nb)
	nb.closed.connect(_sync_input_lock)
	set_meta("field_notebook", nb)

	var cc := ClosedCaptionsOverlay.new()
	cc.name = "ClosedCaptionsOverlay"
	add_child(cc)
	set_meta("closed_captions", cc)
	set_meta("psych_director", PsychDirector.new())

	_mount_optional_ui_screens()

	# Wire player events -> FX, HUD, Inspect, Analog Radio Tuner.
	player.tool_changed.connect(func(tid: int) -> void:
		tension_fx.set_camera_viewfinder(tid == FPSController.TOOL_CAMERA)
	)
	player.flash_fired.connect(tension_fx.trigger_flash)
	player.blackout_triggered.connect(tension_fx.trigger_blackout)
	player.inspect_3d_requested.connect(_open_inspect_3d)
	player.radio_transcript_requested.connect(_open_radio_tuner)

	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		gs.ui_force_close_requested.connect(_on_force_close_ui)
		gs.report_evaluated.connect(_on_report_evaluated)

	_sync_input_lock()


func _open_radio_tuner() -> void:
	if radio_tuner == null:
		return
	var radio_clue_id := "clue_radio_tape"
	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		if gs.case_data != null:
			for c in gs.case_data.clues:
				if str(c.get("method", "")) == "play_audio":
					radio_clue_id = str(c["id"])
					break
	radio_tuner.open_tuner(radio_clue_id)
	_sync_input_lock()


func _mount_optional_ui_screens() -> void:
	if ResourceLoader.exists("res://scripts/ui/evidence_board.gd"):
		var board_scr := load("res://scripts/ui/evidence_board.gd") as Script
		evidence_board = board_scr.new() as Control
		evidence_board.name = "EvidenceBoardUI"
		_ui_layer.add_child(evidence_board)
		if evidence_board.has_signal("closed"):
			evidence_board.connect("closed", _sync_input_lock)

	if ResourceLoader.exists("res://scripts/ui/pause_menu.gd"):
		var pause_scr := load("res://scripts/ui/pause_menu.gd") as Script
		pause_menu = pause_scr.new() as Control
		pause_menu.name = "PauseMenu"
		_ui_layer.add_child(pause_menu)
		if pause_menu.has_signal("resumed"):
			pause_menu.connect("resumed", _sync_input_lock)

	if ResourceLoader.exists("res://scripts/ui/case_closure.gd"):
		var clos_scr := load("res://scripts/ui/case_closure.gd") as Script
		closure_screen = clos_scr.new() as Control
		closure_screen.name = "CaseClosureScreen"
		_ui_layer.add_child(closure_screen)


func _open_inspect_3d(clue_id: String) -> void:
	if inspect_overlay == null:
		return
	inspect_overlay.open_for_clue(clue_id)
	_sync_input_lock()


func _on_force_close_ui(_reason: String) -> void:
	if inspect_overlay != null and inspect_overlay.is_open:
		inspect_overlay.close_overlay()
	if radio_tuner != null and radio_tuner.is_open:
		radio_tuner.close_tuner()
	if evidence_board != null and evidence_board.visible and evidence_board.has_method("close_board"):
		evidence_board.call("close_board")
	_sync_input_lock()


func _on_report_evaluated(result: Dictionary) -> void:
	if bool(result.get("accepted", false)):
		if evidence_board != null and evidence_board.has_method("close_board"):
			evidence_board.call("close_board")
		if closure_screen != null and closure_screen.has_method("show_result"):
			closure_screen.call("show_result", result)
		_sync_input_lock()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if event.is_action_pressed("evidence_board"):
			if closure_screen != null and closure_screen.visible:
				return
			if pause_menu != null and pause_menu.visible:
				return
			if inspect_overlay != null and inspect_overlay.is_open:
				inspect_overlay.close_overlay()
			if radio_tuner != null and radio_tuner.is_open:
				radio_tuner.close_tuner()
			if evidence_board != null and evidence_board.has_method("toggle_board"):
				evidence_board.call("toggle_board")
				_sync_input_lock()
		elif event.is_action_pressed("pause_menu"):
			if closure_screen != null and closure_screen.visible:
				return
			if inspect_overlay != null and inspect_overlay.is_open:
				inspect_overlay.close_overlay()
				_sync_input_lock()
				return
			if radio_tuner != null and radio_tuner.is_open:
				radio_tuner.close_tuner()
				_sync_input_lock()
				return
			if evidence_board != null and evidence_board.visible and evidence_board.has_method("close_board"):
				evidence_board.call("close_board")
				_sync_input_lock()
				return
			if pause_menu != null and pause_menu.has_method("toggle_pause"):
				pause_menu.call("toggle_pause")
				_sync_input_lock()
		elif (event as InputEventKey).keycode == KEY_M:
			if has_meta("blueprint_map"):
				var bm: BlueprintMapOverlay = get_meta("blueprint_map") as BlueprintMapOverlay
				bm.toggle_map()
				_sync_input_lock()
		elif (event as InputEventKey).keycode == KEY_J:
			if has_meta("field_notebook"):
				var nb: FieldNotebookOverlay = get_meta("field_notebook") as FieldNotebookOverlay
				nb.toggle_notebook()
				_sync_input_lock()


func _process(_delta: float) -> void:
	if apartment != null and player != null and hud != null:
		if apartment.has_method("get_room_id_at") and apartment.has_method("get_ambient_temperature_c"):
			var rid: String = str(apartment.call("get_room_id_at", player.global_position))
			var temp: float = float(apartment.call("get_ambient_temperature_c", player.global_position))
			hud.update_room_and_temp(rid, temp)
			if has_meta("blueprint_map"):
				(get_meta("blueprint_map") as BlueprintMapOverlay).mark_room_visited(rid)
			if tension_fx != null and tension_fx.has_method("set_cold_factor"):
				var cold := clampf((6.0 - temp) / 8.0, 0.0, 1.0)
				tension_fx.call("set_cold_factor", cold)


func _sync_input_lock() -> void:
	var inspect_open := inspect_overlay != null and inspect_overlay.is_open
	var tuner_open := radio_tuner != null and radio_tuner.is_open
	var board_open := evidence_board != null and evidence_board.visible
	var pause_open := pause_menu != null and pause_menu.visible
	var closure_open := closure_screen != null and closure_screen.visible
	var map_open := has_meta("blueprint_map") and (get_meta("blueprint_map") as BlueprintMapOverlay).is_open
	var nb_open := has_meta("field_notebook") and (get_meta("field_notebook") as FieldNotebookOverlay).is_open
	var bp_open := has_meta("breaker_panel") and (get_meta("breaker_panel") as BreakerPanelOverlay).is_open
	var kp_open := has_meta("keypad_overlay") and (get_meta("keypad_overlay") as KeypadOverlay).is_open
	var any_ui := inspect_open or tuner_open or board_open or pause_open or closure_open or map_open or nb_open or bp_open or kp_open
	if player != null:
		player.set_ui_locked(any_ui, inspect_open or tuner_open or board_open or map_open or nb_open)
	if hud != null:
		hud.visible = not (board_open or pause_open or closure_open)
