extends Node

## Central autoload session coordinator connecting pure CaseState/CaseData/TensionDirector
## with the 3D world, HUD, 2D Evidence Board, and Menus.
## Zero Node3D dependencies.

signal state_changed(action_type: String, result: Dictionary)
signal clue_discovered(clue_id: String, newly_discovered: bool, badge: String, badge_added: bool)
signal photo_recorded(photo_record: Dictionary)
signal power_changed(power_on: bool)
signal door_changed(door_id: String, is_open: bool)
signal drawer_changed(drawer_id: String, is_open: bool)
signal tension_event(event_name: String)
signal surge_started()
signal surge_resolved(outcome: String)
signal ui_force_close_requested(reason: String)
signal report_evaluated(result: Dictionary)
signal settings_changed(settings: Dictionary)
signal toast_requested(message: String, is_alert: bool)

var case_data: CaseData = null
var case_state: CaseState = null
enum StartReason { NEW, CONTINUE, MANUAL_SLOT, NETWORK_SNAPSHOT }
var start_reason := StartReason.NEW
var squad_save := false
var load_error := ""
var recovered_backup := false
var active_case_id: String = "case_01_4b"
var cases_catalog: Array = []
var settings: Dictionary = {}
var audio_manifest: Dictionary = {}
var _audio_entries_by_id: Dictionary = {}


func _ready() -> void:
	_load_cases_catalog()
	_load_audio_manifest()
	if has_node("/root/SaveManager"):
		settings = get_node("/root/SaveManager").load_settings()
		if has_node("/root/I18n"):
			get_node("/root/I18n").set_locale(str(settings.get("locale", "en")))
		apply_audio_settings()
	else:
		settings = {
			"locale": "en",
			"master_volume": 0.85,
			"ambience_volume": 0.80,
			"mouse_sensitivity": 0.0024,
			"fov": 75.0,
		}
	InputRemapper.ensure_gamepad_mappings()
	if settings.has("keybinds") and settings["keybinds"] is Dictionary:
		InputRemapper.apply_keybinds(settings["keybinds"] as Dictionary)


func _load_cases_catalog() -> void:
	var path := "res://data/cases/cases_index.json"
	if not FileAccess.file_exists(path):
		cases_catalog = [{"id": "case_01_4b", "data_path": CaseData.DEFAULT_CASE_PATH, "world_scene": "res://scenes/world/apartment_4b.tscn"}]
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) == TYPE_DICTIONARY:
		cases_catalog = (parsed as Dictionary).get("cases", []) as Array


func get_case_entry(cid: String) -> Dictionary:
	for entry in cases_catalog:
		if str(entry.get("id", "")) == cid:
			return entry as Dictionary
	return {"id": "case_01_4b", "data_path": CaseData.DEFAULT_CASE_PATH, "world_scene": "res://scenes/world/apartment_4b.tscn"}


func get_active_world_scene_path() -> String:
	return str(get_case_entry(active_case_id).get("world_scene", "res://scenes/world/apartment_4b.tscn"))


func start_case_by_id(cid: String) -> bool:
	var entry := get_case_entry(cid)
	active_case_id = str(entry.get("id", "case_01_4b"))
	return start_new_case(str(entry.get("data_path", CaseData.DEFAULT_CASE_PATH)))


func continue_case_by_id(cid: String, slot := 0) -> bool:
	var entry := get_case_entry(cid)
	if entry.get("id") != cid:
		load_error = "wrong_case"
		return false
	return continue_saved_case(entry.data_path, slot)


func _load_audio_manifest() -> void:
	var path := "res://data/audio_manifest.json"
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) == TYPE_DICTIONARY:
		audio_manifest = parsed as Dictionary
		_audio_entries_by_id.clear()
		for entry in audio_manifest.get("entries", []):
			if typeof(entry) == TYPE_DICTIONARY and entry.has("id"):
				_audio_entries_by_id[str(entry["id"])] = entry


func deploy_investigation(id: String) -> bool:
	if not start_case_by_id(id):
		return false
	case_state.field_work = not free_roam and id!="case_00_tutorial"
	return true


