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
var _prints := HBoxContainer.new()
var _picker := OptionButton.new()
var _decisions := VBoxContainer.new()
var _selected_run := ""
var profile_path := SaveManagerService.DEFAULT_PROFILE_PATH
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
	_summary_lbl.custom_minimum_size = Vector2(0, 82)
	v.add_child(_summary_lbl)

	_picker.item_selected.connect(func(index: int) -> void:
		_selected_run = _picker.get_item_metadata(index)
		refresh_meta()
	)
	v.add_child(_picker)
	v.add_child(HSeparator.new())

	_epilogue_lbl = RichTextLabel.new()
	_epilogue_lbl.bbcode_enabled = true
	_epilogue_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	row.add_child(_prints)
	_epilogue_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_epilogue_lbl)
	v.add_child(_decisions)
	for choice in StoryRun.CHOICES:
		var button := Button.new()
		button.name = choice
		button.pressed.connect(_decide.bind(choice))
		_decisions.add_child(button)


func _decide(choice: String) -> void:
	var sm := get_node("/root/SaveManager")
	var history: Dictionary = sm.load_profile(profile_path).get("campaigns",{}).get(_selected_run,{})
	if not StoryRun.complete(history) or not history.final_choice.is_empty():
		return
	history.final_choice = choice
	history.epilogue_seen = true
	if not sm.store_story(history, profile_path):
		_epilogue_lbl.text = get_node("/root/I18n").t("save.fail")
		return
	refresh_meta()


func open_meta() -> void:
	_selected_run = ""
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
	var histories: Dictionary = profile.get("campaigns",{})
	var run: Dictionary = histories.get(profile.get("active_campaign",""),{})
	var ending := "locked"
	var count := 0
	if StoryRun.valid(run):
		count = run.solved_cases.size()
		if StoryRun.complete(run) and not run.final_choice.is_empty():
			ending = "true_ending_public" if run.final_choice=="go_public" else "true_ending_sealed"
	elif profile.get("ending_id") in ["true_ending_public","true_ending_sealed"]:
		ending = profile.ending_id
		count = 3
	return {"solved_count":count,"total_campaign":3,"unlocked":ending!="locked","ending_id":ending,"run":run}


func refresh_meta() -> void:
	var i18n := get_node_or_null("/root/I18n")
	var sm := get_node_or_null("/root/SaveManager")
	var profile: Dictionary = sm.load_profile(profile_path) if sm != null else {}
	_picker.clear()
	var runs: Dictionary = profile.get("campaigns",{})
	if _selected_run.is_empty():
		_selected_run = profile.get("active_campaign","")
	for key in runs:
		var run: Variant = runs[key]
		if not StoryRun.valid(run) or run.campaign_id!=key:
			continue
		var index := _picker.item_count
		_picker.add_item("%s  /  %s   ·   %d / 3" % [i18n.t("story.archive"),key.left(8).to_upper(),run.solved_cases.size()])
		_picker.set_item_metadata(index,key)
		if key==_selected_run:
			_picker.select(index)
	_picker.visible = _picker.item_count>0
	profile["active_campaign"] = _selected_run
	var res := evaluate_campaign_ending(profile)
	_title_lbl.text = i18n.t("story.archive")
	_close_btn.text = i18n.t("menu.back")
	var lines: Array[String] = []
	var solved: Array = res.run.get("solved_cases",[])
	var titles := ["case.4b.title","case.k2.title","case.k3.title"]
	for idx in StoryRun.CASES.size():
		var mark := "✓" if StoryRun.CASES[idx] in solved else "—"
		lines.append(mark+"   "+i18n.t(titles[idx]))
	_summary_lbl.text = "\n".join(lines)
	_decisions.visible = StoryRun.complete(res.run) and not res.unlocked
	for button in _decisions.get_children():
		button.text = i18n.t("story."+str(button.name))
	for print_node in _prints.get_children():
		_prints.remove_child(print_node)
		print_node.queue_free()
	_prints.visible = res.unlocked and StoryRun.complete(res.run)
	if _prints.visible:
		for id in [res.run.rescue, res.run.final_choice]:
			_prints.add_child(preload("res://scripts/ui/dossier_art.gd").print_for(id, Vector2(120,160)))
	if bool(res.get("unlocked", false)):
		var key := "meta.ending_public" if str(res["ending_id"]) == "true_ending_public" else "meta.ending_sealed"
		_epilogue_lbl.text = StoryRun.epilogue(res.run,i18n) if StoryRun.complete(res.run) else i18n.t(key)
	elif StoryRun.complete(res.run):
		_epilogue_lbl.text = i18n.t("relay."+res.run.rescue)+"\n"+i18n.t("story.review")
	else:
		_epilogue_lbl.text = str(i18n.call("t", "meta.locked", {"n": int(res["solved_count"])})) if i18n != null else "Solve all 3 campaign cases to unlock True Ending (%d/3)." % int(res["solved_count"])
