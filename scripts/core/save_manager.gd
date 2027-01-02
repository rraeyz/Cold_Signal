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


func _replace_text(path: String, content: String) -> bool:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(content)
	file.flush()
	var written := file.get_error() == OK and file.get_length() == content.to_utf8_buffer().size()
	file.close()
	if not written:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK


func _write_atomic_text(path: String, content: String, rotate := true) -> bool:
	if rotate and FileAccess.file_exists(path):
		var prev := FileAccess.get_file_as_string(path)
		var parser := JSON.new()
		if parser.parse(prev) == OK and parser.data is Dictionary:
			if not _replace_text(path + ".bak", prev):
				return false
	return _replace_text(path, content)


func _read_json_dict_with_bak(path: String) -> Variant:
	for candidate in [path, path + ".bak"]:
		if FileAccess.file_exists(candidate):
			var raw := FileAccess.get_file_as_string(candidate)
			var j := JSON.new()
			if j.parse(raw) == OK and typeof(j.data) == TYPE_DICTIONARY:
				return j.data
	return null


const LEGACY_CAMPAIGN_ID := "00000000000000000000000000000001"


static func migrate_legacy_profile(profile: Dictionary) -> Dictionary:
	var out: Dictionary = profile.duplicate(true)
	if not out.has("ranks") or not out["ranks"] is Dictionary:
		out["ranks"] = {}
	if not out.has("achievements") or not out["achievements"] is Dictionary:
		out["achievements"] = {}
	if not out.has("speedruns") or not out["speedruns"] is Dictionary:
		out["speedruns"] = {}
	var campaigns: Dictionary = out.get("campaigns", {}) as Dictionary if out.get("campaigns") is Dictionary else {}
	var has_valid_campaign := false
	for cid in campaigns:
		if StoryRun.valid(campaigns[cid]):
			has_valid_campaign = true
			break
	if has_valid_campaign:
		return out
	var ranks: Dictionary = out["ranks"] as Dictionary
	var all_solved := true
	for case_id in StoryRun.CASES:
		if str(ranks.get(case_id, "")).is_empty():
			all_solved = false
			break
	if not all_solved:
		return out
	var legacy_ending := str(out.get("ending_id", ""))
	var final_choice := ""
	var epilogue_seen := false
	if legacy_ending == "true_ending_public":
		final_choice = "go_public"
		epilogue_seen = true
	elif legacy_ending == "true_ending_sealed":
		final_choice = "seal_file"
		epilogue_seen = true
	var migrated_run := {
		"campaign_id": LEGACY_CAMPAIGN_ID,
		"solved_cases": StoryRun.CASES.duplicate(),
		"custody": "sealed",
		"rescue": "unresolved",
		"dispatch_request_id": "",
		"final_choice": final_choice,
		"epilogue_seen": epilogue_seen,
		"canon_revision": 1,
		"attendant_cleared": false,
		"legacy_migrated": true,
	}
	campaigns[LEGACY_CAMPAIGN_ID] = migrated_run
	out["campaigns"] = campaigns
	if str(out.get("active_campaign", "")).is_empty():
		out["active_campaign"] = LEGACY_CAMPAIGN_ID
	return out


func load_profile(path: String = DEFAULT_PROFILE_PATH) -> Dictionary:
	var parsed: Variant = _read_json_dict_with_bak(path)
	if typeof(parsed) == TYPE_DICTIONARY:
		return migrate_legacy_profile(parsed as Dictionary)
	return {"ranks": {}, "achievements": {}, "speedruns": {}}


func save_profile(profile: Dictionary, path: String = DEFAULT_PROFILE_PATH) -> bool:
	return _write_atomic_text(path, JSON.stringify(profile, "  "))


func store_story(run: Dictionary, path := DEFAULT_PROFILE_PATH) -> bool:
	if not StoryRun.valid(run):
		return false
	var profile := load_profile(path)
	var histories: Dictionary = profile.get("campaigns",{})
	var old: Dictionary = histories.get(run.campaign_id,{})
	if StoryRun.valid(old):
		if not old.final_choice.is_empty() and old != run:
			return false
		if old.solved_cases.size()>run.solved_cases.size():
			return false
	histories[run.campaign_id] = run.duplicate(true)
	profile["campaigns"] = histories
	profile["active_campaign"] = run.campaign_id
	return save_profile(profile,path)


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
	var rotate := _read_case_file(state.case_data, path).has("state")
	return _write_atomic_text(path, JSON.stringify(state.serialize(), "  "), rotate)


func _read_case_file(cd: CaseData, path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"error":"missing"}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		return {"error":"corrupt"}
	var data: Dictionary = parser.data
	if not data.get("version") is float and not data.get("version") is int:
		return {"error":"corrupt"}
	if data.version != 1 and data.version != CaseState.SERIALIZATION_VERSION:
		return {"error":"version"}
	if not data.has("case_id") or cd == null:
		return {"error":"corrupt"}
	if data.case_id != cd.case_id:
		return {"error":"wrong_case"}
	var state := CaseState.new(cd)
	if not state.deserialize(data):
		return {"error":"corrupt"}
	return {"state":state, "source":path}


func read_case(cd: CaseData, path: String) -> Dictionary:
	var result := _read_case_file(cd, path)
	# Never roll a newer save or another case back to an unrelated snapshot.
	if result.get("error") in ["missing", "corrupt"]:
		var backup := _read_case_file(cd, path + ".bak")
		if backup.get("error") != "missing":
			return backup
	return result


func load_state(case_data: CaseData, path: String = DEFAULT_SAVE_PATH) -> CaseState:
	return read_case(case_data, path).get("state")


func save_slot(state: CaseState, case_id: String, slot_idx: int) -> bool:
	if state == null or state.case_id != case_id:
		return false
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


func get_save_summary(case_id: String) -> Dictionary:
	var candidates: Array[String] = [get_save_path_for_case(case_id)]
	for idx in range(1, MAX_MANUAL_SLOTS + 1):
		candidates.append(get_slot_path(case_id, idx))
	var best_path := ""
	var best_data: Dictionary = {}
	var best_mtime := -1
	for p in candidates:
		var parsed: Variant = _read_json_dict_with_bak(p)
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		var d := parsed as Dictionary
		if not str(d.get("case_id", "")).is_empty() and str(d.get("case_id", "")) != case_id:
			continue
		var mtime := int(FileAccess.get_modified_time(p)) if FileAccess.file_exists(p) else 0
		if best_path.is_empty() or mtime > best_mtime:
			best_path = p
			best_data = d
			best_mtime = mtime
	if best_path.is_empty():
		return {"exists": false, "clues": 0, "elapsed_seconds": 0.0, "timestamp": 0}
	var dc: Variant = best_data.get("discovered_clues", {})
	var clue_count := (dc as Dictionary).size() if dc is Dictionary else 0
	return {
		"exists": true,
		"path": best_path,
		"clues": clue_count,
		"elapsed_seconds": float(best_data.get("elapsed_seconds", 0.0)),
		"timestamp": best_mtime,
	}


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
		"dispatch_voice": false,
		"field_voice": true,
		"speech_text": true,
		"guided_play": false,
		"closed_captions": true,
		"large_subtitles": false,
		"text_scale": 1.0,
		"invert_y": false,
		"toggle_crouch": false,
		"hold_to_record": false,
		"head_bob": true,
		"steady_lights": false,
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
