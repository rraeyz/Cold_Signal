class_name ColdCaseEngine
extends RefCounted

## Pure-Core Original Forensic Detective + Cold Signal Echo Operation Generator.
## Explicitly designed as an ORIGINAL crime-scene deduction & paranormal echo loop
## (NOT a ghost-type guessing clone):
## - Deterministic Seeded Operation (`KARASU-XXXX`)
## - 6 Real Human Crime Scenarios (insurance sabotage, 1978 cover-up, antique smuggling,
##   illegal broadcast, archive arson, forged alibi)
## - 4 Suspects with verifiable Alibis, Contradictions & Forensic Traces
## - Cursed Catalyst + Anomaly Core Room across the 16-Room Karasu Complex
## - 3-Stage Loop: Command Hub -> Multi-Wing Forensic Investigation -> Warrant Lock-In
##   + 45s Evidence Containment & Extract.

enum Stage {
	STAGE_COMMAND_HUB,
	STAGE_INVESTIGATION,
	STAGE_CONTAINMENT,
	STAGE_EXTRACTED,
}

const CRIME_SCENARIOS: Array[Dictionary] = [
	{
		"id": "insurance_sabotage",
		"title_key": "ops.crime.insurance_sabotage",
		"catalyst": "brass_candleholders",
		"trace_type": "accelerant_residue",
		"motive": "fraudulent_claim",
	},
	{
		"id": "coverup_1978",
		"title_key": "ops.crime.coverup_1978",
		"catalyst": "patient_ledger_4b",
		"trace_type": "forged_discharge_stamp",
		"motive": "silencing_witness",
	},
	{
		"id": "antique_smuggling",
		"title_key": "ops.crime.antique_smuggling",
		"catalyst": "brass_candleholders",
		"trace_type": "ks78_serial_ledger",
		"motive": "black_market_sale",
	},
	{
		"id": "illegal_broadcast",
		"title_key": "ops.crime.illegal_broadcast",
		"catalyst": "copper_resonator",
		"trace_type": "call_log_0314",
		"motive": "numbers_station_relay",
	},
	{
		"id": "archive_arson",
		"title_key": "ops.crime.archive_arson",
		"catalyst": "tape_reel_1978",
		"trace_type": "access_badge_swipe",
		"motive": "destroying_evidence",
	},
	{
		"id": "forged_alibi",
		"title_key": "ops.crime.forged_alibi",
		"catalyst": "copper_resonator",
		"trace_type": "fingerprint_match",
		"motive": "framing_tenant",
	},
]

const SUSPECT_POOL: Array[Dictionary] = [
	{
		"id": "kemal_demir",
		"name": "Kemal Demir",
		"role": "Antique Dealer",
		"claimed_alibi": "Closed shop at 22:00; claims never visited Karasu Complex after Nov 9.",
		"contradiction_clue": "clue_cx_serial_manifest",
		"forensic_trace": "ks78_serial_ledger",
	},
	{
		"id": "selin_aksoy",
		"name": "Selin Aksoy",
		"role": "Property Manager",
		"claimed_alibi": "Claims master key was locked in Hub Armory all night on Nov 14.",
		"contradiction_clue": "clue_cx_keycard_log",
		"forensic_trace": "access_badge_swipe",
	},
	{
		"id": "dr_orhan",
		"name": "Dr. Orhan Kaya",
		"role": "Former 1978 Ward Chief",
		"claimed_alibi": "Claims Ward 4 records were lost in the 1978 fire and never moved.",
		"contradiction_clue": "clue_cx_ward_chart",
		"forensic_trace": "forged_discharge_stamp",
	},
	{
		"id": "director_nermin",
		"name": "Director Nermin",
		"role": "Regional Relay Supervisor",
		"claimed_alibi": "Claims 104.7 MHz carrier was decommissioned permanently in 1979.",
		"contradiction_clue": "clue_cx_relay_log",
		"forensic_trace": "call_log_0314",
	},
]

