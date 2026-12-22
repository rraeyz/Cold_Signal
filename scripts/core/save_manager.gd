class_name SaveManagerService
extends Node

## Deterministic Atomic JSON save/load manager for CaseState, 3 manual save slots,
## automatic `.bak` corruption recovery, Bureau profile, and full M20 user settings.
## Zero Node3D dependencies; 100% headless-testable.

const DEFAULT_SAVE_PATH := "user://save_case_4b.json"
const DEFAULT_SETTINGS_PATH := "user://settings.json"
const DEFAULT_PROFILE_PATH := "user://bureau_profile.json"
const PHOTOS_DIR := "user://photos"
const MAX_MANUAL_SLOTS := 3


func get_save_path_for_case(case_id: String) -> String:
	if case_id.is_empty() or case_id == "case_01_4b":
		return DEFAULT_SAVE_PATH
	return "user://save_%s.json" % case_id


func get_slot_path(case_id: String, slot_idx: int) -> String:
	var cid := "case_01_4b" if case_id.is_empty() else case_id
	var clamped := clampi(slot_idx, 1, MAX_MANUAL_SLOTS)
	return "user://save_%s_slot_%d.json" % [cid, clamped]


func _write_atomic_text(path: String, content: String) -> bool:
	var global_dst := ProjectSettings.globalize_path(path)
	var global_tmp := global_dst + ".tmp"
	var global_bak := global_dst + ".bak"

	# Preserve previous valid file as .bak before replacing atomically.
	if FileAccess.file_exists(path):
		var prev := FileAccess.get_file_as_string(path)
		if not prev.is_empty():
			var bf := FileAccess.open(path + ".bak", FileAccess.WRITE)
			if bf != null:
				bf.store_string(prev)
				bf.close()

	var tf := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if tf == null:
		return false
	tf.store_string(content)
	tf.flush()
	tf.close()

	var err := DirAccess.rename_absolute(global_tmp, global_dst)
	if err != OK:
		# Fallback copy if rename across devices fails
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			return false
		f.store_string(content)
		f.close()
		if FileAccess.file_exists(path + ".tmp"):
			DirAccess.remove_absolute(global_tmp)
	return true


func _read_json_dict_with_bak(path: String) -> Variant:
	for candidate in [path, path + ".bak"]:
		if FileAccess.file_exists(candidate):
			var raw := FileAccess.get_file_as_string(candidate)
			var parsed: Variant = JSON.parse_string(raw)
			if typeof(parsed) == TYPE_DICTIONARY:
				return parsed
	return null


func load_profile(path: String = DEFAULT_PROFILE_PATH) -> Dictionary:
	var parsed: Variant = _read_json_dict_with_bak(path)
	if typeof(parsed) == TYPE_DICTIONARY:
		var d := parsed as Dictionary
		if not d.has("ranks"):
			d["ranks"] = {}
		if not d.has("achievements"):
			d["achievements"] = {}
		if not d.has("speedruns"):
			d["speedruns"] = {}
		return d
	return {"ranks": {}, "achievements": {}, "speedruns": {}}


func save_profile(profile: Dictionary, path: String = DEFAULT_PROFILE_PATH) -> bool:
	return _write_atomic_text(path, JSON.stringify(profile, "  "))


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
	return save_profile(profile, path)


func has_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")


func save_state(state: CaseState, path: String = DEFAULT_SAVE_PATH) -> bool:
	if state == null:
		return false
	var payload := state.serialize()
	return _write_atomic_text(path, JSON.stringify(payload, "  "))


func load_state(case_data: CaseData, path: String = DEFAULT_SAVE_PATH) -> CaseState:
	var parsed: Variant = _read_json_dict_with_bak(path)
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	var state := CaseState.new(case_data)
	if not state.deserialize(parsed as Dictionary):
		return null
	return state


func save_slot(state: CaseState, case_id: String, slot_idx: int) -> bool:
	return save_state(state, get_slot_path(case_id, slot_idx))


func load_slot(case_data: CaseData, case_id: String, slot_idx: int) -> CaseState:
	return load_state(case_data, get_slot_path(case_id, slot_idx))


func list_slots(case_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for idx in range(1, MAX_MANUAL_SLOTS + 1):
		var sp := get_slot_path(case_id, idx)
		var parsed: Variant = _read_json_dict_with_bak(sp)
		var exists := typeof(parsed) == TYPE_DICTIONARY
		var clues := 0
		if exists:
			var d := parsed as Dictionary
			var dc: Variant = d.get("discovered_clues", {})
			if dc is Dictionary:
				clues = (dc as Dictionary).size()
		out.append({"slot": idx, "path": sp, "exists": exists, "clues": clues})
	return out


func delete_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	var ok := true
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			if DirAccess.remove_absolute(ProjectSettings.globalize_path(p)) != OK:
				ok = false
	return ok


func ensure_photos_dir() -> String:
	var global_dir := ProjectSettings.globalize_path(PHOTOS_DIR)
	DirAccess.make_dir_recursive_absolute(global_dir)
	return PHOTOS_DIR


func get_default_settings() -> Dictionary:
	return {
		"locale": "en",
		"master_volume": 0.85,
		"ambience_volume": 0.80,
		"sfx_volume": 0.85,
		"ui_volume": 0.80,
		"vo_volume": 0.90,
		"mouse_sensitivity": 0.0024,
		"fov": 75.0,
		"gamma": 1.05,
		"graphics_preset": "high",
		"atmosphere_profile": "cold_noir",
		"vsync": true,
		"window_mode": "windowed",
		"fps_cap": 0,
		"closed_captions": true,
		"large_subtitles": false,
		"invert_y": false,
		"toggle_crouch": false,
		"head_bob": true,
		"reduced_grain": false,
		"colorblind_emf": false,
		"objective_tracker": true,
		"speedrun_timer": false,
		"difficulty": "standard",
		"mutators": [],
		"keybinds": {},
	}


func save_settings(settings: Dictionary, path: String = DEFAULT_SETTINGS_PATH) -> bool:
	var merged := get_default_settings()
	for k in settings.keys():
		merged[k] = settings[k]
	return _write_atomic_text(path, JSON.stringify(merged, "  "))


func load_settings(path: String = DEFAULT_SETTINGS_PATH) -> Dictionary:
	var merged := get_default_settings()
	var parsed: Variant = _read_json_dict_with_bak(path)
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
	save_profile(prof)


func get_case_decision(case_id: String) -> String:
	var prof: Dictionary = load_profile()
	var decs: Dictionary = prof.get("decisions", {}) as Dictionary
	return str(decs.get(case_id, ""))
