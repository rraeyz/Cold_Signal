class_name RelayConsole
extends Control
## Transport offsets use tenths. No timed input is required.
signal closed
const RETURN := preload("res://assets/story/return_0313.ogg")
var _gs: Node
var _test: RelayTest
var _peaks: Array
var _title := Label.new()
var _scope := Control.new()
var _controls := VBoxContainer.new()
var _status := Label.new()
var _listen := Button.new()
var _back := Button.new()
var _sliders: Array[HSlider] = []
var _isolate := Button.new()
var _reset := Button.new()
var _rhythm := VBoxContainer.new()
var _pads := HBoxContainer.new()
var _answer := HBoxContainer.new()
var _sent := VBoxContainer.new()
var _bed := AudioStreamPlayer.new()
var _return := AudioStreamPlayer.new()
var _copies := [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var _pending := [false,false]
var _pulse := AudioStreamPlayer.new()
var _hold := 0.
var _row := 0
var _step := 0
var _play_id := 0


func _t(key: String) -> String:
	return get_node("/root/I18n").field_text(key)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()
	_gs = get_node("/root/GameSession")
	_peaks = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/experiment_peaks.json"))
	_gs.ui_force_close_requested.connect(func(_reason: String) -> void: close_console())
	var shade := ColorRect.new()
	shade.color = Color("020509ed")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("0e1a1d")
	skin.border_color = Color("806f48")
	skin.set_border_width_all(2)
	skin.set_content_margin_all(25)
	panel.add_theme_stylebox_override("panel",skin)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 915
	v.add_theme_constant_override("separation",15)
	panel.add_child(v)
	_title.add_theme_font_size_override("font_size",24)
	_title.modulate = Color("f3cc84")
	v.add_child(_title)
	_scope.custom_minimum_size.y = 247
	_scope.draw.connect(_draw_tracks)
	_scope.clip_contents = true
	v.add_child(_scope)
	v.add_child(_controls)
	for row in [1,2]:
		var line := HBoxContainer.new()
		_controls.add_child(line)
		var slider := HSlider.new()
		slider.min_value = -25
		slider.max_value = 25
		slider.step = 1
		slider.size_flags_horizontal = SIZE_EXPAND_FILL
		slider.value_changed.connect(func(value: float) -> void: _move(row,int(value)))
		_sliders.append(slider)
		for direction in [-1,1]:
			var button := Button.new()
			button.custom_minimum_size = Vector2(146,40)
			button.text = "0%d     %s  0.1 s" % [row+1,"−" if direction<0 else "+"]
			button.button_down.connect(_start_hold.bind(row,direction))
			button.button_up.connect(_release)
			line.add_child(button)
			if direction==-1:
				line.add_child(slider)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 10)
	_isolate.size_flags_horizontal = SIZE_EXPAND_FILL
	_isolate.pressed.connect(_mute)
	action_row.add_child(_isolate)
	_reset.custom_minimum_size = Vector2(180, 38)
	_reset.pressed.connect(_reset_offsets)
	action_row.add_child(_reset)
	_controls.add_child(action_row)
	v.add_child(_rhythm)
	_rhythm.add_child(_pads)
	_rhythm.add_child(_sent)
	_rhythm.add_child(_answer)
	for channel in 2:
		var button := Button.new()
		button.text = "CH 0"+str(channel+1)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.pressed.connect(_identify.bind(channel))
		_answer.add_child(button)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.y = 55
	_status.modulate = Color("99ded4")
	v.add_child(_status)
	var bottom := HBoxContainer.new()
	v.add_child(bottom)
	for button in [_listen,_back]:
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 42
		bottom.add_child(button)
	_listen.pressed.connect(_play)
	_back.pressed.connect(close_console)
	for player in [_bed,_return,_pulse]+_copies:
		player.bus = &"Room_Dry"
		add_child(player)
	_return.stream = RETURN
	_return.finished.connect(func() -> void:
		for copy in _copies:
			copy.stop()
		_scope.queue_redraw()
	)
	for copy in _copies:
		copy.stream = ExperimentTape.BED
		copy.volume_db = -11
	_bed.volume_db = -9
	_pulse.stream = _gs.load_audio_stream_safe("sfx_wood_knock")


