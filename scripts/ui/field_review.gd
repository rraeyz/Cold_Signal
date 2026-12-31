extends ColorRect
## Examine the film in place. No timed response or audio is required.
signal transcript(id: String)
const FIRE := "clue_k2_ward_broadcast"
const ENTRY := "clue_cx_relay_log"
var film := VideoStreamPlayer.new()
var _title := Label.new()
var _instruction := Label.new()
var _bar := HBoxContainer.new()
var _counter := Label.new()
var trace := preload("res://scripts/ui/access_trace.gd").new()
var _marker := ColorRect.new()
var _clue := ""
var _state: CaseState
var _gs: Node
var _lang: Node
var _time := 0.


func _ready() -> void:
	hide()
	set_process(false)
	color = Color("080d11")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_gs = get_node("/root/GameSession")
	_lang = get_node("/root/I18n")
	BureauTheme.apply_to(self)
	var stack := VBoxContainer.new()
	add_child(stack)
	stack.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stack.offset_left = 40
	stack.offset_right = -40
	stack.offset_top = 16
	stack.offset_bottom = -20
	stack.add_theme_constant_override("separation",12)
	var top := HBoxContainer.new()
	stack.add_child(top)
	top.add_child(_title)
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	_title.modulate = Color("ffcd84")
	_title.add_theme_font_size_override("font_size",21)
	top.add_child(_counter)
	var frame := AspectRatioContainer.new()
	frame.ratio = 16. / 9.
	var bench := HBoxContainer.new()
	bench.size_flags_vertical = SIZE_EXPAND_FILL
	bench.add_theme_constant_override("separation",22)
	stack.add_child(bench)
	frame.size_flags_horizontal = SIZE_EXPAND_FILL
	bench.add_child(frame)
	bench.add_child(trace)
	trace.changed.connect(func(key: String) -> void: _instruction.text = _lang.t(key))
	frame.add_child(film)
	film.expand = true
	film.gui_input.connect(_point)
	film.add_child(_marker)
	_marker.mouse_filter = MOUSE_FILTER_IGNORE
	_marker.color = Color("ffad4850")
	_marker.hide()
	stack.add_child(_instruction)
	_instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_instruction.custom_minimum_size.y = 42
	_instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_instruction.add_theme_font_size_override("font_size",18)
	stack.add_child(_bar)
	_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_bar.custom_minimum_size.y = 46


func _button(key: String, action: Callable) -> Button:
	var btn := Button.new()
	btn.text = _lang.t(key)
	btn.pressed.connect(action)
	_bar.add_child(btn)
	return btn


func open(id: String) -> void:
	_state = _gs.case_state
	if _state == null or id not in [FIRE, ENTRY] or _gs.case_data.get_clue(id).is_empty():
		return
	if id == ENTRY and not _state.is_clue_discovered("clue_cx_keycard_log"):
		_gs.toast_requested.emit(_lang.t("goal.cx.keycard_log"),false)
		return
	_clue = id
	for child in _bar.get_children():
		_bar.remove_child(child)
		child.queue_free()
	show()
	trace.visible = id == ENTRY
	if id == FIRE:
		_title.text = "B4    /    14 XI 1978     •     " + _lang.t("field.ward")
		for i in 3:
			var btn := _button("field.zone" + str(i),choose.bind(i))
			if i == 0:
				btn.grab_focus()
	else:
		_title.text = "09    /    03.09   →   03.14     •     " + _lang.t("field.log")
		_counter.text = "G  /  03.09     •     09  /  03.14"
		_button("field.save",confirm)
		trace.reset()
	_button("film.replay",replay)
	_button("menu.back",close)
	film.stream = load("res://assets/films/ward.ogv" if id == FIRE else "res://assets/films/access.ogv")
	replay()


func replay() -> void:
	_time = 0.
	_marker.hide()
	_instruction.text = _lang.t("field.fire_prompt" if _clue == FIRE else "field.time_prompt")
	film.paused = false
	film.play()
	set_process(true)


func _process(_delta: float) -> void:
	_time = film.stream_position
	if _clue == FIRE:
		_counter.text = "8 mm   /   %04.1f s" % _time
	if _time >= 9.35 or not film.is_playing():
		film.paused = true
		set_process(false)


func _point(event: InputEvent) -> void:
	if _clue != FIRE or not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var uv: Vector2 = event.position / film.size
	choose(0 if Rect2(.055,.10,.17,.57).has_point(uv) else (1 if uv.x < .62 else 2))


func choose(zone: int) -> void:
	if not visible or _clue != FIRE:
		return
	if _time < 5.:
		_instruction.text = _lang.t("field.watch")
		return
	if zone == 0:
		_save()
		return
	_marker.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	_marker.anchor_left = .28 if zone == 1 else .62
	_marker.anchor_right = .62 if zone == 1 else 1.
	_marker.anchor_bottom = 1.
	_marker.show()
	_instruction.text = _lang.t("field.miss")


func confirm() -> void:
	if not visible or _clue != ENTRY:
		return
	var error := trace.verdict()
	if error!="":
		_instruction.text = _lang.t(error)
		return
	_save()


func _save() -> void:
	if _state != _gs.case_state:
		close()
		return
	if not _state.is_clue_discovered(_clue) and not _gs.dispatch({"type":"discover_clue","clue_id":_clue}).ok:
		return
	close()
	if _clue == FIRE:
		transcript.emit(_clue)
	else:
		_gs.toast_requested.emit(_lang.t("field.logged"),false)


func close() -> void:
	set_process(false)
	film.stop()
	film.stream = null
	hide()
