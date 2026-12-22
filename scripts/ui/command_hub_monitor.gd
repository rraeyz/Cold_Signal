class_name CommandHubMonitor
extends PanelContainer

## Security Command Hub Live Monitor UI (inside Karasu Complex Safe Zone).
## Enables true "Desk Coordinator" co-op role & solo operation planning:
## - Live 4-player positions & tension/heart-rate readout
## - 3-Wing Breaker Grid status
## - 4 Suspect Alibi & Forensic Trace Matcher
## - Seeded Bonus Objectives + Warrant Lock-In & 45s Evidence Containment Launch.

signal closed()
signal warrant_locked(result: Dictionary)
signal containment_extracted(result: Dictionary)

var is_open: bool = false
var ops_engine: ColdCaseEngine = null
var _title_lbl: Label = null
var _seed_lbl: Label = null
var _telemetry_lbl: RichTextLabel = null
var _suspects_lbl: RichTextLabel = null
var _crime_opt: OptionButton = null
var _suspect_opt: OptionButton = null
var _catalyst_opt: OptionButton = null
var _status_lbl: Label = null
var _launch_btn: Button = null
var _extract_btn: Button = null
var _close_btn: Button = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(860, 600)
	visible = false
	_build_ui()


func bind_engine(engine: ColdCaseEngine) -> void:
	ops_engine = engine
	_refresh_view()


func _build_ui() -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 22)
	m.add_theme_constant_override("margin_right", 22)
	m.add_theme_constant_override("margin_top", 16)
	m.add_theme_constant_override("margin_bottom", 16)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 21)
	_title_lbl.modulate = Color(0.95, 0.80, 0.42)
	head.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.pressed.connect(close_monitor)
	head.add_child(_close_btn)

	_seed_lbl = Label.new()
	_seed_lbl.modulate = Color(0.62, 0.86, 1.0)
	v.add_child(_seed_lbl)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	v.add_child(cols)

	_telemetry_lbl = RichTextLabel.new()
	_telemetry_lbl.bbcode_enabled = true
	_telemetry_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_telemetry_lbl.custom_minimum_size = Vector2(360, 260)
	cols.add_child(_telemetry_lbl)

	_suspects_lbl = RichTextLabel.new()
	_suspects_lbl.bbcode_enabled = true
	_suspects_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_suspects_lbl.custom_minimum_size = Vector2(420, 260)
	cols.add_child(_suspects_lbl)

	v.add_child(HSeparator.new())

	var w_row := HBoxContainer.new()
	w_row.add_theme_constant_override("separation", 8)
	v.add_child(w_row)

	_crime_opt = OptionButton.new()
	_crime_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for sc in ColdCaseEngine.CRIME_SCENARIOS:
		_crime_opt.add_item(str(sc["id"]).replace("_", " ").capitalize())
		_crime_opt.set_item_metadata(_crime_opt.item_count - 1, str(sc["id"]))
	w_row.add_child(_crime_opt)

	_suspect_opt = OptionButton.new()
	_suspect_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for sp in ColdCaseEngine.SUSPECT_POOL:
		_suspect_opt.add_item(str(sp["name"]))
		_suspect_opt.set_item_metadata(_suspect_opt.item_count - 1, str(sp["id"]))
	w_row.add_child(_suspect_opt)

	_catalyst_opt = OptionButton.new()
	_catalyst_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for cat in ["brass_candleholders", "copper_resonator", "tape_reel_1978", "patient_ledger_4b"]:
		_catalyst_opt.add_item(cat.replace("_", " ").capitalize())
		_catalyst_opt.set_item_metadata(_catalyst_opt.item_count - 1, cat)
	w_row.add_child(_catalyst_opt)

	_status_lbl = Label.new()
	_status_lbl.modulate = Color(0.95, 0.72, 0.48)
	v.add_child(_status_lbl)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 10)
	v.add_child(act_row)

	_launch_btn = Button.new()
	_launch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_launch_btn.custom_minimum_size = Vector2(0, 40)
	_launch_btn.pressed.connect(_on_lock_warrant)
	act_row.add_child(_launch_btn)

	_extract_btn = Button.new()
	_extract_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_extract_btn.custom_minimum_size = Vector2(0, 40)
	_extract_btn.pressed.connect(_on_extract_pressed)
	act_row.add_child(_extract_btn)


