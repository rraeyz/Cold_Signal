class_name TensionDirector
extends RefCounted

## One timeline per case. The session supplies elapsed play time and the
## investigator's actions. Room transitions and UI never consume an event.
const PHASE_BUILD_UP := "BUILD_UP"
const PHASE_WARNING := "WARNING"
const PHASE_SUSTAIN_PEAK := "SUSTAIN_PEAK"
const PHASE_PEAK_FADE := "PEAK_FADE"
const PHASE_RELAX := "RELAX"
const QUIET := ["wood_creak","radio_static","lamp_flicker"]
const UNEASY := ["wood_creak","radio_static","bath_whisper","tv_static_4s"]
const LIMIT := 2
const RESPOND := 8.
const HOLD := 2.

var config := {"tier_1_threshold":35., "tier_2_threshold":65., "surge_threshold":80.,
	"darkness_rate_per_sec":1.35,"lit_rate_per_sec":-.35,"survived_tension":45.,"blackout_tension":35.}
var _rng := RandomNumberGenerator.new()
var sources := {}
var last_event := ""
var restore_power := false
var recording := false
var recorded := 0.
var samples: Array = []
var story_pending := false
var verified := false


func _init(tension_cfg: Dictionary = {}, seed_value: int = 3141978) -> void:
	for key in config:
		if tension_cfg.has(key):
			config[key] = tension_cfg[key]
	_rng.seed = seed_value


func get_tier(tension: float) -> int:
	if tension >= config.surge_threshold:
		return 3
	if tension >= config.tier_2_threshold:
		return 2
	return 1 if tension >= config.tier_1_threshold else 0


func mark(state: CaseState, source: String, points: float, anomaly := false, cue := false) -> void:
	if sources.has(source):
		return
	sources[source] = true
	verified = verified or anomaly
	story_pending = story_pending or cue
	if state.tension_phase == PHASE_BUILD_UP:
		state.tension = minf(100.,state.tension+points)


func _event(pool: Array) -> String:
	var choices := pool.duplicate()
	choices.erase(last_event)
	last_event = choices[_rng.randi_range(0,choices.size()-1)]
	return last_event


func start(state: CaseState) -> void:
	restore_power = state.power_on
	state.power_on = false
	state.surge_active = true
	state.tension_phase = PHASE_SUSTAIN_PEAK
	state.tension = maxf(state.tension,85.)
	state.surge_count += 1
	state.surge_timer = RESPOND
	state.surge_still_dark_time = 0.
	state.surge_lit_run_time = 0.
	story_pending = false
	recording = false
	recorded = 0.


func step(state: CaseState, dt: float, context: Dictionary = {}) -> Dictionary:
	dt = maxf(0.,dt)
	var events: Array[String] = []
	var started := false
	var outcome := ""
	var paused := bool(context.get("board_open",false)) or state.report_submitted
	var landing := bool(context.get("on_landing",false))
	if not paused:
		state.elapsed_seconds += dt
		state.event_cooldown = maxf(0.,state.event_cooldown-dt)
		match state.tension_phase:
			PHASE_BUILD_UP:
				if landing:
					state.tension = maxf(0.,state.tension-1.5*dt)
				else:
					_build(state,dt,context,events)
			PHASE_WARNING:
				if not landing:
					state.surge_timer = maxf(0.,state.surge_timer-dt)
					if state.surge_timer<=0.:
						start(state)
						started = true
						events.append("surge_started")
			PHASE_SUSTAIN_PEAK:
				var duration := minf(state.surge_timer,dt)
				state.surge_timer = maxf(0.,state.surge_timer-duration)
				var still: bool = not context.get("player_moving",false) and not context.get("flashlight_on",true)
				state.surge_still_dark_time = state.surge_still_dark_time+duration if still else 0.
				if recording:
					if bool(context.get("hold_to_record", false)) and not bool(context.get("record_held", true)):
						recording = false
						recorded = 0.
					else:
						recorded += duration
				if recorded>=HOLD-.0001 or (not recording and state.surge_still_dark_time>=HOLD-.0001):
					outcome = "survived"
				elif state.surge_timer<=.0001:
					outcome = "blackout"
				if not outcome.is_empty():
					_finish_surge(state,outcome)
					events.append("surge_"+outcome)
			PHASE_PEAK_FADE:
				state.peak_fade_timer = maxf(0.,state.peak_fade_timer-dt)
				if state.peak_fade_timer<=0.:
					state.tension_phase = PHASE_RELAX
					events.append("enter_relax")
			PHASE_RELAX:
				state.relax_timer = maxf(0.,state.relax_timer-dt)
				if state.relax_timer<=0.:
					state.tension_phase = PHASE_BUILD_UP
					events.append("enter_build_up")
	return {"tension":state.tension,"tier":get_tier(state.tension),"phase":state.tension_phase,
		"surge_active":state.surge_active,"should_close_ui":false,"surge_triggered":started,
		"surge_resolved_outcome":outcome,"events":events}


