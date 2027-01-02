class_name CaseState
extends RefCounted

## Single source of truth for Cold Signal case state.
## Every state transition passes through `apply_action(action: Dictionary) -> Dictionary`
## to support deterministic save/load and future co-op action replication.
## Zero Node3D dependencies; 100% headless-testable.

const SERIALIZATION_VERSION := 2

var case_data: CaseData = null
var tension_director: TensionDirector = null

var field_work := false
var story := {}
var case_id: String = ""
var observations := {}
var testimony := {}
var timeline_ids: Array = []
var timeline_verified := false
const WARD_EVENTS := ["fire","shipment"]
const WARD_YEARS := ["1978","1984"]
var ward_dates := {}
const SLIP := "clue_k3_payphone_slip"
var relay_test := RelayTest.new()
const ORDER := "clue_k3_dispatch_order"
const TOWER_MANIFEST := "clue_k3_safe_manifest"
const TOWER_PAIRS := {
	ORDER: {"source":"clue_k3_generator_log", "answer":"line_a", "fact":"relay.circuit"},
	TOWER_MANIFEST: {"source":"clue_k3_copper_coil", "answer":"ks02", "fact":"relay.parts"}
}
var tower_matches: Dictionary = {}
var order_dated := false
var traced_call := false
var rescue := "unresolved"
var dispatch_request_id := ""
var duty_key := false
# Local hint only. A save retains the actual key and door, never a timed prompt.
var searching_duty_key := false
var ward_gap_verified := false
var attendant_cleared := false
var fire_origin_route := ""
var shipment_proof := ""
var carbon := CarbonSheet.new()
const ASH_VIEWS := ["east","west","sole"]
var ash_views := {}
var ash_verified := false
const SHIPPING_RECORDS := ["clue_k2_evac_order","clue_k2_inventory_ledger","clue_k2_salvage_manifest"]
const SHIPPING_PROOFS := ["k2_signature","k2_carbon"]
var stamp_seen := false
var reading_document := "" # UI session only. Reopen after loading a save.
var discovered_clues: Dictionary = {}   # clue_id -> {discovered_at: float, badges: Array[String], photos: Array[String]}
var photo_session := ""
var photos: Array = []                  # [{id, path, clue_id, timestamp, has_silhouette, caption_key}]
var inspected_photos: Dictionary = {}   # photo_id -> true (explicitly zoomed/inspected in gallery)
const RELAY_CLEARANCE := .9
const RELAY_CODE := "1709"
var mechanisms: Dictionary = {} # stable id -> kind, progress, target, revision, quiet
var power_on: bool = false
var radio_test := RadioExperiment.new()
var board_cards: Dictionary = {}        # card_id -> {x: float, y: float, pinned: bool}
const RELATIONS := ["", "signal", "mark", "statement"]
var board_links: Array = []             # [{from: String, to: String}]
var board_notes: Array = []             # [{id: String, text: String}]
var resolved_insights: Array = []       # [i18n_key] recorded once on first objective resolution
var report_answers: Dictionary = {}     # question_id -> {option: String, evidence: Array[String]}
var report_submitted: bool = false
var report_result: Dictionary = {}

var tension: float = 10.0
var tension_phase: String = TensionDirector.PHASE_BUILD_UP
var surge_active: bool = false
var surge_timer: float = 0.0
var surge_still_dark_time: float = 0.0
var surge_lit_run_time: float = 0.0
var peak_fade_timer: float = 0.0
var relax_timer: float = 0.0
var event_cooldown: float = 8.0
var surge_count: int = 0
var surges_survived: int = 0
var blackout_count: int = 0
var elapsed_seconds: float = 0.0

const COMPLEX_ENTRY := [-11.0,0.0,9.0]
const RELAY_ENTRY := [-0.25, 0.02, 2.29]
var player_pos: Array = [0.0, 0.0, 1.4]
var player_pitch := 0.0
var player_crouched := false
var player_yaw: float = 0.0
var action_seq: int = 0


func _init(p_case_data: CaseData = null, seed_value: int = 3141978) -> void:
	case_data = p_case_data
	if case_data != null:
		case_id = case_data.case_id
		if case_id == "case_00_tutorial":
			# Face the field manual within inspection range on a fresh deployment.
			player_pos = [-0.55, 0.0, 1.30]
			player_yaw = deg_to_rad(47.0)
			player_pitch = deg_to_rad(-32.0)
		elif case_id == "case_03_relay":
			player_pos = RELAY_ENTRY.duplicate()
		elif case_id == "case_complex_karasu":
			player_pos = COMPLEX_ENTRY.duplicate()
		tension_director = TensionDirector.new(case_data.tension_config, seed_value)
	else:
		tension_director = TensionDirector.new({}, seed_value)


func apply_action(action: Dictionary) -> Dictionary:
	var action_type := str(action.get("type", ""))
	if action_type.is_empty():
		return {"ok": false, "error": "missing_action_type"}

	action_seq += 1
	var result := _apply(action_type, action)
	# Rejected commands are never replicated. Leave no gap in the packet stream.
	if not result.get("ok", false):
		action_seq -= 1
	return result