func open_console() -> bool:
	var state: CaseState = _gs.case_state
	if state==null or state.case_id!="case_03_relay" or not state.is_clue_discovered(RelayTest.TAPE):
		return false
	_test = state.relay_test
	_bed.stream = ExperimentTape.stream(_gs,get_node("/root/I18n").get_locale())
	_title.text = _t("deck.title")
	_listen.text = _t("deck.listen")
	_back.text = _t("menu.back")
	_isolate.text = _t("deck.isolate")
	_reset.text = _t("deck.reset")
	for button in _pads.get_children():
		button.free()
	for pattern in _test.options():
		var button := Button.new()
		button.name = "Motif"+str(pattern)
		button.text = _symbols(pattern)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 42
		button.pressed.connect(_send.bind(pattern))
		_pads.add_child(button)
	show()
	_refresh()
	_listen.grab_focus()
	return true


func close_console() -> void:
	if visible:
		_release()
		_stop()
		hide()
		closed.emit()


func _stop() -> void:
	_play_id += 1
	for player in [_bed,_return,_pulse]+_copies:
		player.stop()


func _play() -> void:
	_stop()
	if not _test.isolated:
		_bed.play()
		if _gs.case_state.is_clue_discovered(RelayTest.REEL):
			for row in [1,2]:
				_cue_copy(row,0.)
	_return.volume_db = 0 if _test.isolated else -14
	_return.play()


func _cue_copy(row: int, clock: float) -> void:
	var delay: float = (_test.offsets[row]+RelayTest.MARKS[row][0]-20)*.1
	var at := clock-delay
	var copy: AudioStreamPlayer = _copies[row-1]
	_pending[row-1] = at<0.
	if at<0. or at>=ExperimentTape.LENGTH:
		copy.stop()
	else:
		copy.play(at)


func _start_hold(row: int, direction: int) -> void:
	_row = row
	_step = direction
	_hold = .48
	_move(row,_test.offsets[row]+direction)


func _release() -> void:
	_step = 0


func _process(delta: float) -> void:
	if not visible:
		return
	if _step!=0:
		_hold -= delta
		if _hold<=0:
			_hold = .22
			_move(_row,_test.offsets[_row]+5*_step)
	if _return.playing:
		if not _test.isolated:
			for i in 2:
				if _pending[i]:
					_cue_copy(i+1,_return.get_playback_position())
		_scope.queue_redraw()


func _move(row: int, offset: int) -> void:
	if _gs.dispatch({"type":"relay_test","command":"move","row":row,"offset":clampi(offset,-25,25)}).ok:
		if _return.playing:
			_cue_copy(row,_return.get_playback_position())
		_refresh()


func _mute() -> void:
	if _gs.dispatch({"type":"relay_test","command":"isolate"}).ok:
		_release()
		_play()
		_refresh()
		_pads.get_child(0).grab_focus()


func _reset_offsets() -> void:
	if _gs.dispatch({"type":"relay_test","command":"reset"}).ok:
		_release()
		_refresh()


func _symbols(pattern: int) -> String:
	var slots := PackedStringArray()
	for bit in [8,4,2,1]:
		slots.append("●" if pattern & bit else "○")
	return "  ".join(slots)


func _send(pattern: int) -> void:
	if not _gs.dispatch({"type":"relay_test","command":"send","pattern":pattern,"request_id":_test.questions.size()+1}).ok:
		_status.text = _t("deck.repeat")
		return
	_refresh()
	_replay(pattern)


func _replay(pattern: int) -> void:
	_stop()
	var token := _play_id
	for channel in 2:
		var answer := _test.reply(pattern,channel)
		for bit in [8,4,2,1]:
			if token!=_play_id:
				return
			_status.text = "CH 0%d     /     %s" % [channel+1,_symbols(answer)]
			if answer & bit and _pulse.stream!=null:
				_pulse.play()
			await get_tree().create_timer(.35,false).timeout
	if token==_play_id:
		_refresh()


