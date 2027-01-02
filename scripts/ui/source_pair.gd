extends HBoxContainer
## Two independent readings. Browsing never dispatches an evidence action.
const FACE := preload("res://assets/fonts/LiberationMono-Regular.ttf")
const BOLD := preload("res://assets/fonts/LiberationMono-Bold.ttf")
var ids: Array = []
var selectors: Array[OptionButton] = []
var sheets: Array[RichTextLabel] = []
var state: CaseState


func _ready() -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation",18)
	for side in 2:
		var stack := VBoxContainer.new()
		stack.size_flags_horizontal = SIZE_EXPAND_FILL
		add_child(stack)
		var pick := OptionButton.new()
		pick.fit_to_longest_item = false
		pick.clip_text = true
		pick.item_selected.connect(_choose.bind(side))
		stack.add_child(pick)
		selectors.append(pick)
		var body := RichTextLabel.new()
		body.size_flags_vertical = SIZE_EXPAND_FILL
		body.selection_enabled = true
		body.add_theme_font_override("normal_font",FACE)
		body.add_theme_font_size_override("normal_font_size",17)
		body.add_theme_constant_override("line_separation",6)
		body.add_theme_color_override("default_color",Color("242d34"))
		var paper := StyleBoxFlat.new()
		paper.bg_color = Color("ebdec0") if side==0 else Color("e2d9bf")
		paper.border_width_top = 3
		paper.border_color = Color("873d30") if side==0 else Color("354959")
		paper.set_content_margin_all(21.)
		body.add_theme_stylebox_override("normal",paper)
		stack.add_child(body)
		sheets.append(body)


func bind_sources(next: CaseState) -> void:
	var keep := current() if state==next else []
	state = next
	ids = state.discovered_clues.keys()
	ids.reverse()
	ids = ids.filter(func(cid): return not state.case_data.get_clue(cid).is_empty())
	var trn := get_node("/root/I18n")
	for side in 2:
		var pick := selectors[side]
		pick.clear()
		sheets[side].clear()
		for i in ids.size():
			var clue := state.case_data.get_clue(ids[i])
			pick.add_item("%02d    %s" % [ids.size()-i,trn.field_text(clue.title_key)])
	if ids.size()<2:
		return
	for side in 2:
		var idx := ids.find(keep[side]) if keep.size()==2 else -1
		if idx<0 or (side==1 and idx==selectors[0].selected):
			idx = 1 if side==1 and selectors[0].selected==0 else 0
		selectors[side].select(idx)
		_read(side)


func current() -> Array:
	if ids.size()<2:
		return []
	return [ids[selectors[0].selected],ids[selectors[1].selected]]


func _choose(index: int, side: int) -> void:
	selectors[side].select(index)
	_read(side)


func _read(side: int) -> void:
	var idx := selectors[side].selected
	var cid: String = ids[idx]
	var clue := state.case_data.get_clue(cid)
	var trn := get_node("/root/I18n")
	var sheet := sheets[side]
	var key := "paper."+cid
	sheet.clear()
	sheet.push_font(BOLD)
	sheet.push_color(Color("783727" if side==0 else "324b59"))
	sheet.add_text(trn.field_text(clue.title_key)+"\n\n")
	sheet.pop()
	sheet.pop()
	sheet.add_text(trn.t(key) if trn.has_key(key) else trn.field_text(clue.detail_key))
	sheet.scroll_to_line(0)
	selectors[1-side].set_item_disabled(idx,true)
	for i in ids.size():
		if i!=idx:
			selectors[1-side].set_item_disabled(i,false)


func restore_pair(pair: Array) -> void:
	for side in 2:
		_choose(ids.find(pair[side]),side)


func citation(pair: Array) -> String:
	var names := PackedStringArray()
	for cid in pair:
		names.append(get_node("/root/I18n").field_text(get_node("/root/GameSession").case_data.get_clue(cid).title_key))
	return "  ×  ".join(names)