func _apply(action_type: String, action: Dictionary) -> Dictionary:
	match action_type:
		"take_duty_key":
			var tray: Dictionary = mechanisms.get("drawer_duty",{})
			if case_id!="case_complex_karasu" or duty_key or tray.get("kind")!="drawer" or tray.progress<.75:
				return {"ok":false,"error":"key_unavailable"}
			duty_key = true
			return {"ok":true,"type":action_type,"seq":action_seq}
		"pull_parcel":
			if case_data == null or case_data.rules_version != 2 or mechanisms.has(EvidenceRules.BRASS):
				return {"ok":false,"error":"unavailable_parcel"}
			request_motion(EvidenceRules.BRASS,"parcel",1.)
			return {"ok":true,"type":"pull_parcel","seq":action_seq}
		"measure_brass", "scan_uv", "trace_salt":
			return _observe(action)
		"inspect_stamp":
			if case_data != null and case_data.rules_version == 2:
				return _observe({"type":"inspect_stamp","clue_id":EvidenceRules.BRASS})
			if not is_clue_discovered("clue_cursed_candle"):
				return {"ok":false, "error":"missing_object"}
			stamp_seen = true
			return {"ok":true, "type":"inspect_stamp", "seq":action_seq}
		"order_timeline":
			var ids: Variant = action.get("ids")
			if not _valid_sequence(ids, discovered_clues):
				return {"ok":false, "error":"invalid_timeline"}
			timeline_ids = ids.duplicate()
			timeline_verified = action.get("verify", false) == true and _chronological(ids)
			return {"ok":true, "type":"order_timeline", "verified":timeline_verified, "seq":action_seq}
		"present_evidence":
			return _challenge(action)
		"close_document":
			reading_document = ""
			return {"ok":true, "type":"close_document", "seq":action_seq}
		"observe_source", "finish_tuning", "inspect_hotspot":
			return _observe(action)
		"discover_clue":
			var cid := str(action.get("clue_id", ""))
			if case_data != null and case_data.get_clue(cid).has("verify") and not discovered_clues.has(cid):
				return {"ok":false, "error":"verification_required"}
			return _act_discover_clue(action)
		"record_photo":
			return _act_record_photo(action)
		"inspect_photo":
			var pid := str(action.get("photo_id", ""))
			if pid.is_empty():
				return {"ok": false, "error": "missing_photo_id"}
			var found_photo := false
			for p in photos:
				if p is Dictionary and str((p as Dictionary).get("id", "")) == pid:
					found_photo = true
					break
			if not found_photo:
				return {"ok": false, "error": "unknown_photo_id"}
			inspected_photos[pid] = true
			return {"ok": true, "type": "inspect_photo", "photo_id": pid, "seq": action_seq}
		"match_archive_echo":
			if case_id != "case_01_4b" or not is_clue_discovered("clue_radio_tape") or not is_clue_discovered("clue_notebook"):
				return {"ok": false, "error": "missing_echo_sources"}
			if action.get("source","") != "bed":
				return {"ok":false,"error":"inconsistent_source"}
			observations["archive_echo_matched"] = true
			return {"ok": true, "type": "match_archive_echo", "seq": action_seq}
		"date_warning":
			if not can_date_warning() or action.get("time")!="03:13":
				return {"ok":false,"error":"unverified_warning"}
			attendant_cleared = true
			return {"ok":true,"type":"date_warning","seq":action_seq}
		"trace_ash":
			var view: Variant = action.get("view")
			if case_id != "case_02_karasu" or not view in ASH_VIEWS or ash_views.has(view):
				return {"ok":false,"error":"invalid_ash_trace"}
			ash_views[view] = true
			return {"ok":true,"type":"trace_ash","seq":action_seq}
		"match_ash":
			if case_id != "case_02_karasu" or ash_verified or not ash_views.has_all(ASH_VIEWS) or not is_clue_discovered("clue_k2_quarantine_line") or action.get("toward")!="intake":
				return {"ok":false,"error":"unproven_direction"}
			ash_verified = true
			tension_director.mark(self,"ash_direction",0.,true,true)
			return {"ok":true,"type":"match_ash","seq":action_seq}
		"align_carbon":
			if case_id != "case_02_karasu" or not is_clue_discovered("clue_k2_inventory_ledger") or not carbon.change(str(action.get("command",""))):
				return {"ok":false,"error":"invalid_carbon"}
			return {"ok":true,"type":"align_carbon","verified":carbon.verified,"seq":action_seq}
		"match_shipment":
			var proof: Variant = action.get("source")
			if not can_match_shipment() or not proof in SHIPPING_PROOFS:
				return {"ok":false,"error":"invalid_shipment"}
			shipment_proof = proof
			return {"ok":true,"type":"match_shipment","source":proof,"seq":action_seq}
		"locate_fire":
			var route := fire_route(discovered_clues)
			if case_id != "case_02_karasu" or not fire_origin_route.is_empty() or route.is_empty() or action.get("room") != "hydrotherapy":
				return {"ok":false,"error":"unproven_origin"}
			fire_origin_route = route
			return {"ok":true,"type":"locate_fire","route":route,"seq":action_seq}
		"relay_test":
			if case_id!="case_03_relay" or not discovered_clues.has_all([RelayTest.TAPE,RelayTest.REEL]) or not relay_test.apply(action):
				return {"ok":false,"error":"relay_mismatch"}
			if relay_test.verified:
				tension_director.mark(self,"live_return",0.,true,true)
			return {"ok":true,"type":"relay_test","seq":action_seq}
		"match_tower":
			var sheet := str(action.get("sheet",""))
			if case_id != "case_03_relay" or not TOWER_PAIRS.has(sheet):
				return {"ok":false,"error":"unknown_sheet"}
			var pair: Dictionary = TOWER_PAIRS[sheet]
			if not discovered_clues.has_all([sheet,pair.source]):
				return {"ok":false,"error":"missing_source"}
			if action.get("row") != pair.answer:
				return {"ok":false,"error":"wrong_row"}
			tower_matches[sheet] = pair.answer
			return {"ok":true,"type":action_type,"seq":action_seq}
		"date_order":
			if case_id!="case_03_relay" or not discovered_clues.has_all(["clue_k3_safe_manifest","clue_k3_burned_badge"]) or action.get("date")!="09.11.2026":
				return {"ok":false,"error":"unproven_date"}
			order_dated = true
			return {"ok":true,"type":action_type,"seq":action_seq}
		"trace_call":
			if case_id != "case_03_relay" or not is_clue_discovered(SLIP) or action.get("origin") != "B-17":
				return {"ok":false,"error":"wrong_terminal"}
			traced_call = true
			return {"ok":true,"type":action_type,"seq":action_seq}
		"dispatch_team":
			if case_id != "case_03_relay" or not traced_call or action.get("entrance") != "adjacent":
				return {"ok":false,"error":"wrong_address"}
			if rescue=="unresolved":
				dispatch_request_id = "B17-"+str(action_seq)
				rescue = "team_sent"
			return {"ok":true,"type":action_type,"request_id":dispatch_request_id,"seq":action_seq}
		"operator_reply":
			if case_id != "case_03_relay" or rescue=="unresolved" or action.get("request_id") != dispatch_request_id:
				return {"ok":false,"error":"unknown_team"}
			rescue = "confirmed"
			return {"ok":true,"type":action_type,"seq":action_seq}
		"date_ward_event":
			var event: Variant = action.get("event")
			var year: Variant = action.get("year")
			if case_id != "case_02_karasu" or report_submitted or not event in WARD_EVENTS or not year in WARD_YEARS:
				return {"ok":false,"error":"invalid_ward_date"}
			ward_dates[event] = year
			return {"ok":true,"type":"date_ward_event","seq":action_seq}
		"verify_ward_gap":
			var answer: Variant = action.get("minutes")
			if not can_time_seal() or not answer is int or answer != (4*60+10)-(3*60+14):
				return {"ok":false,"error":"unverified_interval"}
			ward_gap_verified = true
			return {"ok":true,"type":"verify_ward_gap","seq":action_seq}
		"compare_call":
			if not can_compare_call() or action.get("source") != "hs_0314":
				return {"ok":false,"error":"no_clock_match"}
			observations.call_match = true
			return _act_discover_clue({"clue_id":"clue_stopped_clocks"})
		"set_door_open":
			return _act_set_door_open(action)
		"unlock_relay":
			if case_id != "case_03_relay" or action.get("code") != RELAY_CODE:
				return {"ok":false, "error":"invalid_code"}
			request_motion("drawer_relay", "drawer", 1.0)
			return {"ok":true, "type":"unlock_relay", "drawer_id":"drawer_relay", "open":true, "seq":action_seq}
		"set_drawer_open":
			return _act_set_drawer_open(action)
		"set_radio_plug":
			var plug: Variant = action.get("connected")
			if case_id != "case_01_4b" or not plug is bool:
				return {"ok":false, "error":"invalid_plug"}
			var moved := radio_test.set_connected(plug, is_clue_discovered("clue_radio_tape"))
			if moved and not plug:
				tension_director.mark(self,"unplug",15.,false,true)
			return {"ok":true, "type":"set_radio_plug", "changed":moved, "connected":plug, "seq":action_seq}
		"set_power_on":
			return _act_set_power_on(action)
		"pin_card":
			return _act_pin_card(action)
		"toggle_link":
			return _act_toggle_link(action)
		"set_link_note":
			return _act_set_link_note(action)
		"clear_links":
			board_links.clear()
			return {"ok": true, "type": "clear_links", "seq": action_seq}
		"restore_links":
			var incoming: Variant = action.get("links", [])
			if not incoming is Array or (incoming as Array).is_empty():
				return {"ok": false, "error": "empty_restore_links"}
			var restored_links: Array = []
			for raw_l in (incoming as Array):
				if not raw_l is Dictionary:
					continue
				var a := str(raw_l.get("from", ""))
				var b := str(raw_l.get("to", ""))
				if a.is_empty() or b.is_empty() or a == b:
					continue
				if not (board_cards.has(a) or discovered_clues.has(a)):
					continue
				if not (board_cards.has(b) or discovered_clues.has(b)):
					continue
				var first := a if a < b else b
				var second := b if a < b else a
				var rel := str(raw_l.get("relation", ""))
				if rel not in RELATIONS:
					rel = ""
				var note := str(raw_l.get("note", "")).left(240)
				var dup := false
				for ex in restored_links:
					if ex["from"] == first and ex["to"] == second:
						dup = true
						break
				if not dup:
					restored_links.append({"from": first, "to": second, "relation": rel, "note": note})
			if restored_links.is_empty():
				return {"ok": false, "error": "no_valid_links"}
			board_links = restored_links
			return {"ok": true, "type": "restore_links", "count": board_links.size(), "seq": action_seq}
		"add_note":
			return _act_add_note(action)
		"delete_note":
			return _act_delete_note(action)
		"auto_arrange_board":
			return _act_auto_arrange_board()
		"set_answer":
			return _act_set_answer(action)
		"submit_report":
			return _act_submit_report()
		"step_tension":
			return _act_step_tension(action)
		"record_surge":
			if not surge_active or tension_director.recording:
				return {"ok":false,"error":"no_signal"}
			tension_director.recording = true
			return {"ok":true,"type":action_type,"seq":action_seq}
		"trigger_surge":
			return _act_trigger_surge(action)
		"resolve_surge":
			return _act_resolve_surge(action)
		"set_player_pose":
			return _act_set_player_pose(action)
		_:
			return {"ok": false, "error": "unknown_action_type:%s" % action_type}


