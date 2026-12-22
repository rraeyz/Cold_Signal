class_name MutatorRules
extends RefCounted

## 3 Difficulty Modes + 5 Custom Bureau Mutators with stackable Score Multipliers.
## Pure RefCounted core — 100% headless-testable.

const DIFFICULTIES: Dictionary = {
	"detective": {
		"label_key": "diff.detective",
		"tension_rate_mult": 0.65,
		"surge_hold_sec": 3.0,
		"score_mult": 0.85,
	},
	"standard": {
		"label_key": "diff.standard",
		"tension_rate_mult": 1.0,
		"surge_hold_sec": 4.0,
		"score_mult": 1.0,
	},
	"nightmare": {
		"label_key": "diff.nightmare",
		"tension_rate_mult": 1.45,
		"surge_hold_sec": 5.5,
		"score_mult": 1.5,
	},
}

const MUTATORS: Dictionary = {
	"blackout_start": {
		"label_key": "mut.blackout_start",
		"score_mult": 1.20,
	},
	"no_map": {
		"label_key": "mut.no_map",
		"score_mult": 1.25,
	},
	"aggressive_signal": {
		"label_key": "mut.aggressive_signal",
		"score_mult": 1.35,
	},
	"ironman": {
		"label_key": "mut.ironman",
		"score_mult": 1.50,
	},
	"uv_only": {
		"label_key": "mut.uv_only",
		"score_mult": 1.30,
	},
}


static func get_difficulty_config(diff_id: String) -> Dictionary:
	return (DIFFICULTIES.get(diff_id, DIFFICULTIES["standard"]) as Dictionary).duplicate(true)


static func compute_score_multiplier(diff_id: String, active_mutators: Array) -> float:
	var cfg := get_difficulty_config(diff_id)
	var mult := float(cfg.get("score_mult", 1.0))
	var seen: Dictionary = {}
	for m_v in active_mutators:
		var mid := str(m_v)
		if MUTATORS.has(mid) and not seen.has(mid):
			seen[mid] = true
			mult *= float((MUTATORS[mid] as Dictionary).get("score_mult", 1.0))
	return snappedf(mult, 0.01)


static func compute_tension_multiplier(diff_id: String, active_mutators: Array) -> float:
	var cfg := get_difficulty_config(diff_id)
	var mult := float(cfg.get("tension_rate_mult", 1.0))
	if active_mutators.has("aggressive_signal"):
		mult *= 1.35
	return snappedf(mult, 0.01)


static func build_settings_patch(diff_id: String, active_mutators: Array) -> Dictionary:
	return {
		"difficulty": diff_id if DIFFICULTIES.has(diff_id) else "standard",
		"mutators": active_mutators.duplicate(),
		"mutator_no_map": active_mutators.has("no_map"),
		"mutator_ironman": active_mutators.has("ironman"),
		"mutator_uv_only": active_mutators.has("uv_only"),
		"mutator_blackout_start": active_mutators.has("blackout_start"),
		"mutator_aggressive_signal": active_mutators.has("aggressive_signal"),
		"score_multiplier": compute_score_multiplier(diff_id, active_mutators),
	}
