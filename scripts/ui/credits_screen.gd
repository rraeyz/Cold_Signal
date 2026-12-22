class_name CreditsScreen
extends PanelContainer

## Dynamic In-Game Credits Screen parsing `res://CREDITS.md` (CC0 Poly Haven,
## AmbientCG, Kenney, Sonniss, Liberation Fonts, Godot 4.6.2 + Jolt Physics).

signal closed()

var is_open: bool = false
var _title_lbl: Label = null
var _body: RichTextLabel = null
var _close_btn: Button = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(720, 520)
	visible = false
	_build_ui()


func _build_ui() -> void:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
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
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.modulate = Color(0.95, 0.80, 0.44)
	head.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.pressed.connect(close_credits)
	head.add_child(_close_btn)

	v.add_child(HSeparator.new())

	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_body)


func open_credits() -> void:
	is_open = true
	visible = true
	var i18n := get_node_or_null("/root/I18n")
	_title_lbl.text = str(i18n.call("t", "credits.title")) if i18n != null else "COLD SIGNAL — CREDITS & CC0 LICENSES"
	_close_btn.text = str(i18n.call("t", "ui.close")) if i18n != null else "Close"
	var text := "Cold Signal — Case 4B & Karasu Complex\nEngine: Godot 4.6.2 (Forward+ / Jolt Physics)\n\n"
	if FileAccess.file_exists("res://CREDITS.md"):
		text += FileAccess.get_file_as_string("res://CREDITS.md")
	_body.text = text


func close_credits() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	closed.emit()
