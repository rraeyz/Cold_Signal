extends ColorRect
## Local, optional evidence playback. Discovery and report scoring stay in CaseState.

const REELS := {
	"clue_stopped_clocks": "arrival",
	"clue_salt_line": "threshold",
	"clue_k2_ward_broadcast": "ward",
	"clue_k3_relay_tape": "tower",
	"clue_cx_keycard_log": "access",
	"clue_cx_roof_antenna": "antenna",
	"clue_police_file": "house",
	"clue_tut_uv": "uv",
	"clue_cx_hydro_scorch": "scorch",
	"clue_burnt_clipping": "news",
	"clue_k2_fire_report": "news",
	"clue_k3_projector_reel": "experiment",
	"clue_k3_mirror_cctv": "window",
}
const PAIRS := {
	"clue_stopped_clocks": "clue_police_file",
	"clue_k2_ward_broadcast": "clue_k2_fire_report",
}
var _track := Control.new()
var _wipe := Control.new()
var _before := TextureRect.new()
var _divider := ColorRect.new()
var _slider := HSlider.new()
var print_view := TextureRect.new()
var screen := VideoStreamPlayer.new()
var _strip := HFlowContainer.new()
var _caption := Label.new()
var _timer := Label.new()
var _toggle := Button.new()
var _return := Button.new()
var _ids: Array[String] = []
var _current := ""
var _origin: Button


static func path_for(id: String) -> String:
	var ext := "ogv" if REELS[id] in ["experiment", "window", "arrival", "ward", "tower", "access"] else "webp"
	return "res://assets/films/%s.%s" % [REELS[id], ext]


static func available(id: String) -> bool:
	return REELS.has(id) and ResourceLoader.exists(path_for(id))


func _ready() -> void:
	hide()
	color = Color("070b0e")
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var stack := VBoxContainer.new()
	add_child(stack)
	stack.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stack.offset_left = 32
	stack.offset_right = -32
	stack.offset_top = 16
	stack.offset_bottom = -16
	stack.add_theme_constant_override("separation", 10)
	stack.add_child(_strip)
	_strip.custom_minimum_size.y = 40
	var frame := AspectRatioContainer.new()
	frame.ratio = 16.0 / 9.0
	frame.size_flags_vertical = SIZE_EXPAND_FILL
	stack.add_child(frame)
	frame.add_child(screen)
	frame.add_child(print_view)
	print_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	print_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	screen.bus = &"Room_Dry"
	screen.expand = true
	screen.size_flags_vertical = SIZE_EXPAND_FILL
	screen.mouse_filter = MOUSE_FILTER_IGNORE
	screen.finished.connect(_refresh)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.custom_minimum_size.y = 50
	_caption.add_theme_font_size_override("font_size", 18)
	print_view.add_child(_wipe)
	_wipe.clip_contents = true
	_wipe.mouse_filter = MOUSE_FILTER_IGNORE
	_wipe.add_child(_before)
	_before.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_before.mouse_filter = MOUSE_FILTER_IGNORE
	_divider.color = Color("efc887")
	_divider.mouse_filter = MOUSE_FILTER_IGNORE
	print_view.add_child(_divider)
	print_view.resized.connect(_split)
	stack.add_child(_caption)
	var controls := HBoxContainer.new()
	controls.custom_minimum_size.y = 40
	stack.add_child(controls)
	controls.add_child(_timer)
	_timer.modulate = Color("efc887")
	_timer.size_flags_horizontal = SIZE_EXPAND_FILL
	_slider.size_flags_horizontal = SIZE_EXPAND_FILL
	_slider.size_flags_stretch_ratio = 3.
	_slider.value_changed.connect(func(_value: float) -> void: _split())
	controls.add_child(_slider)
	_track.size_flags_horizontal = SIZE_EXPAND_FILL
	_track.size_flags_stretch_ratio = 3.
	_track.mouse_filter = MOUSE_FILTER_IGNORE
	_track.draw.connect(_draw_track)
	controls.add_child(_track)
	controls.add_child(_toggle)
	_toggle.custom_minimum_size.x = 180
	_toggle.pressed.connect(_pause)
	controls.add_child(_return)
	_return.pressed.connect(dismiss)
	set_process(false)


func sync(button: Button) -> void:
	var gs := get_node("/root/GameSession")
	var lang := get_node("/root/I18n")
	_origin = button
	_ids.clear()
	if gs.case_state != null:
		for id in gs.case_state.discovered_clues:
			if available(id):
				_ids.append(id)
	button.visible = not _ids.is_empty()
	button.text = lang.t("film.open") + "  /  %02d" % _ids.size()
	if visible:
		if not _ids.has(_current):
			dismiss()
		else:
			_tabs()
			_refresh()


