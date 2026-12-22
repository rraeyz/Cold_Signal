class_name BureauTheme
extends RefCounted

## Custom Detective Noir UI Theme for Cold Signal.
## Deep slate-navy backgrounds, warm aged-amber accents, crisp brass borders,
## and high-contrast button focus/hover states for both mouse and gamepad.

static var _cached_theme: Theme = null


static func get_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme

	var t := Theme.new()
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.055, 0.070, 0.102, 0.96)
	panel_sb.border_color = Color(0.32, 0.42, 0.56, 0.88)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(6)
	panel_sb.content_margin_left = 12
	panel_sb.content_margin_right = 12
	panel_sb.content_margin_top = 10
	panel_sb.content_margin_bottom = 10
	t.set_stylebox("panel", "PanelContainer", panel_sb)

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.095, 0.122, 0.172, 0.95)
	btn_normal.border_color = Color(0.30, 0.40, 0.54, 0.85)
	btn_normal.set_border_width_all(1)
	btn_normal.set_corner_radius_all(4)
	btn_normal.content_margin_left = 12
	btn_normal.content_margin_right = 12
	btn_normal.content_margin_top = 6
	btn_normal.content_margin_bottom = 6

	var btn_hover := btn_normal.duplicate() as StyleBoxFlat
	btn_hover.bg_color = Color(0.145, 0.188, 0.255, 0.98)
	btn_hover.border_color = Color(0.92, 0.72, 0.36, 0.95)
	btn_hover.set_border_width_all(2)

	var btn_pressed := btn_normal.duplicate() as StyleBoxFlat
	btn_pressed.bg_color = Color(0.22, 0.18, 0.10, 0.98)
	btn_pressed.border_color = Color(1.0, 0.80, 0.42, 1.0)
	btn_pressed.set_border_width_all(2)

	var btn_disabled := btn_normal.duplicate() as StyleBoxFlat
	btn_disabled.bg_color = Color(0.06, 0.07, 0.09, 0.65)
	btn_disabled.border_color = Color(0.20, 0.24, 0.30, 0.45)

	t.set_stylebox("normal", "Button", btn_normal)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_pressed)
	t.set_stylebox("focus", "Button", btn_hover)
	t.set_stylebox("disabled", "Button", btn_disabled)

	t.set_color("font_color", "Button", Color(0.88, 0.92, 0.97))
	t.set_color("font_hover_color", "Button", Color(1.0, 0.92, 0.72))
	t.set_color("font_pressed_color", "Button", Color(1.0, 0.85, 0.45))
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.50, 0.58))
	t.set_color("font_color", "Label", Color(0.86, 0.90, 0.96))

	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.04, 0.055, 0.08, 0.95)
	pb_bg.border_color = Color(0.26, 0.34, 0.46, 0.8)
	pb_bg.set_border_width_all(1)
	pb_bg.set_corner_radius_all(3)

	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = Color(0.90, 0.66, 0.28, 0.95)
	pb_fill.set_corner_radius_all(2)

	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)

	_cached_theme = t
	return _cached_theme


static func apply_to(control: Control) -> void:
	if control != null:
		control.theme = get_theme()