const CORE_ROOMS: Array[String] = [
	"apt_living", "apt_study", "apt_bedroom", "apt_bath",
	"ward_records", "ward_hydro", "ward_isolation",
	"gen_turbines", "relay_vault", "relay_roof_access",
]

const BONUS_OBJECTIVES_POOL: Array[Dictionary] = [
	{"id": "obj_photo_echo", "title_key": "ops.obj.photo_echo", "reward": 120},
	{"id": "obj_match_trace", "title_key": "ops.obj.match_trace", "reward": 150},
	{"id": "obj_all_breakers", "title_key": "ops.obj.all_breakers", "reward": 100},
	{"id": "obj_decrypt_safe", "title_key": "ops.obj.decrypt_safe", "reward": 140},
	{"id": "obj_evp_capture", "title_key": "ops.obj.evp_capture", "reward": 110},
	{"id": "obj_zero_blackout", "title_key": "ops.obj.zero_blackout", "reward": 180},
]

const CONTAINMENT_DURATION_SEC := 45.0

var seed_code: String = "KARASU-0314"
var stage: int = Stage.STAGE_COMMAND_HUB
var crime_scenario: Dictionary = {}
var true_suspect_id: String = ""
var red_herring_id: String = ""
var core_room_id: String = ""
var catalyst_id: String = ""
var suspects: Array[Dictionary] = []
var bonus_objectives: Array[Dictionary] = []
var completed_objectives: Dictionary = {}
var matched_traces: Dictionary = {} # suspect_id -> Array[String]

var warrant_submitted: bool = false
var warrant_correct: bool = false
var submitted_crime_id: String = ""
var submitted_suspect_id: String = ""
var submitted_catalyst_id: String = ""

var containment_remaining: float = CONTAINMENT_DURATION_SEC
var containment_active: bool = false
var containment_complete: bool = false
var extracted: bool = false


func generate_operation(custom_seed: String = "KARASU-0314") -> Dictionary:
	seed_code = custom_seed.strip_edges().to_upper()
	if seed_code.is_empty():
		seed_code = "KARASU-0314"

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_code)

	var crime_idx := rng.randi_range(0, CRIME_SCENARIOS.size() - 1)
	crime_scenario = (CRIME_SCENARIOS[crime_idx] as Dictionary).duplicate(true)
	catalyst_id = str(crime_scenario["catalyst"])

	var s_idx := rng.randi_range(0, SUSPECT_POOL.size() - 1)
	var rh_idx := (s_idx + 1 + rng.randi_range(0, SUSPECT_POOL.size() - 2)) % SUSPECT_POOL.size()

	suspects.clear()
	for i in range(SUSPECT_POOL.size()):
		var sd: Dictionary = (SUSPECT_POOL[i] as Dictionary).duplicate(true)
		sd["is_culprit"] = (i == s_idx)
		sd["is_red_herring"] = (i == rh_idx)
		if i == s_idx:
			sd["verified_trace"] = str(crime_scenario["trace_type"])
			sd["alibi_status"] = "CONTRADICTED"
		elif i == rh_idx:
			sd["verified_trace"] = "circumstantial_note"
			sd["alibi_status"] = "SUSPICIOUS"
		else:
			sd["verified_trace"] = "none"
			sd["alibi_status"] = "CORROBORATED"
		suspects.append(sd)

	true_suspect_id = str(suspects[s_idx]["id"])
	red_herring_id = str(suspects[rh_idx]["id"])
	core_room_id = CORE_ROOMS[rng.randi_range(0, CORE_ROOMS.size() - 1)]

	# Pick 3 distinct bonus detective objectives deterministically.
	var pool_copy: Array[Dictionary] = []
	for o in BONUS_OBJECTIVES_POOL:
		pool_copy.append(o.duplicate(true))
	bonus_objectives.clear()
	for _k in range(3):
		var pick := rng.randi_range(0, pool_copy.size() - 1)
		bonus_objectives.append(pool_copy[pick])
		pool_copy.remove_at(pick)

	stage = Stage.STAGE_COMMAND_HUB
	completed_objectives.clear()
	matched_traces.clear()
	warrant_submitted = false
	warrant_correct = false
	containment_remaining = CONTAINMENT_DURATION_SEC
	containment_active = false
	containment_complete = false
	extracted = false

	return export_briefing()


