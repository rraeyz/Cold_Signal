extends SceneTree
## Build engine-ready RGBA maps from verified CC0 source channels before import.

func _initialize() -> void:
	var loader := load("res://scripts/world/pbr_material_loader.gd") as Script
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/asset_manifest.json"))
	var generated := 0
	for entry in manifest.ambientcg_decals:
		var base := ProjectSettings.globalize_path("res://assets/textures/decals/%s/%s_1K-PNG_" % [entry.id, entry.id])
		var output := base + "Decal.png"
		var settings := ConfigFile.new()
		if FileAccess.file_exists(output + ".import"):
			settings.load(output + ".import")
		if not settings.get_value("params", "mipmaps/generate", false):
			settings.set_value("remap", "importer", "texture")
			settings.set_value("params", "mipmaps/generate", true)
			if settings.save(output + ".import") != OK:
				quit(1)
				return
		var stamp := "rgba1:" + FileAccess.get_sha256(base + "Color.png")
		if FileAccess.file_exists(base + "Opacity.png"):
			stamp += ":" + FileAccess.get_sha256(base + "Opacity.png")
		if FileAccess.file_exists(output) and FileAccess.file_exists(output + ".stamp"):
			if FileAccess.get_file_as_string(output + ".stamp") == stamp + ":" + FileAccess.get_sha256(output):
				continue
		var color := Image.load_from_file(base + "Color.png")
		var alpha := Image.load_from_file(base + "Opacity.png") if FileAccess.file_exists(base + "Opacity.png") else null
		if color == null or color.is_empty():
			quit(1)
			return
		var image: Image = loader.pack_decal(color, alpha)
		if image.save_png(base + "Decal.png") != OK:
			quit(1)
			return
		var record := FileAccess.open(output + ".stamp", FileAccess.WRITE)
		if record == null:
			quit(1)
			return
		record.store_string(stamp + ":" + FileAccess.get_sha256(output))
		record.close()
		generated += 1
	print("Packed %d of %d decal maps" % [generated, manifest.ambientcg_decals.size()])
	quit()
