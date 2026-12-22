class_name ClosedCaptionsOverlay
extends CanvasLayer

## Accessibility & Atmospheric Directional Sound Radar / Closed Captions (Left 4 Dead / HL2 style).
## Displays directional audio captions such as `[<- Bathroom: Distant Whisper]` or
## `[-> Living Room: TV Static Burst]` when enabled in Settings.

var enabled: bool = true
var font_size_px: int = 15
var _box: VBoxContainer = null
var _entries: Array[Dictionary] = [] # [{label: Label, ttl: float}]


func _ready() -> void:
	layer = 12
	var root_ctl := Control.new()
	root_ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctl)

	_box = VBoxContainer.new()
	_box.name = "CaptionsContainer"
	_box.anchor_left = 0.02
	_box.anchor_right = 0.44
	_box.anchor_top = 0.62
	_box.anchor_bottom = 0.84
	_box.alignment = BoxContainer.ALIGNMENT_END
	_box.add_theme_constant_override("separation", 4)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctl.add_child(_box)


func apply_settings(s: Dictionary) -> void:
	enabled = bool(s.get("closed_captions", true))
	var large_subs: bool = bool(s.get("large_subtitles", false))
	font_size_px = 19 if large_subs else 14
	visible = enabled


func push_caption(text: String, direction_arrow: String = "•", color: Color = Color(0.86, 0.92, 0.98), duration: float = 3.5) -> void:
	if not enabled or _box == null:
		return
	var lbl := Label.new()
	lbl.text = "[%s %s]" % [direction_arrow, text]
	lbl.add_theme_font_size_override("font_size", font_size_px)
	lbl.modulate = color
	_box.add_child(lbl)
	_entries.append({"label": lbl, "ttl": duration})
	while _entries.size() > 4:
		var old: Dictionary = _entries.pop_front()
		var n: Label = old["label"] as Label
		if n != null and is_instance_valid(n):
			n.queue_free()


static func compute_direction_arrow(listener: Node3D, sound_pos: Vector3) -> String:
	if listener == null:
		return "•"
	var local := listener.to_local(sound_pos)
	if absf(local.x) > absf(local.z) * 0.75:
		return "←" if local.x < 0.0 else "→"
	return "↑" if local.z < 0.0 else "↓"


func _process(delta: float) -> void:
	for i in range(_entries.size() - 1, -1, -1):
		_entries[i]["ttl"] = float(_entries[i]["ttl"]) - delta
		if float(_entries[i]["ttl"]) <= 0.0:
			var n: Label = _entries[i]["label"] as Label
			if n != null and is_instance_valid(n):
				n.queue_free()
			_entries.remove_at(i)