func _valid_sequence(ids: Variant, inventory: Dictionary) -> bool:
	if not ids is Array or ids.is_empty() or case_data == null or ids.size() != case_data.chronology.size():
		return false
	for event in case_data.chronology:
		if not inventory.has(event.clue_id) or not ids.has(event.id):
			return false
	return true


func _chronological(ids: Array) -> bool:
	for i in ids.size():
		if ids[i] != case_data.chronology[i].id:
			return false
	return true


func interview_requirement(line: String) -> String:
	if line == "n_public" and not tower_matches.has(ORDER):
		return "relay.circuit.need"
	if line == "n_return":
		if not discovered_clues.has_all([ORDER,TOWER_MANIFEST,"clue_k3_burned_badge"]):
			return "interrog.n.need"
		if not order_dated:
			return "interrog.n.date"
	return ""


func confirmed_statement(line: String) -> bool:
	return case_data != null and case_data.statements.get(line,{}).get("routes",[]).has(testimony.get(line,[]))


func _challenge(action: Dictionary) -> Dictionary:
	var line := str(action.get("statement", ""))
	var cid := str(action.get("clue_id", ""))
	if case_data == null or not case_data.statements.has(line) or not is_clue_discovered(cid):
		return {"ok":false, "error":"interrog.unknown", "exposed":false}
	var stmt: Dictionary = case_data.statements[line]
	var result := {"ok":true, "type":"present_evidence", "exposed":false, "seq":action_seq,
		"message":"interrog.no_contradiction", "clue_id":cid, "statement":line}
	var requirement := interview_requirement(line)
	if not requirement.is_empty():
		result.message = requirement
		return result
	var record: Array = testimony.get(line, [])
	var routes: Array = stmt.get("routes", [])
	if routes.has(record):
		result.message = "interrog.once"
		result.reply = stmt.reply
		return result
	if cid == "clue_cursed_candle" and not stamp_seen:
		result.message = "interrog.stamp"
		return result
	var candidate := false
	for route in routes:
		if not route.has(cid):
			continue
		candidate = true
		if route.size() == 2 and (record.is_empty() or record[0] == cid or not route.has(record[0])):
			continue
		testimony[line] = route.duplicate()
		result.exposed = stmt.outcome == "contradiction"
		if result.exposed:
			tension_director.mark(self,line,10.)
		result.message = "interrog.contradiction_hit" if result.exposed else stmt.get("confirmed_key","interrog.corroborated")
		result.reply = stmt.reply
		return result
	if candidate:
		testimony[line] = [cid]
		if line == "k_s2" and cid == "clue_cursed_candle":
			result.message = "interrog.kemal.pedestal_alone"
		else:
			result.message = "interrog.partial"
	elif cid == "clue_eviction_note" and line in ["k_s2","k_s3"]:
		result.message = "interrog.date"
	return result


const ORIGIN_ROUTES := {
	"report":["clue_k2_fire_report","clue_k2_obs_mirror","clue_k2_ritual_altar"],
	"recording":["clue_k2_doctor_notes","clue_k2_ward_broadcast"],
}


static func fire_route(inventory: Dictionary, requested := "") -> String:
	for name in ORIGIN_ROUTES:
		if not requested.is_empty() and name != requested:
			continue
		if inventory.has_all(ORIGIN_ROUTES[name]):
			return name
	return ""


static func has_shift_evidence(inventory: Dictionary, chart: bool) -> bool:
	return inventory.has_all(["clue_k2_evac_order","clue_k2_melted_clock"]) and (chart or inventory.has("clue_k2_ward_broadcast"))


func can_date_warning() -> bool:
	return case_id=="case_02_karasu" and not attendant_cleared and not report_submitted and has_shift_evidence(discovered_clues,carbon.verified)


func can_match_shipment() -> bool:
	return case_id == "case_02_karasu" and shipment_proof.is_empty() and discovered_clues.has_all(SHIPPING_RECORDS)


func can_time_seal() -> bool:
	return case_id == "case_02_karasu" and not ward_gap_verified \
		and is_clue_discovered("clue_k2_evac_order") and is_clue_discovered("clue_k2_melted_clock")


func can_compare_call() -> bool:
	return case_id == "case_01_4b" and is_clue_discovered("clue_police_file") \
		and observations.has("hs_0314") and not is_clue_discovered("clue_stopped_clocks") \
		and (observations.has("living_dial") or observations.has("bedside_dial"))


func _observe(action: Dictionary) -> Dictionary:
	var key := EvidenceRules.source_for(action)
	var cid := str(action.get("clue_id", ""))
	if case_data == null or case_data.rules_version != 2 or EvidenceRules.SOURCES.get(key) != cid:
		return {"ok":false, "error":"invalid_observation"}
	var rule: Dictionary = case_data.get_clue(cid).get("verify", {})
	if not EvidenceRules.valid_rule(cid, rule) or (action.type == "finish_tuning" and not observations.has("radio_carrier")):
		return {"ok":false, "error":"missing_source"}
	if EvidenceRules.DOCUMENTS.has(cid):
		if action.type == "observe_source":
			if cid == "clue_receipt" and not is_drawer_open("drawer_commode") and not discovered_clues.has(cid):
				return {"ok":false, "error":"drawer_closed"}
			reading_document = cid
		elif reading_document != cid or not observations.has(EvidenceRules.DOCUMENTS[cid]):
			return {"ok":false, "error":"document_closed"}
	if key == "brass_stamp":
		if not observations.has("brass_seen") and not discovered_clues.has(cid):
			return {"ok":false,"error":"missing_object"}
		stamp_seen = true
		observations.brass_seen = true
	var fresh := not observations.has(key)
	observations[key] = true
	if cid in [EvidenceRules.MIRROR, EvidenceRules.SALT] and fresh and EvidenceRules.verified(cid, rule, observations):
		return _act_discover_clue({"clue_id":cid,"badge":"uv" if action.type == "scan_uv" else ""})
	if cid == EvidenceRules.BRASS and fresh:
		if not discovered_clues.has(cid) and EvidenceRules.verified(cid, rule, observations):
			return _confirm_brass()
		if discovered_clues.has(cid) and key in ["brass_emf","brass_uv"]:
			return _act_discover_clue({"clue_id":cid,"badge":key.trim_prefix("brass_")})
	elif fresh and not discovered_clues.has(cid) and EvidenceRules.verified(cid, rule, observations):
		return _act_discover_clue({"clue_id":cid})
	return {"ok":true, "type":"observe_source", "source":key, "clue_id":cid, "fresh":fresh, "seq":action_seq}