func _build(state: CaseState, dt: float, context: Dictionary, events: Array[String]) -> void:
	# Keep the three physical knocks and the displaced reply audible.
	if state.radio_test.elapsed>=0. and state.radio_test.origin.is_empty():
		return
	var reached := get_tier(state.tension)==3
	if context.get("in_darkness",not state.power_on):
		if state.tension < 35.:
			state.tension = minf(35.,state.tension+float(config.darkness_rate_per_sec)*dt)
	else:
		state.tension = maxf(0.,state.tension+float(config.lit_rate_per_sec)*dt)
	var tier := get_tier(state.tension)
	var ready := state.elapsed_seconds>=90. and verified
	if ready and state.surge_count<LIMIT and (reached or tier==3 or story_pending):
		state.tension_phase = PHASE_WARNING
		state.surge_timer = 3.
		events.append("surge_warning")
	elif tier>0 and state.event_cooldown<=0.:
		events.append(_event(UNEASY if tier>=2 and ready else QUIET.slice(0,2)))
		state.event_cooldown = _rng.randf_range(20.,45.)


func _finish_surge(state: CaseState, outcome: String) -> void:
	state.surge_active = false
	state.surge_timer = 0.
	state.surge_still_dark_time = 0.
	state.surge_lit_run_time = 0.
	state.tension_phase = PHASE_PEAK_FADE
	state.peak_fade_timer = 4.
	state.relax_timer = _rng.randf_range(150.,180.)
	if restore_power:
		state.power_on = true
	restore_power = false
	if outcome == "survived":
		state.tension = float(config.survived_tension)
		state.surges_survived += 1
		samples.append("recorded" if recorded>=HOLD-.0001 else "heard")
	else:
		state.tension = float(config.blackout_tension)
		state.blackout_count += 1
		samples.append("static")
	recording = false
	recorded = 0.


func snapshot() -> Dictionary:
	# The RNG state is a signed 64-bit word, wider than JSON number precision.
	return {"rng":str(_rng.state),"last":last_event,"sources":sources.duplicate(),"verified":verified,
		"pending":story_pending,"power":restore_power,"recording":recording,"seconds":recorded,
		"samples":samples.duplicate()}


func restore(raw: Variant, state: CaseState) -> bool:
	if not raw is Dictionary:
		return false
	if raw.is_empty():
		# Old cases did not save RNG or a signal log.
		_rng.seed = 3141978
		last_event = ""
		sources = {}
		samples = []
		verified = false
		for cid in state.discovered_clues:
			if not state.get_clue_badges(cid).is_empty():
				verified = true
				sources[cid] = true
		restore_power = false
		recording = false
		recorded = 0.
		story_pending = false
		return true
	if not raw.get("rng") is String or not raw.rng.is_valid_int() or not raw.get("sources") is Dictionary:
		return false
	for key in ["verified","pending","power","recording"]:
		if not raw.get(key) is bool:
			return false
	if raw.get("last") not in QUIET+UNEASY+[""] or not raw.get("samples") is Array:
		return false
	if typeof(raw.get("seconds")) not in [TYPE_INT,TYPE_FLOAT] or raw.seconds<0 or raw.seconds>HOLD:
		return false
	if (raw.recording or raw.power or raw.seconds>0) and not state.surge_active:
		return false
	if raw.seconds>0 and not raw.recording:
		return false
	if state.tension_phase not in [PHASE_BUILD_UP,PHASE_WARNING,PHASE_SUSTAIN_PEAK,PHASE_PEAK_FADE,PHASE_RELAX]:
		return false
	if state.surge_active != (state.tension_phase==PHASE_SUSTAIN_PEAK):
		return false
	if state.surge_timer<0 or state.surge_timer>RESPOND or (state.tension_phase==PHASE_WARNING and state.surge_timer>3.):
		return false
	if raw.samples.size()>mini(LIMIT,state.surge_count-int(state.surge_active)):
		return false
	for event in raw.samples:
		if event not in ["recorded","heard","static"]:
			return false
	for key in raw.sources:
		if not key is String or raw.sources[key]!=true:
			return false
	_rng.state = raw.rng.to_int()
	last_event = raw.last
	sources = raw.sources.duplicate()
	verified = raw.verified
	story_pending = raw.pending
	restore_power = raw.power
	recording = raw.recording
	recorded = float(raw.seconds)
	samples = raw.samples.duplicate()
	return true
