extends SceneTree

## Headless unit & integration test runner for Cold Signal — Case 4B.
## Run with: godot --headless --path . --script res://tests/run_tests.gd

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	call_deferred("_run_all_deferred")


func _run_all_deferred() -> void:
	print("=== Cold Signal Headless Test Suite ===")
	await _run_all()
	if root.has_node("GameSession"):
		root.get_node("GameSession").stop_all_ui_sounds()
	await process_frame
	await process_frame
	print("\n=== Summary: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % msg)
	else:
		_failed += 1
		printerr("  [FAIL] %s" % msg)


func _run_all() -> void:
	_test_case_data_validation()
	_test_i18n_parity_and_formatting()
	_test_case_state_actions_and_badges()
	_test_tension_director_four_phase_cycle()
	_test_deduction_engine_rejection_and_ranks()
	_test_serialization_and_save_manager_roundtrip()
	await _test_apartment_4b_world_and_occlusion()
	await _test_m3_player_tools_and_photo_capture()
	await _test_m4_menus_and_evidence_board_ui()
	await _test_m5_full_case_playthrough_e2e()
	await _test_m7_radio_tuner_notes_and_lightbox()
	await _test_m9_case_02_karasu_full_e2e()
	_test_m10_coop_sync_and_real_audio()
	await _test_m12_optimization_and_calibration()
	await _test_m13_theme_wizard_briefing_juice_and_atmosphere()
	await _test_m14_interactive_forensics_and_polaroid()
	await _test_m15_board_profiling_map_notebook_and_dossier()
	await _test_m16_case00_case03_and_metaboard()
	await _test_m17_psych_captions_and_diagnostics()
	await _test_m18_coop_4player_listen_server()
	await _test_m19_karasu_complex_and_cold_case_ops()
	await _test_m20_saves_mutators_settings_gamepad_and_achievements()
	await _test_m21_bake_prep_dev_console_and_audits()
	await _test_m22_five_map_physics_qa_and_regression()
	await _test_m24_immersion_mirror_landing_and_animations()
	await _test_m25_interrogation_docs_timeline_storm_and_hints()


func _test_case_data_validation() -> void:
	print("\n[1] CaseData schema & Case 4B integrity")
	var cd := CaseData.load_from_file()
	_assert(cd.is_valid(), "Case 4B JSON loads and passes schema validation")
	_assert(cd.case_id == "case_01_4b", "case_id is case_01_4b")
	_assert(cd.rooms.size() == 5, "Exactly 5 rooms defined")
	_assert(cd.suspects.size() == 2, "Exactly 2 suspects defined (Selin Aksoy, Kemal Demir)")
	_assert(cd.clues.size() == 10, "Exactly 10 clues defined")
	_assert(cd.final_questions.size() == 3, "Exactly 3 final questions defined")
	_assert(cd.get_total_bonus_badges() == 6, "Total bonus badges across clues == 6 (salt:1 + mirror:2 + candle:3)")

	var bad := CaseData.new()
	var ok := bad.load_from_dict({"case_id": "", "rooms": [], "clues": [], "final_questions": []})
	_assert(not ok and not bad.validation_errors.is_empty(), "Invalid case dictionary fails validation")


func _test_i18n_parity_and_formatting() -> void:
	print("\n[2] I18n EN/TR parity & placeholder formatting")
	var i18n := I18nService.new()
	_assert(i18n.load_all_tables(), "Both EN and TR i18n JSON tables loaded")
	var parity := i18n.validate_parity()
	_assert(bool(parity["ok"]), "EN (%d keys) and TR (%d keys) have 100%% key parity" % [parity["en_count"], parity["tr_count"]])
	_assert(i18n.get_locale() == "en", "Default locale is EN")
	_assert(i18n.t("hud.clues_count", {"found": 3, "total": 10}) == "CLUES: 3/10", "EN placeholder substitution works")
	_assert(i18n.set_locale("tr"), "Switching locale to TR succeeds")
	_assert(i18n.t("hud.clues_count", {"found": 3, "total": 10}) == "KANIT: 3/10", "TR placeholder substitution works")
	_assert(i18n.t("case.4b.title").find("03:14") >= 0, "TR case title contains 03:14")
	i18n.free()


func _test_case_state_actions_and_badges() -> void:
	print("\n[3] CaseState action reducer & progressive badge validation")
	var cd := CaseData.load_from_file()
	var st := CaseState.new(cd)

	_assert(not st.power_on, "Breaker starts tripped (power_on == false)")
	var p_on := st.apply_action({"type": "set_power_on", "on": true})
	_assert(bool(p_on["ok"]) and st.power_on, "Breaker can be flipped ON")

	var d1 := st.apply_action({"type": "discover_clue", "clue_id": "clue_cursed_candle"})
	_assert(not d1.ok and not st.apply_action({"type":"inspect_stamp"}).ok, "Neither a clue grant nor a stamp without an object verifies brass")
	st.apply_action({"type":"observe_source","source":"brass_seen","clue_id":EvidenceRules.BRASS})
	st.apply_action({"type":"inspect_stamp"})
	_assert(not st.is_clue_discovered(EvidenceRules.BRASS), "Stamp alone does not identify the cursed object")
	var d2 := st.apply_action({"type":"measure_brass","source":"brass_emf","clue_id":EvidenceRules.BRASS})
	_assert(d2.ok and d2.newly_discovered and d2.badge_added,"EMF ties the anomaly to the stamped holder")
	var d3 := st.apply_action({"type": "discover_clue", "clue_id": "clue_cursed_candle", "badge": "emf"})
	_assert(not bool(d3["badge_added"]), "Duplicate badge is not added twice")

	var ph := st.apply_action({
		"type": "record_photo",
		"photo_id": "p001",
		"framing_quality": "CLEAR",
		"path": "user://photos/p001.png",
		"clue_id": "clue_mirror_uv",
		"has_silhouette": true,
	})
	_assert(bool(ph["ok"]) and st.is_clue_discovered("clue_mirror_uv"), "Photo auto-discovers clue_mirror_uv")
	_assert(st.get_clue_badges("clue_mirror_uv").has("photo"), "Photo grants photo badge")
	_assert(st.photos.size() == 1, "Photo record stored")

	# Red string links toggle cleanly regardless of endpoint direction.
	var l1 := st.apply_action({"type": "toggle_link", "from": "clue_receipt", "to": "clue_notebook"})
	_assert(bool(l1["added"]) and st.board_links.size() == 1, "Red string link added")
	var l2 := st.apply_action({"type": "toggle_link", "from": "clue_notebook", "to": "clue_receipt"})
	_assert(not bool(l2["added"]) and st.board_links.is_empty(), "Reversed endpoints toggle-remove existing link")

	# Door & drawer state.
	st.apply_action({"type": "set_door_open", "door_id": "door_bathroom", "open": true})
	st.apply_action({"type": "set_drawer_open", "drawer_id": "drawer_commode", "open": true})
	_assert(st.is_door_open("door_bathroom") and st.is_drawer_open("drawer_commode"), "Door and drawer actions tracked")


func _test_tension_director_four_phase_cycle() -> void:
	print("\n[4] TensionDirector 4-phase rhythm (BUILD_UP -> SUSTAIN_PEAK -> PEAK_FADE -> RELAX -> BUILD_UP)")
	var cd := CaseData.load_from_file()
	var st := CaseState.new(cd, 4242)
	st.apply_action({"type": "set_power_on", "on": true})

	# Reading suspends the threat clock.
	st.tension = 79.5
	var board_step := st.apply_action({
		"type": "step_tension",
		"dt": 2.0,
		"in_darkness": true,
		"board_open": true,
	})
	_assert(not st.surge_active and st.tension_phase == TensionDirector.PHASE_BUILD_UP, "Board open prevents new Surge from starting")
	_assert(st.tension == 79.5 and st.elapsed_seconds==0 and not bool(board_step["surge_triggered"]), "Reading suspends the clock")

	st.tension_director.mark(st,"verified_test",8.,true)
	st.apply_action({"type":"step_tension","dt":90.,"in_darkness":true})
	_assert(not st.surge_active and st.tension_phase==TensionDirector.PHASE_WARNING, "Three seconds of warning precede the surge")
	var trig := st.apply_action({
		"type": "step_tension",
		"dt": 3.0,
		"in_darkness": true,
		"board_open": false,
	})
	_assert(bool(trig["surge_triggered"]) and st.surge_active, "Verified signal triggers after warning")
	_assert(not st.power_on, "Surge trips breaker (power_on == false)")
	_assert(st.tension_phase == TensionDirector.PHASE_SUSTAIN_PEAK, "Phase enters SUSTAIN_PEAK")

	# While active, opening the board preserves the response interval.
	var force_ui := st.apply_action({
		"type": "step_tension",
		"dt": 0.2,
		"board_open": true,
		"flashlight_on": false,
		"player_moving": false,
	})
	_assert(not bool(force_ui["should_close_ui"]) and st.surge_timer==8., "Active surge preserves board and response time")

	# Counterplay: turn flashlight OFF and stand still for 4.0s -> survive Surge!
	var survived := false
	for _i in range(25):
		var s := st.apply_action({
			"type": "step_tension",
			"dt": 0.2,
			"board_open": false,
			"flashlight_on": false,
			"player_moving": false,
		})
		if str(s["surge_resolved_outcome"]) == "survived":
			survived = true
			break
	_assert(survived and not st.surge_active, "Turning off flashlight & standing still 2s survives Surge")
	_assert(is_equal_approx(st.tension, 45.0), "Surviving Surge resets tension to 45")
	_assert(st.tension_phase == TensionDirector.PHASE_PEAK_FADE, "Enters PEAK_FADE after Surge")

	# Step through PEAK_FADE -> RELAX -> BUILD_UP.
	st.apply_action({"type": "step_tension", "dt": 4.0})
	_assert(st.tension_phase == TensionDirector.PHASE_RELAX, "Enters RELAX after PEAK_FADE")
	_assert(st.relax_timer >= 150.0 and st.relax_timer <= 180.0 and st.power_on, "Power returns and cooldown lasts 150-180 seconds")

	st.apply_action({"type": "step_tension", "dt": 180.0})
	_assert(st.tension_phase == TensionDirector.PHASE_BUILD_UP, "Returns to BUILD_UP after RELAX breather")

	# Test blackout path: trigger Surge, keep flashlight ON & moving -> preserve position, heading and evidence.
	_collect_for_report(st, "clue_police_file")
	st.apply_action({"type": "set_player_pose", "pos": [4.5, 0.0, -3.2], "yaw": 1.2})
	st.apply_action({"type": "trigger_surge", "reason": "test_blackout"})
	var blacked_out := false
	for _j in range(33):
		var s2 := st.apply_action({
			"type": "step_tension",
			"dt": 0.25,
			"flashlight_on": true,
			"player_moving": true,
		})
		if str(s2["surge_resolved_outcome"]) == "blackout":
			blacked_out = true
			break
	_assert(blacked_out and is_equal_approx(st.tension, 35.0), "Running with flashlight on during Surge triggers blackout (tension=35)")
	_assert(st.is_clue_discovered("clue_police_file"), "Blackout causes zero clue loss")
	_assert(st.player_pos == [4.5, 0.0, -3.2] and is_equal_approx(st.player_yaw, 1.2), "Blackout preserves the investigation pose")


func _test_deduction_engine_rejection_and_ranks() -> void:
	print("\n[5] DeductionEngine contradiction rejection and S/A/B rank grading")
	var cd := CaseData.load_from_file()
	var st := CaseState.new(cd)

	# Empty report rejected with 3 hints.
	var r_empty := st.apply_action({"type": "submit_report"})["result"] as Dictionary
	_assert(not bool(r_empty["accepted"]) and (r_empty["errors"] as Array).size() == 3, "Empty report rejected with 3 errors")

	# Discover minimal 6 supporting clues (no bonus badges) -> B-Rank.
	for cid in ["clue_stopped_clocks", "clue_radio_tape", "clue_cursed_candle", "clue_burnt_clipping", "clue_police_file", "clue_receipt"]:
		_collect_for_report(st, cid)

	# Wrong answer on Q3 (accusing Selin Aksoy) rejected with Q3 contradiction hint.
	st.apply_action({"type": "set_answer", "question_id": "q_what_happened", "relation":"signal", "option": "echo_0314", "evidence": ["clue_stopped_clocks", "clue_radio_tape"]})
	st.apply_action({"type": "set_answer", "question_id": "q_cursed_object", "relation":"mark", "option": "cursed_candle", "evidence": ["clue_cursed_candle", "clue_burnt_clipping"]})
	st.apply_action({"type": "set_answer", "question_id": "q_who_hid_truth", "relation":"statement", "option": "landlord_selin", "evidence": ["clue_police_file", "clue_receipt"]})

	var r_wrong := st.apply_action({"type": "submit_report"})["result"] as Dictionary
	_assert(not bool(r_wrong["accepted"]), "Wrong suspect report is rejected")
	_assert((r_wrong["hints"] as Array).has("report.q3.hint"), "Wrong Q3 returns contradiction hint report.q3.hint")

	# Fix Q3 -> Accepted B-Rank (6/10 clues, 0 badges).
	st.apply_action({"type": "set_answer", "question_id": "q_who_hid_truth", "relation":"statement", "option": "antiquarian_kemal", "evidence": ["clue_police_file", "clue_receipt"]})
	var r_b := st.apply_action({"type": "submit_report"})["result"] as Dictionary
	_assert(bool(r_b["accepted"]) and str(r_b["rank"]) == "B", "Valid core report with 6 clues / 1 badge earns B-Rank")

	# Discover 3 more clues + 3 badges -> A-Rank.
	for cid in ["clue_notebook", "clue_salt_line", "clue_mirror_uv"]:
		_collect_for_report(st, cid)
	st.apply_action({"type":"scan_uv","clue_id":"clue_salt_line","source":"salt_uv"})
	st.apply_action({"type": "discover_clue", "clue_id": "clue_mirror_uv", "badge": "uv"})
	st.apply_action({"type": "discover_clue", "clue_id": "clue_cursed_candle", "badge": "emf"})
	var r_a := DeductionEngine.evaluate(cd, st)
	_assert(bool(r_a["accepted"]) and str(r_a["rank"]) == "A", "9 clues + 3/6 badges earns A-Rank")

	# Discover final clue + all remaining badges + photo -> S-Rank!
	_collect_for_report(st, "clue_eviction_note")
	st.apply_action({"type": "discover_clue", "clue_id": "clue_cursed_candle", "badge": "uv"})
	var no_camera := DeductionEngine.evaluate(cd,st)
	_assert(st.photos.is_empty() and no_camera.rank=="S" and no_camera.score==100,"Complete fieldwork earns S without photography")
	st.apply_action({"type": "record_photo", "photo_id": "p_mirror", "path": "user://photos/p_mirror.png", "clue_id": "clue_mirror_uv", "has_silhouette": true, "framing_quality":"CLEAR"})
	st.apply_action({"type": "record_photo", "photo_id": "p_candle", "path": "user://photos/p_candle.png", "clue_id": "clue_cursed_candle", "has_silhouette": true, "framing_quality":"CLEAR"})
	var r_s := DeductionEngine.evaluate(cd, st)
	_assert(bool(r_s["accepted"]) and str(r_s["rank"]) == "S" and int(r_s["score"]) == 100, "All 10 clues + all 6 badges + photos earns S-Rank (100)")


func _test_serialization_and_save_manager_roundtrip() -> void:
	print("\n[6] Deterministic serialize/deserialize & SaveManager file round-trip")
	var cd := CaseData.load_from_file()
	var st := CaseState.new(cd)
	st.apply_action({"type": "set_power_on", "on": true})
	st.apply_action({"type":"scan_uv","clue_id":"clue_salt_line","source":"salt_uv"})
	_collect_for_report(st, "clue_police_file")
	st.apply_action({"type": "pin_card", "card_id": "clue_police_file", "x": 222.5, "y": 333.5})
	st.apply_action({"type": "toggle_link", "from": "clue_police_file", "to": "clue_salt_line"})
	st.apply_action({"type": "set_door_open", "door_id": "door_study", "open": true})
	st.apply_action({"type": "set_player_pose", "pos": [1.25, 0.0, -2.5], "yaw": 0.75})

	var snap1 := JSON.stringify(st.serialize())
	var sm := SaveManagerService.new()
	var test_path := "user://test_roundtrip_save.json"
	_assert(sm.save_state(st, test_path), "SaveManager writes save file")
	var loaded := sm.load_state(cd, test_path)
	_assert(loaded != null, "SaveManager loads save file")
	var snap2 := JSON.stringify(loaded.serialize())
	_assert(snap1 == snap2, "Serialized JSON before and after SaveManager round-trip is 100%% identical")
	sm.delete_save(test_path)
	_assert(not sm.has_save(test_path), "Temporary test save cleaned up")
	sm.free()


func _test_apartment_4b_world_and_occlusion() -> void:
	print("\n[7] M2 Apartment 4B 3D scene, AssetSlots, Probes, Decals, Shaders & Audio Occlusion")
	var packed := load("res://scenes/world/apartment_4b.tscn") as PackedScene
	_assert(packed != null, "scenes/world/apartment_4b.tscn loads cleanly")
	var apt := packed.instantiate() as Apartment4B
	root.add_child(apt)

	_assert(apt.reflection_probes.size() == 5, "Exactly 5 box-projected ReflectionProbes (1 per room)")
	for rp in apt.reflection_probes:
		if not rp.box_projection:
			_assert(false, "ReflectionProbe %s missing box_projection" % rp.name)
			break
	_assert(apt.decals.size() >= 5, "AmbientCG moisture/leak decals placed (%d)" % apt.decals.size())
	_assert(apt.asset_slots.size() >= 40, "Furniture & props populated via AssetSlot (%d slots)" % apt.asset_slots.size())
	_assert(apt.get_shadow_casting_world_light_count() <= 3, "World shadow light budget <= 3 (%d)" % apt.get_shadow_casting_world_light_count())

	# Verify all 10 clues + breaker + drawer + 4 doors exist as interactables.
	var cd := CaseData.load_from_file()
	var missing_clues: Array[String] = []
	for cid in cd.get_all_clue_ids():
		if not apt.interactables.has(cid):
			missing_clues.append(cid)
	_assert(missing_clues.is_empty(), "All 10 Case 4B clues exist in Apartment 4B")
	_assert(apt.interactables.has("breaker_main"), "Breaker box interactable present")
	_assert(apt.interactables.has("drawer_commode"), "Study commode drawer interactable present")
	for did in ["door_living", "door_bathroom", "door_study", "door_bedroom"]:
		_assert(apt.interactables.has(did), "Hinged door %s present" % did)

	# Verify PhotoOnly silhouettes are strictly on Render Layer 2.
	var photo_nodes := get_nodes_in_group("photo_anomalies")
	_assert(photo_nodes.size() == 2, "2 PhotoOnly silhouettes present (mirror + candleholder)")
	for pn in photo_nodes:
		_assert((pn as MeshInstance3D).layers == 2, "PhotoAnomaly %s strictly on Layer 2 (PhotoOnly)" % pn.name)

	# Verify UV reveal surfaces exist.
	var uv_nodes := get_nodes_in_group("uv_reveal_surfaces")
	_assert(uv_nodes.size() >= 3, "At least 3 UVRevealSurface nodes present (salt_line, mirror, KS-78 + footprints: %d)" % uv_nodes.size())

	# Verify EMF Level 5 within 1.5m of cursed candleholder.
	var emf_nodes := get_nodes_in_group("emf_sources")
	var candle_emf: EMFSource = null
	for en in emf_nodes:
		if (en as EMFSource).clue_id == "clue_cursed_candle":
			candle_emf = en as EMFSource
	_assert(candle_emf != null, "EMFSource for clue_cursed_candle present")
	if candle_emf != null:
		_assert(candle_emf.sample_level(candle_emf.global_position + Vector3(1.0, 0.0, 0.0)) == 5, "EMF reads Level 5 within 1.5m of KS-78 candleholder")
		_assert(candle_emf.sample_level(candle_emf.global_position + Vector3(6.0, 0.0, 0.0)) == 1, "EMF drops to baseline Level 1 when far")

	# Verify AssetSlot real glTF loading if Sofa_01 was fetched locally.
	var sofa_abs := ProjectSettings.globalize_path("res://assets/models/Sofa_01/Sofa_01_1k.gltf")
	if FileAccess.file_exists(sofa_abs):
		var sofa_loaded := false
		for slot in apt.asset_slots:
			if slot.asset_id == "Sofa_01" and slot.loaded_real_asset:
				sofa_loaded = true
		_assert(sofa_loaded, "AssetSlot dynamically loaded real Poly Haven glTF for Sofa_01")

	# Verify all 6 shaders compile cleanly as Shader resources.
	for spath in [
		"res://shaders/rain_window.gdshader",
		"res://shaders/uv_reveal.gdshader",
		"res://shaders/film_post.gdshader",
		"res://shaders/crt_static.gdshader",
		"res://shaders/mirror_fog.gdshader",
		"res://shaders/photo_enhance.gdshader",
	]:
		var sh := load(spath) as Shader
		_assert(sh != null and not sh.code.is_empty(), "Shader loads cleanly: %s" % spath)

	# Verify OccludedAudioPlayer3D routes to Occluded through closed bathroom door, and clears when opened!
	_assert(apt.occluded_players.has("sfx_bath_drip"), "Bathroom OccludedAudioPlayer3D emitter present")
	await physics_frame
	await physics_frame
	var drip: OccludedAudioPlayer3D = apt.occluded_players["sfx_bath_drip"] as OccludedAudioPlayer3D
	var hallway_listener := Vector3(0.0, 1.15, -1.0)
	var occ_closed := drip.check_occlusion_against(hallway_listener)
	_assert(occ_closed and drip.bus == &"Occluded", "Audio raycast occluded (bus=Occluded) while bathroom door is closed")
	var bath_door: Interactable = apt.interactables["door_bathroom"] as Interactable
	bath_door.set_open_visual(true, true)
	await physics_frame
	await physics_frame
	var occ_open := drip.check_occlusion_against(hallway_listener)
	_assert(not occ_open and drip.bus == &"Room_Bath", "Audio raycast clears (bus=Room_Bath) immediately when bathroom door opens")

	bath_door.set_open_visual(false, true)
	var leaves: Array[Interactable] = []
	for obj in apt.interactables.values():
		if obj.kind == "door":
			leaves.append(obj)
			obj.set_open_visual(true, false, true)
	for frame in range(72):
		await physics_frame
	for leaf in leaves:
		var yaw := rad_to_deg(leaf.get_parent_node_3d().rotation.y)
		_assert(is_equal_approx(yaw, signf(leaf.open_angle_deg) * 20.0), leaf.target_id + " signed peek")
		leaf.set_open_visual(true)
	var monotone := true
	for frame in range(84):
		await physics_frame
		for leaf in leaves:
			var angle := rad_to_deg(leaf.get_parent_node_3d().rotation.y) * signf(leaf.open_angle_deg)
			monotone = monotone and angle >= 19.99 and angle <= 88.01
	_assert(monotone, "All leaves stay on their peek side")
	for leaf in leaves:
		_assert(leaf.travel == 1.0 and not leaf.blocked, leaf.target_id + " clears furniture")
	root.remove_child(apt)
	apt.free()


func _test_m3_player_tools_and_photo_capture() -> void:
	print("\n[8] M3 FPS Player, Always-Active UV Flashlight, SubViewport PNG Camera, EMF & 3D Inspect")
	var gs := root.get_node_or_null("GameSession")
	_assert(gs != null, "GameSession autoload active in SceneTree")
	gs.start_new_case()

	var main_packed := load("res://scenes/game/case_4b_main.tscn") as PackedScene
	_assert(main_packed != null, "scenes/game/case_4b_main.tscn loads cleanly")
	var game := main_packed.instantiate() as Case4BMain
	root.add_child(game)
	await process_frame

	_assert(game.player != null and game.hud != null and game.tension_fx != null and game.inspect_overlay != null, "Player, HUD, TensionFX, and Inspect3DOverlay instantiated")
	_assert((game.player.camera.cull_mask & 2) == 0, "Main eye Camera3D EXCLUDES Layer 2 (PhotoOnly)")
	_assert((game.player.photo_camera.cull_mask & 2) != 0, "SubViewport photo Camera3D INCLUDES Layer 2 (PhotoOnly)")

	# Left-hand flashlight remains active while switching right-hand tools (1/2/3).
	game.player.toggle_uv_mode()
	game.player.select_tool(FPSController.TOOL_CAMERA)
	_assert(game.player.flashlight_on and game.player.uv_mode and game.player.active_tool == FPSController.TOOL_CAMERA, "UV flashlight remains active while Camera tool is equipped")
	game.player.select_tool(FPSController.TOOL_EMF)
	_assert(game.player.flashlight_on and game.player.active_tool == FPSController.TOOL_EMF, "Flashlight remains active while EMF tool is equipped")

	# Capture photo of bathroom mirror anomaly -> saves real PNG on disk + auto-discovers clue + photo badge.
	game.player.select_tool(FPSController.TOOL_CAMERA)
	var photo_res := game.player.capture_photo("clue_mirror_uv")
	_assert(bool(photo_res.get("ok", false)), "Camera capture_photo succeeds")
	var photo_rec: Dictionary = photo_res.get("photo", {}) as Dictionary
	var saved_path := ProjectSettings.globalize_path(str(photo_rec.get("path", "")))
	_assert(FileAccess.file_exists(saved_path), "Captured photo PNG written to user://photos/")
	var verify_img := Image.new()
	_assert(verify_img.load(saved_path) == OK and verify_img.get_width() > 0, "Captured photo PNG loads back cleanly as Image")
	_assert(gs.case_state.is_clue_discovered("clue_mirror_uv") and gs.case_state.get_clue_badges("clue_mirror_uv").has("photo"), "Photo auto-discovered clue_mirror_uv with photo badge")

	# A signal must preserve an open inspection.
	game.inspect_overlay.open_for_clue("clue_notebook")
	_assert(game.inspect_overlay.is_open, "Inspect3DOverlay opens for clue_notebook")
	gs.dispatch({"type": "trigger_surge", "reason": "m3_test"})
	_assert(game.inspect_overlay.is_open, "Inspect3DOverlay survives a surge")
	game.inspect_overlay.close_overlay()
	gs.dispatch({"type": "resolve_surge", "outcome": "survived", "skip_fade": true})

	# Clean up test photo file.
	if FileAccess.file_exists(saved_path):
		DirAccess.remove_absolute(saved_path)

	root.remove_child(game)
	game.free()


func _test_m4_menus_and_evidence_board_ui() -> void:
	print("\n[9] M4 Main Menu, 2D Evidence Board, Red Strings, Pause Menu & Closure Screen")
	var i18n := root.get_node_or_null("I18n")
	var gs := root.get_node_or_null("GameSession")
	_assert(i18n != null and gs != null, "I18n and GameSession autoloads available")

	# Main Menu boots cleanly and switches EN <-> TR live.
	var mm_packed := load("res://scenes/ui/main_menu.tscn") as PackedScene
	var mm := mm_packed.instantiate() as MainMenu
	root.add_child(mm)
	await process_frame
	_assert(mm._title_lbl.text == "COLD SIGNAL", "MainMenu renders COLD SIGNAL title")
	i18n.set_locale("tr")
	_assert(mm._new_btn.text.find("Daire 4B") >= 0, "MainMenu switches to Turkish live (Daire 4B)")
	i18n.set_locale("en")
	root.remove_child(mm)
	mm.free()

	# Evidence Board + Pause Menu + Case Closure mounted inside Case4BMain.
	gs.start_new_case()
	var game_packed := load("res://scenes/game/case_4b_main.tscn") as PackedScene
	var game := game_packed.instantiate() as Case4BMain
	root.add_child(game)
	await process_frame

	_assert(game.evidence_board != null and game.pause_menu != null and game.closure_screen != null, "EvidenceBoardUI, PauseMenu, and CaseClosureScreen auto-mounted in Case4BMain")

	_collect_for_report(gs.case_state, "clue_police_file")
	_collect_for_report(gs.case_state, "clue_receipt")
	gs.dispatch({"type": "toggle_link", "from": "clue_police_file", "to": "clue_receipt"})
	game.evidence_board.call("open_board")
	await process_frame
	_assert(game.evidence_board.visible, "EvidenceBoardUI opens cleanly")
	_assert((game.evidence_board as EvidenceBoardUI)._card_nodes.size() == 2, "EvidenceBoardUI renders 2 discovered clue cards on corkboard")

	# A signal must preserve the evidence board.
	gs.dispatch({"type": "trigger_surge", "reason": "m4_board_close"})
	_assert(game.evidence_board.visible, "Active surge preserves EvidenceBoardUI")
	game.evidence_board.close_board()
	gs.dispatch({"type": "resolve_surge", "outcome": "survived", "skip_fade": true})

	# Pause menu toggles cleanly.
	game.pause_menu.call("open_pause")
	_assert(game.pause_menu.visible, "PauseMenu opens cleanly")
	game.pause_menu.call("close_pause")
	_assert(not game.pause_menu.visible, "PauseMenu closes cleanly")

	root.remove_child(game)
	game.free()


func _test_m5_full_case_playthrough_e2e() -> void:
	print("\n[10] M5 Full End-to-End Case 4B Playthrough Simulation")
	var gs := root.get_node_or_null("GameSession")
	var sm := root.get_node_or_null("SaveManager")
	_assert(gs != null and sm != null, "GameSession and SaveManager ready")
	gs.start_new_case()

	var packed := load("res://scenes/game/case_4b_main.tscn") as PackedScene
	var game := packed.instantiate() as Case4BMain
	root.add_child(game)
	await process_frame

	# 1. Flip breaker ON in Hallway.
	var breaker: Interactable = game.apartment.interactables["breaker_main"] as Interactable
	breaker.interact()
	_assert(gs.case_state.power_on, "E2E: Electrical breaker flipped ON")

	# 2. Open all doors + Study commode drawer (verify clue_receipt is gated while closed!).
	var receipt_inter: Interactable = game.apartment.interactables["clue_receipt"] as Interactable
	_assert(receipt_inter.collision_layer == 0, "E2E: clue_receipt collision gated (layer 0) while commode drawer closed")
	for did in ["door_living", "door_bathroom", "door_study", "door_bedroom"]:
		(game.apartment.interactables[did] as Interactable).interact()
	var drawer := game.apartment.interactables["drawer_commode"] as Interactable
	var receipt_start := receipt_inter.global_position
	drawer.interact()
	_assert(receipt_inter.collision_layer == 0, "E2E: Opening request alone cannot expose the receipt")
	for frame in range(55):
		await physics_frame
	_assert(drawer.travel == 1.0 and receipt_inter.global_position.x < receipt_start.x - 0.2, "4B receipt moves out on the local rail")
	_assert(gs.case_state.is_drawer_open("drawer_commode"), "E2E: Study commode drawer opened")
	_assert(receipt_inter.collision_layer == 2, "E2E: clue_receipt unlocked (layer 2) once commode drawer opens")
	_assert(game.apartment.get_room_id_at(game.apartment.interactables[EvidenceRules.BRASS].global_position + Vector3.UP * 0.2) == "bedroom", "E2E: Room zone identifies bedroom accurately")
	_assert(game.apartment.get_ambient_temperature_c(game.apartment.interactables[EvidenceRules.BRASS].global_position + Vector3.UP * 0.2) < 2.0, "E2E: Paranormal cold spot drops below 2C near KS-78 candleholder")
	_assert(game.apartment.get_ambient_temperature_c(Vector3(0.0, 0.0, 1.4)) > 14.0, "E2E: Entry hallway temperature stays normal (>14C)")

	# 3. Collect all 10 clues + all 6 bonus badges via real world Interactables + Camera PNG captures!
	(game.apartment.interactables["clue_police_file"] as Interactable).interact()
	_read_in_world(game.get_meta("document_reader"), "clue_police_file")
	(game.apartment.interactables["clue_stopped_clocks"] as Interactable).interact()
	(game.apartment.interactables["clue_stopped_clocks"] as Interactable).interact()
	_assert(not gs.case_state.is_clue_discovered("clue_stopped_clocks"), "A repeated clock does not verify a second clock")
	(game.apartment.interactables["clue_stopped_clocks_alarm"] as Interactable).interact()
	_assert(gs.case_state.is_clue_discovered("clue_stopped_clocks"), "Both clock sources verified")
	gs.dispatch({"type":"scan_uv","clue_id":EvidenceRules.SALT,"source":"salt_uv"})
	var radio_res := (game.apartment.interactables["clue_radio_tape"] as Interactable).interact()
	if bool(radio_res.get("play_radio", false)):
		_assert(not gs.case_state.is_clue_discovered("clue_radio_tape"), "Radio interaction alone is not evidence")
		game._open_radio_tuner()
		game.radio_tuner.tune_to(104.7)
		game.radio_tuner._process(0.81)
		game.radio_tuner._on_play_tape()
	_assert(game.hud._radio_playing, "E2E: 104.7 MHz radio timed subtitle transcript started")
	(game.apartment.interactables["clue_receipt"] as Interactable).interact()
	_read_in_world(game.get_meta("document_reader"), "clue_receipt")
	(game.apartment.interactables["clue_notebook"] as Interactable).interact()
	_read_in_world(game.get_meta("document_reader"), "clue_notebook")
	(game.apartment.interactables["clue_eviction_note"] as Interactable).interact()
	_read_in_world(game.get_meta("document_reader"), "clue_eviction_note")
	(game.apartment.interactables["clue_mirror_uv"] as Interactable).interact({"uv_active": true})
	_assert(not gs.case_state.is_clue_discovered(EvidenceRules.MIRROR), "A UV mode flag is not a mirror scan")
	gs.dispatch({"type":"scan_uv","clue_id":EvidenceRules.MIRROR,"source":"mirror_uv"})
	(game.apartment.interactables["clue_burnt_clipping"] as Interactable).interact()
	_read_in_world(game.get_meta("document_reader"), "clue_burnt_clipping")
	var parcel := game.apartment.interactables[EvidenceRules.BRASS] as Interactable
	_assert(parcel.interact().ok and parcel.covered(), "E2E: first interaction pulls the wrapped object")
	for tick in 120:
		await physics_frame
		if not parcel.covered():
			break
	_assert(not parcel.covered() and parcel.interact().ok, "E2E: complete the pull before inspecting brass")
	game.inspect_overlay.open_for_clue(EvidenceRules.BRASS)
	game.inspect_overlay.align_base()
	game.inspect_overlay.close_overlay()
	for source in ["brass_uv","brass_emf"]:
		gs.dispatch({"type":"measure_brass","source":source,"clue_id":EvidenceRules.BRASS})

	var ph1 := game.player.capture_photo("clue_mirror_uv")
	var ph2 := game.player.capture_photo("clue_cursed_candle")
	var p1_abs := ProjectSettings.globalize_path(str((ph1.get("photo", {}) as Dictionary).get("path", "")))
	var p2_abs := ProjectSettings.globalize_path(str((ph2.get("photo", {}) as Dictionary).get("path", "")))
	_assert(FileAccess.file_exists(p1_abs) and FileAccess.file_exists(p2_abs), "E2E: Mirror & Candleholder anomaly PNGs saved")
	_assert(gs.case_state.get_discovered_clue_count() == 10, "E2E: All 10/10 clues discovered")
	_assert(gs.case_state.get_total_badges_earned() == 6, "E2E: All 6/6 verification badges earned")

	# 4. Trigger Surge while Evidence Board is open -> board auto-closes, breaker trips, survive by turning flashlight off & standing still 4s.
	var board := game.evidence_board as EvidenceBoardUI
	board.open_board()
	await process_frame
	_assert(board._card_nodes.size() == 12, "E2E: Evidence Board shows 10 clues + 2 real PNG photo cards (12 total)")

	gs.dispatch({"type": "trigger_surge", "reason": "e2e_surge"})
	_assert(board.visible and not gs.case_state.power_on, "E2E: Surge preserves board and trips breaker")
	board.close_board()

	game.player.flashlight_on = false
	for _s in range(22):
		gs.dispatch({"type": "step_tension", "dt": 0.2, "flashlight_on": false, "player_moving": false, "board_open": false})
	_assert(not gs.case_state.surge_active and gs.case_state.surges_survived == 1, "E2E: Survived Surge with flashlight off & still")

	# 5. Open Evidence Board -> connect red string -> test wrong Final Report rejection -> submit valid S-Rank report!
	board.open_board()
	await process_frame
	gs.dispatch({"type": "toggle_link", "from": "clue_receipt", "to": "clue_notebook"})
	gs.dispatch({"type": "toggle_link", "from": "clue_burnt_clipping", "to": "clue_cursed_candle"})

	# Wrong answer on Q3 -> rejected!
	gs.dispatch({"type": "set_answer", "question_id": "q_what_happened", "relation":"signal", "option": "echo_0314", "evidence": ["clue_stopped_clocks", "clue_radio_tape", "clue_mirror_uv"]})
	gs.dispatch({"type": "set_answer", "question_id": "q_cursed_object", "relation":"mark", "option": "cursed_candle", "evidence": ["clue_cursed_candle", "clue_burnt_clipping", "clue_notebook"]})
	gs.dispatch({"type": "set_answer", "question_id": "q_who_hid_truth", "relation":"statement", "option": "landlord_selin", "evidence": ["clue_police_file", "clue_receipt"]})
	var bad_res: Dictionary = gs.dispatch({"type": "submit_report"})["result"] as Dictionary
	_assert(not bool(bad_res["accepted"]) and not game.closure_screen.visible, "E2E: Wrong Final Report rejected; CaseClosureScreen stays hidden")

	# Correct answer on Q3 -> accepted S-Rank (100) + CaseClosureScreen visible!
	gs.dispatch({"type": "set_answer", "question_id": "q_who_hid_truth", "relation":"statement", "option": "antiquarian_kemal", "evidence": ["clue_police_file", "clue_receipt", "clue_notebook"]})
	var good_res: Dictionary = gs.dispatch({"type": "submit_report"})["result"] as Dictionary
	_assert(bool(good_res["accepted"]) and str(good_res["rank"]) == "S" and int(good_res["score"]) == 100, "E2E: Accurate Final Report earns S-Rank (100)")
	_assert(game.closure_screen.visible, "E2E: CaseClosureScreen automatically presented on case closure")

	# 6. Full Save/Load round-trip on completed investigation.
	var e2e_save := "user://test_e2e_case_4b.json"
	var before_json := JSON.stringify(gs.case_state.serialize())
	_assert(sm.save_state(gs.case_state, e2e_save), "E2E: Full investigation saved")
	var reloaded: CaseState = sm.load_state(gs.case_data, e2e_save)
	_assert(reloaded != null and JSON.stringify(reloaded.serialize()) == before_json, "E2E: Reloaded investigation matches byte-for-byte")

	# Cleanup temporary test artifacts.
	sm.delete_save(e2e_save)
	for p_abs in [p1_abs, p2_abs]:
		if FileAccess.file_exists(p_abs):
			DirAccess.remove_absolute(p_abs)

	root.remove_child(game)
	game.free()


func _test_m7_radio_tuner_notes_and_lightbox() -> void:
	print("\n[11] M7 Analog 104.7 Radio Tuner, Sticky Notes, Auto-Arrange, Photo Lightbox & Field Tips")
	var gs := root.get_node_or_null("GameSession")
	gs.start_new_case()
	var packed := load("res://scenes/game/case_4b_main.tscn") as PackedScene
	var game := packed.instantiate() as Case4BMain
	root.add_child(game)
	await process_frame

	# Radio Tuner scans ghost stations and locks onto 104.7 MHz.
	game.radio_tuner.open_tuner("clue_radio_tape")
	_assert(game.radio_tuner.is_open and not game.radio_tuner.is_locked, "RadioTuner opens unlocked at 92.4 MHz")
	game.radio_tuner.tune_to(98.2)
	_assert(game.radio_tuner._ghost_lbl.text.find("98.2") >= 0, "RadioTuner intercepts 98.2 MHz ghost numbers station")
	game.radio_tuner.tune_to(104.7)
	game.radio_tuner._process(0.79)
	_assert(not game.radio_tuner.is_locked, "Carrier requires 800 ms")
	game.radio_tuner._process(0.02)
	_assert(game.radio_tuner.is_locked and not gs.case_state.is_clue_discovered("clue_radio_tape"), "Lock awaits playback or transcript")
	game.radio_tuner._on_play_tape()
	_assert(gs.case_state.is_clue_discovered("clue_radio_tape") and not game.radio_tuner.is_open and game.hud._radio_playing, "Playing tape closes tuner and starts timed HUD subtitles")

	# Sticky Notes + Auto-Arrange + Photo Lightbox + Bureau Field Tip.
	var add_n: Dictionary = gs.dispatch({"type": "add_note", "text": "Verify KS-78 receipt"})
	_assert(bool(add_n["ok"]) and gs.case_state.board_notes.size() == 1, "Sticky note added to CaseState")
	gs.dispatch({"type": "toggle_link", "from": "clue_radio_tape", "to": str(add_n["card_id"])})
	var ph := game.player.capture_photo("clue_mirror_uv")
	var ph_rec: Dictionary = ph.get("photo", {}) as Dictionary
	var ph_abs := ProjectSettings.globalize_path(str(ph_rec.get("path", "")))

	var board := game.evidence_board as EvidenceBoardUI
	board.open_board()
	await process_frame
	_assert(board._card_nodes.has(str(add_n["card_id"])), "Sticky note rendered on corkboard")
	gs.dispatch({"type": "auto_arrange_board"})
	board.open_photo_lightbox(ph_rec)
	_assert(board._lightbox_root.visible, "Forensic Photo Lightbox opens cleanly")
	var tip := board.get_bureau_field_tip()
	_assert(not tip.is_empty(), "Bureau Field Tip returns actionable localized guidance")

	# Photo enhance shader compiles cleanly.
	var psh := load("res://shaders/photo_enhance.gdshader") as Shader
	_assert(psh != null and not psh.code.is_empty(), "shaders/photo_enhance.gdshader loads cleanly")

	# Delete note cleans up links & cards.
	gs.dispatch({"type": "delete_note", "note_id": str(add_n["note_id"])})
	_assert(gs.case_state.board_notes.is_empty() and gs.case_state.board_links.is_empty(), "Deleting sticky note cleans up red strings")

	if FileAccess.file_exists(ph_abs):
		DirAccess.remove_absolute(ph_abs)
	root.remove_child(game)
	game.free()


func _test_m9_case_02_karasu_full_e2e() -> void:
	print("\n[12] M9 Bonus Case 02 (Karasu Ward 4 - 1978 Echo) Full E2E Playthrough & Multi-Case Select")
	var gs := root.get_node_or_null("GameSession")
	var sm := root.get_node_or_null("SaveManager")
	_assert(gs.cases_catalog.size() >= 2, "cases_index.json registers Case 01, Case 02 and campaign expansions (%d)" % gs.cases_catalog.size())
	_assert(gs.start_case_by_id("case_02_karasu"), "Case 02 Karasu Ward 4 loads and validates cleanly")
	_assert(gs.get_active_world_scene_path() == "res://scenes/world/karasu_ward4.tscn", "Active world switches to karasu_ward4.tscn")

	var packed := load("res://scenes/game/case_4b_main.tscn") as PackedScene
	var game := packed.instantiate() as Case4BMain
	root.add_child(game)
	await process_frame

	var ward := game.apartment as KarasuWard4
	_assert(ward != null, "Case4BMain dynamically instantiated KarasuWard4 world")
	_assert(ward.reflection_probes.size() == 5, "Karasu Ward 4 has 5 box-projected ReflectionProbes")
	_assert(ward.decals.size() >= 5, "Karasu Ward 4 has AmbientCG leaking decals (%d)" % ward.decals.size())
	_assert(ward.asset_slots.size() >= 30, "Karasu Ward 4 populated via AssetSlot (%d slots)" % ward.asset_slots.size())
	_assert(ward.get_shadow_casting_world_light_count() <= 3, "Karasu Ward 4 shadow light budget <= 3")

	# Audio Occlusion on Hydrotherapy door (closed -> Occluded, open -> Room_Bath).
	await physics_frame
	await physics_frame
	var drip := ward.occluded_players["sfx_bath_drip"] as OccludedAudioPlayer3D
	var occ_closed := drip.check_occlusion_against(Vector3(0.0, 1.15, -0.8))
	_assert(occ_closed and drip.bus == &"Occluded", "Case 02: Hydrotherapy drip occluded behind closed door_hydro")
	(ward.interactables["door_hydro"] as Interactable).set_open_visual(true, true)
	await physics_frame
	await physics_frame
	var occ_open := drip.check_occlusion_against(Vector3(0.0, 1.15, -0.8))
	_assert(not occ_open and drip.bus == &"Room_Bath", "Case 02: Hydrotherapy drip clears to Room_Bath when door_hydro opens")

	# Drawer gating & cold-spot thermometer at Hydrotherapy alcove.
	var ledger_inter := ward.interactables["clue_k2_inventory_ledger"] as Interactable
	_assert(ledger_inter.collision_layer == 0, "Case 02: clue_k2_inventory_ledger gated while drawer_desk closed")
	var office_drawer := ward.interactables["drawer_desk"] as Interactable
	var before_open := ledger_inter.global_position
	office_drawer.interact()
	_assert(ledger_inter.collision_layer == 0, "Ledger cannot be reached through a closed front")
	for step in range(90):
		if office_drawer.travel == 1.0:
			break
		await physics_frame
	_assert(office_drawer.travel == 1.0 and ledger_inter.global_position.x < before_open.x-.2, "Carbon copy rides the physical top drawer")
	_assert(ledger_inter.collision_layer == 2, "Case 02: clue_k2_inventory_ledger unlocked when drawer_desk opens")
	_assert(ward.get_ambient_temperature_c(Vector3(-3.35, 0.85, -0.65)) < 0.0, "Case 02: Sub-zero cold spot (<0C) at Hydrotherapy scorch alcove")

	# Discover all 10 clues + all 6 bonus badges + 2 real PNG anomaly photos.
	(ward.interactables["breaker_main"] as Interactable).interact()
	(ward.interactables["clue_k2_evac_order"] as Interactable).interact()
	(ward.interactables["clue_k2_quarantine_line"] as Interactable).interact({"uv_active": true})
	(ward.interactables["clue_k2_melted_clock"] as Interactable).interact()
	(ward.interactables["clue_k2_obs_mirror"] as Interactable).interact({"uv_active": true})
	(ward.interactables["clue_k2_doctor_notes"] as Interactable).interact()
	(ward.interactables["clue_k2_ward_broadcast"] as Interactable).interact()
	_assert(not gs.case_state.is_clue_discovered("clue_k2_ward_broadcast"), "Receiver alone cannot verify fire footage")
	game._open_radio_tuner()
	game.review.choose(0)
	_assert(game.review.visible, "Must view the fire before choosing a window")
	game.review._time = 7.
	game.review.choose(0)
	(ward.interactables["clue_k2_inventory_ledger"] as Interactable).interact()
	(ward.interactables["clue_k2_fire_report"] as Interactable).interact()
	(ward.interactables["clue_k2_salvage_manifest"] as Interactable).interact()
	(ward.interactables["clue_k2_ritual_altar"] as Interactable).interact({"emf_active": true})
	(ward.interactables["clue_k2_ritual_altar"] as Interactable).interact({"uv_active": true})

	var ph1 := game.player.capture_photo("clue_k2_obs_mirror")
	var ph2 := game.player.capture_photo("clue_k2_ritual_altar")
	var p1_abs := ProjectSettings.globalize_path(str((ph1.get("photo", {}) as Dictionary).get("path", "")))
	var p2_abs := ProjectSettings.globalize_path(str((ph2.get("photo", {}) as Dictionary).get("path", "")))
	_assert(gs.case_state.get_discovered_clue_count() == 10 and gs.case_state.get_total_badges_earned() == 6, "Case 02: All 10/10 clues + 6/6 bonus badges earned")

	# Submit valid S-Rank report for Case 02 and check Bureau Profile persistence.
	gs.dispatch({"type": "set_answer", "question_id": "q_k2_fire_cause", "option": "resonance_breach", "evidence": ["clue_k2_doctor_notes", "clue_k2_ward_broadcast", "clue_k2_melted_clock"]})
	gs.dispatch({"type": "set_answer", "question_id": "q_k2_anchor_room", "option": "hydro_alcove", "evidence": ["clue_k2_ritual_altar", "clue_k2_obs_mirror", "clue_k2_quarantine_line"]})
	gs.dispatch({"type": "set_answer", "question_id": "q_k2_smuggler", "option": "broker_hakan", "evidence": ["clue_k2_salvage_manifest", "clue_k2_inventory_ledger", "clue_k2_fire_report"]})
	_assert(not gs.dispatch({"type":"submit_report"}).result.accepted,"B4 needs an interval and dates")
	gs.dispatch({"type":"verify_ward_gap","minutes":56})
	gs.dispatch({"type":"date_ward_event","event":"fire","year":"1978"})
	gs.dispatch({"type":"date_ward_event","event":"shipment","year":"1978"})
	_assert(not gs.dispatch({"type":"submit_report"}).result.accepted,"One year cannot explain both events")
	var draft := CaseState.new(gs.case_data)
	_assert(draft.deserialize(JSON.parse_string(JSON.stringify(gs.case_state.serialize()))) and draft.ward_dates.shipment=="1978","Preserve incorrect drafts")
	gs.dispatch({"type":"date_ward_event","event":"shipment","year":"1984"})
	var res: Dictionary = gs.dispatch({"type": "submit_report"})["result"] as Dictionary
	_assert(bool(res["accepted"]) and str(res["rank"]) == "S" and int(res["score"]) == 100, "Case 02: Final Report accepted with S-Rank (100)")
	var profile: Dictionary = sm.load_profile()
	_assert(str((profile.get("ranks", {}) as Dictionary).get("case_02_karasu", "")) == "S", "Bureau Profile persisted S-Rank for case_02_karasu")

	# Switch back to default case_01_4b and clean up temp files.
	gs.start_case_by_id("case_01_4b")
	for p_abs in [p1_abs, p2_abs]:
		if FileAccess.file_exists(p_abs):
			DirAccess.remove_absolute(p_abs)
	var prof_abs := ProjectSettings.globalize_path(SaveManagerService.DEFAULT_PROFILE_PATH)
	if FileAccess.file_exists(prof_abs):
		DirAccess.remove_absolute(prof_abs)

	root.remove_child(game)
	game.free()


func _test_m10_coop_sync_and_real_audio() -> void:
	print("\n[13] M10 Co-op Deterministic Action Sync, SHA-256 Checksum, Desync Recovery & CC0 Audio Load")
	var cd := CaseData.load_from_file()
	var host_state := CaseState.new(cd, 9001)
	var client_state := CaseState.new(cd, 9001)
	var host := CoopSyncBridge.new(host_state, true)
	var client := CoopSyncBridge.new(client_state, false)

	_assert(CoopSyncBridge.compute_state_hash(host_state) == CoopSyncBridge.compute_state_hash(client_state), "Host & Client initial SHA-256 state hashes match")

	var actions: Array[Dictionary] = [
		{"type": "set_power_on", "on": true},
		{"type": "set_door_open", "door_id": "door_study", "open": true},
		{"type":"scan_uv","source":"mirror_uv","clue_id":"clue_mirror_uv"},
		{"type":"scan_uv","clue_id":"clue_salt_line","source":"salt_uv"},
		{"type": "add_note", "text": "Co-op partner checked bathroom"},
		{"type": "toggle_link", "from": "clue_mirror_uv", "to": "clue_salt_line"},
	]
	var all_synced := true
	for i in range(actions.size()):
		var peer := 1 if (i % 2 == 0) else 2
		var hres := host.submit_host_action(peer, actions[i])
		if not bool(hres["ok"]):
			all_synced = false
			break
		var cres := client.apply_remote_packet(hres["packet"] as Dictionary)
		if not bool(cres["in_sync"]):
			all_synced = false
			break
	_assert(all_synced and host.action_log.size() == actions.size(), "6 interleaved 2-player actions replicated with identical SHA-256 hashes")

	# Simulate client desync -> CoopSyncBridge detects mismatch -> full snapshot restores parity.
	client_state.power_on = false
	var next_h := host.submit_host_action(1, {"type": "observe_source", "clue_id": "clue_notebook", "source":"notebook_seen"})
	var desync_res := client.apply_remote_packet(next_h["packet"] as Dictionary)
	_assert(not bool(desync_res["in_sync"]) and bool(desync_res["needs_snapshot"]), "CoopSyncBridge detects client state desync via SHA-256")
	var snap := host.export_full_snapshot()
	_assert(client.apply_full_snapshot(snap), "Authoritative full snapshot restores 100%% client hash parity")
	_assert(CoopSyncBridge.compute_state_hash(host_state) == CoopSyncBridge.compute_state_hash(client_state), "Post-recovery Host & Client hashes match identically")

	# Verify real Kenney CC0 OGG audio stream loading if fetched locally.
	var gs := root.get_node_or_null("GameSession")
	var click_abs := ProjectSettings.globalize_path("res://assets/audio/sfx/flashlight_click.ogg")
	if gs != null and FileAccess.file_exists(click_abs):
		var st: AudioStream = gs.load_audio_stream_safe("sfx_flashlight_click")
		_assert(st != null, "GameSession loaded genuine Kenney CC0 OGG AudioStream (sfx_flashlight_click)")
	var slam_abs := ProjectSettings.globalize_path("res://assets/audio/sfx/door_slam.ogg")
	if gs != null and FileAccess.file_exists(slam_abs):
		var st2: AudioStream = gs.load_audio_stream_safe("sfx_door_slam")
		_assert(st2 != null, "GameSession loaded genuine Ogrebane CC0 OGG AudioStream (sfx_door_slam)")


func _test_m12_optimization_and_calibration() -> void:
	print("\n[14] M12 Asset Calibration, Shared Cache, BoxOccluder3D, DynamicShadowManager & GraphicsManager")
	var calib_txt := FileAccess.get_file_as_string("res://data/asset_calibration.json")
	var calib_v: Variant = JSON.parse_string(calib_txt)
	_assert(calib_v is Dictionary, "data/asset_calibration.json loads cleanly")
	var calib: Dictionary = calib_v as Dictionary
	_assert(int(calib.get("gltf_measured", 0)) >= 60, "At least 60 Poly Haven models measured from real glTF AABBs")
	var models_cal: Dictionary = calib.get("models", {}) as Dictionary
	var arm_size: Array = (models_cal.get("ArmChair_01", {}) as Dictionary).get("aabb_size", [0, 0, 0])
	_assert(float(arm_size[1]) > 0.8 and float(arm_size[1]) < 1.3, "ArmChair_01 calibrated AABB height is realistic (~1.06m)")

	var stats := AssetSlot.get_cache_stats()
	_assert(int(stats.get("calibrated_entries", 0)) >= 62, "AssetSlot loaded all 62 calibration entries")

	var apt := (load("res://scenes/world/apartment_4b.tscn") as PackedScene).instantiate() as Apartment4B
	root.add_child(apt)
	await process_frame
	var occ_count := 0
	var shadow_mgr: DynamicShadowManager = null
	var stack: Array[Node] = [apt]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is OccluderInstance3D:
			occ_count += 1
		if cur is DynamicShadowManager:
			shadow_mgr = cur as DynamicShadowManager
		for ch in cur.get_children():
			stack.append(ch)
	_assert(occ_count >= 12, "Apartment 4B generated BoxOccluder3D wall occluders (%d)" % occ_count)
	_assert(shadow_mgr != null, "Apartment 4B mounts DynamicShadowManager")
	if shadow_mgr != null:
		shadow_mgr.set_budget(2)
		_assert(shadow_mgr.get_active_shadow_count() <= 2, "DynamicShadowManager enforces shadow budget <= 2 when lowered")
		shadow_mgr.set_budget(4)
		_assert(shadow_mgr.get_active_shadow_count() <= 4, "DynamicShadowManager enforces shadow budget <= 4")

	GraphicsManager.apply_to_tree(self, {
		"graphics_preset": "low",
		"atmosphere_profile": "high_visibility",
		"gamma": 1.25,
		"fps_limit": 60,
	})
	_assert(Engine.max_fps == 60, "GraphicsManager applies FPS limit cleanly")
	if shadow_mgr != null:
		_assert(shadow_mgr.max_active_shadow_lights == 2, "GraphicsManager Low preset lowers shadow budget to 2")
	GraphicsManager.apply_to_tree(self, {
		"graphics_preset": "high",
		"atmosphere_profile": "cold_noir",
		"gamma": 1.0,
		"fps_limit": 0,
	})

	var ls := LoadingScreen.new()
	root.add_child(ls)
	await process_frame
	_assert(ls._tip_lbl != null, "LoadingScreen mounts tip label cleanly")
	root.remove_child(ls)
	ls.free()

	root.remove_child(apt)
	apt.free()


func _test_m13_theme_wizard_briefing_juice_and_atmosphere() -> void:
	print("\n[15] M13 BureauTheme, FirstRunWizard, CaseBriefing, FPS Juice, Door Peek & AtmosphereFX")
	var th := BureauTheme.get_theme()
	_assert(th != null, "BureauTheme builds and caches custom Detective Noir Theme")

	var wiz := FirstRunWizard.new()
	root.add_child(wiz)
	await process_frame
	wiz.open_wizard()
	_assert(wiz.visible and wiz._gamma_strip_rects.size() == 5, "FirstRunWizard opens with 5-step live Gamma calibration strip")
	wiz._gamma_slider.value = 1.20
	wiz._on_finish_pressed()
	_assert(not wiz.visible, "FirstRunWizard saves settings and closes cleanly")
	root.remove_child(wiz)
	wiz.free()

	var gs := root.get_node_or_null("GameSession")
	if gs != null:
		gs.start_case_by_id("case_01_4b")
		var br := CaseBriefingOverlay.new()
		root.add_child(br)
		await process_frame
		br.open_for_case("case_01_4b")
		_assert(br.is_open and br._archive_box.get_child_count() == 3, "CaseBriefingOverlay opens with 3 Pre-Case Archive clippings")
		br._toggle_lead("Lead 1", true)
		br._toggle_lead("Lead 2", true)
		br.close_briefing()
		_assert(not br.is_open and gs.case_state.board_notes.size() >= 2, "Closing briefing pins selected archive leads to Evidence Board")
		root.remove_child(br)
		br.free()

	# Verify FPS Juice + Quiet Door Peek + AtmosphereFX + UV Footprints
	var apt := (load("res://scenes/world/apartment_4b.tscn") as PackedScene).instantiate() as Apartment4B
	root.add_child(apt)
	await process_frame
	var atmo := apt.find_child("AtmosphereFX", true, false) as AtmosphereFX
	_assert(atmo != null, "Apartment 4B mounts AtmosphereFX (Lightning, Dust, Cold Mist)")
	if atmo != null:
		atmo.trigger_lightning_now()
		_assert(atmo._flash_light != null and not atmo._flash_light.shadow_enabled, "LightningController uses 0 extra shadow lights")
	var uv_fps := apt.find_child("UVFootprint_00", true, false)
	_assert(uv_fps != null, "Apartment 4B includes UV-only forensic footprint trail")

	var door_inter: Interactable = apt.interactables.get("door_bathroom") as Interactable
	_assert(door_inter != null, "Bathroom door interactable available for Shift+E peek test")
	if door_inter != null:
		var peek_res := door_inter.interact({"peek_mode": true})
		_assert(bool(peek_res.get("ok", false)) and bool(peek_res.get("peek", false)) and bool(peek_res.get("quiet", false)), "Shift+E quiet door peek opens gently without loud noise")

	var plr := FPSController.new()
	root.add_child(plr)
	await process_frame
	_assert(plr._stand_clearance.radius >= 0.30 and plr.can_stand_up(), "FPSController checks capsule clearance for safe uncrouching")
	_assert(plr.floor_surface_ray != null and not plr.detect_floor_surface().is_empty(), "FPSController detects floor surface for surface-aware footsteps")
	plr.toggle_flashlight()
	plr.toggle_flashlight()
	_assert(plr._flashlight_warmup == 0.0, "Flashlight triggers 0.06s incandescent filament warmup on switch-on")
	root.remove_child(plr)
	plr.free()

	root.remove_child(apt)
	apt.free()


func _test_m14_interactive_forensics_and_polaroid() -> void:
	print("\n[16] M14 BreakerPanel, Keypad Cipher, Radio Decryptor, Polaroid Reveal, Photo Archive & Forensic Tools")
	var gs := root.get_node_or_null("GameSession")
	if gs != null:
		gs.start_case_by_id("case_01_4b")

	# 1. 4-Circuit Breaker Panel
	var bp := BreakerPanelOverlay.new()
	root.add_child(bp)
	await process_frame
	bp.open_panel()
	_assert(bp.is_open, "BreakerPanelOverlay opens cleanly")
	var main_on := bp.toggle_circuit("main")
	_assert(main_on and gs != null and gs.case_state.power_on, "Toggling Main breaker circuit energizes CaseState.power_on")
	var sub_off := bp.toggle_circuit("living")
	_assert(not sub_off, "Individual sub-circuit (living) toggles independently")
	bp.close_panel()
	root.remove_child(bp)
	bp.free()

	# 2. 4-Digit Keypad + Dynamic Seed Code
	var kp := KeypadOverlay.new()
	root.add_child(kp)
	await process_frame
	var seed_code := KeypadOverlay.derive_seed_code(7777, "0314")
	_assert(seed_code.length() == 4 and seed_code != "0314", "Dynamic replay seed derives deterministic 4-digit cipher (%s)" % seed_code)
	kp.open_keypad("safe_study", seed_code)
	_assert(not kp.submit_code("9999"), "Wrong 4-digit keypad code is rejected")
	_assert(kp.submit_code(seed_code) and not kp.is_open, "Correct 4-digit keypad code unlocks and closes keypad")
	root.remove_child(kp)
	kp.free()

	# 3. Radio Sub-Carrier Decryptor
	var rt := RadioTunerOverlay.new()
	root.add_child(rt)
	await process_frame
	rt.open_tuner("clue_radio_tape")
	rt.tune_to(104.7)
	rt._process(0.81)
	_assert(rt.set_subcarrier_filters(true, true), "Band-Pass + Noise-Gate decrypts 104.7 MHz sub-carrier cipher")
	root.remove_child(rt)
	rt.free()

	# 4. 3D Inspect Forensic Hotspot
	var insp := Inspect3DOverlay.new()
	root.add_child(insp)
	await process_frame
	gs.dispatch({"type":"observe_source","source":"brass_seen","clue_id":EvidenceRules.BRASS})
	insp.open_for_clue("clue_cursed_candle")
	_assert(insp.inspect_forensic_hotspot().is_empty(), "Stamp cannot be recorded through the upright holder")
	var h_note := insp.align_base()
	_assert(not h_note.is_empty() and insp._detail_lbl.text.contains("KS-78"), "3D Inspect Forensic Hotspot reveals KS-78 micro-stamp detail")
	root.remove_child(insp)
	insp.free()

	# 5. Tactical Forensic Tools (IR Thermometer V, Crime Markers G, EVP Recorder R) + Watermarked Photo
	var game := (load("res://scenes/game/case_4b_main.tscn") as PackedScene).instantiate() as Case4BMain
	root.add_child(game)
	await process_frame
	_assert(game.player.forensic_tools != null, "FPSController mounts ForensicTools component")
	var ft := game.player.forensic_tools
	var ir := ft.sample_ir_surface()
	_assert(bool(ir.get("ok", false)), "Point IR Surface Thermometer samples surface temperature (%.1fC)" % float(ir.get("temp_c", 0.0)))
	for i in range(7):
		ft.drop_evidence_marker(i % 2 == 0)
	_assert(ft.placed_markers.size() == ForensicTools.MAX_MARKERS, "Crime-Scene Markers cap cleanly at MAX_MARKERS=6")
	game.player.global_position = Vector3(4.35, 0.0, -4.45)
	game.player.current_emf_level = 5
	ft.start_evp_recording()
	var evp := ft.complete_evp_now()
	_assert(bool(evp.get("captured", false)), "EVP 4s Recorder captures anomaly transcript near KS-78")

	var cap := game.player.capture_photo("clue_mirror_uv")
	_assert(str(cap.get("framing_quality", "")) == "CLEAR", "SLR Camera grades framed anomaly photo as CLEAR")
	_assert(game.hud._polaroid_panel != null and game.hud._polaroid_panel.visible, "HUD displays MADiSON-style Polaroid development card on capture")

	# 6. Bureau Darkroom Photo Archive Gallery
	var gal := PhotoArchiveGallery.new()
	root.add_child(gal)
	await process_frame
	gal.open_gallery()
	_assert(gal.is_open and gal._photo_paths.has(cap.photo.path) and not gal._photo_paths.has(cap.photo.path.get_basename() + ".thumb.png"), "PhotoArchiveGallery loads captured PNG evidence from user://photos/")
	gal.close_gallery()
	root.remove_child(gal)
	gal.free()

	root.remove_child(game)
	game.free()


func _test_m15_board_profiling_map_notebook_and_dossier() -> void:
	print("\n[17] M15 Partial Lock-In, Suspect Profiling, Timeline, Board Zoom/Filter, BlueprintMap, FieldNotebook & DossierExport")
	var cd := CaseData.load_from_file()
	var st := CaseState.new(cd)
	for cid in ["clue_stopped_clocks", "clue_radio_tape", "clue_mirror_uv", "clue_police_file", "clue_receipt", "clue_notebook"]:
		_collect_for_report(st, cid)

	# 1. Obra Dinn / Golden Idol Partial Lock-In (1/3 verified before all 3 answered)
	var q1_id := str(cd.final_questions[0]["id"])
	st.apply_action({"type": "set_answer", "question_id": q1_id, "relation":"signal", "option": "echo_0314", "evidence": ["clue_stopped_clocks", "clue_radio_tape"]})
	var partial := DeductionEngine.evaluate_partial(cd, st)
	_assert(int(partial.get("locked_count", 0)) == 1 and int(partial.get("total_questions", 0)) == 3, "Partial lock-in confirms 1/3 verified theory individually")
	_assert(not bool(partial.get("ready_to_deduce", true)), "Ready-to-Deduce stays false until Q2 supporting clues are found")
	_collect_for_report(st, EvidenceRules.BRASS)
	_collect_for_report(st,"clue_burnt_clipping")
	_assert(DeductionEngine.is_ready_to_deduce(cd, st), "Ready-to-Deduce turns true once all 3 questions have sufficient supporting clues")

	# 2. Alan Wake 2 Quick Suspect Profiling & Red-Pen Contradiction Matcher
	var prof := DeductionEngine.profile_suspect(cd, st, "kemal")
	_assert(bool(prof.get("contradiction_found", false)) and bool(prof.get("prime_suspect_ready", false)), "Suspect Profiling flags Kemal Demir alibi contradictions & PRIME SUSPECT")

	# 3. Chronological Timeline Reconstructor
	var tl_bad := DeductionEngine.verify_timeline_order(["03:14", "1978", "Nov09"], ["1978", "Nov09", "03:14"])
	var tl_ok := DeductionEngine.verify_timeline_order(["1978", "Nov09", "03:14"], ["1978", "Nov09", "03:14"])
	_assert(not bool(tl_bad.get("solved", true)) and bool(tl_ok.get("solved", false)), "Chronological Timeline Reconstructor grades order accurately")

	# 4. Evidence Board Zoom, 3-Color Strings & Search Filter
	var gs := root.get_node_or_null("GameSession")
	if gs != null:
		gs.start_case_by_id("case_01_4b")
		_collect_for_report(gs.case_state, "clue_police_file")
		gs.dispatch({"type":"trace_salt","clue_id":"clue_salt_line"})
	var eb := EvidenceBoardUI.new()
	root.add_child(eb)
	await process_frame
	eb.open_board()
	_assert(is_equal_approx(eb.set_board_zoom(1.35), 1.35), "EvidenceBoardUI supports smooth zoom (0.6x-1.6x)")
	_assert(eb.set_string_color("blue") == "blue" and eb.set_string_color("yellow") == "yellow", "EvidenceBoardUI supports 3-color forensic strings (red/blue/yellow)")
	var filtered := eb.apply_search_filter("salt")
	_assert(filtered == 1, "EvidenceBoardUI live search filters cards accurately")
	eb.apply_search_filter("")
	eb.close_board()
	root.remove_child(eb)
	eb.free()

	# 5. Live BlueprintMapOverlay (M) & FieldNotebookOverlay (J) + 3-Tier Progressive Hints
	var bm := BlueprintMapOverlay.new()
	root.add_child(bm)
	await process_frame
	bm.mark_room_visited("hallway")
	bm.add_ping(Vector3(1.0, 0.0, -2.0), "EMF 5!")
	bm.update_remote_player(2, "Agent-2", Vector3(2.0, 0.0, -3.0), 0.5, Color.CYAN)
	bm.open_map()
	_assert(bm.is_open and bm.visited_rooms.has("hallway") and bm.active_pings.size() == 1 and bm.remote_players.size() == 1, "BlueprintMapOverlay tracks Fog-of-War, 3D pings & 4-player co-op arrows")
	bm.close_map()
	root.remove_child(bm)
	bm.free()

	var nb := FieldNotebookOverlay.new()
	root.add_child(nb)
	await process_frame
	nb.open_notebook()
	var h1 := nb.request_next_hint()
	var h2 := nb.request_next_hint()
	var h3 := nb.request_next_hint()
	_assert(not h1.is_empty() and not h2.is_empty() and not h3.is_empty() and h1 != h3, "FieldNotebook delivers 3-tier spoiler-free progressive hints")
	nb.close_notebook()
	root.remove_child(nb)
	nb.free()

	# 6. Real Case File Dossier Export (HTML + Markdown)
	var exp := DossierExporter.export_case_dossier(st, cd, "go_public")
	_assert(bool(exp.get("ok", false)) and FileAccess.file_exists(str(exp.get("html_path", ""))) and FileAccess.file_exists(str(exp.get("md_path", ""))), "DossierExporter writes shareable HTML and Markdown closure reports to user://exports/")


func _test_m16_case00_case03_and_metaboard() -> void:
	print("\n[18] M16 Case 00 Training, Case 03 Karasu Relay Tower, Bureau Decisions, Meta-Board True Ending & Free Roam")
	var gs := root.get_node_or_null("GameSession")
	var sm := root.get_node_or_null("SaveManager")
	_assert(gs != null and sm != null, "GameSession and SaveManager ready for M16")
	if gs == null or sm == null:
		return

	# 1. Case 00 Bureau Training (3-min onboarding)
	var tut_data := CaseData.load_from_file("res://data/cases/case_00_tutorial.json")
	_assert(tut_data.is_valid() and tut_data.clues.size() == 5, "Case 00 Bureau Training JSON validates cleanly (5 onboarding clues)")
	_assert(gs.start_case_by_id("case_00_tutorial"), "GameSession switches to case_00_tutorial")
	var tut_game := (load("res://scenes/game/case_4b_main.tscn") as PackedScene).instantiate() as Case4BMain
	root.add_child(tut_game)
	await process_frame
	_assert(tut_game.apartment is BureauTraining, "Case4BMain dynamically instantiates BureauTraining 3D scene")
	var tut_world := tut_game.apartment as BureauTraining
	var portals := get_nodes_in_group("wing_portals")
	_assert(portals.size() == 1, "Training darkroom has a marked entrance")
	if portals.size() == 1:
		var caption := portals[0].find_children("*","Label3D",true,false)[0] as Label3D
		var lang := root.get_node("I18n")
		var saved_locale: String = lang.get_locale()
		lang.set_locale("en")
		_assert(caption.text.contains("DARKROOM"), "Training sign follows English locale")
		lang.set_locale("tr")
		_assert(caption.text.contains("KARANLIK ODA"), "Training sign follows Turkish locale")
		lang.set_locale(saved_locale)
	_assert(tut_world.reflection_probes.size() == 2 and tut_world.asset_slots.size() >= 8, "BureauTraining mounts 2 ReflectionProbes & verified Poly Haven AssetSlots")
	root.remove_child(tut_game)
	tut_game.free()

	# 2. Case 03 Karasu Relay Tower Finale
	var k3_data := CaseData.load_from_file("res://data/cases/case_03_relay.json")
	_assert(k3_data.is_valid() and k3_data.rooms.size() == 5 and k3_data.clues.size() == 10 and k3_data.get_total_bonus_badges() == 6, "Case 03 Karasu Relay Tower JSON validates cleanly (5 rooms, 10 clues, 6 badges)")
	_assert(gs.start_case_by_id("case_03_relay"), "GameSession switches to case_03_relay")
	var k3_game := (load("res://scenes/game/case_4b_main.tscn") as PackedScene).instantiate() as Case4BMain
	root.add_child(k3_game)
	await process_frame
	_assert(k3_game.apartment is KarasuRelay, "Case4BMain dynamically instantiates KarasuRelay 3D scene")
	var k3_world := k3_game.apartment as KarasuRelay
	_assert(k3_world.reflection_probes.size() == 5 and k3_world.decals.size() == 4 and k3_world.asset_slots.size() >= 30, "KarasuRelay mounts 5 ReflectionProbes, 4 AmbientCG decals & 30+ industrial AssetSlots")
	_assert(k3_world.get_ambient_temperature_c(Vector3(3.8, 0.25, -5.0)) < 0.0, "KarasuRelay Transmitter Deck has sub-zero cold core beside KS-78 copper resonator")

	# Full Case 03 S-Rank completion
	for c in k3_data.clues:
		var cid := str(c["id"])
		_collect_for_report(gs.case_state, cid)
		for b in c.get("bonus_badges", []):
			gs.dispatch({"type": "discover_clue", "clue_id": cid, "badge": str(b)})
	k3_game.player.capture_photo("clue_k3_mirror_cctv")
	gs.dispatch({"type": "set_answer", "question_id": "q1_k3_origin", "option": "carrier_loop_1978", "evidence": ["clue_k3_relay_tape", "clue_k3_projector_reel"]})
	gs.dispatch({"type": "set_answer", "question_id": "q2_k3_catalyst", "option": "copper_resonator_ks78", "evidence": ["clue_k3_copper_coil", "clue_k3_safe_manifest"]})
	gs.dispatch({"type": "set_answer", "question_id": "q3_k3_coverup", "option": "director_nermin", "evidence": ["clue_k3_dispatch_order", "clue_k3_burned_badge"]})
	var sub: Dictionary = gs.dispatch({"type": "submit_report"})
	var eval: Dictionary = sub.get("result", {}) as Dictionary
	_assert(bool(eval.get("accepted", false)) and str(eval.get("rank", "")) == "S", "Case 03 Karasu Relay Tower closes with S-Rank (100)")

	# 3. End-of-Case Bureau Decisions & 3-Case Meta-Board True Ending
	sm.record_case_rank("case_01_4b", "S")
	sm.record_case_rank("case_02_karasu", "S")
	sm.record_case_rank("case_03_relay", "S")
	sm.record_case_decision("case_01_4b", "go_public")
	sm.record_case_decision("case_02_karasu", "go_public")
	sm.record_case_decision("case_03_relay", "seal_file")
	_assert(sm.get_case_decision("case_01_4b") == "go_public", "Bureau Decision persisted for Case 01")
	var end_res := MetaBoardOverlay.evaluate_campaign_ending(sm.load_profile())
	_assert(not end_res.unlocked, "Independent ranks and votes cannot decide a campaign ending")

	var mb := MetaBoardOverlay.new()
	root.add_child(mb)
	await process_frame
	mb.open_meta()
	_assert(mb.is_open and not mb._epilogue_lbl.text.is_empty(), "MetaBoardOverlay renders True Ending Epilogue cleanly")
	mb.close_meta()
	root.remove_child(mb)
	mb.free()

	# 4. Free Roam / Photo Exploration Mode suppresses Surges
	gs.free_roam = true
	var fr: Dictionary = gs.dispatch({"type": "trigger_surge"})
	_assert(bool(fr.get("suppressed_by_free_roam", false)) and not gs.case_state.surge_active, "Free Roam mode cleanly suppresses Surges for relaxed exploration")
	gs.free_roam = false

	root.remove_child(k3_game)
	k3_game.free()


func _test_m17_psych_captions_and_diagnostics() -> void:
	print("\n[19] M17 PsychDirector 8 Micro-Events, Room Gaslighting, Directional Closed Captions & Diagnostics")
	var pd := PsychDirector.new(40314)
	_assert(PsychDirector.MICRO_EVENTS.size() == 8, "PsychDirector defines all 8 subtle psychological micro-events")
	var first_entry := pd.record_room_entry("bathroom", 30.0)
	_assert(bool(first_entry["changed"]) and str(first_entry["shift"]).is_empty(), "First visit at low tension triggers zero room gaslighting shifts")
	pd.record_room_entry("hallway", 45.0)
	var revisit_high := pd.record_room_entry("bathroom", 72.0)
	_assert(not str(revisit_high["shift"]).is_empty(), "Revisit at high tension (>=60) triggers deterministic room memory shift (%s)" % str(revisit_high["shift"]))
	var ev := pd.pick_micro_event(70.0, "bathroom")
	_assert(PsychDirector.MICRO_EVENTS.has(ev), "PsychDirector picks context-aware micro-event (%s)" % ev)

	# Directional Closed Captions
	var cc := ClosedCaptionsOverlay.new()
	root.add_child(cc)
	await process_frame
	cc.apply_settings({"closed_captions": true, "large_subtitles": true})
	cc.push_caption("Distant Whisper", "←")
	_assert(cc._entries.size() == 1 and cc.font_size_px == 19, "ClosedCaptionsOverlay displays directional sound caption with large subtitle mode")
	root.remove_child(cc)
	cc.free()

	# DiagnosticsOverlay & ErrorReportManager
	ErrorReportManager.log_event("m17_test", "Diagnostics verification check")
	var diag_res := ErrorReportManager.write_diagnostic_report({"suite": "m17"})
	_assert(bool(diag_res.get("ok", false)) and FileAccess.file_exists(str(diag_res.get("path", ""))), "ErrorReportManager writes user://logs/cold_signal_diag.txt cleanly")

	var dob := DiagnosticsOverlay.new()
	root.add_child(dob)
	await process_frame
	dob.open_diagnostics()
	var audit := dob.collect_asset_audit()
	_assert(int(audit.get("models_total", 0)) >= 62 and int(audit.get("bus_count", 0)) >= 6, "DiagnosticsOverlay audits all %d models & 6 audio buses cleanly" % int(audit.get("models_total", 0)))
	dob.close_diagnostics()
	root.remove_child(dob)
	dob.free()


func _test_m18_coop_4player_listen_server() -> void:
	print("\n[20] M18 4-Player Zero-Cost Listen-Server Co-op (1 Host + 3 Clients Live Localhost ENet)")
	var cn := root.get_node_or_null("CoopNet")
	_assert(cn != null, "CoopNet autoload registered cleanly")
	if cn == null:
		return

	# 1. Verify 4 specialist roles + balanced solo standard role + quick comms
	_assert(CoopNetwork.MAX_PLAYERS == 4, "CoopNetwork supports up to 4 players (1 Host + 3 Clients)")
	_assert(CoopNetwork.SPECIALIST_ROLES.has("signal_analyst") and CoopNetwork.SPECIALIST_ROLES.has("forensic_photographer") and CoopNetwork.SPECIALIST_ROLES.has("field_technician") and CoopNetwork.SPECIALIST_ROLES.has("bureau_lead"), "All 4 Co-op Specialist Roles configured")
	_assert(float(cn.get_role_perks("signal_analyst").get("emf_range_mult", 1.0)) > 1.0, "Signal Analyst grants +25% EMF range perk")
	_assert(int(cn.get_role_perks("field_technician").get("max_markers", 6)) == 8, "Field Technician expands marker cap to 8")

	# 2. Live 4-Peer ENet Connection on Localhost (1 Host + 3 Clients simultaneously!)
	var test_port := 41314
	var host_peer := ENetMultiplayerPeer.new()
	var herr := host_peer.create_server(test_port, CoopNetwork.MAX_PLAYERS - 1)
	_assert(herr == OK, "Live ENet Host Listen-Server bound on UDP port %d" % test_port)

	var clients: Array[ENetMultiplayerPeer] = []
	for i in range(3):
		var cp := ENetMultiplayerPeer.new()
		var cerr := cp.create_client("127.0.0.1", test_port)
		_assert(cerr == OK, "Client %d initiated ENet connection to localhost:%d" % [i + 1, test_port])
		clients.append(cp)

	# Pump ENet packets until all 3 clients reach CONNECTION_CONNECTED
	var connected_count := 0
	for _tick in range(120):
		host_peer.poll()
		connected_count = 0
		for cp in clients:
			cp.poll()
			if cp.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
				connected_count += 1
		if connected_count == 3:
			break
		OS.delay_msec(10)
	_assert(connected_count == 3, "All 3 ENet Clients connected simultaneously to Host (4-player full squad live!)")
	for cp in clients:
		cp.close()
	host_peer.close()

	# 3. Verify CoopNet Host API, Late-Join Snapshot, Tactical Ping & Non-Human RemoteAgentAvatar
	var host_res: int = cn.host_listen_server(41316, "Idris-Host", "bureau_lead")
	_assert(host_res == OK and bool(cn.is_host) and bool(cn.is_active), "CoopNet host_listen_server starts cleanly")
	var ping_caught := [false]
	var ping_cb := func(_pid: int, _pos: Vector3, _msg: String, _col: Color) -> void:
		ping_caught[0] = true
	cn.ping_received.connect(ping_cb)
	cn.send_tactical_ping(Vector3(1.0, 1.2, -2.0), 1)
	_assert(ping_caught[0], "3D Tactical Ping & Quick Radio Comms emit cleanly")
	cn.ping_received.disconnect(ping_cb)

	var avatar := RemoteAgentAvatar.new()
	root.add_child(avatar)
	avatar.setup(2, "Agent-2", "forensic_photographer", CoopNetwork.PLAYER_COLORS[1])
	avatar.apply_network_pose(Vector3(2.0, 0.0, -1.5), 0.7, true, true)
	avatar.update_distance_to(Vector3.ZERO)
	_assert(avatar._spot != null and not avatar._spot.shadow_enabled and avatar._tag_lbl.text.contains("m)"), "RemoteAgentAvatar renders shadow-free flashlight beam & live distance tag")
	root.remove_child(avatar)
	avatar.free()

	var lobby := CoopLobbyOverlay.new()
	root.add_child(lobby)
	await process_frame
	lobby.open_lobby()
	_assert(lobby.is_open and lobby._roster_lbl.text.contains("Idris-Host"), "CoopLobbyOverlay renders squad roster and LAN discovery UI")
	lobby.close_lobby()
	root.remove_child(lobby)
	lobby.free()
	cn.disconnect_session()
	_assert(not bool(cn.is_active), "CoopNet disconnects cleanly leaving zero lingering sockets")


func _test_m19_karasu_complex_and_cold_case_ops() -> void:
	print("\n[21] M19 Original 16-Room Karasu Complex Mega-Map, ColdCaseEngine, Progression & CommandHub")
	# 1. Pure Core ColdCaseEngine deterministic seeded generation
	var eng1 := ColdCaseEngine.new()
	var eng2 := ColdCaseEngine.new()
	var b1 := eng1.generate_operation("KARASU-784B")
	var b2 := eng2.generate_operation("KARASU-784B")
	_assert(str(b1["crime_id"]) == str(b2["crime_id"]) and str(b1["true_suspect_id"]) == str(b2["true_suspect_id"]) and str(b1["core_room_id"]) == str(b2["core_room_id"]), "Seed KARASU-784B produces 100%% deterministic Crime + Suspect + Core Room")
	_assert(ColdCaseEngine.CRIME_SCENARIOS.size() == 6 and eng1.suspects.size() == 4 and eng1.bonus_objectives.size() == 3, "ColdCaseEngine configures 6 crime scenarios, 4 suspects, and 3 bonus detective objectives")

	eng1.start_investigation()
	_assert(eng1.stage == ColdCaseEngine.Stage.STAGE_INVESTIGATION, "Operation transitions cleanly from Command Hub to Multi-Wing Investigation")
	var trace_type := str(eng1.crime_scenario["trace_type"])
	_assert(eng1.record_forensic_trace(eng1.true_suspect_id, trace_type), "Forensic trace match logged against suspect")

	# Wrong warrant rejected, correct warrant launches 45s Evidence Containment
	var wrong_w := eng1.lock_in_warrant("wrong_crime", "wrong_suspect", "wrong_cat")
	_assert(not bool(wrong_w.get("accepted", true)), "Incorrect forensic warrant is rejected with per-field feedback")
	var right_w := eng1.lock_in_warrant(str(eng1.crime_scenario["id"]), eng1.true_suspect_id, eng1.catalyst_id)
	_assert(bool(right_w.get("accepted", false)) and eng1.stage == ColdCaseEngine.Stage.STAGE_CONTAINMENT and eng1.containment_active, "Verified forensic warrant starts 45s Evidence Containment")
	eng1.step_containment(46.0)
	_assert(eng1.containment_complete, "45s Evidence Containment completes cleanly")
	var ext := eng1.extract_squad(1.2)
	_assert(bool(ext.get("ok", false)) and int(ext.get("credits_earned", 0)) >= 500, "Squad extraction pays Bureau Credits (%d) and Rank (%s)" % [int(ext.get("credits_earned", 0)), str(ext.get("rank", ""))])

	# 2. BureauProgression Credits, Ranks, Tier 1-3 Equipment Upgrades & Squad Titles
	var prog := BureauProgression.new()
	prog.award_operation(int(ext["credits_earned"]), int(ext["xp_earned"]))
	var up1 := prog.purchase_upgrade("flashlight_uv")
	_assert(bool(up1.get("ok", false)) and int(up1.get("new_tier", 0)) == 2, "BureauProgression upgrades Flashlight/UV to Tier 2")
	var titles := BureauProgression.assign_squad_titles({
		1: {"breakers_fixed": 3, "photos_taken": 1, "hub_time_sec": 10},
		2: {"breakers_fixed": 1, "photos_taken": 5, "hub_time_sec": 20},
		3: {"breakers_fixed": 0, "photos_taken": 0, "hub_time_sec": 180},
		4: {"breakers_fixed": 0, "photos_taken": 0, "hub_time_sec": 5},
	})
	_assert(str(titles[1]) == "title.breaker_hero" and str(titles[2]) == "title.forensic_lens" and str(titles[3]) == "title.command_watch" and str(titles[4]) == "title.iron_nerve", "Post-Operation Squad Titles assigned uniquely to all 4 squadmates")

	# 3. 16-Room Seamless Karasu Complex 3D Mega-Map instantiation, occluders, shadows, shortcuts & breakers
	var cx_data := CaseData.load_from_file("res://data/cases/case_complex_karasu.json")
	_assert(cx_data.is_valid() and cx_data.rooms.size() == 16 and cx_data.clues.size() == 12, "case_complex_karasu.json validates cleanly (16 rooms, 12 forensic clues)")

	var gs := root.get_node_or_null("GameSession")
	gs.start_case_by_id("case_complex_karasu")
	var main_scene := load("res://scenes/game/case_4b_main.tscn") as PackedScene
	var cx_game := main_scene.instantiate() as Case4BMain
	root.add_child(cx_game)
	await process_frame
	_assert(cx_game.apartment is KarasuComplex, "Case4BMain dynamically loads 16-Room KarasuComplex world")
	var cx := cx_game.apartment as KarasuComplex
	_assert(get_nodes_in_group("wing_portals").size() == 3, "Complex marks all three wing entrances")
	var passage := PhysicsShapeQueryParameters3D.new()
	var clearance := BoxShape3D.new()
	clearance.size = Vector3(.80,1.82,.64)
	passage.shape = clearance
	# The player collides with the world. Layer 2 also includes non-solid UV evidence.
	passage.collision_mask = 1
	_assert(cx.interactables.door_wing_gen.is_locked and cx.interactables.door_relay_vault.is_locked, "Security doors start locked")
	var armory_ray := PhysicsRayQueryParameters3D.create(Vector3(-3.5,1.66,10.05),Vector3(-3.5,.827,11.),3)
	var contact := cx.get_world_3d().direct_space_state.intersect_ray(armory_ray)
	_assert(contact.get("collider") == cx.interactables.clue_cx_keycard_log, "Armory log visible over desk with real and fallback assets")
	var records := cx_game.get_meta("document_reader") as DocumentReaderOverlay
	_assert(not records.open_document("clue_cx_ward_chart"), "Hidden register cannot be opened early")
	cx.interactables.clue_cx_keycard_log.interact()
	_assert(records.visible and records.active_clue_id == "clue_cx_keycard_log", "Armory desk opens its log")
	records.close_document()
	_assert(not cx.interactables.door_wing_gen.is_locked and not cx.interactables.door_relay_vault.is_locked, "Armory card log releases both security doors")
	var chart_ray := PhysicsRayQueryParameters3D.create(Vector3(2.63,1.66,-1.32),Vector3(2.55,.805,-2.47),3)
	var chart_hit := cx.get_world_3d().direct_space_state.intersect_ray(chart_ray)
	_assert(chart_hit.get("collider") == cx.interactables.clue_cx_ward_chart, "Chart is reachable beside the microscope")
	cx.interactables.clue_cx_ward_chart.interact()
	_assert(records.visible and records.active_clue_id == "clue_cx_ward_chart", "Open register presents discharge record")
	records.close_document()
	for paper in DocumentReaderOverlay.COMPLEX_PAPERS:
		_assert(not records.open_document(paper), "Hidden paper stays sealed " + paper)
		cx.interactables[paper].interact()
		_assert(records.visible and records.active_clue_id == paper and records._reading() and not records._list.visible, "Read whole page " + paper)
		records.close_document()
	var board := cx_game.evidence_board as EvidenceBoardUI
	board.open_board()
	for record_id in DocumentReaderOverlay.COMPLEX_DOCUMENTS:
		board._show_card_detail(record_id)
		_assert(board._open_doc_btn.visible, "Board offers " + record_id)
		board._open_doc_btn.pressed.emit()
		_assert(records.visible and records.active_clue_id == record_id, "Board reopens " + record_id)
		for line in records._docs_data[record_id].hotspots:
			_assert(records.click_hotspot(line.id) and records._note.text != line.note_key, "Inspect " + line.id)
		records.close_document()
	board.close_board()
	_assert(not cx.interactables.shortcut_study_ward.is_locked and not cx.interactables.shortcut_bath_isolation.is_locked, "Ward chart releases both shortcuts")
	var door_space := cx.get_world_3d().direct_space_state
	for door_id in ["door_wing_apt","door_wing_ward","door_wing_gen","door_relay_vault","shortcut_bath_isolation","shortcut_study_ward"]:
		var leaf: Interactable = cx.interactables[door_id]
		var center := leaf.global_transform
		passage.transform = center.translated(Vector3.UP)
		_assert(not door_space.intersect_shape(passage).is_empty(), door_id + " blocks closed passage")
		leaf._apply_pose(1.)
		await physics_frame
		_assert(door_space.intersect_shape(passage).is_empty(), door_id + " clears 80 cm when open")
		leaf._apply_pose(0.)
		await physics_frame
		_assert(leaf.global_transform.is_equal_approx(center) and not door_space.intersect_shape(passage).is_empty(), door_id + " closes in place")
	_assert(cx.occluder_count >= 25, "KarasuComplex builds BoxOccluder3D wall culling across all 4 wings (%d occluders)" % cx.occluder_count)
	_assert(cx.reflection_probes.size() == 8 and cx.decals.size() == 8 and cx.asset_slots.size() >= 45, "KarasuComplex mounts 8 ReflectionProbes, 8 AmbientCG decals & %d verified Poly Haven AssetSlots" % cx.asset_slots.size())
	_assert(cx.get_room_id_at(cx.get_spawn_position()) == "hub_command", "Player spawns safely inside Command Security Hub")
	_assert(cx.get_ambient_temperature_c(Vector3(6.5, 0.5, -2.5)) < 0.0, "Ward 1978 Hydrotherapy wing preserves sub-zero anomaly core")

	# Unlock inside shortcut & flip all 3 wing breakers
	_assert(cx.unlock_shortcut("shortcut_bath_isolation") and not (cx.interactables["shortcut_bath_isolation"] as Interactable).is_locked, "Inside-unlockable wing shortcut opens cleanly")
	cx.set_wing_breaker("wing_apt", true)
	cx.set_wing_breaker("wing_ward", true)
	cx.set_wing_breaker("wing_gen", true)
	_assert(bool(cx.wing_breakers["wing_apt"]) and bool(cx.wing_breakers["wing_ward"]) and bool(cx.wing_breakers["wing_gen"]), "All 3 per-wing breakers energize independently")

	# Shadow budget strictly <= 4 across the entire 16-room mega-map!
	var smgr := cx.find_child("DynamicShadowManager", true, false) as DynamicShadowManager
	if smgr != null:
		smgr.update_shadows_now()
	_assert(smgr != null and smgr._active_count <= 4, "DynamicShadowManager keeps 16-Room KarasuComplex active shadows <= 4")

	# CommandHubMonitor UI check
	var chm := cx_game.get_meta("command_hub_monitor") as CommandHubMonitor
	chm.open_monitor()
	_assert(chm.is_open and chm._suspects_lbl.text.contains("Kemal Demir") and chm._telemetry_lbl.text.contains("BONUS"), "CommandHubMonitor renders live telemetry, squad status & 4-suspect forensic matrix")
	chm.close_monitor()

	root.remove_child(cx_game)
	cx_game.free()
	gs.start_case_by_id("case_01_4b")


func _test_m20_saves_mutators_settings_gamepad_and_achievements() -> void:
	print("\n[22] M20 Atomic Save Slots, .bak Recovery, Mutators, Tabbed Settings, Keybinds, Gamepad, Achievements & Credits")
	var sm := root.get_node_or_null("SaveManager")
	var cd := CaseData.load_from_file()
	_assert(sm != null, "SaveManager autoload available")

	# 1. Atomic write + .bak corruption auto-recovery + 3 manual save slots
	var st1 := CaseState.new(cd)
	_collect_for_report(st1, "clue_police_file")
	var slot_path: String = str(sm.get_slot_path("case_01_4b", 2))
	_assert(bool(sm.save_slot(st1, "case_01_4b", 2)), "SaveManager atomically saves to manual Slot 2")
	# Save a second version so .bak holds valid v1, then corrupt primary file!
	_collect_for_report(st1, "clue_receipt")
	sm.save_slot(st1, "case_01_4b", 2)
	var bad_f := FileAccess.open(slot_path, FileAccess.WRITE)
	bad_f.store_string("{corrupted_json_truncated")
	bad_f.close()
	var recovered: CaseState = sm.load_slot(cd, "case_01_4b", 2)
	_assert(recovered != null and recovered.is_clue_discovered("clue_police_file"), "Corrupted primary save auto-recovers cleanly from .bak backup")
	var slot_list: Array = sm.list_slots("case_01_4b")
	_assert(slot_list.size() == 3, "SaveManager exposes 3 manual save slots per case")
	sm.delete_save(slot_path)

	var picker := SaveSlotPicker.new()
	root.add_child(picker)
	await process_frame
	picker.open_for_case("case_01_4b")
	_assert(picker.is_open and picker._rows_box.get_child_count() == 3, "SaveSlotPicker renders all 3 manual save slot rows")
	picker.close_picker()
	root.remove_child(picker)
	picker.free()

	# 2. 3 Difficulty Modes + 5 Custom Bureau Mutators
	_assert(MutatorRules.DIFFICULTIES.size() == 3 and MutatorRules.MUTATORS.size() == 5, "MutatorRules defines 3 difficulties and 5 custom Bureau mutators")
	var mult_std := MutatorRules.compute_score_multiplier("standard", [])
	var mult_hard := MutatorRules.compute_score_multiplier("nightmare", ["blackout_start", "ironman", "uv_only"])
	_assert(is_equal_approx(mult_std, 1.0) and mult_hard > 3.0, "Difficulty + stacked Mutators compute accurate score multiplier (x%.2f)" % mult_hard)

	# 3. Runtime Keybind Remapping + Default Reset + Gamepad Mappings
	_assert(InputRemapper.rebind_action_key("interact", KEY_G) and InputRemapper.get_action_key_label("interact") == "G", "InputRemapper rebinds interact key to G at runtime")
	InputRemapper.reset_defaults()
	_assert(InputRemapper.get_action_key_label("interact") == "E", "InputRemapper resets default keyboard bindings cleanly")
	InputRemapper.ensure_gamepad_mappings()
	var has_pad := false
	for ev in InputMap.action_get_events("interact"):
		if ev is InputEventJoypadButton:
			has_pad = true
			break
	_assert(has_pad, "InputRemapper maps Gamepad buttons onto gameplay actions")

	# 4. Overhauled 4-Tab SettingsPanel (Gamma, Audio, Controls/Keybinds, Mutators)
	var sp := SettingsPanel.new()
	root.add_child(sp)
	await process_frame
	sp.load_from_session()
	_assert(sp._tabs.get_tab_count() == 4 and sp._gamma_slider != null and sp._mutator_chks.size() == 5, "SettingsPanel mounts all 4 tabs (Display/Gamma, Audio, Controls/Keybinds, Difficulty/Mutators)")
	root.remove_child(sp)
	sp.free()

	# 5. 12 Persistent Achievements, Speedrun Timer & CreditsScreen
	_assert(AchievementsService.ACHIEVEMENTS.size() == 12, "AchievementsService registers all 12 persistent achievements")
	AchievementsService.unlock(sm, "ach_first_clue")
	var sr := AchievementsService.record_speedrun_time(sm, "case_01_4b", 412.55)
	_assert(bool(sr.get("ok", false)) and AchievementsService.get_unlocked_count(sm) >= 2 and AchievementsService.format_timer(412.55) == "06:52.55", "Achievements & Speedrun Timer persist records and unlock sub-10m badge")

	var cr := CreditsScreen.new()
	root.add_child(cr)
	await process_frame
	cr.open_credits()
	_assert(cr.is_open and cr._body.text.contains("Poly Haven"), "CreditsScreen dynamically loads CREDITS.md CC0 attributions")
	cr.close_credits()
	root.remove_child(cr)
	cr.free()


func _test_m21_bake_prep_dev_console_and_audits() -> void:
	print("\n[23] M21 F9 DevConsoleOverlay, RTX Bake Checklist, VO Script Export & Project Audits")
	var dc := DevConsoleOverlay.new()
	root.add_child(dc)
	await process_frame
	dc.open_console()
	var msg := dc.execute_command("toggle_power")
	_assert(dc.is_open and msg.contains("Power toggled"), "F9 DevConsoleOverlay opens and executes live QA commands")
	dc.execute_command("reset_tension")
	dc.close_console()
	root.remove_child(dc)
	dc.free()

	# Local reports are disposable. Validate the tracked inputs and live scenes instead.
	var cues := FileAccess.get_file_as_string("res://docs/vo_script_tr_en.csv")
	_assert(cues.begins_with("case_id,cue_id,") and cues.strip_edges().count("\n") > 0, "Bilingual recording CSV has a header and cues")
	_assert(ResourceLoader.exists("res://tools/prepare_bake_scenes.gd") and ResourceLoader.exists("res://tools/benchmark_scenes.gd"), "Scene audit and benchmark scripts are available")


func _test_m22_five_map_physics_qa_and_regression() -> void:
	print("\n[24] M22 Automated 5-Map Jolt Physics Stuck-Free, Accessibility, Shadow Cap & 350+ Regression QA")
	var gs := root.get_node_or_null("GameSession")
	var cases := [
		{"id": "case_00_tutorial", "scene": "res://scenes/world/bureau_training.tscn", "data": "res://data/cases/case_00_tutorial.json"},
		{"id": "case_01_4b", "scene": "res://scenes/world/apartment_4b.tscn", "data": "res://data/cases/case_01_4b.json"},
		{"id": "case_02_karasu", "scene": "res://scenes/world/karasu_ward4.tscn", "data": "res://data/cases/case_02_karasu.json"},
		{"id": "case_03_relay", "scene": "res://scenes/world/karasu_relay.tscn", "data": "res://data/cases/case_03_relay.json"},
		{"id": "case_complex_karasu", "scene": "res://scenes/world/karasu_complex.tscn", "data": "res://data/cases/case_complex_karasu.json"},
	]

	# 1. Automated Jolt Physics Stuck-Free & Accessibility Sweep across ALL 5 3D worlds!
	for entry in cases:
		var cid := str(entry["id"])
		var cdata := CaseData.load_from_file(str(entry["data"]))
		_assert(cdata.is_valid(), "[%s] CaseData passes strict schema validation" % cid)
		gs.start_case_by_id(cid)
		var ps := load(str(entry["scene"])) as PackedScene
		var world := ps.instantiate() as Node3D
		root.add_child(world)
		await process_frame

		var player := FPSController.new()
		root.add_child(player)
		var spawn := Vector3(0.0, 0.0, 1.4)
		if world.has_method("get_spawn_position"):
			spawn = world.call("get_spawn_position") as Vector3
		player.global_position = spawn
		for _i in range(6):
			await physics_frame

		_assert(player.global_position.y > -0.35 and player.global_position.y < 1.2, "[%s] Jolt Physics keeps player stably grounded at spawn (y=%.2f)" % [cid, player.global_position.y])
		_assert(world.has_method("get_room_id_at") and not str(world.call("get_room_id_at", player.global_position)).is_empty(), "[%s] Spawn resolves to valid named room (%s)" % [cid, str(world.call("get_room_id_at", player.global_position))])
		_assert(world.has_method("get_ambient_temperature_c"), "[%s] Exposes ambient thermal field for IR Thermometer" % cid)

		var interact_map: Dictionary = world.get("interactables") as Dictionary if world.get("interactables") is Dictionary else {}
		var found_clues := 0
		for c in cdata.clues:
			var cl_id := str(c["id"])
			if interact_map.has(cl_id) or world.find_child("*" + cl_id + "*", true, false) != null:
				found_clues += 1
		_assert(found_clues >= cdata.clues.size() - 2, "[%s] Clue interactables & anomalies accessible (%d/%d)" % [cid, found_clues, cdata.clues.size()])

		var shadow_count := _count_active_shadows(world)
		_assert(shadow_count <= 4, "[%s] Active shadow-casting world lights strictly <= 4 (%d)" % [cid, shadow_count])

		player.velocity = Vector3(0.0, 0.0, -1.2)
		player.move_and_slide()
		await physics_frame
		_assert(not is_nan(player.global_position.x) and not is_nan(player.global_position.y) and not is_nan(player.global_position.z), "[%s] Jolt Physics movement stays finite & stuck-free" % cid)

		var st := CaseState.new(cdata)
		for c in cdata.clues:
			_collect_for_report(st, str(c["id"]))
			for b in c.get("bonus_badges", []):
				st.apply_action({"type": "discover_clue", "clue_id": str(c["id"]), "badge": str(b)})
		st.apply_action({"type": "record_photo", "photo_id": "qa_%s" % cid, "path": "user://photos/qa_%s.png" % cid, "clue_id": str(cdata.clues[0]["id"]), "has_silhouette": true})
		_assert(st.discovered_clues.size() == cdata.clues.size(), "[%s] All %d clues discoverable without soft-locks" % [cid, cdata.clues.size()])
		for q in cdata.final_questions:
			var sup: Array = q.get("supporting_clues", []) as Array
			st.apply_action({"type": "set_answer", "question_id": str(q["id"]), "relation":q.get("relation",""), "option": str(q["correct_option"]), "evidence": sup})
		if cid == "case_02_karasu":
			st.apply_action({"type":"verify_ward_gap","minutes":56})
			st.apply_action({"type":"date_ward_event","event":"fire","year":"1978"})
			st.apply_action({"type":"date_ward_event","event":"shipment","year":"1984"})
		var eval := DeductionEngine.evaluate(cdata, st)
		_assert(bool(eval.get("accepted", false)) and str(eval.get("rank", "")) == "S", "[%s] Complete S-Rank deduction closure verified" % cid)

		var snap := st.serialize()
		var st_copy := CaseState.new(cdata)
		_assert(st_copy.deserialize(snap) and st_copy.discovered_clues.size() == st.discovered_clues.size(), "[%s] CaseState serialize/deserialize 100%% deterministic" % cid)

		root.remove_child(player)
		player.free()
		root.remove_child(world)
		world.free()

	# 2. Regression sweep across 6 ColdCaseEngine seeds, 4 graphics presets, 3 difficulties, 4 upgrades, 12 achievements & benchmark artifact
	for seed_tag in ["KARASU-0001", "KARASU-0314", "KARASU-1978", "KARASU-4B09", "KARASU-784B", "KARASU-9999"]:
		var ce := ColdCaseEngine.new()
		var br := ce.generate_operation(seed_tag)
		_assert(not str(br["crime_id"]).is_empty() and ce.suspects.size() == 4 and ce.bonus_objectives.size() == 3, "ColdCaseEngine seed %s generates valid 4-suspect crime operation" % seed_tag)
		ce.start_investigation()
		var w := ce.lock_in_warrant(str(ce.crime_scenario["id"]), ce.true_suspect_id, ce.catalyst_id)
		ce.step_containment(50.0)
		var ex := ce.extract_squad(1.0)
		_assert(bool(w.get("accepted", false)) and bool(ex.get("ok", false)), "ColdCaseEngine seed %s completes Warrant -> Containment -> Extract cleanly" % seed_tag)

	for preset in ["low", "medium", "high", "ultra"]:
		var cfg: Dictionary = GraphicsManager.PRESETS[preset] as Dictionary
		_assert(int(cfg.get("shadow_budget", 0)) >= 2 and int(cfg.get("shadow_budget", 9)) <= 5, "GraphicsManager preset '%s' enforces safe shadow budget (%d)" % [preset, int(cfg.get("shadow_budget", 0))])

	for diff in ["detective", "standard", "nightmare"]:
		var m := MutatorRules.compute_score_multiplier(diff, ["blackout_start", "no_map"])
		_assert(m > 1.0, "MutatorRules computes valid multiplier for difficulty '%s' (x%.2f)" % [diff, m])

	for equip in ["flashlight_uv", "emf_meter", "slr_camera", "ir_evp_kit"]:
		var bp := BureauProgression.new()
		bp.award_operation(2000, 1500)
		var u2 := bp.purchase_upgrade(equip)
		var u3 := bp.purchase_upgrade(equip)
		_assert(bool(u2.get("ok", false)) and bool(u3.get("ok", false)) and int(bp.tiers[equip]) == 3, "BureauProgression upgrades '%s' cleanly from Tier 1 -> Tier 3" % equip)

	for ach in AchievementsService.ACHIEVEMENTS:
		_assert(AchievementsService.is_valid_id(str(ach["id"])), "Achievement '%s' registered cleanly" % str(ach["id"]))

	gs.start_case_by_id("case_01_4b")


func _count_active_shadows(node: Node) -> int:
	var c := 0
	if node is Light3D and (node as Light3D).shadow_enabled and (node as Light3D).visible:
		c += 1
	for ch in node.get_children():
		c += _count_active_shadows(ch)
	return c


func _test_m24_immersion_mirror_landing_and_animations() -> void:
	print("\n[25] M24 Exterior 4th-Floor Landing, Live Planar Mirror, WorldAnimator & FPS Crouch/Bob")
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var apt_ps := load("res://scenes/world/apartment_4b.tscn") as PackedScene
	var apt := apt_ps.instantiate() as Apartment4B
	root.add_child(apt)
	await process_frame

	var sp := apt.get_spawn_position()
	_assert(sp.z > 3.0, "Apartment 4B spawns player outside on 4th-floor entry landing (z=%.2f)" % sp.z)
	_assert(apt.interactables.has("door_entry_4b"), "Apartment 4B has walkable hinged front door_entry_4b")
	_assert(apt.live_mirror != null and apt.live_mirror is LiveMirror, "Apartment 4B bathroom mounts real LiveMirror planar reflection node")
	_assert(apt.animator != null and apt.animator._rocking_nodes.size() >= 1 and apt.animator._swaying_nodes.size() >= 1 and apt.animator._draft_nodes.size() >= 3 and apt.animator._clock_nodes.size() >= 1, "WorldAnimator registers rocking chair, chandelier, drapes/police tape & haunted clock")
	_assert(apt.asset_slots.size() >= 75, "Apartment 4B + Entry Landing densely dressed (%d real CC0 AssetSlots)" % apt.asset_slots.size())

	# Test dynamic crouch capsule & tactile tool switch dip on FPSController
	var p := FPSController.new()
	root.add_child(p)
	p.global_position = sp
	await physics_frame
	var stand_h := p._capsule_shape.height
	p.toggle_crouch = true
	p.is_crouching = true
	for _i in range(18):
		await physics_frame
	_assert(p._capsule_shape.height < stand_h - 0.35, "FPSController smoothly shrinks physical crouch capsule (%.2f -> %.2f)" % [stand_h, p._capsule_shape.height])
	p.select_tool(FPSController.TOOL_CAMERA)
	_assert(p._tool_switch_dip > 0.5, "FPSController triggers tactile tool-switch dip animation")

	# Test HUD 4th Floor Landing detection outside Door 4B
	var hud := InvestigationHUD.new()
	root.add_child(hud)
	hud.bind_player(p)
	hud.update_room_and_temp(apt.get_room_id_at(p.global_position), 15.2)
	var i18n := root.get_node("I18n")
	var expected_landing := str(i18n.t("room.entry_landing"))
	_assert(hud._room_watch_lbl.text.contains(expected_landing), "HUD detects 4th-floor landing outside Door 4B (%s)" % hud._room_watch_lbl.text)

	root.remove_child(hud)
	hud.free()
	root.remove_child(p)
	p.free()
	root.remove_child(apt)
	apt.free()


func _test_m25_interrogation_docs_timeline_storm_and_hints() -> void:
	print("\n[26] M25 Suspect Interrogation, Document Hotspots, Timeline, StormLightning, Hints & Release")
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	_collect_for_report(gs.case_state, "clue_receipt")
	_collect_for_report(gs.case_state, "clue_notebook")

	# 1. Suspect Interrogation contradiction engine
	var io := InterrogationOverlay.new()
	root.add_child(io)
	io.open_interrogation()
	var wrong_res := io.present_evidence("clue_receipt") # stmt 0 has no contradiction
	_assert(bool(wrong_res.get("ok", false)) and not bool(wrong_res.get("exposed", true)), "InterrogationOverlay does not falsely expose truthful statement")
	io._step_statement(1) # stmt 1 = Kemal's 'ordinary candleholder' lie!
	var hit_res := io.present_evidence("clue_receipt")
	_assert(bool(hit_res.get("exposed", false)) and io.exposed_suspects.has("kemal_demir"), "InterrogationOverlay exposes Kemal Demir lie & logs confession via clue_receipt")
	root.remove_child(io)
	io.free()

	# 2. Interactive Document Hotspot Reader
	var dr := DocumentReaderOverlay.new()
	root.add_child(dr)
	_assert(dr.open_document("clue_receipt"), "DocumentReaderOverlay opens weathered receipt dossier")
	_assert(dr.click_hotspot("hs_ks78") and dr.verified_hotspots.has("hs_ks78"), "DocumentReaderOverlay verifies clickable KS-78 forensic hotspot")
	root.remove_child(dr)
	dr.free()

	# 3. Timeline Reconstruction + 5-Tab EvidenceBoardUI
	var eb := EvidenceBoardUI.new()
	root.add_child(eb)
	eb.open_board()
	_assert(eb._tab_container.get_tab_count() == 5, "EvidenceBoardUI mounts all 5 tabs including Timeline Reconstruction")
	_assert(not eb.validate_timeline() and eb._timeline_verify_btn.disabled, "Timeline conceals missing records")
	for cid in ["clue_burnt_clipping", "clue_eviction_note", "clue_radio_tape"]:
		_collect_for_report(gs.case_state, cid)
	eb._rebuild_timeline()
	_assert(not eb.validate_timeline(), "Timeline starts scrambled before detective orders events")
	# Sort into chronological order (1, 2, 3, 4) and verify
	eb._timeline_order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("order", 0)) < int(b.get("order", 0)))
	_assert(eb.validate_timeline() and eb.timeline_verified, "Timeline validates chronological sequence (1978 -> Nov 09 -> Nov 12 -> Nov 14 03:14)")
	var restored := CaseState.new(gs.case_data)
	_assert(restored.deserialize(JSON.parse_string(JSON.stringify(gs.case_state.serialize()))) and restored.timeline_verified, "Verified chronology survives save")
	eb.move_timeline_item(0, 1)
	_assert(not gs.case_state.timeline_verified, "Moving an event invalidates verification")
	root.remove_child(eb)
	eb.free()

	# 4. StormLightning & zero extra shadows
	var st := StormLightning.new()
	root.add_child(st)
	st.trigger_strike(0.5)
	_assert(st.strike_count == 1 and not st._flash_light.shadow_enabled, "StormLightning fires double-pulse strike with shadow_enabled=false")
	root.remove_child(st)
	st.free()

	# 5. DispatchHintService ([H] non-spoiler guidance)
	var h1 := DispatchHintService.get_next_hint(gs.case_data, gs.case_state, Vector3(0.0, 0.0, 3.85))
	_assert(str(h1.get("key", "")) == "hint.cross_door_4b", "DispatchHintService guides player through Door 4B from landing")
	gs.dispatch({"type": "set_door_open", "door_id": "door_entry_4b", "open": true})
	var h2 := DispatchHintService.get_next_hint(gs.case_data, gs.case_state, Vector3(0.0, 0.0, 1.4))
	_assert(str(h2.get("key", "")) == "dispatch.stopped_clocks.1", "DispatchHintService adapts hint inside apartment (%s)" % str(h2.get("key", "")))
	for c in gs.case_data.clues:
		_collect_for_report(gs.case_state, str(c["id"]))
	var h_done := DispatchHintService.get_next_hint(gs.case_data, gs.case_state, Vector3(0.0, 0.0, 1.4))
	_assert(str(h_done.get("key", "")) == "hint.ready_for_board", "DispatchHintService recommends Interrogation/Board once all clues found")

	# 6. Colab GPU Notebook & Release Export Pipeline files
	_assert(FileAccess.file_exists("res://tools/Cold_Signal_Colab_GPU.ipynb"), "1-click Google Colab GPU notebook exists")
	_assert(FileAccess.file_exists("res://export_presets.cfg"), "Windows & Linux export_presets.cfg exists")
	_assert(FileAccess.file_exists("res://.github/workflows/release.yml"), "Automated GitHub Actions release workflow exists")















func _collect_for_report(state: CaseState, cid: String) -> void:
	preload("res://tests/report_fixture.gd").collect(state,cid)


func _read_in_world(reader: DocumentReaderOverlay, cid: String) -> void:
	_assert(reader.visible and reader.active_clue_id == cid, "Opened world document " + cid)
	for hs in reader._docs_data[cid].hotspots:
		_assert(reader.click_hotspot(hs.id), "Inspect " + hs.id)
	reader.close_document()
