class_name Case4BMain
extends Node3D

## Playable Investigation Scene controller uniting Apartment4B, FPSController,
## TensionFX, InvestigationHUD, Inspect3DOverlay, and (plugged in M4)
## EvidenceBoardUI, PauseMenu, and CaseClosureScreen.

var receiver := WorldEventPlayer.new()
var console: RelayConsole
var opening: OpeningCall
var apartment: Node3D = null
var player: FPSController = null
var tension_fx: TensionFX = null
var hud: InvestigationHUD = null
var inspect_overlay: Inspect3DOverlay = null
var _hints := DispatchHintService.new()
var radio_tuner: RadioTunerOverlay = null
var evidence_board: Control = null
var pause_menu: Control = null
var closure_screen: Control = null

var _ui_layer: CanvasLayer = null
var _remote_avatars: Dictionary = {} # peer_id -> RemoteAgentAvatar
var _coop_pose_timer: float = 0.0
var _ping_beacons: Array[Dictionary] = []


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
	if has_node("/root/GameSession"):
		get_node("/root/GameSession").apply_graphics_settings()

	# 2. FPS Detective Player.
	player = FPSController.new()
	player.name = "FPSPlayer"
	add_child(player)
	var session := get_node("/root/GameSession")
	if session.start_reason == session.StartReason.NEW and apartment.has_method("get_spawn_position"):
		player.global_position = apartment.call("get_spawn_position") as Vector3

	if apartment is Apartment4B:
		player.bind_apartment(apartment, session.start_reason != session.StartReason.NEW)

	# 3. Post-process TensionFX.
	tension_fx = TensionFX.new()
	tension_fx.name = "TensionFX"
	add_child(tension_fx)
	add_child(receiver)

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

	if apartment is KarasuRelay:
		console = RelayConsole.new()
		_ui_layer.add_child(console)
		console.closed.connect(_sync_input_lock)
	inspect_overlay = Inspect3DOverlay.new()
	inspect_overlay.name = "Inspect3DOverlay"
	_ui_layer.add_child(inspect_overlay)
	inspect_overlay.closed.connect(_sync_input_lock)

	radio_tuner = RadioTunerOverlay.new()
	radio_tuner.name = "RadioTunerOverlay"
	_ui_layer.add_child(radio_tuner)
	radio_tuner.closed.connect(_sync_input_lock)
	if apartment is Apartment4B:
		radio_tuner.frequency_changed.connect(apartment.set_receiver_dial)
		apartment.receiver_silenced.connect(hud.stop_radio_transcript)
		apartment.echo_located.connect(hud.refresh_all)
	radio_tuner.tape_playback_requested.connect(func(clue_id: String) -> void:
		if console!=null and console.open_console():
			_sync_input_lock()
			return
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
	if apartment is KarasuRelay:
		var hatch: Interactable = apartment.interactables.drawer_relay
		hatch.interacted.connect(func(_source: Interactable, result: Dictionary) -> void:
			if result.get("open_keypad", false):
				keypad.open_keypad(hatch.target_id, CaseState.RELAY_CODE)
				_sync_input_lock()
		)
		keypad.unlocked.connect(func(_id: String, code: String) -> void:
			session.dispatch({"type":"unlock_relay", "code":code})
		)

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

	var cmd_hub := CommandHubMonitor.new()
	cmd_hub.name = "CommandHubMonitor"
	_ui_layer.add_child(cmd_hub)
	if apartment is KarasuComplex:
		cmd_hub.bind_engine((apartment as KarasuComplex).ops_engine)
	cmd_hub.closed.connect(_sync_input_lock)
	set_meta("command_hub_monitor", cmd_hub)

	var dev_con := DevConsoleOverlay.new()
	dev_con.name = "DevConsoleOverlay"
	_ui_layer.add_child(dev_con)
	dev_con.bind_context(player, apartment)
	dev_con.closed.connect(_sync_input_lock)
	set_meta("dev_console", dev_con)

	var cc := ClosedCaptionsOverlay.new()
	cc.name = "ClosedCaptionsOverlay"
	cc.apply_settings(session.settings)
	session.settings_changed.connect(cc.apply_settings)
	add_child(cc)
	set_meta("closed_captions", cc)
	set_meta("psych_director", PsychDirector.new())

	_mount_optional_ui_screens()

	# Wire player events -> FX, HUD, Inspect, Analog Radio Tuner.
	player.tool_changed.connect(func(tid: int) -> void:
		tension_fx.set_camera_viewfinder(tid == FPSController.TOOL_CAMERA)
	)
	player.flash_fired.connect(tension_fx.trigger_flash)
	player.photo_failed.connect(func(_reason: String) -> void:
		hud.show_toast(get_node("/root/I18n").t("board.photo_failed"), true)
	)
	player.blackout_triggered.connect(tension_fx.trigger_blackout)
	player.inspect_3d_requested.connect(_open_inspect_3d)
	player.radio_transcript_requested.connect(_open_radio_tuner)

	if has_node("/root/GameSession"):
		var gs := get_node("/root/GameSession")
		gs.ui_force_close_requested.connect(_on_force_close_ui)
		gs.report_evaluated.connect(_on_report_evaluated)

	if apartment is Apartment4B and session.start_reason == session.StartReason.NEW and not session.free_roam:
		opening = OpeningCall.new()
		add_child(opening)
		opening.begin(hud, player, apartment._socket("living_room.clock"))
	_wire_coop_net()
	_sync_input_lock()
	if session.recovered_backup:
		session.toast_requested.emit(get_node("/root/I18n").t("save.backup"), false)


func _wire_coop_net() -> void:
	var cn := get_node_or_null("/root/CoopNet")
	if cn == null:
		return
	if not cn.squad_changed.is_connected(_on_coop_squad_changed):
		cn.squad_changed.connect(_on_coop_squad_changed)
	if not cn.remote_pose_received.is_connected(_on_coop_remote_pose):
		cn.remote_pose_received.connect(_on_coop_remote_pose)
	if not cn.ping_received.is_connected(_on_coop_ping_received):
		cn.ping_received.connect(_on_coop_ping_received)
	if bool(cn.is_active):
		_on_coop_squad_changed(cn.squad_peers)


func _on_coop_squad_changed(peers: Dictionary) -> void:
	var cn := get_node_or_null("/root/CoopNet")
	var my_id: int = multiplayer.get_unique_id() if (cn != null and bool(cn.is_active)) else 1
	for pid_v in peers.keys():
		var pid: int = int(pid_v)
		if pid == my_id:
			continue
		if not _remote_avatars.has(pid):
			var info: Dictionary = peers[pid_v] as Dictionary
			var av := RemoteAgentAvatar.new()
			var col: Color = cn.get_peer_color(pid) if cn != null else Color("#4da6ff")
			av.setup(pid, str(info.get("name", "Agent")), str(info.get("role", "standard")), col)
			add_child(av)
			_remote_avatars[pid] = av
	for existing_pid in _remote_avatars.keys():
		if not peers.has(existing_pid):
			var node: Node = _remote_avatars[existing_pid]
			if is_instance_valid(node):
				node.queue_free()
			_remote_avatars.erase(existing_pid)


func _on_coop_remote_pose(peer_id: int, pos: Vector3, yaw: float, flash_on: bool, uv_on: bool) -> void:
	if _remote_avatars.has(peer_id):
		var av := _remote_avatars[peer_id] as RemoteAgentAvatar
		if is_instance_valid(av):
			av.apply_network_pose(pos, yaw, flash_on, uv_on)
			if player != null:
				av.update_distance_to(player.global_position)
	if has_meta("blueprint_map"):
		var cn := get_node_or_null("/root/CoopNet")
		var col: Color = cn.get_peer_color(peer_id) if cn != null else Color("#4da6ff")
		var pname: String = "Agent-%d" % peer_id
		if cn != null and (cn.squad_peers as Dictionary).has(peer_id):
			var pd: Dictionary = (cn.squad_peers as Dictionary)[peer_id] as Dictionary
			pname = str(pd.get("name", pname))
		(get_meta("blueprint_map") as BlueprintMapOverlay).update_remote_player(peer_id, pname, pos, yaw, col)


func _on_coop_ping_received(peer_id: int, world_pos: Vector3, msg: String, col: Color) -> void:
	if has_meta("blueprint_map"):
		(get_meta("blueprint_map") as BlueprintMapOverlay).add_ping(world_pos, msg, col)
	if has_meta("closed_captions"):
		var arrow := ClosedCaptionsOverlay.compute_direction_arrow(player, world_pos)
		(get_meta("closed_captions") as ClosedCaptionsOverlay).push_caption("P%d: %s" % [peer_id, msg], arrow, col)
	var lbl := Label3D.new()
	lbl.text = "[PING] %s" % msg
	lbl.position = world_pos + Vector3(0.0, 0.45, 0.0)
	lbl.pixel_size = 0.003
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = col
	add_child(lbl)
	_ping_beacons.append({"node": lbl, "ttl": 8.0})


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
	var interrog := InterrogationOverlay.new()
	interrog.name = "InterrogationOverlay"
	_ui_layer.add_child(interrog)
	interrog.closed.connect(_sync_input_lock)
	interrog.contradiction_exposed.connect(func(_sid: String, _cid: String) -> void:
		if hud != null and has_node("/root/I18n"):
			hud.show_toast(str(get_node("/root/I18n").t("interrog.contradiction_hit")), false)
	)
	set_meta("interrogation_overlay", interrog)

	var doc_reader := DocumentReaderOverlay.new()
	doc_reader.name = "DocumentReaderOverlay"
	_ui_layer.add_child(doc_reader)
	doc_reader.closed.connect(_sync_input_lock)
	set_meta("document_reader", doc_reader)
	if apartment is KarasuRelay:
		for route in ["tank","adjacent"]:
			var button: Interactable = apartment.interactables["dispatch_"+route]
			button.interacted.connect(func(_item: Interactable, result: Dictionary) -> void:
				if result.get("read_document",false) and doc_reader.open_document(CaseState.SLIP):
					_sync_input_lock()
			)
	if apartment is KarasuWard4 or apartment is KarasuRelay:
		var documents := [CaseState.SLIP] + CaseState.TOWER_PAIRS.keys() if apartment is KarasuRelay else DocumentReaderOverlay.WARD_DOCUMENTS
		for cid in documents:
			var source: Interactable = apartment.interactables[cid]
			source.interacted.connect(func(item: Interactable, result: Dictionary) -> void:
				if result.ok and doc_reader.open_document(item.target_id):
					result.open_inspect_3d = false
					_sync_input_lock()
			)
	if apartment is Apartment4B:
		for cid in EvidenceRules.DOCUMENTS:
			var target: Interactable = apartment.interactables.get(cid)
			if target != null:
				target.interacted.connect(func(item: Interactable, result: Dictionary) -> void:
					if result.get("read_document", false) and doc_reader.open_document(item.target_id):
						_sync_input_lock()
				)

	if ResourceLoader.exists("res://scripts/ui/evidence_board.gd"):
		var board_scr := load("res://scripts/ui/evidence_board.gd") as Script
		evidence_board = board_scr.new() as Control
		evidence_board.name = "EvidenceBoardUI"
		_ui_layer.add_child(evidence_board)
		if evidence_board.has_signal("closed"):
			evidence_board.connect("closed", _sync_input_lock)
		if evidence_board.has_signal("interrogation_requested"):
			evidence_board.connect("interrogation_requested", func() -> void:
				interrog.open_interrogation()
				_sync_input_lock()
			)
		if evidence_board.has_signal("document_requested"):
			evidence_board.connect("document_requested", func(cid: String) -> void:
				if (cid==RelayTest.TAPE and console!=null and console.open_console()) or doc_reader.open_document(cid):
					_sync_input_lock()
			)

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

	# Atmospheric Bureau Arrival Radio Dispatch intro toast on entering a scene!
	if hud != null and has_node("/root/I18n") and not DisplayServer.get_name().to_lower().contains("headless"):
		var gs := get_node_or_null("/root/GameSession")
		var cid := str(gs.active_case_id) if gs != null else "case_01_4b"
		if cid != "case_01_4b":
			hud.show_toast(str(get_node("/root/I18n").t("dispatch.arrival_generic")), false)


func request_dispatch_hint() -> String:
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null or i18n == null:
		return ""
	var ppos := player.global_position if player != null else Vector3.ZERO
	var h := _hints.request(gs.case_data, gs.case_state, ppos)
	var params: Dictionary = h.get("params", {}) as Dictionary
	var fmt: Dictionary = {}
	if params.has("room_key"):
		fmt["room"] = str(i18n.t(str(params["room_key"])))
	var msg := str(i18n.t(str(h.get("key", "hint.ready_for_board")), fmt))
	if hud != null:
		hud.show_toast(msg, false)
	gs.play_ui_sound("sfx_flashlight_click")
	return msg


func _open_inspect_3d(clue_id: String) -> void:
	if inspect_overlay == null:
		return
	inspect_overlay.open_for_clue(clue_id)
	_sync_input_lock()


func _on_force_close_ui(_reason: String) -> void:
	if has_meta("keypad_overlay"):
		(get_meta("keypad_overlay") as KeypadOverlay).close_keypad()
	if inspect_overlay != null and inspect_overlay.is_open:
		inspect_overlay.close_overlay()
	if radio_tuner != null and radio_tuner.is_open:
		radio_tuner.close_tuner()
	if has_meta("interrogation_overlay"):
		(get_meta("interrogation_overlay") as InterrogationOverlay).close_interrogation()
	if has_meta("document_reader"):
		(get_meta("document_reader") as DocumentReaderOverlay).close_document()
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
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_X and not player.ui_locked:
		if get_node("/root/GameSession").dispatch({"type":"record_surge"}).ok:
			get_viewport().set_input_as_handled()
			return
	if console!=null and console.visible:
		if event.is_action_pressed("pause_menu"):
			console.close_console()
			get_viewport().set_input_as_handled()
		return
	if opening != null and not opening.finished and not player.ui_locked and event is InputEventKey:
		if event.keycode == KEY_SPACE and event.pressed and not event.echo:
			opening.finish()
			get_viewport().set_input_as_handled()
			return
	if has_meta("interrogation_overlay") and get_meta("interrogation_overlay").visible:
		if event.is_action_pressed("pause_menu") or (event is InputEventKey and event.keycode == KEY_I and event.pressed and not event.echo):
			get_meta("interrogation_overlay").close_interrogation()
			get_viewport().set_input_as_handled()
		return
	if has_meta("document_reader") and get_meta("document_reader").visible:
		if event.is_action_pressed("pause_menu"):
			get_meta("document_reader").close_document()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc: int = (event as InputEventKey).keycode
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
		elif kc == KEY_M:
			if has_meta("blueprint_map"):
				var bm: BlueprintMapOverlay = get_meta("blueprint_map") as BlueprintMapOverlay
				bm.toggle_map()
				_sync_input_lock()
		elif kc == KEY_J:
			if has_meta("field_notebook"):
				var nb: FieldNotebookOverlay = get_meta("field_notebook") as FieldNotebookOverlay
				nb.toggle_notebook()
				_sync_input_lock()
		elif kc == KEY_K:
			if has_meta("command_hub_monitor"):
				var chm: CommandHubMonitor = get_meta("command_hub_monitor") as CommandHubMonitor
				if chm.is_open:
					chm.close_monitor()
				else:
					chm.open_monitor()
				_sync_input_lock()
		elif kc == KEY_I:
			if has_meta("interrogation_overlay"):
				var io: InterrogationOverlay = get_meta("interrogation_overlay") as InterrogationOverlay
				if io.visible:
					io.close_interrogation()
				else:
					io.open_interrogation()
				_sync_input_lock()
		elif kc == KEY_H:
			request_dispatch_hint()
		elif kc == KEY_F9:
			if has_meta("dev_console"):
				var dc: DevConsoleOverlay = get_meta("dev_console") as DevConsoleOverlay
				dc.toggle_console()
				_sync_input_lock()
		elif kc == KEY_Q or kc == KEY_F1 or kc == KEY_F2 or kc == KEY_F3 or kc == KEY_F4:
			var cn := get_node_or_null("/root/CoopNet")
			if cn != null and player != null:
				var comm_idx := 0
				if kc == KEY_F2:
					comm_idx = 1
				elif kc == KEY_F3:
					comm_idx = 2
				elif kc == KEY_F4:
					comm_idx = 3
				var ping_pos := player.global_position + (-player.global_transform.basis.z * 2.2) + Vector3(0.0, 1.0, 0.0)
				cn.send_tactical_ping(ping_pos, comm_idx)


func _physics_process(delta: float) -> void:
	if player != null:
		var session := get_node("/root/GameSession")
		session.advance_investigation(delta,player)
		receiver.sync(session.case_state,player.ui_locked or player.room_id=="landing")


func _process(delta: float) -> void:
	if opening != null and not opening.finished:
		opening.advance(delta)
	if apartment != null and player != null and hud != null:
		if apartment.has_method("get_room_id_at") and apartment.has_method("get_ambient_temperature_c"):
			var rid: String = player.room_id if apartment is Apartment4B else str(apartment.call("get_room_id_at", player.global_position))
			var temp: float = float(apartment.call("get_ambient_temperature_c", player.global_position))
			hud.update_room_and_temp(rid, temp)
			if apartment is Apartment4B:
				apartment.advance_experiment(delta, rid, player.ui_locked)
			if has_meta("blueprint_map"):
				(get_meta("blueprint_map") as BlueprintMapOverlay).mark_room_visited(rid)
			if tension_fx != null and tension_fx.has_method("set_cold_factor"):
				var cold := clampf((6.0 - temp) / 8.0, 0.0, 1.0)
				tension_fx.call("set_cold_factor", cold)
	if apartment is KarasuComplex:
		(apartment as KarasuComplex).ops_engine.step_containment(delta)
	# Co-op pose broadcast (15 Hz) & ping beacon TTL cleanup.
	var cn := get_node_or_null("/root/CoopNet")
	if cn != null and bool(cn.is_active) and player != null:
		_coop_pose_timer += delta
		if _coop_pose_timer >= 0.066:
			_coop_pose_timer = 0.0
			cn.broadcast_local_pose(player.global_position, player.rotation.y, player.flashlight_on, player.uv_mode)
	var i := _ping_beacons.size() - 1
	while i >= 0:
		_ping_beacons[i]["ttl"] = float(_ping_beacons[i]["ttl"]) - delta
		if float(_ping_beacons[i]["ttl"]) <= 0.0:
			var n: Node = _ping_beacons[i]["node"]
			if is_instance_valid(n):
				n.queue_free()
			_ping_beacons.remove_at(i)
		i -= 1


func _sync_input_lock() -> void:
	var inspect_open := inspect_overlay != null and inspect_overlay.is_open
	var tuner_open := radio_tuner != null and radio_tuner.is_open
	var board_open := evidence_board != null and evidence_board.visible
	var pause_open := pause_menu != null and pause_menu.visible
	var closure_open := closure_screen != null and closure_screen.visible
	var interrog_open := has_meta("interrogation_overlay") and (get_meta("interrogation_overlay") as InterrogationOverlay).visible
	var doc_open := (console!=null and console.visible) or (has_meta("document_reader") and (get_meta("document_reader") as DocumentReaderOverlay).visible)
	var map_open := has_meta("blueprint_map") and (get_meta("blueprint_map") as BlueprintMapOverlay).is_open
	var nb_open := has_meta("field_notebook") and (get_meta("field_notebook") as FieldNotebookOverlay).is_open
	var bp_open := has_meta("breaker_panel") and (get_meta("breaker_panel") as BreakerPanelOverlay).is_open
	var kp_open := has_meta("keypad_overlay") and (get_meta("keypad_overlay") as KeypadOverlay).is_open
	var hub_open := has_meta("command_hub_monitor") and (get_meta("command_hub_monitor") as CommandHubMonitor).is_open
	var dev_open := has_meta("dev_console") and (get_meta("dev_console") as DevConsoleOverlay).is_open
	var any_ui := inspect_open or tuner_open or board_open or pause_open or closure_open or interrog_open or doc_open or map_open or nb_open or bp_open or kp_open or hub_open or dev_open
	if player != null:
		player.set_ui_locked(any_ui, kp_open or inspect_open or tuner_open or board_open or interrog_open or doc_open or map_open or nb_open or hub_open or dev_open)
	if hud != null:
		hud.visible = not (kp_open or board_open or pause_open or closure_open or interrog_open or doc_open)
