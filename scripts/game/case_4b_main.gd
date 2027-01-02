class_name Case4BMain
extends Node3D

## Playable Investigation Scene controller uniting Apartment4B, FPSController,
## TensionFX, InvestigationHUD, Inspect3DOverlay, and (plugged in M4)
## EvidenceBoardUI, PauseMenu, and CaseClosureScreen.

var router := OverlayRouter.new()
var receiver := WorldEventPlayer.new()
var console: RelayConsole
var opening: OpeningCall
var apartment: Node3D = null
var player: FPSController = null
var tension_fx: TensionFX = null
var hud: InvestigationHUD = null
var inspect_overlay: Inspect3DOverlay = null
var bearing := preload("res://scripts/ui/dispatch_bearing.gd").new()
var _hints := DispatchHintService.new()
var review := preload("res://scripts/ui/field_review.gd").new()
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
	if apartment.has_method("get_room_id_at") and apartment.has_method("get_ambient_temperature_c"):
		hud.update_room_and_temp(apartment.get_room_id_at(player.global_position), apartment.get_ambient_temperature_c(player.global_position))
	if apartment is KarasuWard4:
		var reconstruction := preload("res://scripts/world/ward_walk.gd").new()
		reconstruction.name = "WardWalk"
		reconstruction.actor = player
		apartment.add_child(reconstruction)
	bearing.actor = player
	bearing.world = apartment
	hud.add_child(bearing)
	bearing.task_changed.connect(hud.refresh_all)
	var isolation := apartment.find_child("IsolationSearch",true,false)
	if isolation:
		isolation.key_requested.connect(bearing.guide.bind(true))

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
	_ui_layer.add_child(review)
	review.transcript.connect(hud.start_radio_transcript)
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
	bmap.guide_requested.connect(bearing.guide)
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
	add_child(router)
	router.mount(_ui_layer)
	router.changed.connect(_sync_input_lock)
	router.register(inspect_overlay,inspect_overlay.close_overlay)
	router.register(radio_tuner,radio_tuner.close_tuner)
	router.register(review,review.close)
	router.register(briefing,briefing.close_briefing)
	router.register(breaker_panel,breaker_panel.close_panel)
	router.register(keypad,keypad.close_keypad)
	router.register(bmap,bmap.close_map,KEY_M)
	bmap.report_requested.connect(func() -> void: evidence_board.open_board(true))
	router.register(nb,nb.close_notebook,KEY_J,false)
	router.register(cmd_hub,cmd_hub.close_monitor,KEY_K,false)
	router.register(dev_con,dev_con.close_console,KEY_F9,false)
	router.register(get_meta("interrogation_overlay"),get_meta("interrogation_overlay").close_interrogation,KEY_I)
	router.register(get_meta("document_reader"),get_meta("document_reader").back)
	if console!=null:
		router.register(console,console.close_console)
	if evidence_board!=null:
		router.register(evidence_board,evidence_board.close_board)
	if pause_menu!=null:
		router.register(pause_menu,pause_menu.back)
	router.register(closure_screen,Callable())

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

	var story_beats := StoryBeats.new()
	story_beats.name = "StoryBeats"
	add_child(story_beats)
	story_beats.setup(hud, session)
	set_meta("story_beats", story_beats)
	if apartment is Apartment4B:
		apartment.echo_located.connect(story_beats.on_echo_located)

	if apartment is Apartment4B and session.start_reason == session.StartReason.NEW and not session.free_roam:
		opening = OpeningCall.new()
		add_child(opening)
		opening.call_finished.connect(story_beats.on_arrival)
		opening.begin(hud, player, apartment._socket("living_room.clock"))
	elif session.start_reason == session.StartReason.NEW and not session.free_roam:
		story_beats.on_arrival()
	_wire_coop_net()
	if not session.free_roam:
		preload("res://scripts/game/field_recording.gd").new().install(self)
		if not session.squad_save and not get_node("/root/CoopNet").is_active:
			preload("res://scripts/game/night_watch.gd").new().install(self)
			if session.case_state.field_work and not session.case_state.report_submitted:
				preload("res://scripts/game/field_incident.gd").new().install(self)
	_install_autosave.call_deferred()
	if session.squad_save and session.case_state.report_submitted:
		get_meta("briefing_overlay").close_briefing()
		_on_report_evaluated(session.case_state.report_result)
	_sync_input_lock()
	if session.recovered_backup:
		session.toast_requested.emit(get_node("/root/I18n").t("save.backup"), false)


