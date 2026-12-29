class_name EvidenceRules
extends RefCounted
## Observation IDs are physical sources or completed investigation actions.

const DOCUMENTS := {
	"clue_eviction_note": "notice_seen",
	"clue_police_file": "police_file_seen",
	"clue_receipt": "receipt_seen",
	"clue_notebook": "notebook_seen",
	"clue_burnt_clipping": "burnt_clipping_seen",
}
const BRASS := "clue_cursed_candle"
const MIRROR := "clue_mirror_uv"
const SALT := "clue_salt_line"
const SOURCES := {
	"salt_drag": SALT,
	"salt_uv": SALT,
	"mirror_uv": MIRROR,
	"mirror_photo": MIRROR,
	"brass_seen":BRASS,
	"brass_stamp":BRASS,
	"brass_emf":BRASS,
	"brass_photo":BRASS,
	"brass_uv":BRASS,
	"notice_seen": "clue_eviction_note",
	"hs_nov12": "clue_eviction_note",
	"hs_deadline": "clue_eviction_note",
	"police_file_seen": "clue_police_file",
	"hs_0314": "clue_police_file",
	"hs_0342": "clue_police_file",
	"hs_kemal": "clue_police_file",
	"receipt_seen": "clue_receipt",
	"hs_signature": "clue_receipt",
	"hs_ks78": "clue_receipt",
	"notebook_seen": "clue_notebook",
	"hs_stamp": "clue_notebook",
	"hs_1047": "clue_notebook",
	"burnt_clipping_seen": "clue_burnt_clipping",
	"hs_1978": "clue_burnt_clipping",
	"hs_sanatorium": "clue_burnt_clipping",
	"call_match": "clue_stopped_clocks",
	"living_dial": "clue_stopped_clocks",
	"bedside_dial": "clue_stopped_clocks",
	"radio_carrier": "clue_radio_tape",
	"radio_played": "clue_radio_tape",
	"radio_transcript": "clue_radio_tape",
	"archive_echo_matched": "clue_radio_tape",
}
const TARGET := 1047
const LOCK_MS := 800


static func valid_rule(cid: String, rule: Variant) -> bool:
	if not rule is Dictionary or rule.is_empty():
		return false
	var seen := {}
	for op in rule:
		if op not in ["all_of", "any_of"] or not rule[op] is Array or rule[op].is_empty():
			return false
		for key in rule[op]:
			if not key is String or SOURCES.get(key) != cid or seen.has(key):
				return false
			seen[key] = true
	return true


static func verified(cid: String, rule: Dictionary, observed: Dictionary) -> bool:
	if not valid_rule(cid, rule):
		return false
	for key in rule.get("all_of", []):
		if not observed.has(key):
			return false
	if not rule.has("any_of"):
		return true
	for key in rule.any_of:
		if observed.has(key):
			return true
	return false


static func in_band(tenths: int, assisted: bool) -> bool:
	return absi(tenths - TARGET) <= (3 if assisted else 1)


static func source_for(action: Dictionary) -> String:
	var key := str(action.get("source", ""))
	if action.type == "trace_salt":
		return "salt_drag"
	if action.type == "scan_uv" and key in ["mirror_uv","salt_uv"]:
		return key
	if action.type == "inspect_stamp":
		return "brass_stamp"
	if action.type == "measure_brass":
		return key if key in ["brass_uv","brass_emf"] else ""
	if action.type == "inspect_hotspot":
		return key if key.begins_with("hs_") and SOURCES.has(key) else ""
	if action.type == "observe_source" and key in DOCUMENTS.values():
		return key
	if action.type == "observe_source":
		return key if key in ["living_dial", "bedside_dial", "radio_carrier", "brass_seen"] else ""
	if action.type != "finish_tuning" or key not in ["radio_played", "radio_transcript"]:
		return ""
	var frequency: Variant = action.get("tenths")
	var duration: Variant = action.get("held_ms")
	for number in [frequency, duration]:
		if not (number is int or number is float) or not is_finite(number) or number != floor(number):
			return ""
	var assisted: Variant = action.get("assisted", false)
	if not assisted is bool or duration < LOCK_MS or not in_band(int(frequency), assisted):
		return ""
	return key
