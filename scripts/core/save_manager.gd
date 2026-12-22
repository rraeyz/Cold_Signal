class_name SaveManagerService
extends Node

## Deterministic JSON save/load manager for CaseState and user settings.
## Zero Node3D dependencies; 100% headless-testable.

const DEFAULT_SAVE_PATH := "user://save_case_4b.json"
const DEFAULT_SETTINGS_PATH := "user://settings.json"
const DEFAULT_PROFILE_PATH := "user://bureau_profile.json"
const PHOTOS_DIR := "user://photos"


func get_save_path_for_case(case_id: String) -> String:
	if case_id.is_empty() or case_id == "case_01_4b":
		return DEFAULT_SAVE_PATH
	return "user://save_%s.json" % case_id


func load_profile(path: String = DEFAULT_PROFILE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ranks": {}}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) == TYPE_DICTIONARY:
		var d := parsed as Dictionary
		if not d.has("ranks"):
			d["ranks"] = {}
		return d
	return {"ranks": {}}


func record_case_rank(case_id: String, rank: String, path: String = DEFAULT_PROFILE_PATH) -> bool:
	if case_id.is_empty() or rank.is_empty():
		return false
	var profile := load_profile(path)
	var ranks: Dictionary = profile.get("ranks", {}) as Dictionary
	var order := {"": 0, "B": 1, "A": 2, "S": 3}
	var prev := str(ranks.get(case_id, ""))
	if int(order.get(rank, 0)) >= int(order.get(prev, 0)):
		ranks[case_id] = rank
	profile["ranks"] = ranks
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(profile, "  "))
	f.close()
	return true


func has_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


func save_state(state: CaseState, path: String = DEFAULT_SAVE_PATH) -> bool:
	if state == null:
		return false
	var payload := state.serialize()
	var json_text := JSON.stringify(payload, "  ")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(json_text)
	file.close()
	return true


func load_state(case_data: CaseData, path: String = DEFAULT_SAVE_PATH) -> CaseState:
	if not FileAccess.file_exists(path):
		return null
	var raw := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	var state := CaseState.new(case_data)
	if not state.deserialize(parsed as Dictionary):
		return null
	return state


func delete_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return true
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK


func ensure_photos_dir() -> String:
	var global_dir := ProjectSettings.globalize_path(PHOTOS_DIR)
	DirAccess.make_dir_recursive_absolute(global_dir)
	return PHOTOS_DIR


func get_default_settings() -> Dictionary:
	return {
		"locale": "en",
		"master_volume": 0.85,
		"ambience_volume": 0.80,
		"mouse_sensitivity": 0.0024,
		"fov": 75.0,
	}


func save_settings(settings: Dictionary, path: String = DEFAULT_SETTINGS_PATH) -> bool:
	var merged := get_default_settings()
	for k in settings.keys():
		merged[k] = settings[k]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(merged, "  "))
	file.close()
	return true


func load_settings(path: String = DEFAULT_SETTINGS_PATH) -> Dictionary:
	var merged := get_default_settings()
	if not FileAccess.file_exists(path):
		return merged
	var raw := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) == TYPE_DICTIONARY:
		var d := parsed as Dictionary
		for k in d.keys():
			merged[k] = d[k]
	return merged


func record_case_decision(case_id: String, decision: String) -> void:
	var prof: Dictionary = load_profile()
	var decs: Dictionary = prof.get("decisions", {}) as Dictionary
	decs[case_id] = decision
	prof["decisions"] = decs
	var f := FileAccess.open("user://bureau_profile.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(prof, "  "))
		f.close()


func get_case_decision(case_id: String) -> String:
	var prof: Dictionary = load_profile()
	var decs: Dictionary = prof.get("decisions", {}) as Dictionary
	return str(decs.get(case_id, ""))