func _install_autosave() -> void:
	if is_inside_tree() and get_tree().current_scene == self:
		var writer := preload("res://scripts/game/field_autosave.gd").new()
		writer.name = "FieldAutosave"
		writer.attach(self)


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
	match radio_clue_id:
		"clue_k2_ward_broadcast","clue_cx_relay_log":
			review.open(radio_clue_id)
		"clue_k3_relay_tape":
			console.open_console()
		"clue_tut_radio":
			hud.start_radio_transcript(radio_clue_id)
		_:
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
	if apartment is KarasuWard4 or apartment is KarasuRelay or apartment is KarasuComplex:
		var documents: Array = DocumentReaderOverlay.WARD_DOCUMENTS
		if apartment is KarasuRelay:
			documents = [CaseState.SLIP] + CaseState.TOWER_PAIRS.keys()
		elif apartment is KarasuComplex:
			documents = DocumentReaderOverlay.COMPLEX_DOCUMENTS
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
		var show_archive := func(id: String) -> void:
			inspect_overlay.close_overlay()
			doc_reader.close_document()
			evidence_board.open_board()
			evidence_board._films.present(id)
			_sync_input_lock()
		inspect_overlay.film_requested.connect(show_archive)
		doc_reader.archive_requested.connect(show_archive)
		evidence_board.review_requested.connect(func() -> void:
			var st: CaseState = get_node("/root/GameSession").case_state
			if st.report_submitted:
				_on_report_evaluated(st.report_result)
		)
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
		closure_screen.ending_committed.connect(_play_ending)


func request_dispatch_hint() -> String:
	var gs := get_node_or_null("/root/GameSession")
	var i18n := get_node_or_null("/root/I18n")
	if gs == null or i18n == null:
		return ""
	if gs.case_state != null and not gs.case_state.field_question().is_empty() and has_meta("field_notebook"):
		var notebook: FieldNotebookOverlay = get_meta("field_notebook")
		var help := notebook.field_hint()
		hud.show_toast(help,false)
		return help
	var ppos := player.global_position if player != null else Vector3.ZERO
	var h := _hints.request(gs.case_data, gs.case_state, ppos)
	var params: Dictionary = h.get("params", {}) as Dictionary
	var fmt: Dictionary = {}
	if params.has("room_key"):
		fmt["room"] = str(i18n.t(str(params["room_key"])))
	var msg := str(i18n.t(str(h.get("key", "hint.ready_for_board")), fmt))
	if apartment != null and gs.case_state != null and gs.active_case_id in ObjectiveRules.CASES:
		bearing.clue = params.get("clue_id","") if gs.active_case_id=="case_01_4b" else ""
		bearing.guide()
		var plan := preload("res://scripts/ui/field_route.gd").new()
		plan.build(apartment,ppos,gs.case_state,i18n)
		if plan.ready:
			msg = i18n.t("hud.report_cta_ready",{"board":InputRemapper.get_action_key_label("evidence_board").to_upper()})
		elif gs.active_case_id != "case_01_4b" and not plan.steps.is_empty() and not gs.settings.get("mutator_no_map",false):
			var names := PackedStringArray()
			for id in plan.steps:
				if id == plan.current and plan.steps.size()>1:
					continue
				for room in plan.rooms:
					if room.id == id:
						names.append(room.label)
			msg = " → ".join(names) + "  ·  " + i18n.t(plan.lead)
	# The tracker already displays the task. Keep bespoke dispatch hints and
	# show the full message when the tracker is disabled.
	if hud != null and (gs.active_case_id=="case_01_4b" or bearing.remaining<=0. or not gs.settings.get("guided_play",false) or not gs.settings.get("show_objectives",true)):
		hud.show_toast(msg, false)
	gs.play_ui_sound("sfx_flashlight_click")
	return msg


