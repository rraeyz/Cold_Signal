class_name WorldEventPlayer
extends AudioStreamPlayer

const CLIPS := {
	"warning":preload("res://assets/story/surge_warning.ogg"),
	"recorded":preload("res://assets/story/surge_recorded.ogg"),
	"heard":preload("res://assets/story/surge_heard.ogg"),
	"static":preload("res://assets/story/surge_static.ogg")
}
var warning := false


func _ready() -> void:
	bus = &"Room_Dry"
	volume_db = -5.
	get_node("/root/GameSession").surge_resolved.connect(_resolved)


func sync(state: CaseState, suspended: bool) -> void:
	if state == null:
		return
	var preparing := state.tension_phase == TensionDirector.PHASE_WARNING
	if preparing != warning:
		warning = preparing
		stop()
		if preparing:
			stream = CLIPS.warning
			play(maxf(0.,3.-state.surge_timer))
	stream_paused = suspended


func _resolved(_outcome: String) -> void:
	var state: CaseState = get_node("/root/GameSession").case_state
	if not is_inside_tree() or state.tension_director.samples.is_empty():
		return
	warning = false
	stream = CLIPS[state.tension_director.samples.back()]
	play()
