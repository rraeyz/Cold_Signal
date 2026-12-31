extends VBoxContainer
## Reconstruct one continuous path from the master card to the transmitter.
## A plausible time alone is insufficient. Match the door codes too.
signal changed(message: String)
const RECORDS := [
	[10,"G","T","turbine"],
	[11,"T","04","ward"],
	[12,"T","K","vault"],
	[13,"04","A","roof"],
	[14,"K","09","restart"]
]
var picked: Array[int] = []
var slips: Array[Button] = []
var trail := Label.new()
var lang: Node


func _ready() -> void:
	lang = get_node("/root/I18n")
	custom_minimum_size.x = 372
	alignment = ALIGNMENT_CENTER
	add_theme_constant_override("separation",8)
	trail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trail.add_theme_font_size_override("font_size",20)
	trail.modulate = Color("ffcd84")
	add_child(trail)
	for index in [3,2,0,4,1]:
		var btn := Button.new()
		btn.custom_minimum_size.y = 48
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size",16)
		btn.pressed.connect(select.bind(index))
		btn.set_meta("row",index)
		add_child(btn)
		slips.append(btn)


func reset() -> void:
	picked.clear()
	_refresh()
	slips[0].grab_focus()


func select(index: int) -> void:
	if not is_visible_in_tree() or index<0 or index>=RECORDS.size():
		return
	if picked.has(index):
		picked.resize(picked.find(index))
	elif picked.size()<3:
		picked.append(index)
	else:
		changed.emit("field.undo")
		return
	_refresh()
	changed.emit("field.time_prompt")


func _refresh() -> void:
	trail.text = "03.09    G"
	for index in picked:
		trail.text += "   →   "+str(RECORDS[index][2])
	for btn in slips:
		var index: int = btn.get_meta("row")
		var row: Array = RECORDS[index]
		var step := picked.find(index)
		var prefix := "○" if step<0 else str(step+1)
		btn.text = "  %s   03.%02d    %s → %s     %s" % [prefix,row[0],row[1],row[2],lang.t("trace."+row[3])]
		btn.modulate = Color("ffe1a0") if step>=0 else Color("bbd6d5")


func verdict() -> String:
	if picked.size()!=3:
		return "field.time_prompt"
	var previous := 9
	var door := "G"
	for index in picked:
		var row: Array = RECORDS[index]
		if row[0]<=previous:
			return "field.time_miss"
		if row[1]!=door:
			return "field.break"
		previous = row[0]
		door = row[2]
	return "" if door=="09" and previous==14 else "field.dead"