func present(id := "") -> void:
	if _ids.is_empty():
		return
	show()
	_tabs()
	_play(id if _ids.has(id) else _ids.back())
	if screen.visible:
		_toggle.grab_focus()


func _tabs() -> void:
	for child in _strip.get_children():
		_strip.remove_child(child)
		child.queue_free()
	for id in _ids:
		var tab := Button.new()
		tab.text = get_node("/root/I18n").t("film." + REELS[id] + ".title")
		tab.pressed.connect(_play.bind(id))
		_strip.add_child(tab)


func _play(id: String) -> void:
	screen.stop()
	_current = id
	var path := path_for(id)
	screen.visible = path.ends_with(".ogv")
	print_view.visible = not screen.visible
	_toggle.visible = screen.visible
	_track.visible = REELS[id] == "experiment"
	_before.texture = null
	_slider.visible = REELS[id] == "news"
	_wipe.visible = _slider.visible
	_divider.visible = _slider.visible
	if _slider.visible:
		_before.texture = load("res://assets/films/before.webp")
		_slider.value = 47
		_split()
	set_process(screen.visible)
	_timer.text = "CS   /   %02d" % [_ids.find(id)+1]
	screen.stream = null
	print_view.texture = null
	if print_view.visible:
		print_view.texture = load(path)
		_refresh()
		if _slider.visible:
			_slider.grab_focus()
		else:
			_return.grab_focus()
		return
	screen.stream = load(path)
	screen.paused = false
	screen.play()
	_refresh()


func _split() -> void:
	if not _slider.visible:
		return
	var bounds := print_view.size
	_before.size = bounds
	_wipe.size = Vector2(bounds.x * _slider.value / 100., bounds.y)
	_divider.size = Vector2(2., bounds.y)
	_divider.position.x = _wipe.size.x
	_divider.visible = _slider.value > 0. and _slider.value < 100.


func _pause() -> void:
	if not screen.is_playing():
		_play(_current)
		return
	screen.paused = not screen.paused
	_refresh()


func _refresh() -> void:
	if _current.is_empty():
		return
	var lang := get_node("/root/I18n")
	_return.text = lang.t("film.back")
	var key := "film.resume" if screen.paused else "film.pause"
	_toggle.text = lang.t(key if screen.is_playing() else "film.replay")
	_caption.text = lang.t("film." + REELS[_current] + ".note")
	if screen.visible:
		var pair: String = PAIRS.get(_current, "")
		if pair in _ids and screen.is_playing() and not screen.paused:
			_toggle.text = lang.t("film.freeze")
		var compare := screen.paused and pair in _ids
		if compare and not _slider.visible:
			_before.texture = load(path_for(pair))
			_slider.value = 50.
		elif not compare:
			_before.texture = null
		print_view.visible = compare
		_slider.visible = compare
		_wipe.visible = compare
		_divider.visible = compare
		if compare:
			_split()
			_caption.text = lang.t("film.compare") + "   /   " + lang.t("film." + REELS[pair] + ".title")
	for i in _strip.get_child_count():
		var tab := _strip.get_child(i) as Button
		tab.toggle_mode = true
		tab.set_pressed_no_signal(_ids[i] == _current)
		tab.modulate = Color("ffd480") if _ids[i] == _current else Color.WHITE


func _draw_track() -> void:
	if not _track.visible or screen.stream == null:
		return
	var y := _track.size.y * .5
	var width := _track.size.x
	var pos := screen.stream_position
	var scale_x := width / 12.0
	_track.draw_line(Vector2(0, y), Vector2(width, y), Color("555049"), 3.)
	_track.draw_line(Vector2(0, y), Vector2(minf(width, pos * scale_x), y), Color("c39b54"), 3.)
	for mark in RelayTest.MARKS[1]:
		var t: float = mark * .1
		var x := t * scale_x
		var ink := Color("ffe297") if pos >= t else Color("a89a7f")
		_track.draw_line(Vector2(x, y - 5), Vector2(x, y + 13), ink, 3.)
		_track.draw_string(get_theme_default_font(), Vector2(x + 5, y - 4), "%.1f s" % t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)


func _process(_delta: float) -> void:
	if screen.is_playing():
		_track.queue_redraw()
		var seconds := screen.stream_position
		_timer.text = "CS   /   %02d     •     00:%02d.%02d" % [_ids.find(_current)+1, int(seconds), int(seconds*100)%100]


func dismiss() -> void:
	set_process(false)
	screen.stop()
	screen.stream = null
	print_view.texture = null
	_before.texture = null
	_current = ""
	hide()
	if is_instance_valid(_origin) and _origin.is_visible_in_tree():
		_origin.grab_focus()