func advance_story(custody := "") -> bool:
	if case_state==null or not case_state.report_submitted:
		return false
	var next_id := ""
	var history := case_state.story.duplicate(true)
	if active_case_id=="case_01_4b":
		if custody not in ["sealed","sampled"] or not StoryRun.valid(history):
			return false
		history.custody = custody
		next_id = "case_02_karasu"
	elif active_case_id=="case_02_karasu":
		next_id = "case_03_relay"
	else:
		return false
	if not history.is_empty() and not get_node("/root/SaveManager").store_story(history):
		return false
	var carry := case_state.field_work
	if not start_new_case(get_case_entry(next_id).data_path,history):
		return false
	case_state.field_work = carry
	return true


func finalize_story(choice: String) -> bool:
	if case_state==null or not case_state.report_submitted or choice not in StoryRun.CHOICES:
		return false
	var history := case_state.story.duplicate(true)
	if not StoryRun.complete(history) or not history.final_choice.is_empty():
		return false
	history.final_choice = choice
	history.epilogue_seen = true
	if not get_node("/root/SaveManager").store_story(history):
		return false
	case_state.story = history
	return true


func start_new_case(case_path: String = CaseData.DEFAULT_CASE_PATH, history := {}) -> bool:
	case_data = CaseData.load_from_file(case_path)
	if not case_data.is_valid():
		return false
	active_case_id = case_data.case_id
	squad_save = false
	start_reason = StartReason.NEW
	load_error = ""
	recovered_backup = false
	case_state = CaseState.new(case_data)
	case_state.story = history.duplicate(true)
	state_changed.emit("new_case", {"ok": true})
	return true


func continue_saved_case(case_path: String = CaseData.DEFAULT_CASE_PATH, slot := 0) -> bool:
	var cd := CaseData.load_from_file(case_path)
	var sm := get_node("/root/SaveManager") as SaveManagerService
	if not cd.is_valid() or slot < 0 or slot > sm.MAX_MANUAL_SLOTS:
		load_error = "wrong_case"
		return false
	var path := sm.get_slot_path(cd.case_id, slot) if slot else sm.get_save_path_for_case(cd.case_id)
	return _restore_case(cd,path,slot,false)


func resume_squad(cid: String) -> bool:
	var cd := CaseData.load_from_file(get_case_entry(cid).data_path)
	if not cd.is_valid() or cd.case_id!=cid:
		return false
	return _restore_case(cd,squad_path(cid),0,true)


func squad_path(cid: String) -> String:
	return "user://squad_%s.json" % cid


func _restore_case(cd: CaseData, path: String, slot: int, squad: bool) -> bool:
	var sm := get_node("/root/SaveManager") as SaveManagerService
	var result := sm.read_case(cd, path)
	load_error = result.get("error", "")
	if not load_error.is_empty():
		return false
	case_data = cd
	active_case_id = cd.case_id
	case_state = result.state
	squad_save = squad
	recovered_backup = result.source != path
	start_reason = StartReason.MANUAL_SLOT if slot else StartReason.CONTINUE
	state_changed.emit("load_case", {"ok":true, "backup":recovered_backup, "slot":slot})
	return true


func capture_pose() -> void:
	var player := get_tree().get_first_node_in_group("player") as FPSController
	if player != null and case_state != null:
		var pos := player.global_position
		case_state.player_pos = [pos.x, pos.y, pos.z]
		case_state.player_yaw = player.rotation.y
		case_state.player_pitch = player.head.rotation.x
		case_state.player_crouched = player.is_crouching


func ensure_active_case() -> void:
	if case_data == null or case_state == null:
		start_case_by_id(active_case_id)


func save_current_case() -> bool:
	if case_state == null or not has_node("/root/SaveManager"):
		return false
	var sm := get_node("/root/SaveManager")
	capture_pose()
	var save_path: String = str(sm.get_save_path_for_case(case_state.case_id))
	if squad_save:
		save_path = squad_path(case_state.case_id)
	return bool(sm.save_state(case_state, save_path))


var free_roam: bool = false


