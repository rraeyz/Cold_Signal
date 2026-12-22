class_name PhotoArchiveGallery
extends PanelContainer

## Bureau Darkroom Photo Archive Gallery accessible from Main Menu & Evidence Board.
## Lets players browse all captured PNG photos in `user://photos/`, apply forensic
## filters (Normal / Negative / High-Contrast / UV Boost), compare two photos
## side-by-side, favorite/delete shots, and open the local folder.

signal closed()

var is_open: bool = false
var _photo_paths: Array[String] = []
var _selected_idx: int = -1
var _compare_idx: int = -1
var _filter_mode: int = 0 # 0=Normal, 1=Negative, 2=HighContrast, 3=UVBoost
var _favorites: Dictionary = {}

var _title_lbl: Label = null
var _list_box: VBoxContainer = null
var _primary_tex: TextureRect = null
var _compare_tex: TextureRect = null
var _meta_lbl: Label = null
var _filter_btn: Button = null
var _compare_btn: Button = null
var _fav_btn: Button = null
var _delete_btn: Button = null
var _close_btn: Button = null
var _enhance_mat: ShaderMaterial = null


func _ready() -> void:
	BureauTheme.apply_to(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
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
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.modulate = Color(0.95, 0.78, 0.42)
	head.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.pressed.connect(close_gallery)
	head.add_child(_close_btn)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	v.add_child(body)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(240, 380)
	body.add_child(scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list_box)

	var preview_col := VBoxContainer.new()
	preview_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_col.add_theme_constant_override("separation", 8)
	body.add_child(preview_col)

	var img_row := HBoxContainer.new()
	img_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	img_row.add_theme_constant_override("separation", 10)
	preview_col.add_child(img_row)

	_primary_tex = TextureRect.new()
	_primary_tex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_primary_tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_primary_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_primary_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://shaders/photo_enhance.gdshader"):
		_enhance_mat = ShaderMaterial.new()
		_enhance_mat.shader = load("res://shaders/photo_enhance.gdshader") as Shader
		_primary_tex.material = _enhance_mat
	img_row.add_child(_primary_tex)

	_compare_tex = TextureRect.new()
	_compare_tex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_compare_tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_compare_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_compare_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_compare_tex.visible = false
	img_row.add_child(_compare_tex)

	_meta_lbl = Label.new()
	_meta_lbl.add_theme_font_size_override("font_size", 13)
	preview_col.add_child(_meta_lbl)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	preview_col.add_child(actions)

	_filter_btn = Button.new()
	_filter_btn.pressed.connect(_cycle_filter)
	actions.add_child(_filter_btn)

	_compare_btn = Button.new()
	_compare_btn.pressed.connect(_toggle_compare_pin)
	actions.add_child(_compare_btn)

	_fav_btn = Button.new()
	_fav_btn.pressed.connect(_toggle_favorite)
	actions.add_child(_fav_btn)

	_delete_btn = Button.new()
	_delete_btn.pressed.connect(_delete_selected)
	actions.add_child(_delete_btn)


func open_gallery() -> void:
	is_open = true
	visible = true
	refresh_photos()


func close_gallery() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	closed.emit()


func refresh_photos() -> void:
	_photo_paths.clear()
	for ch in _list_box.get_children():
		ch.queue_free()

	var sm := get_node_or_null("/root/SaveManager")
	var dir_path: String = str(sm.ensure_photos_dir()) if sm != null else "user://photos"
	var da := DirAccess.open(ProjectSettings.globalize_path(dir_path))
	if da != null:
		da.list_dir_begin()
		var fn := da.get_next()
		while not fn.is_empty():
			if not da.current_is_dir() and fn.to_lower().ends_with(".png"):
				_photo_paths.append("%s/%s" % [dir_path, fn])
			fn = da.get_next()
		da.list_dir_end()
	_photo_paths.sort()

	for i in range(_photo_paths.size()):
		var p := _photo_paths[i]
		var btn := Button.new()
		var star := "★ " if bool(_favorites.get(p, false)) else ""
		btn.text = "%s%s" % [star, p.get_file()]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(func() -> void: select_photo(i))
		_list_box.add_child(btn)

	if not _photo_paths.is_empty():
		select_photo(clampi(_selected_idx, 0, _photo_paths.size() - 1))
	else:
		_selected_idx = -1
		_primary_tex.texture = null
		_compare_tex.visible = false
	_refresh_labels()


func select_photo(idx: int) -> void:
	if idx < 0 or idx >= _photo_paths.size():
		return
	_selected_idx = idx
	_primary_tex.texture = _load_png_texture(_photo_paths[idx])
	_refresh_labels()


func _cycle_filter() -> void:
	_filter_mode = (_filter_mode + 1) % 4
	if _enhance_mat != null:
		_enhance_mat.set_shader_parameter("mode", _filter_mode)
	_refresh_labels()


func _toggle_compare_pin() -> void:
	if _selected_idx < 0:
		return
	if _compare_idx == _selected_idx:
		_compare_idx = -1
		_compare_tex.visible = false
	else:
		_compare_idx = _selected_idx
		_compare_tex.texture = _load_png_texture(_photo_paths[_compare_idx])
		_compare_tex.visible = true
	_refresh_labels()


func _toggle_favorite() -> void:
	if _selected_idx < 0:
		return
	var p := _photo_paths[_selected_idx]
	_favorites[p] = not bool(_favorites.get(p, false))
	refresh_photos()


func _delete_selected() -> void:
	if _selected_idx < 0 or _selected_idx >= _photo_paths.size():
		return
	var abs_p := ProjectSettings.globalize_path(_photo_paths[_selected_idx])
	if FileAccess.file_exists(abs_p):
		DirAccess.remove_absolute(abs_p)
	_compare_idx = -1
	_compare_tex.visible = false
	refresh_photos()


func _load_png_texture(res_or_user_path: String) -> ImageTexture:
	var img := Image.new()
	if img.load(ProjectSettings.globalize_path(res_or_user_path)) == OK:
		return ImageTexture.create_from_image(img)
	return null


func _refresh_labels() -> void:
	var i18n := get_node_or_null("/root/I18n")
	_title_lbl.text = str(i18n.call("t", "gallery.title")) if i18n != null else "BUREAU DARKROOM ARCHIVE"
	_close_btn.text = str(i18n.call("t", "ui.close")) if i18n != null else "Close"
	var filter_names: Array[String] = ["Normal", "Negative", "High-Contrast", "UV Boost"]
	_filter_btn.text = "Filter: %s" % filter_names[_filter_mode]
	_compare_btn.text = str(i18n.call("t", "gallery.compare")) if i18n != null else "Side-by-Side Compare"
	_fav_btn.text = str(i18n.call("t", "gallery.favorite")) if i18n != null else "★ Favorite"
	_delete_btn.text = str(i18n.call("t", "gallery.delete")) if i18n != null else "Delete"
	if _selected_idx >= 0 and _selected_idx < _photo_paths.size():
		_meta_lbl.text = "%s (%d / %d)" % [_photo_paths[_selected_idx].get_file(), _selected_idx + 1, _photo_paths.size()]
	else:
		_meta_lbl.text = str(i18n.call("t", "gallery.empty")) if i18n != null else "No evidence photos captured yet."
