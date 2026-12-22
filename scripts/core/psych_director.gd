class_name PsychDirector
extends RefCounted

## Psychological Micro-Event & Environmental Room Memory (Subtle Gaslighting) Director.
## Zero cheap jumpscares / zero chasing monsters: tracks room familiarity and triggers
## 8 subtle psychological cues plus deterministic revisit shifts when tension >= 60.

const MICRO_EVENTS: Array[String] = [
	"clock_chime_0314",
	"mirror_breath",
	"emf_ghost_spike",
	"bulb_burnout",
	"radio_bleed",
	"picture_tilt",
	"door_ajar_drift",
	"shadow_flash_hint",
]

const GASLIGHT_SHIFTS: Array[String] = [
	"picture_frame_tilt_15deg",
	"chair_rotated_doorward",
	"clock_0315_twitch",
	"drawer_half_ajar",
]

var room_visits: Dictionary = {}        # room_id -> int
var room_shifts: Dictionary = {}        # room_id -> Array[String]
var triggered_micro_events: Array[String] = []
var _last_room_id: String = ""
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_val: int = 19780314) -> void:
	_rng.seed = seed_val


func record_room_entry(room_id: String, tension: float) -> Dictionary:
	## Called whenever the player crosses into a room.
	## Returns any subtle revisit environmental shift (gaslighting) if tension >= 60 and visit >= 2.
	if room_id.is_empty() or room_id == _last_room_id:
		return {"changed": false, "shift": ""}
	_last_room_id = room_id
	var visits: int = int(room_visits.get(room_id, 0)) + 1
	room_visits[room_id] = visits

	var applied_shift := ""
	if visits >= 2 and tension >= 60.0:
		var existing: Array = room_shifts.get(room_id, []) as Array
		for candidate in GASLIGHT_SHIFTS:
			if not existing.has(candidate):
				existing.append(candidate)
				room_shifts[room_id] = existing
				applied_shift = candidate
				break
	return {
		"changed": true,
		"room_id": room_id,
		"visits": visits,
		"shift": applied_shift,
	}


func pick_micro_event(tension: float, room_id: String) -> String:
	## Picks a context-aware psychological micro-event based on tension & room.
	if tension < 22.0:
		return ""
	var pool: Array[String] = []
	if room_id.contains("bath") or room_id.contains("hydro"):
		pool = ["mirror_breath", "bulb_burnout", "door_ajar_drift"]
	elif room_id.contains("study") or room_id.contains("control") or room_id.contains("relay"):
		pool = ["radio_bleed", "emf_ghost_spike", "clock_chime_0314"]
	elif tension >= 65.0:
		pool = ["shadow_flash_hint", "picture_tilt", "door_ajar_drift", "bulb_burnout"]
	else:
		pool = ["clock_chime_0314", "radio_bleed", "picture_tilt", "emf_ghost_spike"]

	var chosen := pool[_rng.randi() % pool.size()]
	triggered_micro_events.append(chosen)
	return chosen


func get_room_familiarity(room_id: String) -> int:
	return int(room_visits.get(room_id, 0))


func serialize() -> Dictionary:
	return {
		"room_visits": room_visits.duplicate(),
		"room_shifts": room_shifts.duplicate(true),
		"triggered_count": triggered_micro_events.size(),
	}