func dispatch(action: Dictionary) -> Dictionary:
	ensure_active_case()
	var act_type_pre := str(action.get("type", ""))
	if act_type_pre=="submit_report":
		var squad := get_node("/root/CoopNet") as CoopNetwork
		if squad._in_case() and not squad.can_confirm(int(action.get("review_revision",-1))):
			return {"ok":false,"error":"squad_confirmation_required"}
	if free_roam and act_type_pre == "trigger_surge":
		return {"ok": true, "suppressed_by_free_roam": true}
	var prev_power := case_state.power_on
	if free_roam and act_type_pre == "step_tension":
		return {"ok": true, "events": [], "surge_triggered": false}
	var res := case_state.apply_action(action)
	if not bool(res.get("ok", false)):
		return res

	var act_type := str(action.get("type", ""))
	if act_type in ["compare_call", "observe_source", "finish_tuning", "inspect_hotspot", "inspect_stamp", "measure_brass", "scan_uv", "trace_salt"]:
		act_type = str(res.type)
	state_changed.emit(act_type, res)

	match act_type:
		"discover_clue":
			clue_discovered.emit(
				str(res.get("clue_id", "")),
				bool(res.get("newly_discovered", false)),
				str(res.get("badge", "")),
				bool(res.get("badge_added", false))
			)
		"record_photo":
			photo_recorded.emit(res.get("photo", {}) as Dictionary)
			var cr: Dictionary = res.get("clue_result", {}) as Dictionary
			if bool(cr.get("ok", false)):
				clue_discovered.emit(
					str(cr.get("clue_id", "")),
					bool(cr.get("newly_discovered", false)),
					str(cr.get("badge", "")),
					bool(cr.get("badge_added", false))
				)
		"set_power_on":
			power_changed.emit(case_state.power_on)
		"set_door_open":
			door_changed.emit(str(res.get("door_id", "")), bool(res.get("open", false)))
		"set_drawer_open", "unlock_relay":
			drawer_changed.emit(str(res.get("drawer_id", "")), bool(res.get("open", false)))
		"submit_report":
			var eval_res: Dictionary = res.get("result", {}) as Dictionary
			if bool(eval_res.get("accepted", false)) and has_node("/root/SaveManager"):
				var sm := get_node("/root/SaveManager")
				sm.record_case_rank(active_case_id,str(eval_res.get("rank","B")))
				StoryRun.record(case_state)
				if not case_state.story.is_empty() and not sm.store_story(case_state.story):
					# Continuing a checkpoint must not overwrite a completed ending.
					var histories: Dictionary = sm.load_profile().get("campaigns",{})
					var old: Dictionary = histories.get(case_state.story.campaign_id,{})
					if StoryRun.complete(old) and not old.final_choice.is_empty():
						case_state.story.campaign_id = StoryRun.begin().campaign_id
						sm.store_story(case_state.story)
			report_evaluated.emit(eval_res)
		"trigger_surge":
			if prev_power != case_state.power_on:
				power_changed.emit(case_state.power_on)
			surge_started.emit()
		"resolve_surge":
			if prev_power != case_state.power_on:
				power_changed.emit(case_state.power_on)
			surge_resolved.emit(str(res.get("outcome","survived")))
		"step_tension":
			if prev_power != case_state.power_on:
				power_changed.emit(case_state.power_on)
			if res.surge_triggered:
				surge_started.emit()
			var resolved := str(res.get("surge_resolved_outcome", ""))
			if not resolved.is_empty():
				surge_resolved.emit(resolved)
			for ev in res.get("events", []):
				var ev_name := str(ev)
				if not ev_name.is_empty():
					tension_event.emit(ev_name)

	return res


func update_settings(new_settings: Dictionary) -> void:
	var explicit_win := new_settings.has("window_mode") and str(new_settings["window_mode"]) != GraphicsManager.current_window_mode_name()
	for k in new_settings.keys():
		settings[k] = new_settings[k]
	if has_node("/root/I18n") and settings.has("locale"):
		get_node("/root/I18n").set_locale(str(settings["locale"]))
	if has_node("/root/SaveManager"):
		get_node("/root/SaveManager").save_settings(settings)
	BureauTheme.set_text_scale(float(settings.get("text_scale", 1.0)))
	apply_audio_settings()
	apply_graphics_settings(explicit_win)
	settings_changed.emit(settings)