func _confirm_brass() -> Dictionary:
	var result := {}
	for method in ["emf","uv","photo"]:
		if not observations.has("brass_"+method):
			continue
		var discovery := _act_discover_clue({"clue_id":EvidenceRules.BRASS,"badge":method})
		if result.is_empty():
			result = discovery
	for photo in photos:
		if photo.get("source_id","") == EvidenceRules.BRASS:
			photo.clue_id = EvidenceRules.BRASS
			photo.caption_key = "clue.cursed_candle.title"
			discovered_clues[EvidenceRules.BRASS].photos.append(photo.id)
	return result


func _act_discover_clue(action: Dictionary) -> Dictionary:
	var cid := str(action.get("clue_id", ""))
	if cid.is_empty():
		return {"ok": false, "error": "missing_clue_id"}
	if case_data != null and not case_data.has_clue(cid):
		return {"ok": false, "error": "unknown_clue_id:%s" % cid}

	if cid == "clue_k3_safe_manifest" and not discovered_clues.has(cid):
		if float(mechanisms.get("drawer_relay", {}).get("progress",0.0)) < RELAY_CLEARANCE:
			return {"ok":false, "error":"hatch_closed"}
	var is_new := not discovered_clues.has(cid)
	if is_new:
		if cid in [RelayTest.REEL,RelayTest.TAPE] and case_id=="case_03_relay" and (is_clue_discovered(RelayTest.REEL) or is_clue_discovered(RelayTest.TAPE)):
			relay_test.fixed = RelayTest.PATTERNS[action_seq%RelayTest.PATTERNS.size()]
		discovered_clues[cid] = {
			"discovered_at": elapsed_seconds,
			"badges": [],
			"photos": [],
		}
		if not board_cards.has(cid):
			board_cards[cid] = _free_board_cell()
	var badge := str(action.get("badge", ""))
	var badge_added := false
	if not badge.is_empty():
		var allowed := true
		if case_data != null:
			var clue_def := case_data.get_clue(cid)
			var valid_badges: Array = clue_def.get("bonus_badges", []) as Array
			allowed = valid_badges.has(badge)
		if allowed:
			var entry: Dictionary = discovered_clues[cid]
			var badges: Array = entry["badges"] as Array
			if not badges.has(badge):
				badges.append(badge)
				badge_added = true
				tension_director.mark(self,cid,8.,true)

	return {
		"ok": true,
		"type": "discover_clue",
		"clue_id": cid,
		"newly_discovered": is_new,
		"badge": badge,
		"badge_added": badge_added,
		"seq": action_seq,
	}


static func _validated_session(value: Variant) -> String:
	var token := str(value)
	if token.length() != 24 or token.begins_with("-") or token.begins_with("+"):
		return ""
	return token if token.is_valid_hex_number(false) else ""


func _act_record_photo(action: Dictionary) -> Dictionary:
	if photo_session.is_empty():
		photo_session = _validated_session(action.get("photo_session", ""))
	var photo_id := str(action.get("photo_id", "photo_%03d" % (photos.size() + 1)))
	var path := str(action.get("path", ""))
	var cid := str(action.get("clue_id", ""))
	var has_sil := bool(action.get("has_silhouette", false))
	var caption_key := str(action.get("caption_key", ""))

	var photo_record := {
		"id": photo_id,
		"label": "%03d" % (photos.size() + 1),
		"path": path,
		"clue_id": cid,
		"timestamp": action.get("timestamp", elapsed_seconds),
		"framing_quality": action.get("framing_quality", ""),
		"fov": action.get("fov", 0.0),
		"pose": action.get("pose", ""),
		"layers": action.get("layers", 0),
		"has_silhouette": has_sil,
		"caption_key": caption_key,
	}
	photos.append(photo_record)

	var card_id := "photo:%s" % photo_id
	board_cards[card_id] = _free_board_cell()

	var clue_result: Dictionary = {}
	if cid == EvidenceRules.MIRROR and case_data != null and case_data.rules_version == 2:
		if photo_record.framing_quality == "CLEAR" and has_sil:
			observations.mirror_photo = true
			if not discovered_clues.has(cid) and EvidenceRules.verified(cid,case_data.get_clue(cid).verify,observations):
				clue_result = _act_discover_clue({"clue_id":cid,"badge":"photo"})
				discovered_clues[cid].photos.append(photo_id)
		else:
			photo_record.clue_id = ""
			photo_record.caption_key = ""
			cid = ""
	if cid == EvidenceRules.BRASS and case_data != null and case_data.rules_version == 2:
		if photo_record.framing_quality != "CLEAR":
			photo_record.clue_id = ""
			photo_record.caption_key = ""
			cid = ""
		else:
			photo_record["source_id"] = cid
			observations.brass_photo = true
			if not discovered_clues.has(cid) and EvidenceRules.verified(cid,case_data.get_clue(cid).verify,observations):
				clue_result = _confirm_brass()
	if case_data != null and case_data.get_clue(cid).has("verify") and not discovered_clues.has(cid):
		# A photo of an unverified source belongs in the archive, not in the report.
		photo_record.caption_key = ""
		photo_record.clue_id = ""
	elif clue_result.is_empty() and not cid.is_empty() and (case_data == null or case_data.has_clue(cid)):
		clue_result = _act_discover_clue({"clue_id": cid, "badge": "photo"})
		var entry: Dictionary = discovered_clues[cid]
		var cl_photos: Array = entry["photos"] as Array
		if not cl_photos.has(photo_id):
			cl_photos.append(photo_id)

	return {
		"ok": true,
		"type": "record_photo",
		"photo": photo_record,
		"clue_result": clue_result,
		"seq": action_seq,
	}


func _act_set_door_open(action: Dictionary) -> Dictionary:
	var did := str(action.get("door_id", ""))
	if did.is_empty():
		return {"ok": false, "error": "missing_door_id"}
	var is_open := bool(action.get("open", false))
	if did=="door_isolation" and not mechanisms.has(did):
		if case_id!="case_complex_karasu" or not is_open or not (duty_key or action.get("inside",false)):
			return {"ok":false,"error":"locked"}
	request_motion(did, "door", 1.0 if is_open else 0.0)
	return {"ok": true, "type": "set_door_open", "door_id": did, "open": is_open, "seq": action_seq}


func relay_unlocked() -> bool:
	# Motion records persist when reclosed, including legacy saves with an open drawer.
	return case_id == "case_03_relay" and (mechanisms.has("drawer_relay") or is_clue_discovered("clue_k3_safe_manifest"))


