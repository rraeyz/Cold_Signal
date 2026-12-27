class_name EvidenceRules
extends RefCounted
## Observation IDs are physical sources or completed investigation actions.

const SOURCES := {
	"living_dial": "clue_stopped_clocks",
	"bedside_dial": "clue_stopped_clocks",
	"radio_carrier": "clue_radio_tape",
	"radio_played": "clue_radio_tape",
	"radio_transcript": "clue_radio_tape",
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
	if action.type == "observe_source":
		return key if key in ["living_dial", "bedside_dial", "radio_carrier"] else ""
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
