class_name AchievementsService
extends RefCounted

## 12 Persistent Bureau Achievements + Speedrun Timer & Best Records
## persisted cleanly inside `user://bureau_profile.json`.

const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "ach_first_clue", "title_key": "ach.first_clue.title", "desc_key": "ach.first_clue.desc"},
	{"id": "ach_case_4b_s", "title_key": "ach.case_4b_s.title", "desc_key": "ach.case_4b_s.desc"},
	{"id": "ach_case_02_s", "title_key": "ach.case_02_s.title", "desc_key": "ach.case_02_s.desc"},
	{"id": "ach_case_03_s", "title_key": "ach.case_03_s.title", "desc_key": "ach.case_03_s.desc"},
	{"id": "ach_true_ending", "title_key": "ach.true_ending.title", "desc_key": "ach.true_ending.desc"},
	{"id": "ach_surge_survivor", "title_key": "ach.surge_survivor.title", "desc_key": "ach.surge_survivor.desc"},
	{"id": "ach_zero_blackout", "title_key": "ach.zero_blackout.title", "desc_key": "ach.zero_blackout.desc"},
	{"id": "ach_forensic_lens", "title_key": "ach.forensic_lens.title", "desc_key": "ach.forensic_lens.desc"},
	{"id": "ach_radio_cracker", "title_key": "ach.radio_cracker.title", "desc_key": "ach.radio_cracker.desc"},
	{"id": "ach_complex_clear", "title_key": "ach.complex_clear.title", "desc_key": "ach.complex_clear.desc"},
	{"id": "ach_nightmare_win", "title_key": "ach.nightmare_win.title", "desc_key": "ach.nightmare_win.desc"},
	{"id": "ach_speedrun_10m", "title_key": "ach.speedrun_10m.title", "desc_key": "ach.speedrun_10m.desc"},
]


static func is_valid_id(ach_id: String) -> bool:
	for a in ACHIEVEMENTS:
		if str(a["id"]) == ach_id:
			return true
	return false


static func unlock(sm: Node, ach_id: String) -> bool:
	if sm == null or not is_valid_id(ach_id):
		return false
	var profile: Dictionary = sm.call("load_profile") as Dictionary
	var unlocked: Dictionary = profile.get("achievements", {}) as Dictionary
	if bool(unlocked.get(ach_id, false)):
		return false
	unlocked[ach_id] = true
	profile["achievements"] = unlocked
	if sm.has_method("save_profile"):
		sm.call("save_profile", profile)
	return true


static func get_unlocked_count(sm: Node) -> int:
	if sm == null:
		return 0
	var profile: Dictionary = sm.call("load_profile") as Dictionary
	var unlocked: Dictionary = profile.get("achievements", {}) as Dictionary
	var c := 0
	for k in unlocked.keys():
		if bool(unlocked[k]):
			c += 1
	return c


static func record_speedrun_time(sm: Node, case_id: String, elapsed_sec: float) -> Dictionary:
	if sm == null or case_id.is_empty() or elapsed_sec <= 0.0:
		return {"ok": false}
	var profile: Dictionary = sm.call("load_profile") as Dictionary
	var records: Dictionary = profile.get("speedruns", {}) as Dictionary
	var prev := float(records.get(case_id, 999999.0))
	var is_pb := elapsed_sec < prev
	if is_pb:
		records[case_id] = snappedf(elapsed_sec, 0.01)
		profile["speedruns"] = records
		if sm.has_method("save_profile"):
			sm.call("save_profile", profile)
	if elapsed_sec <= 600.0:
		unlock(sm, "ach_speedrun_10m")
	return {"ok": true, "is_pb": is_pb, "best_sec": float(records.get(case_id, elapsed_sec))}


static func format_timer(sec: float) -> String:
	var total := maxi(0, int(floor(sec)))
	var mins := total / 60
	var rem := total % 60
	var ms := int(floor((sec - floor(sec)) * 100.0))
	return "%02d:%02d.%02d" % [mins, rem, ms]
