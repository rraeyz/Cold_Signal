class_name SaveMigrations
extends RefCounted

## Version 1 stored only the requested end stops. Never infer a partial angle.
static func v1_to_v2(source: Dictionary) -> Dictionary:
	var result := source.duplicate(true)
	var mechanisms := {}
	for group in ["doors", "drawers"]:
		if not source.get(group, {}) is Dictionary:
			return {}
		for id in source.get(group, {}):
			var value: Variant = source[group][id]
			if not value is bool or mechanisms.has(id):
				return {}
			var stop := 1.0 if value else 0.0
			mechanisms[id] = {"kind":"door" if group == "doors" else "drawer",
				"progress":stop, "target":stop, "revision":0, "quiet":false}
		result.erase(group)
	result.mechanisms = mechanisms
	result.version = 2
	return result
