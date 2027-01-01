extends SceneTree

var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  [PASS] ", msg)
	else:
		_failures += 1
		push_error("FAIL: " + msg)
		print("  [FAIL] ", msg)


func _wall_aabbs(world: Node) -> Array[Dictionary]:
	var arch := world.find_child("Architecture", true, false)
	var out: Array[Dictionary] = []
	if arch == null:
		return out
	for child in arch.get_children():
		if child is StaticBody3D and child.name.begins_with("Wall_"):
			for sub in child.get_children():
				if sub is MeshInstance3D and sub.mesh is BoxMesh:
					var sz: Vector3 = (sub.mesh as BoxMesh).size
					var pos: Vector3 = (child as Node3D).position + (sub as Node3D).position
					out.append({
						"name": child.name,
						"min": pos - sz * 0.5,
						"max": pos + sz * 0.5,
					})
	return out


func _find_overlaps(boxes: Array[Dictionary]) -> Array[String]:
	var hits: Array[String] = []
	for i in range(boxes.size()):
		var a: Dictionary = boxes[i]
		var a_min: Vector3 = a.min
		var a_max: Vector3 = a.max
		for j in range(i + 1, boxes.size()):
			var b: Dictionary = boxes[j]
			var b_min: Vector3 = b.min
			var b_max: Vector3 = b.max
			var ox := minf(a_max.x, b_max.x) - maxf(a_min.x, b_min.x)
			var oy := minf(a_max.y, b_max.y) - maxf(a_min.y, b_min.y)
			var oz := minf(a_max.z, b_max.z) - maxf(a_min.z, b_min.z)
			if ox > 0.002 and oy > 0.002 and oz > 0.002:
				hits.append("%s x %s (%.3f, %.3f, %.3f)" % [a.name, b.name, ox, oy, oz])
	return hits


func _collect_texts(node: Node, out: Array[String]) -> void:
	if node is TabContainer:
		var tc := node as TabContainer
		for i in tc.get_tab_count():
			out.append(tc.get_tab_title(i))
	elif node is Label:
		out.append((node as Label).text)
	elif node is Button:
		out.append((node as Button).text)
	for ch in node.get_children():
		_collect_texts(ch, out)


