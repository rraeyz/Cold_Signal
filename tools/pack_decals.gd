extends SceneTree
## Build engine-ready RGBA maps from verified CC0 source channels before import.

func _initialize() -> void:
	var loader := load("res://scripts/world/pbr_material_loader.gd") as Script
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/asset_manifest.json"))
	for entry in manifest.ambientcg_decals:
		var base := ProjectSettings.globalize_path("res://assets/textures/decals/%s/%s_1K-PNG_" % [entry.id, entry.id])
		var color := Image.load_from_file(base + "Color.png")
		var alpha := Image.load_from_file(base + "Opacity.png") if FileAccess.file_exists(base + "Opacity.png") else null
		if color == null or color.is_empty():
			quit(1)
			return
		var image: Image = loader.pack_decal(color, alpha)
		if image.save_png(base + "Decal.png") != OK:
			quit(1)
			return
	print("Packed %d decal maps" % manifest.ambientcg_decals.size())
	quit()