func _open_inspect_3d(clue_id: String) -> void:
	if inspect_overlay == null:
		return
	inspect_overlay.open_for_clue(clue_id)
	_sync_input_lock()


func _on_force_close_ui(_reason: String) -> void:
	if review.visible:
		review.close()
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
	if not router.stack.is_empty() or not event.is_pressed() or event.is_echo():
		return
	var kc: int = event.keycode if event is InputEventKey else KEY_NONE
	if event.is_action_pressed("evidence_board"):
		evidence_board.open_board(true)
	elif event.is_action_pressed("pause_menu"):
		pause_menu.open_pause()
	elif kc == KEY_X and get_node("/root/GameSession").case_state.surge_active:
		get_node("/root/GameSession").dispatch({"type":"record_surge"})
	elif kc == KEY_SPACE and opening!=null and not opening.finished:
		opening.finish()
	elif kc == KEY_M:
		get_meta("blueprint_map").open_map()
	elif kc == KEY_J:
		get_meta("field_notebook").open_notebook()
	elif kc == KEY_K:
		get_meta("command_hub_monitor").open_monitor()
	elif kc == KEY_I:
		get_meta("interrogation_overlay").open_interrogation()
	elif kc == KEY_H:
		request_dispatch_hint()
	elif kc == KEY_F9:
		get_meta("dev_console").toggle_console()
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
	else:
		return
	get_viewport().set_input_as_handled()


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
			if has_meta("story_beats"):
				(get_meta("story_beats") as StoryBeats).on_room_entered(rid)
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
	var locked := not router.stack.is_empty()
	if player != null:
		player.set_ui_locked(locked,locked)
	if hud != null:
		hud.visible = not router.hides_hud()


func _notification(what: int) -> void:
	if what!=NOTIFICATION_WM_WINDOW_FOCUS_OUT or not is_node_ready() or not is_inside_tree():
		return
	Input.action_release("sprint")
	var coop := get_node_or_null("/root/CoopNet")
	if pause_menu!=null and router.stack.is_empty() and not pause_menu.visible and not closure_screen.visible and (coop==null or not coop.is_active):
		pause_menu.open_pause()


func _play_ending(run: Dictionary) -> void:
	if not apartment is KarasuRelay:
		return
	var film := RelayFinale.new()
	var panels := closure_screen.get_children()
	for panel in panels:
		panel.hide()
	closure_screen.add_child(film)
	film.finished.connect(func() -> void:
		for panel in panels:
			panel.show()
	)
	film.begin(apartment,run)


func _exit_tree() -> void:
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		if gs.ui_force_close_requested.is_connected(_on_force_close_ui):
			gs.ui_force_close_requested.disconnect(_on_force_close_ui)
		if gs.report_evaluated.is_connected(_on_report_evaluated):
			gs.report_evaluated.disconnect(_on_report_evaluated)
	var cn := get_node_or_null("/root/CoopNet")
	if cn != null:
		if cn.squad_changed.is_connected(_on_coop_squad_changed):
			cn.squad_changed.disconnect(_on_coop_squad_changed)
		if cn.remote_pose_received.is_connected(_on_coop_remote_pose):
			cn.remote_pose_received.disconnect(_on_coop_remote_pose)
		if cn.ping_received.is_connected(_on_coop_ping_received):
			cn.ping_received.disconnect(_on_coop_ping_received)
