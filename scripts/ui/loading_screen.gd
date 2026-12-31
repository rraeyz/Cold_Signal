class_name LoadingScreen
extends CanvasLayer

## Non-freezing asynchronous scene transition overlay using
## `ResourceLoader.load_threaded_request` + Bureau field tips & 1978 archive lines.
## Falls back cleanly to direct `change_scene_to_file` in headless tests.

signal load_completed(scene_path: String)

var _location := TextureRect.new()
var _target_path: String = ""
var _loading: bool = false
var _progress_bar: ProgressBar = null
var _status_lbl: Label = null
var _tip_lbl: Label = null
var _tip_timer: float = 0.0
var _tip_index: int = 0

const TIP_KEYS: Array[String] = [
	"tip_loading_01", "tip_loading_02", "tip_loading_03", "tip_loading_04",
	"tip_loading_05", "tip_loading_06", "tip_loading_07", "tip_loading_08",
	"tip_loading_09", "tip_loading_10", "tip_loading_11", "tip_loading_12",
]


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.025, 0.032, 0.044, 0.98)
	add_child(bg)
	add_child(_location)
	_location.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_location.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_location.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var shade := ColorRect.new()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("050911af")

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(640, 220)
	vbox.add_theme_constant_override("separation", 14)
	center.add_child(vbox)

	var title := Label.new()
	title.text = "COLD SIGNAL // 104.7 MHz"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.95, 0.72, 0.36))
	vbox.add_child(title)

	_status_lbl = Label.new()
	_status_lbl.text = "Loading..."
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 15)
	_status_lbl.add_theme_color_override("font_color", Color(0.78, 0.84, 0.92))
	vbox.add_child(_status_lbl)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	_progress_bar.custom_minimum_size = Vector2(620, 18)
	vbox.add_child(_progress_bar)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	_tip_lbl = Label.new()
	_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_lbl.add_theme_font_size_override("font_size", 14)
	_tip_lbl.add_theme_color_override("font_color", Color(0.68, 0.76, 0.86))
	vbox.add_child(_tip_lbl)


func start_threaded_load(scene_path: String) -> void:
	_target_path = scene_path
	_tip_index = randi() % max(1, TIP_KEYS.size())
	_refresh_tip()

	var is_headless := DisplayServer.get_name().to_lower().contains("headless")
	if is_headless:
		get_tree().change_scene_to_file(scene_path)
		load_completed.emit(scene_path)
		return

	_location.texture = preload("res://scripts/ui/dossier_art.gd").texture(get_node("/root/GameSession").active_case_id)
	visible = true
	_progress_bar.value = 5.0
	var i18n := get_node_or_null("/root/I18n")
	if i18n != null:
		_status_lbl.text = str(i18n.call("t", "ui_loading_scene"))
	var err := ResourceLoader.load_threaded_request(scene_path, "PackedScene")
	if err != OK:
		visible = false
		get_tree().change_scene_to_file(scene_path)
		load_completed.emit(scene_path)
		return
	_loading = true


func _process(delta: float) -> void:
	if not _loading:
		return
	_tip_timer += delta
	if _tip_timer >= 3.2:
		_tip_timer = 0.0
		_tip_index = (_tip_index + 1) % max(1, TIP_KEYS.size())
		_refresh_tip()

	var prog: Array = []
	var status := ResourceLoader.load_threaded_get_status(_target_path, prog)
	if not prog.is_empty():
		_progress_bar.value = clampf(float(prog[0]) * 100.0, 5.0, 99.0)

	if status == ResourceLoader.THREAD_LOAD_LOADED:
		_loading = false
		_progress_bar.value = 100.0
		var res := ResourceLoader.load_threaded_get(_target_path)
		visible = false
		if res is PackedScene:
			get_tree().change_scene_to_packed(res as PackedScene)
		else:
			get_tree().change_scene_to_file(_target_path)
		load_completed.emit(_target_path)
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_loading = false
		visible = false
		get_tree().change_scene_to_file(_target_path)
		load_completed.emit(_target_path)


func _refresh_tip() -> void:
	if _tip_lbl == null:
		return
	var i18n := get_node_or_null("/root/I18n")
	var key := TIP_KEYS[_tip_index]
	if i18n != null:
		_tip_lbl.text = str(i18n.call("t", key))
	else:
		_tip_lbl.text = "104.7 MHz // Stay calm during a Surge: turn off your flashlight [F] and hold still."
