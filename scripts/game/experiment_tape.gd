class_name ExperimentTape
extends RefCounted
## One transport for the dispatch copy, the radio and the portable recorder.
## The two impacts are sample-aligned in the CC0 bed, independent of frame rate.
const BED := preload("res://assets/story/experiment_0258.ogg")
const LENGTH := 9.0


static func stream(session: Node, language: String) -> AudioStream:
	var voice: AudioStream = session.load_audio_stream_safe("vo_radio_1047_" + language)
	if voice == null or voice.get_length() > LENGTH + 0.01:
		return BED
	var mix := AudioStreamSynchronized.new()
	mix.stream_count = 2
	mix.set_sync_stream(0,BED)
	mix.set_sync_stream(1,voice)
	return mix


static func cue(lines: Array, seconds: float) -> String:
	if seconds >= LENGTH:
		return ""
	var key := ""
	for line in lines:
		if line.t > seconds:
			break
		key = line.text_key
	return key
