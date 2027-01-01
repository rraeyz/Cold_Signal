extends PanelContainer
## A photograph's reverse survives a locale change. Board notes use their
## normal save format, so the prints require no second inventory or save file.
const ART := preload("res://scripts/ui/dossier_art.gd")
const PRINTS := {
	"letters":"mert", "static":"case_01_4b", "sleeve":"case_03_relay",
	"training":"case_01_4b", "lab":"case_01_4b", "fire":"case_02_karasu",
	"relay":"mert", "armory":"case_03_relay", "command":"complex_orhan_kaya", "tapes":"case_02_karasu",
}
var codes: Array[String] = []
var index := 0
var reverse := false
var page := PanelContainer.new()
var picture := TextureRect.new()
var caption := Label.new()
var flip := Button.new()
var reply := Button.new()
var number := Label.new()
var turn: Tween
var lang: Node
signal knock_requested


static func note_key(code: String) -> String:
	return ("keepsake." if code in ["letters","static","sleeve"] else "drawer.") + code


static func complete(state: CaseState) -> bool:
	return state.case_id == "case_01_4b" and state.board_cards.has_all(["note:print_letters","note:print_static","note:print_sleeve"])


func _ready() -> void:
	lang = get_node("/root/I18n")
	var stack := VBoxContainer.new()
	add_child(stack)
	var row := HBoxContainer.new()
	stack.add_child(row)
	for direction in [-1,1]:
		var button := Button.new()
		button.text = "‹" if direction < 0 else "›"
		button.custom_minimum_size = Vector2(55,40)
		button.pressed.connect(_browse.bind(direction))
		row.add_child(button)
		if direction < 0:
			number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			number.size_flags_horizontal = SIZE_EXPAND_FILL
			row.add_child(number)
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Color("e7dabb")
	sheet.set_content_margin_all(16)
	sheet.content_margin_bottom = 32
	sheet.shadow_size = 6
	page.add_theme_stylebox_override("panel",sheet)
	page.size_flags_vertical = SIZE_EXPAND_FILL
	stack.add_child(page)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	page.add_child(picture)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("font",preload("res://assets/fonts/LiberationMono-Regular.ttf"))
	caption.add_theme_color_override("font_color",Color("283644"))
	page.add_child(caption)
	stack.add_child(flip)
	flip.pressed.connect(_turn)
	stack.add_child(reply)
	reply.pressed.connect(func() -> void: knock_requested.emit())
	hide()


func collect(state: CaseState) -> void:
	codes.clear()
	for note in state.board_notes:
		var id := str(note.id)
		if id.begins_with("print_") and PRINTS.has(id.trim_prefix("print_")):
			codes.push_front(id.trim_prefix("print_"))
	reply.visible = complete(state) and not state.board_cards.has("note:answer_4b")
	reply.text = lang.t("keepsake.reply")
	if not codes.is_empty():
		index = 0
		_browse(0)


func _browse(step: int) -> void:
	if codes.is_empty():
		return
	if turn and turn.is_valid():
		turn.kill()
	page.scale = Vector2.ONE
	index = wrapi(index+step,0,codes.size())
	reverse = false
	number.text = "%02d   /   %02d" % [index+1,codes.size()]
	picture.texture = ART.texture(PRINTS[codes[index]])
	caption.text = lang.t(note_key(codes[index]))
	_render()


func _render() -> void:
	picture.visible = not reverse
	caption.visible = reverse
	flip.text = lang.t("keepsake.front" if reverse else "keepsake.flip")


func _turn() -> void:
	if turn and turn.is_valid():
		return
	reverse = not reverse
	page.pivot_offset = page.size*.5
	turn = create_tween()
	turn.tween_property(page,"scale:x",.015,.13).set_trans(Tween.TRANS_SINE)
	turn.tween_callback(_render)
	turn.tween_property(page,"scale:x",1.,.16).set_trans(Tween.TRANS_SINE)