static func _pt_in_tri_xz(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var v0 := c - a
	var v1 := b - a
	var v2 := p - a
	var dot00 := v0.dot(v0)
	var dot01 := v0.dot(v1)
	var dot02 := v0.dot(v2)
	var dot11 := v1.dot(v1)
	var dot12 := v1.dot(v2)
	var denom := dot00 * dot11 - dot01 * dot01
	if absf(denom) < 1e-9:
		return false
	var inv := 1.0 / denom
	var u := (dot11 * dot02 - dot01 * dot12) * inv
	var v := (dot00 * dot12 - dot01 * dot02) * inv
	return u >= -0.01 and v >= -0.01 and (u + v) <= 1.01


static func _slot_world_aabb(slot: AssetSlot) -> AABB:
	var bounds := AABB()
	if slot._content_root == null:
		return bounds
	for m in slot._content_root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		if box.has_surface():
			bounds = bounds.merge(box) if bounds.has_surface() else box
	return bounds


static func _parent_support_y(parent_root: Node3D, query_xz: Vector2, max_y_limit: float) -> float:
	var best_y := -999.0
	for m in parent_root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := mi.global_transform
		var faces: PackedVector3Array = mi.mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a := xf * faces[i]
			var b := xf * faces[i + 1]
			var c := xf * faces[i + 2]
			var n := (b - a).cross(c - a)
			if n.length_squared() < 1e-10 or absf(n.normalized().y) < 0.7:
				continue
			var tri_y := (a.y + b.y + c.y) / 3.0
			if tri_y > max_y_limit:
				continue
			var a2 := Vector2(a.x, a.z)
			var b2 := Vector2(b.x, b.z)
			var c2 := Vector2(c.x, c.z)
			if _pt_in_tri_xz(query_xz, a2, b2, c2) or query_xz.distance_to((a2 + b2 + c2) / 3.0) <= 0.025:
				if tri_y > best_y:
					best_y = tri_y
	return best_y


func _audit_child_surface_contacts(apt: Node) -> Array[String]:
	var issues: Array[String] = []
	for slot_v in apt.asset_slots:
		var slot := slot_v as AssetSlot
		var parent := slot.get_parent()
		if not (parent is AssetSlot):
			continue
		var pslot := parent as AssetSlot
		if not slot.loaded_real_asset or not pslot.loaded_real_asset:
			continue
		var cb := _slot_world_aabb(slot)
		var pb := _slot_world_aabb(pslot)
		if not cb.has_surface() or not pb.has_surface():
			continue
		var over_x := maxf(0.0, maxf(pb.position.x - cb.position.x, cb.end.x - pb.end.x))
		var over_z := maxf(0.0, maxf(pb.position.z - cb.position.z, cb.end.z - pb.end.z))
		if over_x > 0.025 or over_z > 0.025:
			issues.append("%s overhang(%.3f,%.3f)" % [slot.placement_id, over_x, over_z])
		if true:
			var center_xz := Vector2(cb.get_center().x, cb.get_center().z)
			var ex := cb.size.x * 0.40
			var ez := cb.size.z * 0.40
			var pts: Array[Vector2] = [
				center_xz,
				center_xz + Vector2(-ex, -ez),
				center_xz + Vector2(ex, -ez),
				center_xz + Vector2(-ex, ez),
				center_xz + Vector2(ex, ez),
			]
			var hits := 0
			var sup_y := -999.0
			for pt in pts:
				var y := _parent_support_y(pslot._content_root, pt, cb.position.y + 0.04)
				if y > -100.0:
					hits += 1
					if pt == center_xz or sup_y < -100.0:
						sup_y = y
			var gap := cb.position.y - sup_y if sup_y > -100.0 else 99.0
			if hits < 4 or absf(gap) > 0.02:
				issues.append("%s gap=%.3f hits=%d/5" % [slot.placement_id, gap, hits])
	return issues


func _run() -> void:
	print("=== Cold Signal Craft Regression Probe ===")
	var gs := root.get_node("/root/GameSession")
	var i18n := root.get_node("/root/I18n")

	# 1. Wall zero-overlap & clean prop mounts in Apartment 4B and Ward 4
	gs.start_case_by_id("case_01_4b")
	var apt_scene := load("res://scenes/world/apartment_4b.tscn") as PackedScene
	var apt := apt_scene.instantiate()
	root.add_child(apt)
	await physics_frame
	var overlaps_4b := _find_overlaps(_wall_aabbs(apt))
	_check(overlaps_4b.is_empty(), "Apartment 4B has zero overlapping wall boxes (found %d: %s)" % [overlaps_4b.size(), ", ".join(overlaps_4b.slice(0, 4))])

	var has_bad_pipes := false
	for slot in apt.asset_slots:
		if slot.asset_id == "modular_pipes":
			has_bad_pipes = true
	_check(not has_bad_pipes, "Apartment 4B does not mount raw multi-piece modular_pipes kit")

	var breaker := apt.find_child("BreakerBox", true, false) as Node3D
	_check(breaker != null and breaker.position.x >= -1.125, "Hallway BreakerBox mounts flush on east wall face without embedding (x=%.3f)" % (breaker.position.x if breaker != null else -99.0))

	# 1b. P1 — Surface contact & overhang checks for tabletop / shelf props in Apartment 4B
	for id in ["hallway.shelf_01", "hallway.potted_plant_02", "hallway.console", "study.bookshelf", "study.potted_plant_02"]:
		var bounds := _slot_world_aabb(apt.placements[id])
		if not bounds.has_volume():
			continue
		if id.begins_with("hallway"):
			_check(bounds.position.z > -2.17 and bounds.position.x > -1.17 and bounds.end.x < 1.17, id + " inside hall")
			if id == "hallway.shelf_01":
				_check(bounds.end.z < -1.55 and bounds.end.x < -.55, "Shelf clears both door frames")
		else:
			_check(bounds.end.z < -2.33 and bounds.position.x > -1.92, id + " inside study")
	var surface_issues := _audit_child_surface_contacts(apt)
	_check(surface_issues.is_empty(), "Apartment 4B tabletop and shelf props rest flush without overhang (issues %d: %s)" % [surface_issues.size(), ", ".join(surface_issues.slice(0, 6))])

	# 1c. P2 — Cold-spot mist softness, study desk non-glare specular, and soft window bokeh
	var cold_mist := apt.find_child("ColdSpotMistParticles", true, false) as GPUParticles3D
	var mist_ok := false
	if cold_mist != null and cold_mist.draw_pass_1 is QuadMesh and cold_mist.process_material is ParticleProcessMaterial:
		var cq := cold_mist.draw_pass_1 as QuadMesh
		var cmat := cold_mist.process_material as ParticleProcessMaterial
		var cq_mat := cq.material as StandardMaterial3D
		mist_ok = cold_mist.amount <= 20 and cq.size.x <= 0.85 and cq.size.y <= 0.55 and cmat.color.a <= 0.20 and cq_mat != null and cq_mat.albedo_color.a <= 0.18
	_check(mist_ok, "Bedroom cold-spot mist uses soft, low-opacity wisps instead of dense white blobs")

	var study_moon := apt.find_child("MoonSpot_Study_N", true, false) as SpotLight3D
	_check(study_moon != null and study_moon.light_specular <= 0.30, "Study window moonlight dampens specular glare on dark desk (spec=%.2f)" % (study_moon.light_specular if study_moon != null else 9.0))
	var study_desk := apt.placements.get("study.desk") as AssetSlot
	var desk_mat_ok := true
	if study_desk != null and study_desk.loaded_real_asset:
		desk_mat_ok = false
		for m in study_desk._content_root.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			var mat := mi.get_active_material(0) as StandardMaterial3D
			if mat != null and mat.metallic_specular <= 0.25:
				desk_mat_ok = true
	_check(desk_mat_ok, "Study desk wood material limits specular glare when power is off")

	var rain_src := FileAccess.get_file_as_string("res://shaders/rain_window.gdshader")
	_check(not rain_src.contains("max(d.x*.94,d.y*.78)") and rain_src.contains("bokeh"), "rain_window.gdshader renders soft out-of-focus bokeh instead of sharp square blocks")
	apt.queue_free()
	await process_frame

	gs.start_case_by_id("case_02_karasu")
	var ward_scene := load("res://scenes/world/karasu_ward4.tscn") as PackedScene
	var ward := ward_scene.instantiate()
	root.add_child(ward)
	await physics_frame
	var overlaps_ward := _find_overlaps(_wall_aabbs(ward))
	_check(overlaps_ward.is_empty(), "Karasu Ward 4 has zero overlapping wall boxes (found %d: %s)" % [overlaps_ward.size(), ", ".join(overlaps_ward.slice(0, 4))])
	ward.queue_free()
	await process_frame

	# 2. Fullscreen preservation & Window Mode control
	var gm_script: Script = GraphicsManager
	var has_resolver := gm_script.get_script_method_list().any(func(m: Dictionary) -> bool: return str(m.get("name", "")) == "resolve_target_window_mode")
	_check(has_resolver, "GraphicsManager exposes resolve_target_window_mode()")
	if has_resolver:
		var preserved: int = int(gm_script.call("resolve_target_window_mode", {"window_mode": "windowed"}, DisplayServer.WINDOW_MODE_FULLSCREEN, false))
		_check(preserved == DisplayServer.WINDOW_MODE_FULLSCREEN, "Non-explicit settings apply preserves user Fullscreen mode")
		var explicit_win: int = int(gm_script.call("resolve_target_window_mode", {"window_mode": "windowed"}, DisplayServer.WINDOW_MODE_FULLSCREEN, true))
		_check(explicit_win == DisplayServer.WINDOW_MODE_WINDOWED, "Explicit window_mode change switches to windowed")
		var explicit_fs: int = int(gm_script.call("resolve_target_window_mode", {"window_mode": "fullscreen"}, DisplayServer.WINDOW_MODE_WINDOWED, true))
		_check(explicit_fs == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN, "Explicit fullscreen selection targets exclusive fullscreen")

	# 3. Ctrl crouch preservation & full keybind remapping
	InputRemapper.reset_defaults()
	var exported := InputRemapper.export_keybinds()
	InputRemapper.apply_keybinds(exported)
	var crouch_keys: Array[int] = []
	for ev in InputMap.action_get_events("crouch"):
		if ev is InputEventKey:
			var k := ev as InputEventKey
			crouch_keys.append(int(k.physical_keycode if k.physical_keycode != 0 else k.keycode))
	_check(crouch_keys.has(KEY_C) and crouch_keys.has(KEY_CTRL), "Crouch keeps both C and Ctrl after export/apply round-trip (%s)" % str(crouch_keys))

	var rebind_ctrl := InputRemapper.rebind_action_key("crouch", KEY_CTRL)
	_check(rebind_ctrl and InputRemapper.get_action_key_label("crouch") == OS.get_keycode_string(KEY_CTRL), "Rebinding crouch to Ctrl succeeds")
	InputRemapper.reset_defaults()

	# 4. SettingsPanel Window Mode + Turkish localization + keybinds + P3 Bureau archive theme
	var theme := BureauTheme.get_theme()
	var panel_sb := theme.get_stylebox("panel", "PanelContainer") as StyleBoxFlat
	_check(panel_sb != null and panel_sb.bg_color.r >= panel_sb.bg_color.b and panel_sb.border_color.r > panel_sb.border_color.b, "BureauTheme uses dark aged-dossier and warm brass borders instead of cold slate-blue")
	_check(theme.has_stylebox("tab_selected", "TabContainer") and theme.has_stylebox("panel", "TabContainer"), "BureauTheme styles TabContainer folders for 1978 archive look")

	i18n.set_locale("tr")
	var sp := SettingsPanel.new()
	root.add_child(sp)
	await process_frame
	_check(sp.get("_window_mode_opt") != null, "SettingsPanel exposes Window Mode selector")
	_check(sp._keybind_btns.has("move_forward") and sp._keybind_btns.has("crouch") and sp._keybind_btns.has("tool_1"), "SettingsPanel exposes movement, crouch, and tool keybinds")
	_check(sp.has_method("open_tab"), "SettingsPanel exposes open_tab() for direct Controls navigation")
	if sp.has_method("open_tab"):
		sp.call("open_tab", 2)
		_check(sp._tabs.current_tab == 2, "SettingsPanel.open_tab(2) selects Controls tab")

	var texts: Array[String] = []
	_collect_texts(sp, texts)
	var joined := "\n".join(texts)
	var forbidden_en := [
		"Display", "Audio", "Controls", "Difficulty",
		"Gamma / Brightness", "Graphics Preset", "Atmosphere Profile", "FPS Cap",
		"VSync Enabled", "SFX Volume", "UI Volume", "Voice / Radio",
		"Invert Mouse Y", "Toggle Crouch", "Head Bobbing", "Reduced Film Grain",
		"Colorblind EMF", "Live Objective Tracker", "Speedrun Timer",
		"Keybind Remapping", "Reset Defaults", "Difficulty Mode", "Total Case Score Multiplier",
	]
	var leaked: Array[String] = []
	for word in forbidden_en:
		if joined.contains(word):
			leaked.append(word)
	_check(leaked.is_empty(), "Turkish SettingsPanel has zero untranslated English labels (leaked: %s)" % ", ".join(leaked.slice(0, 6)))
	sp.queue_free()
	await process_frame

	# 4b. P3 — MainMenu & PauseMenu Controls screen jump directly to Settings -> Controls tab
	gs.settings["first_run_complete"] = true
	var mm := MainMenu.new()
	root.add_child(mm)
	await process_frame
	mm._show_panel("controls")
	var mm_jump := mm.get("_controls_rebind_btn") as Button
	_check(mm_jump != null, "MainMenu Controls panel provides direct jump to Settings -> Controls")
	if mm_jump != null:
		mm_jump.pressed.emit()
		_check(mm._settings_panel.visible and mm._settings_panel._tabs.current_tab == 2, "MainMenu Controls jump opens SettingsPanel on Controls tab")
	mm.free()
	await process_frame

	# 5. Focus-out while Evidence Board is open must NOT open PauseMenu (Wayland dropdown fix)
	gs.start_case_by_id("case_01_4b")
	gs.settings.guided_play = true
	root.disable_3d = true
	var game := (load("res://scenes/game/case_4b_main.tscn") as PackedScene).instantiate() as Case4BMain
	root.add_child(game)
	await physics_frame
	await physics_frame
	var pm := game.pause_menu as PauseMenu
	pm.open_pause()
	pm._show_subpanel("controls")
	var pm_jump := pm.get("_controls_rebind_btn") as Button
	_check(pm_jump != null, "PauseMenu Controls panel provides direct jump to Settings -> Controls")
	if pm_jump != null:
		pm_jump.pressed.emit()
		_check(pm._settings_panel.visible and pm._settings_panel._tabs.current_tab == 2, "PauseMenu Controls jump opens SettingsPanel on Controls tab")
	pm.close_pause()
	var board := game.evidence_board as EvidenceBoardUI
	board.open_board()
	# P4a — HUD Objective card moved to top-right with readable font & Final Report CTA
	var obj_card := game.hud.get("_objective_card") as Control
	var obj_lbl := game.hud._objective_lbl as Label
	_check(obj_card != null and obj_card.anchor_left >= 0.55 and obj_card.anchor_right >= 0.95, "HUD objective card is positioned in the top-right region")
	_check(obj_lbl != null and obj_lbl.get_theme_font_size("font_size") >= 15, "HUD objective text uses readable >=15px font size")

	# P4b — Empty corkboard must NOT create duplicate default yellow sticky notes on empty input
	var notes_before: int = gs.case_state.board_notes.size()
	board._note_input.text = ""
	board._add_note_btn.pressed.emit()
	board._add_note_btn.pressed.emit()
	_check(gs.case_state.board_notes.size() == notes_before, "Clicking + Sticky Note with empty input does not spawn duplicate default yellow notes")
	_check(board.get("_report_jump_btn") != null, "EvidenceBoard header exposes prominent direct Final Report button")
	var rbtn := board.get("_report_jump_btn") as Button
	if rbtn != null:
		rbtn.pressed.emit()
		_check(board._tab_container.current_tab == 2, "EvidenceBoard Final Report button jumps directly to Final Report tab")

	# P4c — When enough evidence is collected for Final Report, HUD & Board highlight readiness
	for cid in ["clue_radio_tape", "clue_stopped_clocks", "clue_cursed_candle", "clue_burnt_clipping", "clue_receipt", "clue_police_file"]:
		gs.case_state.discovered_clues[cid] = {"badges": [], "photos": []}
	game.hud.refresh_all()
	board.rebuild_all()
	var rep_cta := game.hud.get("_objective_report_lbl") as Label
	_check(rep_cta != null and rep_cta.visible and rep_cta.text.contains("TAB"), "HUD highlights Final Report readiness with [TAB] prompt once evidence is sufficient")
	_check(board._tab_container.get_tab_title(2).contains("★"), "EvidenceBoard highlights Final Report tab title when ready to file")

	# P5 — Center-screen narrative beats & active story pull (non-blocking, one-shot per milestone)
	board.close_board()
	_check(game.hud.has_method("show_narrative_beat"), "InvestigationHUD exposes show_narrative_beat() for center-screen narrative moments")
	var beats: Node = game.get_meta("story_beats", null)
	_check(beats != null, "Case4BMain mounts StoryBeats coordinator for active narrative pull")
	if beats != null and game.hud.has_method("show_narrative_beat"):
		if game.opening != null and not game.opening.finished:
			game.opening.finish()
		beats.call("on_room_entered", "living_room")
		var npanel := game.hud.get("_narrative_panel") as Control
		var nlbl := game.hud.get("_narrative_lbl") as Label
		_check(npanel != null and npanel.visible and npanel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Center-screen narrative beat displays cleanly without blocking player input")
		_check(nlbl != null and not nlbl.text.is_empty() and nlbl.text.contains("03:14"), "Living room entry beat delivers 03:14 story context in center-screen monologue")
		_check(not game.player.ui_locked, "Narrative beat keeps free-roam movement unlocked")
		var count_after_first: int = int(beats.call("triggered_count"))
		beats.call("on_room_entered", "living_room")
		_check(int(beats.call("triggered_count")) == count_after_first, "StoryBeats does not spam already-seen room narrative beats")
		beats.call("on_power_changed", true)
		_check(int(beats.call("triggered_count")) == count_after_first + 1, "Breaker power-on triggers dramatic story beat")
	board.open_board()

	# P6 — Isolated non-quest furniture exploration (Layer 2 only, no clue/mechanism corruption)
	var search_keys := [
		"search_bedroom_wardrobe",
		"search_bedroom_nightstand",
		"search_living_tv_cabinet",
		"search_hallway_console",
		"search_hallway_boxes",
		"search_living_side_table",
		"search_study_bookshelf",
	]
	var found_search: int = 0
	var mech_before: int = gs.case_state.mechanisms.size()
	var clues_before: int = gs.case_state.discovered_clues.size()
	for sk in search_keys:
		var sprop := game.apartment.interactables.get(sk) as Interactable
		if sprop != null:
			found_search += 1
			_check(sprop.kind == "search_prop", "Non-quest furniture %s uses isolated kind='search_prop'" % sk)
			_check(sprop.collision_layer == 2 and sprop.collision_mask == 0, "Non-quest furniture %s is strictly Layer 2 trigger (zero Layer 1 route blocking)" % sk)
	_check(found_search == search_keys.size(), "All %d non-quest 4B storage/furniture props are searchable (got %d)" % [search_keys.size(), found_search])
	var wardrobe := game.apartment.interactables.get("search_bedroom_wardrobe") as Interactable
	if wardrobe != null:
		var p_before := wardrobe.get_prompt_text()
		_check(not p_before.is_empty() and not p_before.contains("search."), "Wardrobe search prompt is properly localized: %s" % p_before)
		var sres: Dictionary = wardrobe.interact({})
		_check(bool(sres.get("ok", false)) and bool(sres.get("searched", false)), "Interacting with non-quest wardrobe returns ok+searched")
		var p_after := wardrobe.get_prompt_text()
		_check(p_after != p_before and not p_after.contains("search."), "Wardrobe prompt updates to checked state after inspection")
		_check(gs.case_state.mechanisms.size() == mech_before, "Searching non-quest furniture does not mutate CaseState.mechanisms")
		_check(gs.case_state.discovered_clues.size() == clues_before, "Searching non-quest furniture does not invent fake clues")

		for key in ["search_living_tv_cabinet","search_study_bookshelf"]:
			var source: Interactable = game.apartment.interactables[key]
			_check(source.hold_seconds()>.5,"Photographs require a deliberate search")
			game.hud._preview_print(source,.5)
			_check(game.hud._snapshot != null,"Photograph in hand")
			game.hud._preview_print(source,0.)
			source.interact({})
			source.interact({})
		var book: FieldNotebookOverlay = game.get_meta("field_notebook")
		book.open_notebook()
		book._album_button.button_pressed = true
		_check(book.album.codes.size()==3 and book.album.reply.visible,"Three distinct photographs unlock the reply")
		book.album.flip.pressed.emit()
		await create_timer(.4).timeout
		_check(book.album.caption.visible and not book.album.picture.visible,"Legible print reverse")
		book.album.reply.pressed.emit()
		_check(not book.is_open and not gs.case_state.board_cards.has("note:answer_4b"),"Delayed echo")
		await create_timer(9.2).timeout
		_check(gs.case_state.board_cards.has("note:answer_4b"),"Nine-second echo written to notebook")

	game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_check(not game.pause_menu.visible, "Window focus-out while EvidenceBoard is open does not slam PauseMenu over dropdowns")
	game.free()
	# Let the audio mixer release the last in-flight room sound.
	await create_timer(.15).timeout
	await process_frame

	# P7 — Audio slot coverage, static cache/orphan cleanup, and README i18n count
	var manifest_txt := FileAccess.get_file_as_string("res://data/audio_manifest.json")
	var manifest_d: Dictionary = JSON.parse_string(manifest_txt) as Dictionary
	var kw_map: Dictionary = manifest_d.get("keyword_auto_map", {}) as Dictionary
	_check(kw_map.has("knock") and str(kw_map["knock"]).ends_with("wood_knock.ogg"), "audio_manifest.json maps 'knock' keyword to wood_knock.ogg")
	var impact_mapped := false
	for pack in manifest_d.get("kenney_packs", []):
		if str((pack as Dictionary).get("id", "")) == "kenney_impact_sounds":
			var emap: Dictionary = (pack as Dictionary).get("extract_map", {}) as Dictionary
			for dst in emap.values():
				if str(dst).ends_with("wood_knock.ogg"):
					impact_mapped = true
	_check(impact_mapped, "kenney_impact_sounds extract_map includes wood_knock.ogg fallback")
	_check(ExperimentTape.stream(gs, "en") != null and ExperimentTape.stream(gs, "tr") != null, "ExperimentTape falls back cleanly when optional EN/TR radio_1047 VO stems are absent")
	var pbr_methods := (PBRMaterialLoader as Script).get_script_method_list().map(func(m: Dictionary) -> String: return str(m.get("name", "")))
	var uv_methods := (UVRevealSurface as Script).get_script_method_list().map(func(m: Dictionary) -> String: return str(m.get("name", "")))
	_check(pbr_methods.has("clear_cache"), "PBRMaterialLoader exposes clear_cache() for exit cleanup")
	_check(uv_methods.has("clear_cache"), "UVRevealSurface exposes clear_cache() for exit cleanup")
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var unused_call := OpeningCall.new()
	root.add_child(unused_call)
	unused_call.free()
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_after <= orphans_before, "Unused OpeningCall frees without leaking orphan nodes (before=%d after=%d)" % [orphans_before, orphans_after])
	var readme_txt := FileAccess.get_file_as_string("res://README.md")
	var en_keys_dict: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/i18n/en.json")) as Dictionary
	var expected_pair := "%d/%d" % [en_keys_dict.size(), en_keys_dict.size()]
	_check(not readme_txt.contains("554/554") and readme_txt.contains(expected_pair), "README.md reflects current %s EN/TR i18n key count instead of stale 554/554" % expected_pair)

	print("failures: %d" % _failures)
	quit(1 if _failures > 0 else 0)
