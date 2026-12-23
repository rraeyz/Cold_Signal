extends SceneTree

## Automated 5-Map Performance & Jolt Physics Benchmark Runner.
## Run: godot --headless --path . --script res://tools/benchmark_scenes.gd
## Measures load time (ms), node count, active shadows (<=4), BoxOccluder3D count,
## AssetSlots, ReflectionProbes, and 20-tick Jolt Physics frame time across ALL 5 maps.

const SCENES: Array[Dictionary] = [
	{"id": "case_00_tutorial", "path": "res://scenes/world/bureau_training.tscn"},
	{"id": "case_01_4b", "path": "res://scenes/world/apartment_4b.tscn"},
	{"id": "case_02_karasu", "path": "res://scenes/world/karasu_ward4.tscn"},
	{"id": "case_03_relay", "path": "res://scenes/world/karasu_relay.tscn"},
	{"id": "case_complex_karasu", "path": "res://scenes/world/karasu_complex.tscn"},
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== Cold Signal 5-Map Performance & Jolt Physics Benchmark ===")
	var results: Array[Dictionary] = []
	var all_pass := true

	for sc in SCENES:
		var cid := str(sc["id"])
		var path := str(sc["path"])
		var t0 := Time.get_ticks_usec()
		var ps := load(path) as PackedScene
		var inst := ps.instantiate() as Node3D
		root.add_child(inst)
		await process_frame
		var load_ms := (Time.get_ticks_usec() - t0) / 1000.0

		var metrics := {"nodes": 0, "shadows": 0, "occluders": 0, "slots": 0, "probes": 0, "decals": 0}
		_count_nodes(inst, metrics)

		# Measure 20 Jolt physics frames with an FPSController spawned inside!
		var player := FPSController.new()
		root.add_child(player)
		if inst.has_method("get_spawn_position"):
			player.global_position = inst.call("get_spawn_position") as Vector3
		else:
			player.global_position = Vector3(0.0, 0.0, 1.4)
		var pt0 := Time.get_ticks_usec()
		for _f in range(20):
			await physics_frame
		var phys_avg_ms := ((Time.get_ticks_usec() - pt0) / 1000.0) / 20.0

		var shadow_ok := int(metrics["shadows"]) <= 4
		if not shadow_ok:
			all_pass = false

		var row := {
			"case_id": cid,
			"scene": path,
			"load_ms": snappedf(load_ms, 0.1),
			"phys_step_ms": snappedf(phys_avg_ms, 0.01),
			"nodes": int(metrics["nodes"]),
			"active_shadows": int(metrics["shadows"]),
			"occluders": int(metrics["occluders"]),
			"asset_slots": int(metrics["slots"]),
			"probes": int(metrics["probes"]),
			"decals": int(metrics["decals"]),
			"shadow_budget_ok": shadow_ok,
		}
		results.append(row)
		print("  [%s] %s | Load=%.1fms | Phys=%.2fms | Nodes=%d | Shadows=%d/4 | Occluders=%d | Slots=%d" % [
			"PASS" if shadow_ok else "FAIL", cid, row["load_ms"], row["phys_step_ms"],
			row["nodes"], row["active_shadows"], row["occluders"], row["asset_slots"]
		])

		root.remove_child(player)
		player.free()
		root.remove_child(inst)
		inst.free()

	var global_docs := ProjectSettings.globalize_path("res://docs")
	DirAccess.make_dir_recursive_absolute(global_docs)

	var jf := FileAccess.open("res://docs/BENCHMARK_REPORT.json", FileAccess.WRITE)
	if jf != null:
		jf.store_string(JSON.stringify({"all_pass": all_pass, "maps": results}, "  ") + "\n")
		jf.close()

	var md: Array[String] = [
		"# Cold Signal — 5-Map Performance & Jolt Physics Benchmark Report",
		"",
		"Generated automatically by `tools/benchmark_scenes.gd` (Godot 4.6.2 Headless + Jolt Physics).",
		"",
		"| Case / Map | Load (ms) | Jolt Step (ms) | Nodes | Active Shadows | BoxOccluder3D | AssetSlots | Probes | Decals | Status |",
		"|---|---|---|---|---|---|---|---|---|---|",
	]
	for r in results:
		md.append("| `%s` | %.1f | %.2f | %d | %d / 4 | %d | %d | %d | %d | %s |" % [
			r["case_id"], r["load_ms"], r["phys_step_ms"], r["nodes"], r["active_shadows"],
			r["occluders"], r["asset_slots"], r["probes"], r["decals"], "PASS" if bool(r["shadow_budget_ok"]) else "FAIL"
		])
	var mf := FileAccess.open("res://docs/BENCHMARK_REPORT.md", FileAccess.WRITE)
	if mf != null:
		mf.store_string("\n".join(md) + "\n")
		mf.close()

	print("=== Saved docs/BENCHMARK_REPORT.{json,md} ===")
	quit(0 if all_pass else 1)


func _count_nodes(n: Node, m: Dictionary) -> void:
	m["nodes"] = int(m["nodes"]) + 1
	if n is Light3D and (n as Light3D).shadow_enabled and (n as Light3D).visible:
		m["shadows"] = int(m["shadows"]) + 1
	elif n is OccluderInstance3D:
		m["occluders"] = int(m["occluders"]) + 1
	elif n is AssetSlot:
		m["slots"] = int(m["slots"]) + 1
	elif n is ReflectionProbe:
		m["probes"] = int(m["probes"]) + 1
	elif n is Decal:
		m["decals"] = int(m["decals"]) + 1
	for ch in n.get_children():
		_count_nodes(ch, m)
