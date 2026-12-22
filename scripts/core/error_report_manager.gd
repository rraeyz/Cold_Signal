class_name ErrorReportManager
extends RefCounted

## Crash-safe rolling diagnostic telemetry logger for local RTX 4050 troubleshooting.
## Records the last 50 gameplay/asset/network events and writes `user://logs/cold_signal_diag.txt`.

const MAX_EVENTS := 50
static var _events: Array[String] = []


static func log_event(category: String, message: String) -> void:
	var ts := Time.get_datetime_string_from_system(true)
	_events.append("[%s] [%s] %s" % [ts, category.to_upper(), message])
	while _events.size() > MAX_EVENTS:
		_events.pop_front()


static func get_recent_events() -> Array[String]:
	return _events.duplicate()


static func write_diagnostic_report(extra_context: Dictionary = {}) -> Dictionary:
	var dir_abs := ProjectSettings.globalize_path("user://logs")
	DirAccess.make_dir_recursive_absolute(dir_abs)
	var out_path := "user://logs/cold_signal_diag.txt"

	var lines: Array[String] = [
		"=== COLD SIGNAL DIAGNOSTIC REPORT ===",
		"Timestamp (UTC): %s" % Time.get_datetime_string_from_system(true),
		"Engine: Godot %s" % Engine.get_version_info().get("string", "4.6.2"),
		"OS: %s" % OS.get_name(),
		"Display Driver: %s" % DisplayServer.get_name(),
		"AssetSlot Cache: %s" % JSON.stringify(AssetSlot.get_cache_stats()),
		"Extra Context: %s" % JSON.stringify(extra_context),
		"",
		"--- Recent Events (%d) ---" % _events.size(),
	]
	for ev in _events:
		lines.append(ev)

	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "path": out_path}
	f.store_string("\n".join(lines) + "\n")
	f.close()
	return {"ok": true, "path": out_path, "event_count": _events.size()}
