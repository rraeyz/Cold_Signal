class_name RadioExperiment
extends RefCounted
## Time only advances while the investigator can move around the apartment.
## Elapsed time alone encodes the emitted edges, including exact save boundaries.

const KNOCKS := [3.0, 4.12, 5.8]
const RETURN_AT := 9.0
var connected := true
var elapsed := -1.0
var origin := ""


func set_connected(value: bool, reviewed: bool) -> bool:
	if value == connected:
		return false
	connected = value
	if origin.is_empty():
		elapsed = 0.0 if reviewed and not connected else -1.0
	return true


func advance(delta: float, room: String, suspended: bool) -> Array[String]:
	var events: Array[String] = []
	if suspended or elapsed < 0 or connected or not origin.is_empty() or delta <= 0.0:
		return events
	var before := elapsed
	elapsed = minf(RETURN_AT, before + delta)
	for moment in KNOCKS:
		if before < moment and elapsed >= moment:
			events.append("knock")
	if elapsed >= RETURN_AT:
		origin = "bedroom" if room == "bathroom" else "bathroom"
		events.append(origin)
	return events


func snapshot() -> Dictionary:
	return {"connected":connected, "elapsed":elapsed, "origin":origin}


func restore(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var plug: Variant = data.get("connected", true)
	var t: Variant = data.get("elapsed", -1.0)
	var room: Variant = data.get("origin", "")
	if not plug is bool or not (t is int or t is float) or not is_finite(t):
		return false
	if room not in ["", "bedroom", "bathroom"] or (room != "") != (t == RETURN_AT):
		return false
	if t != -1.0 and (t < 0 or t > RETURN_AT or (plug and t < RETURN_AT)):
		return false
	connected = plug
	elapsed = t
	origin = room
	return true