func _act_set_drawer_open(action: Dictionary) -> Dictionary:
	var did := str(action.get("drawer_id", ""))
	if did == "drawer_relay" and not relay_unlocked():
		return {"ok":false, "error":"locked"}
	if did.is_empty():
		return {"ok": false, "error": "missing_drawer_id"}
	var is_open := bool(action.get("open", false))
	request_motion(did, "drawer", 1.0 if is_open else 0.0)
	return {"ok": true, "type": "set_drawer_open", "drawer_id": did, "open": is_open, "seq": action_seq}


func _act_set_power_on(action: Dictionary) -> Dictionary:
	var on := bool(action.get("on", false))
	# Breaker cannot stay on while Surge is actively peaking.
	if on and surge_active:
		return {"ok": false, "error": "power_locked_during_surge", "power_on": false, "seq": action_seq}
	if surge_active:
		tension_director.restore_power = false
	power_on = on
	return {"ok": true, "type": "set_power_on", "power_on": power_on, "seq": action_seq}


func _act_pin_card(action: Dictionary) -> Dictionary:
	var card_id := str(action.get("card_id", ""))
	if card_id.is_empty():
		return {"ok": false, "error": "missing_card_id"}
	var x := float(action.get("x", 0.0))
	var y := float(action.get("y", 0.0))
	var pinned := bool(action.get("pinned", true))
	board_cards[card_id] = {"x": x, "y": y, "pinned": pinned}
	return {"ok": true, "type": "pin_card", "card_id": card_id, "x": x, "y": y, "pinned": pinned, "seq": action_seq}


func _act_toggle_link(action: Dictionary) -> Dictionary:
	var a := str(action.get("from", ""))
	var b := str(action.get("to", ""))
	if a.is_empty() or b.is_empty() or a == b:
		return {"ok": false, "error": "invalid_link_endpoints"}
	var relation := str(action.get("relation", ""))
	if relation not in RELATIONS:
		return {"ok":false,"error":"unknown_relation"}
	var note := str(action.get("note", "")).strip_edges().left(240)
	# Canonical undirected ordering.
	var first := a if a < b else b
	var second := b if a < b else a
	for i in range(board_links.size()):
		var link: Dictionary = board_links[i]
		if str(link.get("from", "")) == first and str(link.get("to", "")) == second:
			if relation != "" and relation != link.get("relation", ""):
				link.relation = relation
				link.note = note
				return {"ok":true,"type":"toggle_link","added":true,"from":first,"to":second,"seq":action_seq}
			board_links.remove_at(i)
			return {"ok": true, "type": "toggle_link", "added": false, "from": first, "to": second, "seq": action_seq}
	board_links.append({"from":first,"to":second,"relation":relation,"note":note})
	return {"ok": true, "type": "toggle_link", "added": true, "from": first, "to": second, "seq": action_seq}


func _act_set_link_note(action: Dictionary) -> Dictionary:
	var a := str(action.get("from", ""))
	var b := str(action.get("to", ""))
	if a.is_empty() or b.is_empty() or a == b:
		return {"ok": false, "error": "invalid_link_endpoints"}
	var first := a if a < b else b
	var second := b if a < b else a
	var note := str(action.get("note", "")).strip_edges().left(240)
	for link_v in board_links:
		var link: Dictionary = link_v as Dictionary
		if str(link.get("from", "")) == first and str(link.get("to", "")) == second:
			link["note"] = note
			return {"ok": true, "type": "set_link_note", "from": first, "to": second, "note": note, "seq": action_seq}
	return {"ok": false, "error": "link_not_found"}


func valid_pair(pair: Variant) -> bool:
	if not pair is Array or pair.size()!=2 or pair[0]==pair[1]:
		return false
	for id in pair:
		if not id is String or not is_clue_discovered(id) or case_data.get_clue(id).is_empty():
			return false
	return true


func _act_add_note(action: Dictionary) -> Dictionary:
	var note_text := str(action.get("text", "")).strip_edges()
	if note_text.is_empty():
		return {"ok": false, "error": "empty_note_text"}
	var nid := str(action.get("note_id", "note_%03d" % action_seq))
	var card_id := "note:%s" % nid
	if nid.is_empty() or board_cards.has(card_id):
		return {"ok": false, "error": "invalid_note_id"}
	var note := {"id": nid, "text": note_text}
	if action.has("sources"):
		if not valid_pair(action.sources):
			return {"ok":false,"error":"invalid_sources"}
		note.sources = action.sources.duplicate()
	board_notes.append(note)
	var cell := _free_board_cell()
	cell.x = float(action.get("x", cell.x))
	cell.y = float(action.get("y", cell.y))
	board_cards[card_id] = cell
	return {"ok": true, "type": "add_note", "note_id": nid, "card_id": card_id, "text": note_text, "seq": action_seq}


func _act_delete_note(action: Dictionary) -> Dictionary:
	var nid := str(action.get("note_id", ""))
	if nid.is_empty():
		return {"ok": false, "error": "missing_note_id"}
	var removed := false
	for i in range(board_notes.size() - 1, -1, -1):
		if str(board_notes[i].get("id", "")) == nid:
			board_notes.remove_at(i)
			removed = true
	var card_id := "note:%s" % nid
	board_cards.erase(card_id)
	for i in range(board_links.size() - 1, -1, -1):
		var l: Dictionary = board_links[i]
		if str(l.get("from", "")) == card_id or str(l.get("to", "")) == card_id:
			board_links.remove_at(i)
	return {"ok": removed, "type": "delete_note", "note_id": nid, "seq": action_seq}


# One grid for evidence, photos and notes. Manual pins keep their world coordinates.
const CARD_SLOT := Vector2(226, 180)

func _board_cell(index: int) -> Dictionary:
	return {"x": 20 + (index % 4) * CARD_SLOT.x, "y": 20 + floori(index / 4.0) * CARD_SLOT.y, "pinned": true}


func _free_board_cell() -> Dictionary:
	var index := 0
	while true:
		var cell := _board_cell(index)
		var available := true
		for other in board_cards.values():
			if absf(cell.x - other.get("x", 0)) < CARD_SLOT.x and absf(cell.y - other.get("y", 0)) < CARD_SLOT.y:
				available = false
				break
		if available:
			return cell
		index += 1
	return {}


func _act_auto_arrange_board() -> Dictionary:
	var ids := discovered_clues.keys()
	ids.sort()
	for photo in photos:
		ids.append("photo:%s" % photo.id)
	for note in board_notes:
		ids.append("note:%s" % note.id)
	for i in ids.size():
		board_cards[ids[i]] = _board_cell(i)
	return {"ok": true, "type": "auto_arrange_board", "seq": action_seq}


func _act_set_answer(action: Dictionary) -> Dictionary:
	var qid := str(action.get("question_id", ""))
	if qid.is_empty():
		return {"ok": false, "error": "missing_question_id"}
	var opt := str(action.get("option", ""))
	var raw_ev: Array = action.get("evidence", []) as Array
	var clean_ev: Array[String] = []
	for item in raw_ev:
		var s := str(item)
		if not s.is_empty() and not clean_ev.has(s):
			clean_ev.append(s)
	var relation := str(action.get("relation", ""))
	if relation not in RELATIONS:
		return {"ok":false, "error":"unknown_relation"}
	report_answers[qid] = {"option":opt, "evidence":clean_ev, "relation":relation}
	return {"ok": true, "type": "set_answer", "question_id": qid, "option": opt, "evidence": clean_ev, "seq": action_seq}