func apply_graphics_settings(explicit_window_mode: bool = false) -> void:
	if is_inside_tree():
		GraphicsManager.apply_to_tree(get_tree(), settings, explicit_window_mode)


func apply_audio_settings() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		var mv := clampf(float(settings.get("master_volume", 0.85)), 0.001, 1.0)
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(mv))
	var amb_idx := AudioServer.get_bus_index("Ambience")
	if amb_idx >= 0:
		var av := clampf(float(settings.get("ambience_volume", 0.80)), 0.001, 1.0)
		AudioServer.set_bus_volume_db(amb_idx, linear_to_db(av))


func load_audio_stream_safe(audio_id: String) -> AudioStream:
	## Loads a genuine CC0 OGG/WAV file from disk if present; returns null cleanly otherwise.
	var stream := _load_audio_entry(audio_id)
	if stream != null:
		return stream
	if audio_id == "sfx_wood_knock":
		for alt in ["sfx_door_slam", "sfx_footstep_wood_1"]:
			var fb := _load_audio_entry(alt)
			if fb != null:
				return fb
	return null


func _load_audio_entry(audio_id: String) -> AudioStream:
	var entry: Dictionary = _audio_entries_by_id.get(audio_id, {})
	if entry.is_empty():
		return null
	var rel_path := str(entry.get("path", ""))
	if rel_path.is_empty():
		return null
	var res_path := "res://%s" % rel_path
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is AudioStream:
			return loaded as AudioStream
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		if abs_path.ends_with(".ogg"):
			return AudioStreamOggVorbis.load_from_file(abs_path)
		if abs_path.ends_with(".wav"):
			return AudioStreamWAV.load_from_file(abs_path)
	return null


func get_audio_bus(audio_id: String) -> String:
	var entry: Dictionary = _audio_entries_by_id.get(audio_id, {})
	return str(entry.get("bus", "Room_Dry"))


func play_ui_sound(audio_id: String) -> void:
	var stream := load_audio_stream_safe(audio_id)
	if stream == null:
		return
	if DisplayServer.get_name() == "headless":
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = "UI"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func stop_all_ui_sounds() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			var ap := child as AudioStreamPlayer
			ap.stop()
			ap.stream = null
			ap.queue_free()


func _exit_tree() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			var ap := child as AudioStreamPlayer
			ap.stop()
			ap.stream = null
	AssetSlot.clear_shared_cache()
	PBRMaterialLoader.clear_cache()
	BureauTheme.clear_cache()
	UVRevealSurface.clear_cache()
	case_data = null
	case_state = null
	_clock_state = null


# The local investigator is the only source of movement context. Never run
# another director on a network replica or consume time behind a solo modal.
var _clock_state: CaseState
var _clock_seconds := 0.
var _resume_delay := 0.


func advance_investigation(dt: float, actor: FPSController) -> void:
	if _clock_state != case_state:
		_clock_state = case_state
		_clock_seconds = 0.
		_resume_delay = 0.
	var network := get_node_or_null("/root/CoopNet")
	var online: bool = network != null and network.is_active
	if case_state==null or free_roam or case_state.report_submitted or (online and not network.is_host):
		return
	if actor.ui_locked and not online:
		if case_state.surge_active:
			_resume_delay = 1.
		return
	if _resume_delay>0.:
		_resume_delay = maxf(0.,_resume_delay-dt)
		return
	_clock_seconds += dt
	if _clock_seconds < .1:
		return
	var step := _clock_seconds
	_clock_seconds = 0.
	dispatch({"type":"step_tension","dt":step,
		"on_landing":actor.room_id=="landing",
		"in_darkness":not case_state.power_on and not actor.flashlight_on,
		"flashlight_on":actor.flashlight_on,
		"player_moving":Vector2(actor.velocity.x,actor.velocity.z).length()>.12})
