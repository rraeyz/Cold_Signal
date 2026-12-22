class_name Case4BMain
extends Node3D

## Playable Investigation Scene controller uniting Apartment4B, FPSController,
## TensionFX, InvestigationHUD, Inspect3DOverlay, and (plugged in M4)
## EvidenceBoardUI, PauseMenu, and CaseClosureScreen.

var apartment: Apartment4B = null
var player: FPSController = null
var tension_fx: TensionFX = null
var hud: InvestigationHUD = null
var inspect_overlay: Inspect3DOverlay = null
var evidence_board: Control = null
var pause_menu: Control = null
var closure_screen: Control = null

var _ui_layer: CanvasLayer = null


func _ready() -> void:
	if has_node("/root/GameSession"):
		get_node("/root/GameSession").ensure_active_case()

	# 1. Apartment 4B 3D world.
	var apt_scene := load("res://scenes/world/apartment_4b.tscn") as PackedScene
	apartment = apt_scene.instantiate() as Apartment4B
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

	# 5. Overlay UI Layer (Inspect 3D + M4 Board / Pause / Closure).
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "OverlayLayer"
	_ui_layer.layer = 20
	add_child(_ui_layer)

	inspect_overlay = Inspect3DOverlay.new()
	inspect_overlay.name = "Inspect3DOverlay"
	_ui_layer.add_child(inspect_overlay)
	inspect_overlay.closed.connect(_sync_input_lock)

	_mount_optional_ui_screens()

	# Wire player events -> FX, HUD, Inspect, Apartment audio.
	player.tool_changed.connect(func(tid: int) -> void:
		tension_fx.set_camera_viewfinder(tid == FPSController.TOOL_CAMERA)
	)
	player.flash_fired.connect(tension_fx.trigger_flash)
	player.blackout_triggered.connect(tension_fx.trigger_blackout)
	player.inspect_3d_requested.connect(_open_inspect_3d)
	player.radio_transcript_requested.connect(func() -> void:
		hud.start_radio_transcript()
		if apartment != null:
			apartment.play_radio_tape_audio()
	)

	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		gs.ui_force_close_requested.connect(_on_force_close_ui)
		gs.report_evaluated.connect(_on_report_evaluated)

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
			if evidence_board != null and evidence_board.visible and evidence_board.has_method("close_board"):
				evidence_board.call("close_board")
				_sync_input_lock()
				return
			if pause_menu != null and pause_menu.has_method("toggle_pause"):
				pause_menu.call("toggle_pause")
				_sync_input_lock()


func _process(_delta: float) -> void:
	if apartment != null and player != null and hud != null:
		var rid := apartment.get_room_id_at(player.global_position)
		var temp := apartment.get_ambient_temperature_c(player.global_position)
		hud.update_room_and_temp(rid, temp)


func _sync_input_lock() -> void:
	var inspect_open := inspect_overlay != null and inspect_overlay.is_open
	var board_open := evidence_board != null and evidence_board.visible
	var pause_open := pause_menu != null and pause_menu.visible
	var closure_open := closure_screen != null and closure_screen.visible
	var any_ui := inspect_open or board_open or pause_open or closure_open
	if player != null:
		player.set_ui_locked(any_ui, inspect_open or board_open)
	if hud != null:
		hud.visible = not (board_open or pause_open or closure_open)