func _act_submit_report() -> Dictionary:
	var res := DeductionEngine.evaluate(case_data, self)
	if bool(res.get("accepted", false)):
		report_submitted = true
		if report_result.has("exhibit"):
			res.exhibit = report_result.exhibit
		report_result = res
	return {
		"ok": true,
		"type": "submit_report",
		"result": res,
		"seq": action_seq,
	}


func _act_step_tension(action: Dictionary) -> Dictionary:
	var dt := float(action.get("dt", 0.0))
	var res := tension_director.step(self, dt, action)
	res["ok"] = true
	res["type"] = "step_tension"
	res["seq"] = action_seq
	return res


func _act_trigger_surge(action: Dictionary) -> Dictionary:
	if surge_active or surge_count>=TensionDirector.LIMIT:
		return {"ok":false,"error":"surge_budget"}
	tension_director.start(self)
	return {
		"ok": true,
		"type": "trigger_surge",
		"reason": str(action.get("reason", "manual")),
		"power_on": power_on,
		"surge_active": surge_active,
		"seq": action_seq,
	}


func _act_resolve_surge(action: Dictionary) -> Dictionary:
	if not surge_active:
		return {"ok":false,"error":"no_signal"}
	var outcome := str(action.get("outcome", "survived"))
	if outcome != "survived" and outcome != "blackout":
		return {"ok": false, "error": "invalid_surge_outcome:%s" % outcome}
	tension_director._finish_surge(self, outcome)
	# Immediately allow relax phase if requested cleanly via direct action.
	if bool(action.get("skip_fade", false)):
		peak_fade_timer = 0.0
		tension_phase = TensionDirector.PHASE_RELAX
	return {
		"ok": true,
		"type": "resolve_surge",
		"outcome": outcome,
		"tension": tension,
		"phase": tension_phase,
		"teleported_hallway": false,
		"seq": action_seq,
	}


func _act_set_player_pose(action: Dictionary) -> Dictionary:
	var pos: Array = action.get("pos", player_pos) as Array
	if pos.size() == 3:
		player_pos = [float(pos[0]), float(pos[1]), float(pos[2])]
	player_yaw = float(action.get("yaw", player_yaw))
	return {"ok": true, "type": "set_player_pose", "pos": player_pos, "yaw": player_yaw, "seq": action_seq}


func is_clue_discovered(clue_id: String) -> bool:
	return discovered_clues.has(clue_id)


func get_clue_badges(clue_id: String) -> Array:
	if not discovered_clues.has(clue_id):
		return []
	return discovered_clues[clue_id].get("badges", []) as Array


func get_discovered_clue_count() -> int:
	return discovered_clues.size()


func get_total_badges_earned() -> int:
	var total := 0
	for cid in discovered_clues.keys():
		var badges: Array = discovered_clues[cid].get("badges", []) as Array
		total += badges.size()
	return total


func request_motion(id: String, kind: String, target: float, quiet := false) -> void:
	var previous: Dictionary = mechanisms.get(id, {})
	mechanisms[id] = {"kind":kind, "progress":float(previous.get("progress", 0.0)),
		"target":clampf(target, 0.0, 1.0), "revision":int(previous.get("revision", 0)) + 1, "quiet":quiet}


func record_travel(id: String, progress: float) -> void:
	if mechanisms.has(id):
		mechanisms[id].progress = clampf(progress, 0.0, 1.0)


# Legacy action consumers ask whether the requested end stop is fully open.
# Collision, pickup gates and restore use actual progress instead.
func is_door_open(door_id: String) -> bool:
	return mechanisms.get(door_id, {}).get("target", 0.0) == 1.0


func is_drawer_open(drawer_id: String) -> bool:
	return mechanisms.get(drawer_id, {}).get("target", 0.0) == 1.0


func serialize() -> Dictionary:
	# Sort dictionary keys deterministically for reproducible JSON snapshots.
	var clues_copy: Dictionary = {}
	var clue_keys := discovered_clues.keys()
	clue_keys.sort()
	for k in clue_keys:
		var entry: Dictionary = discovered_clues[k]
		var b_copy: Array = (entry.get("badges", []) as Array).duplicate()
		b_copy.sort()
		var p_copy: Array = (entry.get("photos", []) as Array).duplicate()
		clues_copy[str(k)] = {
			"discovered_at": float(entry.get("discovered_at", 0.0)),
			"badges": b_copy,
			"photos": p_copy,
		}

	var cards_copy: Dictionary = {}
	var card_keys := board_cards.keys()
	card_keys.sort()
	for k in card_keys:
		var c: Dictionary = board_cards[k]
		cards_copy[str(k)] = {
			"x": float(c.get("x", 0.0)),
			"y": float(c.get("y", 0.0)),
			"pinned": bool(c.get("pinned", true)),
		}

	var links_copy: Array = []
	for link in board_links:
		links_copy.append({"from":str(link.from),"to":str(link.to),"relation":str(link.get("relation","")),"note":str(link.get("note",""))})

	var answers_copy: Dictionary = {}
	var ans_keys := report_answers.keys()
	ans_keys.sort()
	for k in ans_keys:
		var a: Dictionary = report_answers[k]
		var ev_copy: Array = (a.get("evidence", []) as Array).duplicate()
		answers_copy[str(k)] = {
			"option": str(a.get("option", "")),
			"evidence": ev_copy,
			"relation":str(a.get("relation","")),
		}

	var rr_copy: Dictionary = {}
	if not report_result.is_empty():
		rr_copy = {
			"exhibit":str(report_result.get("exhibit","")),
			"accepted": bool(report_result.get("accepted", false)),
			"badges_earned": int(report_result.get("badges_earned", 0)),
			"clues_found": int(report_result.get("clues_found", 0)),
			"errors": (report_result.get("errors", []) as Array).duplicate(true),
			"hints": (report_result.get("hints", []) as Array).duplicate(true),
			"photos_taken": int(report_result.get("photos_taken", 0)),
			"rank": str(report_result.get("rank", "")),
			"score": int(report_result.get("score", 0)),
			"surges_survived": int(report_result.get("surges_survived", 0)),
			"total_badges": int(report_result.get("total_badges", 0)),
			"total_clues": int(report_result.get("total_clues", 0)),
		}

	var notes_copy: Array = []
	for n in board_notes:
		var note := {"id": str(n.get("id", "")), "text": str(n.get("text", ""))}
		if valid_pair(n.get("sources")):
			note.sources = n.sources.duplicate()
		notes_copy.append(note)

	return {
		"version": SERIALIZATION_VERSION,
		"field_work":field_work,
		"case_id": case_id,
		"story":story.duplicate(true),
		"discovered_clues": clues_copy,
		"observations": observations.duplicate(),
		"radio_test": radio_test.snapshot(),
		"testimony":testimony.duplicate(true),
		"timeline_ids":timeline_ids.duplicate(),
		"timeline_verified":timeline_verified,
		"relay_test":relay_test.snapshot(),
		"tower_matches":tower_matches.duplicate(),
		"order_dated":order_dated,
		"traced_call":traced_call,
		"rescue":rescue,
		"dispatch_request_id":dispatch_request_id,
		"ward_dates":ward_dates.duplicate(),
		"duty_key":duty_key,
		"ward_gap_verified":ward_gap_verified,
		"attendant_cleared":attendant_cleared,
		"fire_origin_route":fire_origin_route,
		"shipment_proof":shipment_proof,
		"carbon":carbon.snapshot(),
		"ash_views":ash_views.duplicate(),
		"ash_verified":ash_verified,
		"stamp_seen":stamp_seen,
		"photo_session": photo_session,
		"photos": photos.duplicate(true),
		"inspected_photos": inspected_photos.duplicate(),
		"mechanisms": mechanisms.duplicate(true),
		"power_on": power_on,
		"board_cards": cards_copy,
		"board_links": links_copy,
		"board_notes": notes_copy,
		"resolved_insights": resolved_insights.duplicate(),
		"report_answers": answers_copy,
		"report_submitted": report_submitted,
		"report_result": rr_copy,
		"tension": tension,
		"pacing":tension_director.snapshot(),
		"tension_phase": tension_phase,
		"surge_active": surge_active,
		"surge_timer": surge_timer,
		"surge_still_dark_time": surge_still_dark_time,
		"surge_lit_run_time": surge_lit_run_time,
		"peak_fade_timer": peak_fade_timer,
		"relax_timer": relax_timer,
		"event_cooldown": event_cooldown,
		"surge_count": surge_count,
		"surges_survived": surges_survived,
		"blackout_count": blackout_count,
		"elapsed_seconds": elapsed_seconds,
		"player_pos": [float(player_pos[0]), float(player_pos[1]), float(player_pos[2])],
		"player_yaw": player_yaw,
		"player_pitch": player_pitch,
		"player_crouched": player_crouched,
		"action_seq": action_seq,
	}


