class_name ForensicTools
extends Node

## Tactical Detective Field Tools attached to FPSController:
## 1. Point IR Surface Thermometer (`V`): raycasts exact surface temperature & logs cold zones.
## 2. Crime-Scene Evidence Markers / UV Chemical Sticks (`G`, max 6): drops numbered #01-#06
##    glowing forensic markers in 3D space (0 extra shadow lights, synced to Blueprint Map & Co-op).
## 3. EVP 4-Second Ambient Recorder (`R`): records near anomalies to capture hidden frequency transcripts.

signal ir_reading_updated(temp_c: float, is_cold_spot: bool, world_pos: Vector3)
signal marker_placed(marker_record: Dictionary)
signal evp_recording_started()
signal evp_recording_finished(captured: bool, transcript: String)

const MAX_MARKERS := 6
const EVP_DURATION := 4.0

var ir_active: bool = false
var last_ir_temp_c: float = 17.5
var cold_zones_found: Array[Vector3] = []
var placed_markers: Array[Dictionary] = []
var evp_recording: bool = false
var evp_timer: float = 0.0
var evp_captures: Array[String] = []

var _owner_player: FPSController = null
var _marker_nodes: Array[Node3D] = []
var _ir_accum: float = 0.0


func bind_player(p: FPSController) -> void:
	_owner_player = p


func toggle_ir_mode() -> bool:
	ir_active = not ir_active
	if ir_active:
		sample_ir_surface()
	return ir_active


func sample_ir_surface() -> Dictionary:
	if _owner_player == null or _owner_player.camera == null:
		return {"ok": false, "temp_c": 17.0, "cold_spot": false}

	var cam := _owner_player.camera
	var from := cam.global_position
	var to := from + (-cam.global_transform.basis.z * 6.5)
	var hit_pos := to
	var world := _owner_player.get_world_3d()
	if world != null and world.direct_space_state != null:
		var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 2)
		var res := world.direct_space_state.intersect_ray(q)
		if not res.is_empty():
			hit_pos = res["position"] as Vector3

	var temp := 17.0
	var parent_world := _find_world_node()
	if parent_world != null and parent_world.has_method("get_ambient_temperature_c"):
		temp = float(parent_world.call("get_ambient_temperature_c", hit_pos))

	last_ir_temp_c = snappedf(temp, 0.1)
	var is_cold := last_ir_temp_c < 5.0
	if is_cold:
		var dup := false
		for cz in cold_zones_found:
			if cz.distance_to(hit_pos) < 2.2:
				dup = true
				break
		if not dup:
			cold_zones_found.append(hit_pos)

	ir_reading_updated.emit(last_ir_temp_c, is_cold, hit_pos)
	return {"ok": true, "temp_c": last_ir_temp_c, "cold_spot": is_cold, "pos": hit_pos}


func drop_evidence_marker(uv_stick: bool = false) -> Dictionary:
	if _owner_player == null:
		return {"ok": false}

	# Recycle oldest marker cleanly when reaching MAX_MARKERS (zero unbounded node growth!).
	if placed_markers.size() >= MAX_MARKERS:
		placed_markers.pop_front()
		if not _marker_nodes.is_empty():
			var old := _marker_nodes.pop_front() as Node3D
			if old != null and is_instance_valid(old):
				old.queue_free()

	var pos := _owner_player.global_position + Vector3(0.0, 0.04, 0.0)
	var idx := placed_markers.size() + 1
	var label_txt := "#%02d" % idx
	var rec := {
		"id": "marker_%02d" % idx,
		"label": label_txt,
		"pos": [snappedf(pos.x, 0.01), snappedf(pos.y, 0.01), snappedf(pos.z, 0.01)],
		"uv_stick": uv_stick,
	}
	placed_markers.append(rec)

	# Lightweight emissive crime-scene tent/stick marker (0 shadow lights!).
	var marker_root := Node3D.new()
	marker_root.name = "CrimeMarker_%02d" % idx
	marker_root.position = pos

	var lbl := Label3D.new()
	lbl.text = label_txt
	lbl.position = Vector3(0.0, 0.22, 0.0)
	lbl.pixel_size = 0.0032
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(0.68, 0.42, 1.0) if uv_stick else Color(1.0, 0.86, 0.22)
	marker_root.add_child(lbl)

	var glow := OmniLight3D.new()
	glow.shadow_enabled = false
	glow.light_color = Color(0.55, 0.25, 1.0) if uv_stick else Color(1.0, 0.82, 0.30)
	glow.light_energy = 0.55
	glow.omni_range = 2.2
	glow.position = Vector3(0.0, 0.12, 0.0)
	marker_root.add_child(glow)

	var target_parent: Node = _owner_player.get_parent()
	if target_parent != null:
		target_parent.add_child(marker_root)
		_marker_nodes.append(marker_root)
	else:
		marker_root.free()

	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		gs.play_ui_sound("ui_pin_card")
	marker_placed.emit(rec)
	return {"ok": true, "marker": rec}


func start_evp_recording() -> bool:
	if evp_recording:
		return false
	evp_recording = true
	evp_timer = EVP_DURATION
	evp_recording_started.emit()
	var gs := get_node_or_null("/root/GameSession")
	if gs != null:
		gs.play_ui_sound("sfx_cassette_click")
	return true


func complete_evp_now() -> Dictionary:
	evp_recording = false
	evp_timer = 0.0
	var ir := sample_ir_surface()
	var near_anom := bool(ir.get("cold_spot", false)) or (_owner_player != null and _owner_player.current_emf_level >= 3)
	var i18n := get_node_or_null("/root/I18n")
	var gs := get_node_or_null("/root/GameSession")

	if near_anom:
		var transcript := str(i18n.call("t", "evp.capture_0314")) if i18n != null else "[EVP 104.7 MHz] '...03:14... brass KS-78... check the ledger...'"
		if not evp_captures.has(transcript):
			evp_captures.append(transcript)
		if gs != null and gs.case_state != null:
			gs.dispatch({"type": "add_note", "text": transcript})
			gs.play_ui_sound("sfx_evp_whisper")
		evp_recording_finished.emit(true, transcript)
		return {"ok": true, "captured": true, "transcript": transcript}

	var empty_msg := str(i18n.call("t", "evp.no_signal")) if i18n != null else "EVP clear — only ambient room noise."
	evp_recording_finished.emit(false, empty_msg)
	return {"ok": true, "captured": false, "transcript": empty_msg}


func _process(delta: float) -> void:
	if ir_active:
		_ir_accum += delta
		if _ir_accum >= 0.25:
			_ir_accum = 0.0
			sample_ir_surface()

	if evp_recording:
		evp_timer -= delta
		if evp_timer <= 0.0:
			complete_evp_now()


func _find_world_node() -> Node:
	if _owner_player == null or _owner_player.get_parent() == null:
		return null
	var p := _owner_player.get_parent()
	if p.get("apartment") != null:
		return p.get("apartment") as Node
	return p
