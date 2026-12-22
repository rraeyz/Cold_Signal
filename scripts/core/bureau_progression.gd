class_name BureauProgression
extends RefCounted

## Persistent Bureau Credits, Detective Ranks, Tier 1-3 Forensic Equipment Upgrades
## (Flashlight/UV, EMF Meter, SLR Camera, IR/EVP Kit), and Post-Operation Squad Titles.

const RANKS: Array[Dictionary] = [
	{"id": "junior", "title_key": "rank.junior", "min_xp": 0},
	{"id": "field", "title_key": "rank.field", "min_xp": 300},
	{"id": "senior", "title_key": "rank.senior", "min_xp": 800},
	{"id": "lead", "title_key": "rank.lead", "min_xp": 1600},
	{"id": "chief", "title_key": "rank.chief", "min_xp": 3000},
]

const EQUIPMENT_CATALOG: Dictionary = {
	"flashlight_uv": {
		"max_tier": 3,
		"costs": [0, 250, 550],
		"perks": [
			{"range": 12.0, "uv_cone": 32.0},
			{"range": 15.0, "uv_cone": 38.0},
			{"range": 19.0, "uv_cone": 45.0},
		],
	},
	"emf_meter": {
		"max_tier": 3,
		"costs": [0, 300, 600],
		"perks": [
			{"detect_range": 4.5, "directional": false},
			{"detect_range": 6.0, "directional": true},
			{"detect_range": 8.0, "directional": true},
		],
	},
	"slr_camera": {
		"max_tier": 3,
		"costs": [0, 280, 580],
		"perks": [
			{"flash_cd": 1.4, "grade_bonus": 0.0},
			{"flash_cd": 1.0, "grade_bonus": 0.15},
			{"flash_cd": 0.65, "grade_bonus": 0.30},
		],
	},
	"ir_evp_kit": {
		"max_tier": 3,
		"costs": [0, 320, 650],
		"perks": [
			{"evp_sec": 4.0, "ir_range": 4.0},
			{"evp_sec": 3.0, "ir_range": 6.0},
			{"evp_sec": 2.0, "ir_range": 8.5},
		],
	},
}

var credits: int = 0
var xp: int = 0
var tiers: Dictionary = {
	"flashlight_uv": 1,
	"emf_meter": 1,
	"slr_camera": 1,
	"ir_evp_kit": 1,
}
var operations_completed: int = 0


func load_from_profile(profile: Dictionary) -> void:
	var prog: Dictionary = profile.get("progression", {}) as Dictionary
	credits = int(prog.get("credits", 0))
	xp = int(prog.get("xp", 0))
	operations_completed = int(prog.get("operations_completed", 0))
	var saved_tiers: Dictionary = prog.get("tiers", {}) as Dictionary
	for k in EQUIPMENT_CATALOG.keys():
		tiers[k] = clampi(int(saved_tiers.get(k, 1)), 1, 3)


func export_to_dict() -> Dictionary:
	return {
		"credits": credits,
		"xp": xp,
		"operations_completed": operations_completed,
		"tiers": tiers.duplicate(true),
		"rank_id": get_rank()["id"],
	}


func award_operation(earned_credits: int, earned_xp: int) -> void:
	credits += maxi(0, earned_credits)
	xp += maxi(0, earned_xp)
	operations_completed += 1


func get_rank() -> Dictionary:
	var current: Dictionary = RANKS[0]
	for r in RANKS:
		if xp >= int(r["min_xp"]):
			current = r
	return current


func get_upgrade_cost(equip_id: String) -> int:
	if not EQUIPMENT_CATALOG.has(equip_id):
		return -1
	var cur_tier: int = int(tiers.get(equip_id, 1))
	if cur_tier >= 3:
		return -1
	var costs: Array = (EQUIPMENT_CATALOG[equip_id] as Dictionary)["costs"] as Array
	return int(costs[cur_tier])


func purchase_upgrade(equip_id: String) -> Dictionary:
	var cost := get_upgrade_cost(equip_id)
	if cost < 0:
		return {"ok": false, "reason": "max_tier_or_invalid"}
	if credits < cost:
		return {"ok": false, "reason": "insufficient_credits", "needed": cost, "have": credits}
	credits -= cost
	tiers[equip_id] = int(tiers.get(equip_id, 1)) + 1
	return {"ok": true, "equip_id": equip_id, "new_tier": tiers[equip_id], "credits_left": credits}


func get_equipment_stats(equip_id: String) -> Dictionary:
	if not EQUIPMENT_CATALOG.has(equip_id):
		return {}
	var t := clampi(int(tiers.get(equip_id, 1)), 1, 3)
	var perks: Array = (EQUIPMENT_CATALOG[equip_id] as Dictionary)["perks"] as Array
	return (perks[t - 1] as Dictionary).duplicate(true)


static func assign_squad_titles(stats_by_peer: Dictionary) -> Dictionary:
	## Assigns memorable Post-Operation Squad Titles based on match telemetry:
	## - "breaker_hero" (Sigorta Kahramanı)
	## - "forensic_lens" (Kameraman)
	## - "command_watch" (Komuta Bekçisi)
	## - "iron_nerve" (Çelik Sinir)
	var out: Dictionary = {}
	var best_breaker := -1
	var best_breaker_val := 0
	var best_photos := -1
	var best_photos_val := 0
	var best_hub := -1
	var best_hub_val := 0

	for pid_v in stats_by_peer.keys():
		var pid: int = int(pid_v)
		var st: Dictionary = stats_by_peer[pid_v] as Dictionary
		var bf: int = int(st.get("breakers_fixed", 0))
		var ph: int = int(st.get("photos_taken", 0))
		var hb: int = int(st.get("hub_time_sec", 0))
		if bf > best_breaker_val:
			best_breaker_val = bf
			best_breaker = pid
		if ph > best_photos_val:
			best_photos_val = ph
			best_photos = pid
		if hb > best_hub_val:
			best_hub_val = hb
			best_hub = pid
		out[pid] = "title.iron_nerve"

	if best_breaker != -1:
		out[best_breaker] = "title.breaker_hero"
	if best_photos != -1 and best_photos != best_breaker:
		out[best_photos] = "title.forensic_lens"
	if best_hub != -1 and best_hub != best_breaker and best_hub != best_photos:
		out[best_hub] = "title.command_watch"
	return out