func deserialize(data: Dictionary) -> bool:
	if data.get("version") == 1:
		data = SaveMigrations.v1_to_v2(data)
	if data.get("version") != SERIALIZATION_VERSION or not data.get("mechanisms") is Dictionary:
		return false
	if not data.get("field_work",false) is bool:
		return false
	field_work = data.get("field_work",false)
	for id in data.mechanisms:
		var record: Variant = data.mechanisms[id]
		if not record is Dictionary or record.get("kind") not in ["door", "drawer", "parcel"]:
			return false
		if record.kind == "parcel" and (id != EvidenceRules.BRASS or record.get("target") != 1.):
			return false
		for field in ["progress", "target", "revision"]:
			var value: Variant = record.get(field)
			if not (value is float or value is int) or not is_finite(value) or value < 0:
				return false
			if field != "revision" and value > 1:
				return false
		if not record.get("quiet", false) is bool:
			return false
	if case_data != null and data.get("case_id") != case_data.case_id:
		return false
	if not data.get("player_pos") is Array or data.player_pos.size() != 3:
		return false
	if not data.get("player_crouched", false) is bool:
		return false
	for n in data.player_pos + [data.get("player_yaw", 0), data.get("player_pitch", 0)]:
		if not (n is int or n is float) or not is_finite(n):
			return false
	for field in ["discovered_clues", "board_cards", "report_answers", "report_result"]:
		if not data.get(field, {}) is Dictionary:
			return false
	for field in ["discovered_clues", "board_cards", "report_answers"]:
		for entry in data.get(field, {}).values():
			if not entry is Dictionary:
				return false
	for field in ["photos", "board_links", "board_notes"]:
		if not data.get(field, []) is Array:
			return false
		for entry in data.get(field, []):
			if not entry is Dictionary:
				return false
			if field != "board_links" and str(entry.get("id", "")).is_empty():
				return false
	var restored: Variant = data.get("observations", {})
	if not restored is Dictionary:
		return false
	for key in restored:
		if not EvidenceRules.SOURCES.has(key) or restored[key] != true:
			return false
	reading_document = ""
	if not radio_test.restore(data.get("radio_test", {})):
		return false
	var saved: Variant = data.get("testimony", {})
	var stamp: Variant = data.get("stamp_seen", false)
	var inventory: Dictionary = data.get("discovered_clues", {})
	if not relay_test.restore(data.get("relay_test",{}),case_id=="case_03_relay" and inventory.has_all([RelayTest.TAPE,RelayTest.REEL])):
		return false
	var links: Variant = data.get("tower_matches",{})
	if not links is Dictionary:
		return false
	for sheet in links:
		if case_id != "case_03_relay" or not TOWER_PAIRS.has(sheet):
			return false
		var pair: Dictionary = TOWER_PAIRS[sheet]
		if links[sheet] != pair.answer or not inventory.has_all([sheet,pair.source]):
			return false
	tower_matches = links.duplicate()
	var dated: Variant = data.get("order_dated",false)
	if not dated is bool or (dated and (case_id!="case_03_relay" or not inventory.has_all(["clue_k3_safe_manifest","clue_k3_burned_badge"]))):
		return false
	order_dated = dated
	var history: Variant = data.get("story",{})
	if not history is Dictionary:
		return false
	if not history.is_empty():
		if not StoryRun.valid(history) or not case_id in StoryRun.CASES:
			return false
		var chapter := StoryRun.CASES.find(case_id)
		if history.solved_cases.size()!=chapter+int(bool(data.get("report_submitted",false))):
			return false
		if chapter>0 and history.custody.is_empty():
			return false
		if StoryRun.complete(history) and (history.rescue!=data.get("rescue") or history.dispatch_request_id!=data.get("dispatch_request_id")):
			return false
	story = history.duplicate(true)
	if not story.is_empty():
		story.canon_revision = int(story.canon_revision)
	var traced: Variant = data.get("traced_call",false)
	var status: Variant = data.get("rescue","unresolved")
	var request: Variant = data.get("dispatch_request_id","")
	if not traced is bool or (traced and (case_id!="case_03_relay" or not inventory.has(SLIP))):
		return false
	if not request is String or not status in ["unresolved","team_sent","confirmed"]:
		return false
	if status=="unresolved":
		if not request.is_empty():
			return false
	elif not traced or not request.begins_with("B17-") or not request.substr(4).is_valid_int() or request.substr(4).to_int()<=0:
		return false
	var dates: Variant = data.get("ward_dates",{})
	if not dates is Dictionary or (not dates.is_empty() and case_id != "case_02_karasu"):
		return false
	for event in dates:
		if not event in WARD_EVENTS or not dates[event] in WARD_YEARS:
			return false
	var gap: Variant = data.get("ward_gap_verified",false)
	if not gap is bool or (gap and (case_id != "case_02_karasu" or not inventory.has("clue_k2_evac_order") or not inventory.has("clue_k2_melted_clock"))):
		return false
	var fire: Variant = data.get("fire_origin_route","")
	if not fire is String or (not fire.is_empty() and (case_id != "case_02_karasu" or fire_route(inventory,fire) != fire)):
		return false
	var proof: Variant = data.get("shipment_proof","")
	if not proof is String:
		return false
	if not proof.is_empty() and (case_id != "case_02_karasu" or not proof in SHIPPING_PROOFS or not inventory.has_all(SHIPPING_RECORDS)):
		return false
	var views: Variant = data.get("ash_views",{})
	var confirmed: Variant = data.get("ash_verified",false)
	if not views is Dictionary or not confirmed is bool:
		return false
	for direction in views:
		if case_id!="case_02_karasu" or not direction in ASH_VIEWS or views[direction]!=true:
			return false
	if confirmed and (not views.has_all(ASH_VIEWS) or not inventory.has("clue_k2_quarantine_line")):
		return false
	ash_views = views.duplicate()
	ash_verified = confirmed
	if not carbon.restore(data.get("carbon",{}),case_id=="case_02_karasu" and inventory.has("clue_k2_inventory_ledger")):
		return false
	var cleared: Variant = data.get("attendant_cleared",false)
	if not cleared is bool or (cleared and (case_id!="case_02_karasu" or not has_shift_evidence(inventory,carbon.verified))):
		return false
	attendant_cleared = cleared
	shipment_proof = proof
	fire_origin_route = fire
	traced_call = traced
	rescue = status
	dispatch_request_id = request
	ward_dates = dates.duplicate()
	var held: Variant = data.get("duty_key",false)
	if not held is bool or (held and (case_id!="case_complex_karasu" or data.mechanisms.get("drawer_duty",{}).get("kind")!="drawer")):
		return false
	searching_duty_key = false
	duty_key = held
	ward_gap_verified = gap
	if restored.has("call_match"):
		if case_id != "case_01_4b" or not inventory.has("clue_police_file") or not inventory.has("clue_stopped_clocks"):
			return false
		if not restored.has("hs_0314") or not (restored.has("living_dial") or restored.has("bedside_dial")):
			return false
	if not saved is Dictionary or not stamp is bool or (stamp and not inventory.has(EvidenceRules.BRASS) and not (restored.has("brass_seen") and restored.has("brass_stamp"))):
		return false
	if restored.has("brass_stamp") and (not stamp or not restored.has("brass_seen")):
		return false
	for line in saved:
		if line == "n_public" and not links.has(ORDER):
			return false
		if line == "n_return" and (not dated or not inventory.has(ORDER)):
			return false
		if case_data == null or not case_data.statements.has(line) or not saved[line] is Array:
			return false
		var items: Array = saved[line]
		var valid := false
		for route in case_data.statements[line].get("routes", []):
			if items == route or (items.size() == 1 and route.has(items[0])):
				valid = true
		if not valid:
			return false
		for item in items:
			if not inventory.has(item) or (item == "clue_cursed_candle" and not stamp):
				return false
	var sequence: Variant = data.get("timeline_ids", [])
	var verified: Variant = data.get("timeline_verified", false)
	if not sequence is Array or not verified is bool:
		return false
	if not sequence.is_empty() and not _valid_sequence(sequence, inventory):
		return false
	if verified and (sequence.is_empty() or not _chronological(sequence)):
		return false
	timeline_ids = sequence.duplicate()
	timeline_verified = verified
	testimony = saved.duplicate(true)
	stamp_seen = stamp
	observations = restored.duplicate()
	case_id = str(data.get("case_id", case_id))
	discovered_clues = (data.get("discovered_clues", {}) as Dictionary).duplicate(true)
	photo_session = _validated_session(data.get("photo_session", ""))
	photos = (data.get("photos", []) as Array).duplicate(true)
	for photo in photos:
		if photo is Dictionary and photo.has("layers"):
			photo.layers = int(photo.layers)
	var raw_insp: Variant = data.get("inspected_photos", {})
	if not raw_insp is Dictionary:
		return false
	inspected_photos = {}
	for pid_k in (raw_insp as Dictionary):
		if bool((raw_insp as Dictionary)[pid_k]):
			inspected_photos[str(pid_k)] = true
	mechanisms = data.mechanisms.duplicate(true)
	for record in mechanisms.values():
		record.revision = int(record.revision)
		record.progress = float(record.progress)
		record.target = float(record.target)
	power_on = bool(data.get("power_on", false))
	board_cards = (data.get("board_cards", {}) as Dictionary).duplicate(true)
	board_links = (data.get("board_links", []) as Array).duplicate(true)
	for link in board_links:
		link.relation = str(link.get("relation","")) if link.get("relation","") in RELATIONS else ""
		link.note = str(link.get("note","")).left(240)
	board_notes = (data.get("board_notes", []) as Array).duplicate(true)
	var raw_insights: Variant = data.get("resolved_insights", [])
	if not raw_insights is Array:
		return false
	var restored_insights: Array = []
	for item in raw_insights:
		if not item is String or str(item).is_empty():
			return false
		if not restored_insights.has(item):
			restored_insights.append(item)
	resolved_insights = restored_insights
	report_answers = (data.get("report_answers", {}) as Dictionary).duplicate(true)
	report_submitted = bool(data.get("report_submitted", false))
	report_result = (data.get("report_result", {}) as Dictionary).duplicate(true)

	tension = float(data.get("tension", 10.0))
	tension_phase = str(data.get("tension_phase", TensionDirector.PHASE_BUILD_UP))
	surge_active = bool(data.get("surge_active", false))
	surge_timer = float(data.get("surge_timer", 0.0))
	surge_still_dark_time = float(data.get("surge_still_dark_time", 0.0))
	surge_lit_run_time = float(data.get("surge_lit_run_time", 0.0))
	peak_fade_timer = float(data.get("peak_fade_timer", 0.0))
	relax_timer = float(data.get("relax_timer", 0.0))
	event_cooldown = float(data.get("event_cooldown", 8.0))
	surge_count = int(data.get("surge_count", 0))
	surges_survived = int(data.get("surges_survived", 0))
	blackout_count = int(data.get("blackout_count", 0))
	elapsed_seconds = float(data.get("elapsed_seconds", 0.0))
	if not tension_director.restore(data.get("pacing",{}),self):
		return false

	var pos: Array = data.get("player_pos", [0.0, 0.0, 1.4]) as Array
	if pos.size() == 3:
		player_pos = [float(pos[0]), float(pos[1]), float(pos[2])]
		# Pre-entry checkpoints used the shared default inside the tower furniture.
		if case_id == "case_03_relay" and player_pos == [0.0, 0.0, 1.4]:
			player_pos = RELAY_ENTRY.duplicate()
	player_yaw = float(data.get("player_yaw", 0.0))
	player_pitch = clampf(float(data.get("player_pitch", 0.0)), -deg_to_rad(85.0), deg_to_rad(85.0))
	player_crouched = data.get("player_crouched", false)
	action_seq = int(data.get("action_seq", 0))
	return true


