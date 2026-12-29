class_name BureauTheme
extends RefCounted

## Custom 1978 Bureau Archive Noir UI Theme for Cold Signal.
## Aged charcoal-sepia dossier surfaces, tarnished brass hairlines, warm tungsten-amber
## accents, and crisp folder-tab states matching the 3D rainy-desk archive diorama.

static var _cached_theme: Theme = null
static var text_scale: float = 1.0


static func clear_cache() -> void:
	_cached_theme = null


static func set_text_scale(scale_val: float) -> void:
	var snapped := 1.0
	if scale_val >= 1.375:
		snapped = 1.5
	elif scale_val >= 1.125:
		snapped = 1.25
	if not is_equal_approx(text_scale, snapped):
		text_scale = snapped
		_cached_theme = null


static func get_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme

	var t := Theme.new()
	t.default_font_size = roundi(15.0 * text_scale)

	# Primary aged dossier card surface (deep charcoal-espresso + tarnished brass border).
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.072, 0.064, 0.056, 0.97)
	panel_sb.border_color = Color(0.56, 0.43, 0.24, 0.90)
	panel_sb.set_border_width_all(1)
	panel_sb.border_width_top = 2
	panel_sb.border_width_left = 3
	panel_sb.set_corner_radius_all(3)
	panel_sb.content_margin_left = 14
	panel_sb.content_margin_right = 14
	panel_sb.content_margin_top = 12
	panel_sb.content_margin_bottom = 12
	panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	panel_sb.shadow_size = 12
	t.set_stylebox("panel", "PanelContainer", panel_sb)

	# Archive Folder TabContainer styling.
	var tab_panel := StyleBoxFlat.new()
	tab_panel.bg_color = Color(0.056, 0.050, 0.044, 0.96)
	tab_panel.border_color = Color(0.46, 0.36, 0.20, 0.85)
	tab_panel.set_border_width_all(1)
	tab_panel.border_width_top = 2
	tab_panel.set_corner_radius_all(2)
	tab_panel.content_margin_left = 16
	tab_panel.content_margin_right = 16
	tab_panel.content_margin_top = 14
	tab_panel.content_margin_bottom = 14
	t.set_stylebox("panel", "TabContainer", tab_panel)

	var tab_sel := StyleBoxFlat.new()
	tab_sel.bg_color = Color(0.145, 0.122, 0.090, 0.98)
	tab_sel.border_color = Color(0.90, 0.66, 0.28, 0.98)
	tab_sel.border_width_top = 3
	tab_sel.border_width_left = 1
	tab_sel.border_width_right = 1
	tab_sel.border_width_bottom = 0
	tab_sel.corner_radius_top_left = 3
	tab_sel.corner_radius_top_right = 3
	tab_sel.content_margin_left = 16
	tab_sel.content_margin_right = 16
	tab_sel.content_margin_top = 7
	tab_sel.content_margin_bottom = 7

	var tab_unsel := StyleBoxFlat.new()
	tab_unsel.bg_color = Color(0.088, 0.078, 0.066, 0.92)
	tab_unsel.border_color = Color(0.36, 0.29, 0.18, 0.72)
	tab_unsel.set_border_width_all(1)
	tab_unsel.corner_radius_top_left = 3
	tab_unsel.corner_radius_top_right = 3
	tab_unsel.content_margin_left = 14
	tab_unsel.content_margin_right = 14
	tab_unsel.content_margin_top = 6
	tab_unsel.content_margin_bottom = 6

	var tab_hov := tab_unsel.duplicate() as StyleBoxFlat
	tab_hov.bg_color = Color(0.125, 0.106, 0.082, 0.96)
	tab_hov.border_color = Color(0.76, 0.56, 0.26, 0.90)

	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_unselected", "TabContainer", tab_unsel)
	t.set_stylebox("tab_hovered", "TabContainer", tab_hov)
	t.set_stylebox("tab_focus", "TabContainer", tab_sel)
	t.set_color("font_selected_color", "TabContainer", Color(0.98, 0.86, 0.56))
	t.set_color("font_unselected_color", "TabContainer", Color(0.74, 0.69, 0.60))
	t.set_color("font_hovered_color", "TabContainer", Color(0.94, 0.84, 0.64))

	# Tactile brass-trimmed archive buttons.
	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.112, 0.098, 0.082, 0.96)
	btn_normal.border_color = Color(0.46, 0.36, 0.20, 0.86)
	btn_normal.set_border_width_all(1)
	btn_normal.set_corner_radius_all(3)
	btn_normal.content_margin_left = 12
	btn_normal.content_margin_right = 12
	btn_normal.content_margin_top = 6
	btn_normal.content_margin_bottom = 6

	var btn_hover := btn_normal.duplicate() as StyleBoxFlat
	btn_hover.bg_color = Color(0.175, 0.145, 0.104, 0.98)
	btn_hover.border_color = Color(0.92, 0.68, 0.30, 0.98)
	btn_hover.border_width_left = 3

	var btn_pressed := btn_normal.duplicate() as StyleBoxFlat
	btn_pressed.bg_color = Color(0.24, 0.18, 0.10, 0.98)
	btn_pressed.border_color = Color(1.0, 0.78, 0.38, 1.0)
	btn_pressed.set_border_width_all(2)

	var btn_disabled := btn_normal.duplicate() as StyleBoxFlat
	btn_disabled.bg_color = Color(0.068, 0.062, 0.056, 0.65)
	btn_disabled.border_color = Color(0.24, 0.20, 0.16, 0.45)

	t.set_stylebox("normal", "Button", btn_normal)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_pressed)
	t.set_stylebox("focus", "Button", btn_hover)
	t.set_stylebox("disabled", "Button", btn_disabled)

	t.set_stylebox("normal", "OptionButton", btn_normal)
	t.set_stylebox("hover", "OptionButton", btn_hover)
	t.set_stylebox("pressed", "OptionButton", btn_pressed)
	t.set_stylebox("focus", "OptionButton", btn_hover)

	# Embedded dropdown popup menu (dark archive paper + amber selection highlight).
	var pop_panel := StyleBoxFlat.new()
	pop_panel.bg_color = Color(0.082, 0.072, 0.062, 0.98)
	pop_panel.border_color = Color(0.60, 0.46, 0.24, 0.92)
	pop_panel.set_border_width_all(1)
	pop_panel.set_corner_radius_all(2)
	pop_panel.content_margin_left = 6
	pop_panel.content_margin_right = 6
	pop_panel.content_margin_top = 4
	pop_panel.content_margin_bottom = 4
	var pop_hover := StyleBoxFlat.new()
	pop_hover.bg_color = Color(0.22, 0.17, 0.10, 0.95)
	pop_hover.set_corner_radius_all(2)
	t.set_stylebox("panel", "PopupMenu", pop_panel)
	t.set_stylebox("hover", "PopupMenu", pop_hover)
	t.set_color("font_color", "PopupMenu", Color(0.91, 0.87, 0.79))
	t.set_color("font_hover_color", "PopupMenu", Color(1.0, 0.90, 0.62))

	# Sliders & LineEdit.
	var slider_bg := StyleBoxFlat.new()
	slider_bg.bg_color = Color(0.045, 0.040, 0.035, 0.95)
	slider_bg.border_color = Color(0.36, 0.29, 0.18, 0.80)
	slider_bg.set_border_width_all(1)
	slider_bg.set_corner_radius_all(2)
	slider_bg.content_margin_top = 4
	slider_bg.content_margin_bottom = 4
	var slider_fill := StyleBoxFlat.new()
	slider_fill.bg_color = Color(0.84, 0.60, 0.24, 0.95)
	slider_fill.set_corner_radius_all(2)
	t.set_stylebox("slider", "HSlider", slider_bg)
	t.set_stylebox("grabber_area", "HSlider", slider_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", slider_fill)

	var sep_sb := StyleBoxLine.new()
	sep_sb.color = Color(0.52, 0.40, 0.22, 0.55)
	sep_sb.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep_sb)

	# Warm parchment typography.
	t.set_color("font_color", "Button", Color(0.91, 0.87, 0.80))
	t.set_color("font_hover_color", "Button", Color(1.0, 0.90, 0.64))
	t.set_color("font_pressed_color", "Button", Color(1.0, 0.82, 0.42))
	t.set_color("font_disabled_color", "Button", Color(0.48, 0.45, 0.40))
	t.set_color("font_color", "CheckBox", Color(0.89, 0.85, 0.78))
	t.set_color("font_hover_color", "CheckBox", Color(1.0, 0.90, 0.66))
	t.set_color("font_pressed_color", "CheckBox", Color(0.96, 0.84, 0.54))
	t.set_color("font_color", "Label", Color(0.90, 0.86, 0.78))

	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.050, 0.044, 0.038, 0.95)
	pb_bg.border_color = Color(0.42, 0.33, 0.19, 0.85)
	pb_bg.set_border_width_all(1)
	pb_bg.set_corner_radius_all(2)

	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = Color(0.88, 0.64, 0.26, 0.95)
	pb_fill.set_corner_radius_all(2)

	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)

	_cached_theme = t
	return _cached_theme


static func apply_to(control: Control) -> void:
	if control != null:
		control.theme = get_theme()
