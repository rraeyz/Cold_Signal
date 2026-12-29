class_name ReportExhibit
extends PanelContainer
## Show only the sources that actually supported the accepted answers.
var _paper := VBoxContainer.new()
var _image := TextureRect.new()
var _select := OptionButton.new()
var _pairs := Label.new()
var _open := Label.new()
var _source := Label.new()
var _heading := Label.new()
var _question := Label.new()
var _decision := Label.new()
var _action := Label.new()
var _state: CaseState
var _paths := {}


func _ready() -> void:
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Color("e5decb")
	sheet.border_color = Color("a34132")
	sheet.border_width_top = 5
	sheet.set_content_margin_all(22.)
	add_theme_stylebox_override("panel",sheet)
	custom_minimum_size.x = 402
	_paper.add_theme_constant_override("separation",12)
	add_child(_paper)
	for item in [_heading,_pairs,_question,_open,_decision,_action,_source]:
		_paper.add_child(item)
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var title: bool = item==_heading or item==_question or item==_decision
		item.add_theme_font_size_override("font_size",16 if title else 18)
		item.add_theme_color_override("font_color",Color("93332a") if title else Color("252829"))
	_image.custom_minimum_size.y = 165
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_paper.add_child(_image)
	_paper.add_child(_select)
	_select.fit_to_longest_item = false
	_select.item_selected.connect(_show_photo)


func populate(st: CaseState) -> void:
	_state = st
	var locale := get_node("/root/I18n")
	var data := st.case_data
	_heading.text = locale.t("file.confirmed")
	_question.text = locale.t("file.open")
	var lines := PackedStringArray()
	for q in data.final_questions:
		var answer: Dictionary = st.report_answers.get(q.id,{})
		var names := PackedStringArray()
		for id in answer.get("evidence",[]):
			if id in q.supporting_clues and st.is_clue_discovered(id):
				names.append(locale.t(data.get_clue(id).title_key))
		if names.size()>=2:
			lines.append("  +  ".join(names.slice(0,2)))
		if lines.size()==2:
			break
	_heading.visible = not lines.is_empty()
	_pairs.visible = _heading.visible
	_pairs.text = "\n\n".join(lines)
	_open.text = locale.t("file."+st.case_id) if st.case_id in StoryRun.CASES else locale.t("file.other")
	_decision.text = locale.t("file.action")
	_action.text = locale.t("file.custody")
	if st.case_id=="case_02_karasu":
		_action.text = locale.t("file.tower")
	elif st.case_id=="case_03_relay":
		var final: String = st.story.get("final_choice","")
		_action.text = locale.t("file."+final) if final in StoryRun.CHOICES else locale.t("file.review")
	_action.visible = st.case_id in StoryRun.CASES
	_decision.visible = _action.visible
	_source.text = locale.t("file.paper")
	_source.show()
	_image.texture = null
	_select.clear()
	_paths.clear()
	var selected := 0
	for record in st.photos:
		var path := str(record.get("path","")).simplify_path()
		if not path.begins_with("user://photos/") or path.get_extension().to_lower()!="png" or not FileAccess.file_exists(path):
			continue
		var index := _select.item_count
		var clue := data.get_clue(record.get("clue_id",""))
		var title: String = locale.t(clue.title_key) if not clue.is_empty() else locale.t("file.photo")
		_select.add_item("%02d     %s" % [index+1,title])
		var id := str(record.get("id",""))
		_select.set_item_metadata(index,id)
		_paths[index] = path
		if id==st.report_result.get("exhibit",""):
			selected = index
	_select.visible = not _paths.is_empty()
	_image.hide()
	if not _select.visible:
		st.report_result.erase("exhibit")
	if _select.visible:
		_select.select(selected)
		_show_photo(selected)


func _show_photo(index: int) -> void:
	_image.hide()
	_image.texture = null
	_source.show()
	var photo := Image.new()
	if not _paths.has(index) or not FileAccess.file_exists(_paths[index]) or photo.load(_paths[index])!=OK:
		_state.report_result.erase("exhibit")
		return
	if photo.get_width()>800:
		photo.resize(800,maxi(1,roundi(800.*photo.get_height()/photo.get_width())),Image.INTERPOLATE_BILINEAR)
	_image.texture = ImageTexture.create_from_image(photo)
	_image.show()
	_source.hide()
	_state.report_result.exhibit = _select.get_item_metadata(index)
