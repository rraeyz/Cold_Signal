extends SceneTree
## Run outside the source directory with --main-pack and --script (see README).

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	var label := Label.new()
	root.add_child(label)
	var font := label.get_theme_font("font")
	check(font.resource_path == "res://assets/fonts/LiberationSans-Regular.ttf", "Unexpected UI font " + font.resource_path)
	check(font.has_char(0x130) and font.has_char(0x11f), "Missing Turkish glyphs")
	label.free()
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/asset_manifest.json"))
	var required := ["story/canon", "story/contact_marks", "story/experiment_peaks", "story/case_01_4b", "story/case_02_karasu", "story/case_03_relay", "story/case_complex_karasu", "story/case_00_tutorial", "asset_calibration", "audio_manifest", "interrogations", "i18n/en", "i18n/tr", "cases/cases_index"]
	for name in required:
		check(FileAccess.file_exists("res://data/%s.json" % name), "Missing JSON: " + name)
	var contact := load("res://assets/story/contact_09.ogg") as AudioStream
	check(contact!=null and absf(contact.get_length()-9.)<.01,"Missing sample")
	for item in ["custody","custody_brass","entry_4b","ward_register","antenna_bridge"]:
		check(load("res://assets/original/"+item+".glb") is PackedScene,"Missing kit "+item)
	var tape := load("res://assets/story/experiment_0258.ogg") as AudioStream
	check(tape != null and absf(tape.get_length()-9.0)<.01, "Missing 02:58 tape")
	var audio: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio_manifest.json"))
	var sounds := 0
	for source in audio.locked_sources:
		for key in source.outputs:
			var stream: AudioStream = root.get_node("GameSession").load_audio_stream_safe(key)
			check(stream != null and stream.get_length() > 0.01, "Missing or invalid effect: " + key)
			if stream != null:
				sounds += 1
	print("Packaged sound effects: ", sounds)
	var slot_script := load("res://scripts/world/asset_slot.gd") as Script
	var loader := load("res://scripts/world/pbr_material_loader.gd") as Script
	var count := 0
	for entry in manifest.polyhaven_models:
		var slot: Node3D = slot_script.new()
		slot.asset_id = entry.id
		root.add_child(slot)
		check(slot.loaded_real_asset, "Missing mesh: " + entry.id)
		if slot.loaded_real_asset:
			count += 1
		slot.free()
	print("Loaded meshes: ", count, "/", manifest.polyhaven_models.size())
	for entry in manifest.polyhaven_textures:
		var mat: StandardMaterial3D = loader.get_pbr_material(entry.id)
		check(mat.albedo_texture != null and mat.normal_texture != null and mat.ao_texture != null, "Missing PBR: " + entry.id)
	for entry in manifest.polyhaven_hdri:
		check(load("res://assets/hdri/%s_1k.hdr" % entry.id) is Texture2D, "Missing sky: " + entry.id)
	for entry in manifest.ambientcg_decals:
		var decal := Decal.new()
		check(ResourceLoader.exists("res://assets/textures/decals/%s/%s_1K-PNG_Decal.png" % [entry.id, entry.id]), "Missing alpha map: " + entry.id)
		check(loader.apply_ambientcg_decal(decal, entry.id), "Missing decal: " + entry.id)
		decal.free()
	var gs := root.get_node("GameSession")
	check(gs.cases_catalog.size() == 5, "Case index incomplete")
	for entry in gs.cases_catalog:
		check(gs.start_case_by_id(entry.id), "Bad case: " + entry.id)
		check(ResourceLoader.exists(entry.world_scene), "Missing world: " + entry.id)
	print("Visual probe: %d failures" % failures)
	quit(int(failures > 0))
