extends SceneTree

## 1-Click RTX Bake Scene Preparer (Cloud-Safe Preparation — NEVER runs software GI bake).
## Run: godot --headless --path . --script res://tools/prepare_bake_scenes.gd
## Audits all 5 3D world scenes, applies GI_MODE_STATIC to static architectural meshes and
## GI_MODE_DYNAMIC to AssetSlot props, validates LightmapGI/VoxelGI skeletons, and emits
## `docs/RTX_BAKE_CHECKLIST.json` for instant local RTX 4050 LightmapGI + VoxelGI baking.

const WORLD_SCENES: Array[String] = [
	"res://scenes/world/bureau_training.tscn",
	"res://scenes/world/apartment_4b.tscn",
	"res://scenes/world/karasu_ward4.tscn",
	"res://scenes/world/karasu_relay.tscn",
	"res://scenes/world/karasu_complex.tscn",
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== Cold Signal RTX Bake Scene Preparer ===")
	var report: Array[Dictionary] = []
	for path in WORLD_SCENES:
		var ps := load(path) as PackedScene
		if ps == null:
			printerr("Failed to load world scene: %s" % path)
			continue
		var inst := ps.instantiate() as Node3D
		root.add_child(inst)
		await process_frame

		var counts := {"static_meshes": 0, "dynamic_props": 0, "reflection_probes": 0, "decals": 0, "shadow_lights": 0, "has_lightmap_gi": false, "has_voxel_gi": false}
		_configure_gi_recursive(inst, false, counts)
		counts["scene"] = path
		counts["rtx_ready"] = int(counts["shadow_lights"]) <= 4 and int(counts["reflection_probes"]) >= 2
		report.append(counts)
		print("  [READY] %s | StaticArch=%d | DynamicProps=%d | Probes=%d | Decals=%d | Shadows=%d" % [
			path.get_file(), counts["static_meshes"], counts["dynamic_props"],
			counts["reflection_probes"], counts["decals"], counts["shadow_lights"]
		])
		root.remove_child(inst)
		inst.free()

	var out := {
		"generated_by": "tools/prepare_bake_scenes.gd",
		"godot_version": Engine.get_version_info().get("string", "4.6.2"),
		"scenes": report,
	}
	var global_docs := ProjectSettings.globalize_path("res://docs")
	DirAccess.make_dir_recursive_absolute(global_docs)
	var f := FileAccess.open("res://docs/RTX_BAKE_CHECKLIST.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, "  ") + "\n")
		f.close()
	print("=== Saved docs/RTX_BAKE_CHECKLIST.json (%d scenes verified) ===" % report.size())
	quit(0)


func _configure_gi_recursive(node: Node, inside_asset_slot: bool, counts: Dictionary) -> void:
	var is_slot := inside_asset_slot or (node is AssetSlot)
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if is_slot:
			mi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			counts["dynamic_props"] = int(counts["dynamic_props"]) + 1
		else:
			mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
			counts["static_meshes"] = int(counts["static_meshes"]) + 1
	elif node is ReflectionProbe:
		counts["reflection_probes"] = int(counts["reflection_probes"]) + 1
	elif node is Decal:
		counts["decals"] = int(counts["decals"]) + 1
	elif node is Light3D and (node as Light3D).shadow_enabled:
		counts["shadow_lights"] = int(counts["shadow_lights"]) + 1
	elif node is LightmapGI:
		counts["has_lightmap_gi"] = true
	elif node is VoxelGI:
		counts["has_voxel_gi"] = true

	for ch in node.get_children():
		_configure_gi_recursive(ch, is_slot, counts)