func _identify(channel: int) -> void:
	_stop()
	if _gs.dispatch({"type":"relay_test","command":"identify","channel":channel}).ok:
		_refresh()
		_back.grab_focus()
	else:
		_status.text = _t("deck.retry")


func _refresh() -> void:
	_scope.queue_redraw()
	var available: bool = _gs.case_state.is_clue_discovered(RelayTest.REEL)
	_controls.visible = available and not _test.isolated
	_rhythm.visible = _test.isolated
	_isolate.disabled = not _test.aligned()
	_reset.disabled = _test.offsets == [0, 0, 0]
	for i in 2:
		_sliders[i].set_value_no_signal(_test.offsets[i+1])
	_status.text = _t("deck.align" if available else "deck.need")
	if not _test.isolated:
		if _gs.case_state.story.get("custody")=="sampled":
			_status.text += "   "+_t("deck.sample")
		return
	for old in _sent.get_children():
		old.queue_free()
	for q in _test.questions:
		var replay := Button.new()
		replay.text = "▷   %s      /      CH 01   %s       CH 02   %s" % [_symbols(q),_symbols(_test.reply(q,0)),_symbols(_test.reply(q,1))]
		replay.pressed.connect(_replay.bind(q))
		_sent.add_child(replay)
	_pads.visible = _test.questions.size()<2
	_answer.visible = not _pads.visible and not _test.verified
	_status.text = _t("deck.pick" if _answer.visible else "deck.ask")
	if _test.verified:
		_status.text = _t("deck.archive" if _gs.case_state.rescue=="confirmed" else "deck.found")


func _draw_tracks() -> void:
	if _test==null:
		return
	var w := _scope.size.x
	var font := get_theme_default_font()
	var ink := Color("84cbb9")
	var gold := Color("f3bc6b")
	_scope.draw_rect(Rect2(Vector2.ZERO,_scope.size),Color("061012"))
	var scale_x := (w-166)/120.
	for i in range(10):
		var x := 145+scale_x*(i*10+10)
		_scope.draw_line(Vector2(x,22),Vector2(x,247),Color("2a393a"))
		_scope.draw_string(font,Vector2(x-4,17),str(i),HORIZONTAL_ALIGNMENT_LEFT,24,13,ink)
	for row in 3:
		var y := 57.+row*74
		var delta: int = _test.offsets[row]
		var x0: float = 145+scale_x*(10+delta+RelayTest.MARKS[row][0]-20)
		_scope.draw_string(font,Vector2(13,y-5),_t("deck.row"+str(row)),HORIZONTAL_ALIGNMENT_LEFT,131,16,ink)
		_scope.draw_string(font,Vector2(13,y+17),"%+.1f s" % (delta*.1),HORIZONTAL_ALIGNMENT_LEFT,110,14,gold)
		for i in _peaks.size():
			var x: float = x0+scale_x*i*.2
			if x<145 or x>w-8:
				continue
			var a := minf(26,1+_peaks[i]*62)
			_scope.draw_line(Vector2(x,y-a),Vector2(x,y+a),ink,1.2)
		for hit in [47,78]:
			var peak: float = x0+scale_x*hit
			if peak>=145:
				var tip := Vector2(peak,y+20)
				_scope.draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-5,9),tip+Vector2(5,9)]),Color("ef8369"))
		for mark in [20,60]:
			var x: float = x0+scale_x*mark
			if x>=145:
				_scope.draw_line(Vector2(x,y-26),Vector2(x,y+26),gold,2.)
				_scope.draw_circle(Vector2(x,y-26),4,gold)
		if row==0 and _gs.case_state.story.get("custody")=="sampled":
			_scope.draw_arc(Vector2(x0+20*scale_x,y-26),8,0,TAU,24,gold,2)
	if _return.playing:
		var head := 145+scale_x*(10+_return.get_playback_position()*10)
		_scope.draw_line(Vector2(head,22),Vector2(head,246),Color.WHITE)
