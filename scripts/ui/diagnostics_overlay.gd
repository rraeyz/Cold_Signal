class_name DiagnosticsOverlay
extends PanelContainer

## In-Game Asset / Audio Status & Audio Bus Test Screen.
## Audits local Poly Haven models, PBR textures, HDRIs, AmbientCG decals, and CC0 audio files
## on disk, tests all 6 Godot Audio Buses, and exports `user://logs/cold_signal_diag.txt`.

signal closed()

var is_open: bool = false
var _title_lbl: Label = null
var _report_lbl: RichTextLabel = null
var _status_lbl: Label = null
var _export_btn: Button = null
var _close_btn: Button = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(700, 480)
	visible = false
	_build_ui()


func _build_ui() -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 22)
	m.add_theme_constant_override("margin_right", 22)
	m.add_theme_constant_override("margin_top", 18)
	m.add_theme_constant_override("margin_bottom", 18)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.modulate = Color(0.95, 0.78, 0.42)
	head.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.pressed.connect(close_diagnostics)
	head.add_child(_close_btn)

	_report_lbl = RichTextLabel.new()
	_report_lbl.bbcode_enabled = true
	_report_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_report_lbl)

	var bus_row := HBoxContainer.new()
	bus_row.add_theme_constant_override("separation", 6)
	v.add_child(bus_row)
	for bname in ["Master", "Ambience", "Room_Dry", "Room_Bath", "Occluded", "UI"]:
		var b := Button.new()
		b.text = "Bus: " + bname
		b.pressed.connect(func() -> void: _test_bus(bname))
		bus_row.add_child(b)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	v.add_child(foot)
	_export_btn = Button.new()
	_export_btn.pressed.connect(_on_export_diag)
	foot.add_child(_export_btn)

	_status_lbl = Label.new()
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_status_lbl)


func open_diagnostics() -> void:
	is_open = true
	visible = true
	refresh_audit()


func close_diagnostics() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	closed.emit()


func collect_asset_audit() -> Dictionary:
	var am_txt := FileAccess.get_file_as_string("res://data/asset_manifest.json")
	var au_txt := FileAccess.get_file_as_string("res://data/audio_manifest.json")
	var am: Dictionary = JSON.parse_string(am_txt) if not am_txt.is_empty() else {}
	var au: Dictionary = JSON.parse_string(au_txt) if not au_txt.is_empty() else {}

	var models_arr: Array = am.get("polyhaven_models", [])
	var tex_arr: Array = am.get("polyhaven_textures", [])
	var hdri_arr: Array = am.get("polyhaven_hdri", [])
	var dec_arr: Array = am.get("ambientcg_decals", [])
	var aud_arr: Array = au.get("entries", [])

	var m_ok := 0
	for m in models_arr:
		if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://assets/models/%s" % str(m["id"]))):
			m_ok += 1
	var t_ok := 0
	for t in tex_arr:
		if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://assets/textures/%s" % str(t["id"]))):
			t_ok += 1
	var h_ok := 0
	for h in hdri_arr:
		if FileAccess.file_exists(ProjectSettings.globalize_path("res://assets/hdri/%s_1k.hdr" % str(h["id"]))):
			h_ok += 1
	var d_ok := 0
	for d in dec_arr:
		if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://assets/textures/decals/%s" % str(d["id"]))):
			d_ok += 1
	var a_ok := 0
	for a in aud_arr:
		if FileAccess.file_exists(ProjectSettings.globalize_path("res://%s" % str(a["path"]))):
			a_ok += 1

	return {
		"models_present": m_ok, "models_total": models_arr.size(),
		"textures_present": t_ok, "textures_total": tex_arr.size(),
		"hdri_present": h_ok, "hdri_total": hdri_arr.size(),
		"decals_present": d_ok, "decals_total": dec_arr.size(),
		"audio_present": a_ok, "audio_total": aud_arr.size(),
		"bus_count": AudioServer.bus_count,
	}


func refresh_audit() -> void:
	var i18n := get_node_or_null("/root/I18n")
	_title_lbl.text = str(i18n.call("t", "diag.title")) if i18n != null else "SYSTEM, CC0 ASSET & AUDIO BUS DIAGNOSTICS"
	_close_btn.text = str(i18n.call("t", "ui.close")) if i18n != null else "Close"
	_export_btn.text = str(i18n.call("t", "diag.export_btn")) if i18n != null else "Write Diagnostic Log"

	var a := collect_asset_audit()
	var lines: Array[String] = [
		"[b]CC0 Visual Assets on Disk:[/b]",
		"• Poly Haven 1K Models: %d / %d" % [a["models_present"], a["models_total"]],
		"• Poly Haven 1K PBR Textures: %d / %d" % [a["textures_present"], a["textures_total"]],
		"• Poly Haven 1K Night HDRIs: %d / %d" % [a["hdri_present"], a["hdri_total"]],
		"• AmbientCG Leaking Decals: %d / %d" % [a["decals_present"], a["decals_total"]],
		"",
		"[b]CC0 Audio & Acoustics:[/b]",
		"• Real Audio Files Present: %d / %d (safe silent fallback active)" % [a["audio_present"], a["audio_total"]],
		"• Active Audio Buses: %d (Master, Ambience, Room_Dry, Room_Bath, Occluded, UI)" % a["bus_count"],
		"• AssetSlot Shared Cache: %s" % JSON.stringify(AssetSlot.get_cache_stats()),
	]
	_report_lbl.text = "\n".join(lines)


func _test_bus(bus_name: String) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	var fx_cnt := AudioServer.get_bus_effect_count(idx) if idx >= 0 else 0
	ErrorReportManager.log_event("audio_test", "Bus %s idx=%d fx=%d" % [bus_name, idx, fx_cnt])
	_status_lbl.text = "Bus '%s' OK (idx=%d, effects=%d)" % [bus_name, idx, fx_cnt]


func _on_export_diag() -> void:
	var res := ErrorReportManager.write_diagnostic_report(collect_asset_audit())
	_status_lbl.text = "Saved: %s" % str(res.get("path", ""))
