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
var settings: Dictionary = {}
var audio_manifest: Dictionary = {}
var _audio_entries_by_id: Dictionary = {}


func _ready() -> void:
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


func start_new_case(case_path: String = CaseData.DEFAULT_CASE_PATH) -> bool:
	case_data = CaseData.load_from_file(case_path)
	if not case_data.is_valid():
		return false
	case_state = CaseState.new(case_data)
	state_changed.emit("new_case", {"ok": true})
	return true


func continue_saved_case(case_path: String = CaseData.DEFAULT_CASE_PATH) -> bool:
	case_data = CaseData.load_from_file(case_path)
	if not case_data.is_valid():
		return false
	if has_node("/root/SaveManager"):
		var loaded: CaseState = get_node("/root/SaveManager").load_state(case_data)
		if loaded != null:
			case_state = loaded
			state_changed.emit("load_case", {"ok": true})
			return true
	case_state = CaseState.new(case_data)
	state_changed.emit("new_case", {"ok": true})
	return true


func ensure_active_case() -> void:
	if case_data == null or case_state == null:
		start_new_case()


func save_current_case() -> bool:
	if case_state == null or not has_node("/root/SaveManager"):
		return false
	return get_node("/root/SaveManager").save_state(case_state)


func dispatch(action: Dictionary) -> Dictionary:
	ensure_active_case()
	var prev_power := case_state.power_on
	var res := case_state.apply_action(action)
	if not bool(res.get("ok", false)):
		return res

	var act_type := str(action.get("type", ""))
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
		"set_drawer_open":
			drawer_changed.emit(str(res.get("drawer_id", "")), bool(res.get("open", false)))
		"submit_report":
			report_evaluated.emit(res.get("result", {}) as Dictionary)
		"trigger_surge":
			if prev_power != case_state.power_on:
				power_changed.emit(case_state.power_on)
			surge_started.emit()
			ui_force_close_requested.emit("surge")
		"resolve_surge":
			surge_resolved.emit(str(res.get("outcome", "survived")))
		"step_tension":
			if prev_power != case_state.power_on:
				power_changed.emit(case_state.power_on)
			if bool(res.get("should_close_ui", false)):
				ui_force_close_requested.emit("surge")
			if bool(res.get("surge_triggered", false)):
				surge_started.emit()
				ui_force_close_requested.emit("surge")
			var resolved := str(res.get("surge_resolved_outcome", ""))
			if not resolved.is_empty():
				surge_resolved.emit(resolved)
			for ev in res.get("events", []):
				var ev_name := str(ev)
				if not ev_name.is_empty():
					tension_event.emit(ev_name)

	return res


func update_settings(new_settings: Dictionary) -> void:
	for k in new_settings.keys():
		settings[k] = new_settings[k]
	if has_node("/root/I18n") and settings.has("locale"):
		get_node("/root/I18n").set_locale(str(settings["locale"]))
	if has_node("/root/SaveManager"):
		get_node("/root/SaveManager").save_settings(settings)
	apply_audio_settings()
	settings_changed.emit(settings)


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
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = "UI"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
