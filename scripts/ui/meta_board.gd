class_name MetaBoardOverlay
extends PanelContainer

## 3-Case Meta-Board & True Ending Epilogue connecting:
## Case 01 (Apartment 4B) -> Case 02 (Karasu Ward 4) -> Case 03 (Karasu Relay Tower).
## Tracks End-of-Case Bureau Decisions (`seal_file` vs `go_public`), cross-case callbacks,
## and unlocks the True Ending Epilogue once all 3 campaign cases are solved!

signal closed()

var is_open: bool = false
var _title_lbl: Label = null
var _summary_lbl: RichTextLabel = null
var _epilogue_lbl: RichTextLabel = null
var _close_btn: Button = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(780, 520)
	visible = false
	_build_ui()


func _build_ui() -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 20)
	m.add_theme_constant_override("margin_bottom", 20)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.modulate = Color(0.95, 0.78, 0.42)
	head.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.pressed.connect(close_meta)
	head.add_child(_close_btn)

	_summary_lbl = RichTextLabel.new()
	_summary_lbl.bbcode_enabled = true
	_summary_lbl.custom_minimum_size = Vector2(0, 180)
	v.add_child(_summary_lbl)

	v.add_child(HSeparator.new())

	_epilogue_lbl = RichTextLabel.new()
	_epilogue_lbl.bbcode_enabled = true
	_epilogue_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_epilogue_lbl)


func open_meta() -> void:
	is_open = true
	visible = true
	refresh_meta()


func close_meta() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	closed.emit()


static func evaluate_campaign_ending(profile: Dictionary) -> Dictionary:
	var ranks: Dictionary = profile.get("ranks", {}) as Dictionary
	var decisions: Dictionary = profile.get("decisions", {}) as Dictionary
	var solved := 0
	var public_votes := 0
	var seal_votes := 0
	for cid in ["case_01_4b", "case_02_karasu", "case_03_relay"]:
		if not str(ranks.get(cid, "")).is_empty():
			solved += 1
		var dec := str(decisions.get(cid, ""))
		if dec == "go_public":
			public_votes += 1
		elif dec == "seal_file":
			seal_votes += 1
	var unlocked := solved >= 3
	var ending_id := "locked"
	if unlocked:
		ending_id = "true_ending_public" if public_votes >= seal_votes else "true_ending_sealed"
	return {
		"solved_count": solved,
		"total_campaign": 3,
		"unlocked": unlocked,
		"ending_id": ending_id,
		"public_votes": public_votes,
		"seal_votes": seal_votes,
	}


func refresh_meta() -> void:
	var i18n := get_node_or_null("/root/I18n")
	var sm := get_node_or_null("/root/SaveManager")
	var profile: Dictionary = sm.load_profile() if sm != null else {}
	var res := evaluate_campaign_ending(profile)

	_title_lbl.text = str(i18n.call("t", "meta.title")) if i18n != null else "KARASU 1978 — 3-CASE META-BOARD"
	_close_btn.text = str(i18n.call("t", "ui.close")) if i18n != null else "Close"

	var ranks: Dictionary = profile.get("ranks", {}) as Dictionary
	var decisions: Dictionary = profile.get("decisions", {}) as Dictionary
	var lines: Array[String] = []
	for cid in ["case_01_4b", "case_02_karasu", "case_03_relay"]:
		var rk := str(ranks.get(cid, "UNSOLVED"))
		var dc := str(decisions.get(cid, "—"))
		lines.append("• [b]%s[/b]  |  Rank: [color=#f2c265]%s[/color]  |  Decision: %s" % [cid, rk, dc])
	_summary_lbl.text = "\n".join(lines)

	if bool(res.get("unlocked", false)):
		var key := "meta.ending_public" if str(res["ending_id"]) == "true_ending_public" else "meta.ending_sealed"
		_epilogue_lbl.text = str(i18n.call("t", key)) if i18n != null else "TRUE ENDING UNLOCKED: " + str(res["ending_id"])
	else:
		_epilogue_lbl.text = str(i18n.call("t", "meta.locked", {"n": int(res["solved_count"])})) if i18n != null else "Solve all 3 campaign cases to unlock True Ending (%d/3)." % int(res["solved_count"])