func start_investigation() -> void:
	if stage == Stage.STAGE_COMMAND_HUB:
		stage = Stage.STAGE_INVESTIGATION


func record_forensic_trace(suspect_id: String, trace_id: String) -> bool:
	if not matched_traces.has(suspect_id):
		matched_traces[suspect_id] = []
	var arr: Array = matched_traces[suspect_id] as Array
	if not arr.has(trace_id):
		arr.append(trace_id)
		if suspect_id == true_suspect_id and trace_id == str(crime_scenario.get("trace_type", "")):
			complete_bonus_objective("obj_match_trace")
		return true
	return false


func complete_bonus_objective(obj_id: String) -> bool:
	for o in bonus_objectives:
		if str(o["id"]) == obj_id:
			completed_objectives[obj_id] = true
			return true
	return false


func lock_in_warrant(crime_id: String, suspect_id: String, chosen_catalyst: String) -> Dictionary:
	warrant_submitted = true
	submitted_crime_id = crime_id
	submitted_suspect_id = suspect_id
	submitted_catalyst_id = chosen_catalyst

	var crime_ok := crime_id == str(crime_scenario.get("id", ""))
	var suspect_ok := suspect_id == true_suspect_id
	var catalyst_ok := chosen_catalyst == catalyst_id
	warrant_correct = crime_ok and suspect_ok and catalyst_ok

	if not warrant_correct:
		return {
			"accepted": false,
			"crime_ok": crime_ok,
			"suspect_ok": suspect_ok,
			"catalyst_ok": catalyst_ok,
		}

	# Correct Warrant -> Enter Stage 3: 45-second Evidence Containment & Extract!
	stage = Stage.STAGE_CONTAINMENT
	containment_active = true
	containment_remaining = CONTAINMENT_DURATION_SEC
	containment_complete = false
	return {
		"accepted": true,
		"stage": stage,
		"containment_seconds": CONTAINMENT_DURATION_SEC,
	}


func step_containment(delta: float) -> Dictionary:
	if not containment_active or containment_complete:
		return {"active": containment_active, "remaining": containment_remaining, "complete": containment_complete}
	containment_remaining = maxf(0.0, containment_remaining - maxf(0.0, delta))
	if containment_remaining <= 0.0:
		containment_active = false
		containment_complete = true
	return {"active": containment_active, "remaining": containment_remaining, "complete": containment_complete}


func extract_squad(difficulty_mult: float = 1.0) -> Dictionary:
	if not containment_complete:
		return {"ok": false, "error": "containment_incomplete"}
	extracted = true
	stage = Stage.STAGE_EXTRACTED

	var base_credits := 450
	var bonus_credits := 0
	for o in bonus_objectives:
		if bool(completed_objectives.get(str(o["id"]), false)):
			bonus_credits += int(o.get("reward", 100))

	var total_credits := int(round((base_credits + bonus_credits) * maxf(0.5, difficulty_mult)))
	var rank := "S" if completed_objectives.size() >= 2 else ("A" if completed_objectives.size() == 1 else "B")
	return {
		"ok": true,
		"seed": seed_code,
		"rank": rank,
		"credits_earned": total_credits,
		"xp_earned": 250 + completed_objectives.size() * 75,
		"objectives_completed": completed_objectives.size(),
		"objectives_total": bonus_objectives.size(),
	}


func export_briefing() -> Dictionary:
	return {
		"seed": seed_code,
		"stage": stage,
		"crime_id": str(crime_scenario.get("id", "")),
		"crime_title_key": str(crime_scenario.get("title_key", "")),
		"true_suspect_id": true_suspect_id,
		"catalyst_id": catalyst_id,
		"core_room_id": core_room_id,
		"suspects": suspects.duplicate(true),
		"bonus_objectives": bonus_objectives.duplicate(true),
	}
