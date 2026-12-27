class_name TensionDirector
extends RefCounted

## Valve AI Director style 4-phase horror pacing engine:
## BUILD_UP -> SUSTAIN_PEAK (Surge) -> PEAK_FADE -> RELAX -> BUILD_UP.
## Zero Node3D dependencies; fully deterministic when seeded.

const PHASE_BUILD_UP := "BUILD_UP"
const PHASE_SUSTAIN_PEAK := "SUSTAIN_PEAK"
const PHASE_PEAK_FADE := "PEAK_FADE"
const PHASE_RELAX := "RELAX"

const TIER_1_EVENTS: Array[String] = ["wood_creak", "radio_static", "lamp_flicker"]
const TIER_2_EVENTS: Array[String] = ["door_slam", "tv_static_4s", "bath_whisper"]

var config: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(tension_cfg: Dictionary = {}, seed_value: int = 3141978) -> void:
	config = {
		"tier_1_threshold": 25.0,
		"tier_2_threshold": 55.0,
		"surge_threshold": 80.0,
		"darkness_rate_per_sec": 1.35,
		"lit_rate_per_sec": 0.45,
		"board_open_multiplier": 0.2,
		"clue_discovery_bump": 6.5,
		"surge_duration_sec": 6.0,
		"surge_still_dark_goal_sec": 4.0,
		"surge_lit_run_fail_sec": 3.5,
		"peak_fade_sec": 3.0,
		"relax_min_sec": 20.0,
		"relax_max_sec": 35.0,
		"survived_tension": 45.0,
		"blackout_tension": 35.0,
		"event_cooldown_tier1": 16.0,
		"event_cooldown_tier2": 12.0,
	}
	for k in tension_cfg.keys():
		config[k] = tension_cfg[k]
	_rng.seed = seed_value


func get_tier(tension: float) -> int:
	if tension >= float(config["surge_threshold"]):
		return 3
	if tension >= float(config["tier_2_threshold"]):
		return 2
	if tension >= float(config["tier_1_threshold"]):
		return 1
	return 0


func step(state: CaseState, dt: float, context: Dictionary = {}) -> Dictionary:
	var clamped_dt := maxf(0.0, dt)
	var in_darkness := bool(context.get("in_darkness", not state.power_on))
	var board_open := bool(context.get("board_open", false))
	var flashlight_on := bool(context.get("flashlight_on", true))
	var player_moving := bool(context.get("player_moving", false))

	var events: Array[String] = []
	var should_close_ui := false
	var surge_triggered := false
	var surge_resolved_outcome := ""

	state.elapsed_seconds += clamped_dt
	state.event_cooldown = maxf(0.0, state.event_cooldown - clamped_dt)

	if context.get("on_landing", false) and state.tension_phase == PHASE_BUILD_UP:
		return {"tension":state.tension, "tier":get_tier(state.tension), "phase":state.tension_phase,
			"surge_active":false, "should_close_ui":false, "surge_triggered":false,
			"surge_resolved_outcome":"", "events":events}

	match state.tension_phase:
		PHASE_BUILD_UP:
			var rate := float(config["darkness_rate_per_sec"]) if in_darkness else float(config["lit_rate_per_sec"])
			if board_open:
				rate *= float(config["board_open_multiplier"])
			state.tension = clampf(state.tension + rate * clamped_dt, 0.0, 100.0)

			var tier := get_tier(state.tension)
			if tier >= 3 and not board_open:
				# Trigger Surge!
				state.tension_phase = PHASE_SUSTAIN_PEAK
				state.surge_active = true
				state.power_on = false
				state.surge_timer = float(config["surge_duration_sec"])
				state.surge_still_dark_time = 0.0
				state.surge_lit_run_time = 0.0
				state.surge_count += 1
				surge_triggered = true
				events.append("surge_started")
			elif tier == 2 and state.event_cooldown <= 0.0 and not board_open:
				events.append(_pick_event(TIER_2_EVENTS))
				state.event_cooldown = float(config["event_cooldown_tier2"])
			elif tier == 1 and state.event_cooldown <= 0.0 and not board_open:
				events.append(_pick_event(TIER_1_EVENTS))
				state.event_cooldown = float(config["event_cooldown_tier1"])

		PHASE_SUSTAIN_PEAK:
			if board_open:
				should_close_ui = true
			state.surge_timer = maxf(0.0, state.surge_timer - clamped_dt)

			# Counter-play: flashlight OFF and standing still for 4s survives the surge.
			if not flashlight_on and not player_moving:
				state.surge_still_dark_time += clamped_dt
				state.surge_lit_run_time = maxf(0.0, state.surge_lit_run_time - clamped_dt * 0.5)
			elif flashlight_on and player_moving:
				state.surge_lit_run_time += clamped_dt
				state.surge_still_dark_time = maxf(0.0, state.surge_still_dark_time - clamped_dt * 0.5)

			var still_goal := float(config["surge_still_dark_goal_sec"])
			var run_fail := float(config["surge_lit_run_fail_sec"])

			if state.surge_still_dark_time >= still_goal:
				surge_resolved_outcome = "survived"
				_finish_surge(state, "survived")
				events.append("surge_survived")
			elif state.surge_lit_run_time >= run_fail or state.surge_timer <= 0.0:
				# If timer runs out while still mostly dark & quiet, give fair survival;
				# otherwise interrupt the signal without relocating the player.
				if not flashlight_on and not player_moving and state.surge_still_dark_time >= still_goal * 0.75:
					surge_resolved_outcome = "survived"
					_finish_surge(state, "survived")
					events.append("surge_survived")
				else:
					surge_resolved_outcome = "blackout"
					_finish_surge(state, "blackout")
					events.append("surge_blackout")

		PHASE_PEAK_FADE:
			state.peak_fade_timer = maxf(0.0, state.peak_fade_timer - clamped_dt)
			if state.peak_fade_timer <= 0.0:
				state.tension_phase = PHASE_RELAX
				events.append("enter_relax")

		PHASE_RELAX:
			state.relax_timer = maxf(0.0, state.relax_timer - clamped_dt)
			if state.relax_timer <= 0.0:
				state.tension_phase = PHASE_BUILD_UP
				events.append("enter_build_up")

		_:
			state.tension_phase = PHASE_BUILD_UP

	return {
		"tension": state.tension,
		"tier": get_tier(state.tension),
		"phase": state.tension_phase,
		"surge_active": state.surge_active,
		"should_close_ui": should_close_ui,
		"surge_triggered": surge_triggered,
		"surge_resolved_outcome": surge_resolved_outcome,
		"events": events,
	}


func _finish_surge(state: CaseState, outcome: String) -> void:
	state.surge_active = false
	state.surge_timer = 0.0
	state.surge_still_dark_time = 0.0
	state.surge_lit_run_time = 0.0
	state.tension_phase = PHASE_PEAK_FADE
	state.peak_fade_timer = float(config["peak_fade_sec"])
	state.relax_timer = _rng.randf_range(float(config["relax_min_sec"]), float(config["relax_max_sec"]))

	if outcome == "survived":
		state.tension = float(config["survived_tension"])
		state.surges_survived += 1
	else:
		state.tension = float(config["blackout_tension"])
		state.blackout_count += 1


func _pick_event(pool: Array[String]) -> String:
	if pool.is_empty():
		return ""
	var idx := _rng.randi_range(0, pool.size() - 1)
	return pool[idx]