## Every question refers to an unresolved physical observation. The order
## here only controls what is written in the notebook, never what can be tried.
func field_question() -> String:
	if not field_work or report_submitted:
		return ""
	match case_id:
		"case_01_4b":
			if not is_clue_discovered("clue_radio_tape"): return "work.flat"
			if radio_test.origin.is_empty():
				if radio_test.connected: return "work.disconnect"
				return "work.reset" if radio_test.elapsed<0. else "work.return"
			if not board_cards.has("note:reference"):
				return "work.disconnect" if radio_test.connected else "work.zero"
			if not board_cards.has("note:induction"): return "work.induction"
		"case_02_karasu":
			if fire_origin_route.is_empty(): return "work.origin"
			if not ward_gap_verified: return "work.interval"
			if not attendant_cleared and not ash_verified: return "work.withdrawal"
			if ward_dates.get("fire")!="1978" or ward_dates.get("shipment")!="1984": return "work.dates"
		"case_03_relay":
			if not is_clue_discovered(RelayTest.REEL): return "work.reel"
			if not relay_test.verified: return "work.live"
			if not traced_call: return "work.trace"
			if rescue=="unresolved": return "work.rescue"
		"case_complex_karasu":
			if not board_cards.has("note:double_bed"): return "work.wrist"
			if not is_clue_discovered("clue_cx_relay_log"): return "work.signal"
			for photo in photos:
				if photo.get("clue_id")=="clue_cx_mirror_echo" and photo.get("has_silhouette",false):
					return ""
			return "work.mirror"
	return ""