func open_monitor() -> void:
	is_open = true
	visible = true
	_refresh_view()


func close_monitor() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	closed.emit()


func _refresh_view() -> void:
	var i18n := get_node_or_null("/root/I18n")
	_title_lbl.text = str(i18n.call("t", "ops.hub.title")) if i18n != null else "KARASU COMMAND HUB — LIVE TELEMETRY & WARRANT"
	_close_btn.text = str(i18n.call("t", "ui.close")) if i18n != null else "Close"
	_launch_btn.text = str(i18n.call("t", "ops.hub.lock_warrant")) if i18n != null else "Lock Warrant & Start 45s Containment"
	_extract_btn.text = str(i18n.call("t", "ops.hub.extract")) if i18n != null else "Extract Squad & Claim Credits"

	if ops_engine == null:
		return
	_seed_lbl.text = "SEED: %s | STAGE: %d | CONTAINMENT: %.1fs" % [ops_engine.seed_code, ops_engine.stage, ops_engine.containment_remaining]
	_extract_btn.disabled = not ops_engine.containment_complete

	# Telemetry + Wing Power + Co-op Squad
	var tele: Array[String] = ["[b]SQUAD & WING GRID[/b]"]
	var cn := get_node_or_null("/root/CoopNet")
	if cn != null and bool(cn.is_active):
		for pid in (cn.squad_peers as Dictionary).keys():
			var p: Dictionary = (cn.squad_peers as Dictionary)[pid] as Dictionary
			tele.append("• [color=#6bc5ff]%s[/color] (%s) — HR: 82 bpm" % [str(p.get("name", "Agent")), str(p.get("role", "standard"))])
	else:
		tele.append("• [color=#6bc5ff]Solo Investigator[/color] — HR: 78 bpm")
	tele.append("\n[b]BONUS DETECTIVE OBJECTIVES[/b]")
	for o in ops_engine.bonus_objectives:
		var done := bool(ops_engine.completed_objectives.get(str(o["id"]), false))
		var mark := "[color=#5ae67e][DONE][/color]" if done else "[OPEN]"
		tele.append("%s %s (+%d cr)" % [mark, str(o["id"]), int(o.get("reward", 100))])
	_telemetry_lbl.text = "\n".join(tele)

	var slines: Array[String] = ["[b]SUSPECT ALIBI & FORENSIC TRACE MATRIX[/b]"]
	for sp in ops_engine.suspects:
		var sid := str(sp["id"])
		var traces: Array = ops_engine.matched_traces.get(sid, []) as Array
		slines.append("[b]%s[/b] (%s)\n  Alibi: %s\n  Logged Traces: %s" % [
			str(sp["name"]), str(sp["role"]), str(sp["claimed_alibi"]),
			(", ".join(traces) if not traces.is_empty() else "None yet")
		])
	_suspects_lbl.text = "\n".join(slines)


func _on_lock_warrant() -> void:
	if ops_engine == null:
		return
	var crime_id := str(_crime_opt.get_item_metadata(_crime_opt.selected))
	var suspect_id := str(_suspect_opt.get_item_metadata(_suspect_opt.selected))
	var cat_id := str(_catalyst_opt.get_item_metadata(_catalyst_opt.selected))
	var res := ops_engine.lock_in_warrant(crime_id, suspect_id, cat_id)
	if bool(res.get("accepted", false)):
		_status_lbl.text = "WARRANT LOCKED! Evidence Containment active (45s) — hold against 104.7 MHz surge!"
	else:
		_status_lbl.text = "Warrant contradiction detected (Crime:%s Suspect:%s Catalyst:%s)" % [
			str(res.get("crime_ok", false)), str(res.get("suspect_ok", false)), str(res.get("catalyst_ok", false))
		]
	_refresh_view()
	warrant_locked.emit(res)


func _on_extract_pressed() -> void:
	if ops_engine == null:
		return
	var res := ops_engine.extract_squad()
	if bool(res.get("ok", false)):
		_status_lbl.text = "EXTRACTED! Rank %s | +%d Bureau Credits" % [str(res["rank"]), int(res["credits_earned"])]
		containment_extracted.emit(res)
	_refresh_view()
