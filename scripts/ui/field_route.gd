extends RefCounted
## Each point is an actual clear opening in the X/Z floor plan. Associate
## adjoining rooms by sampling both sides, so the graph follows room sizes.
const EXITS := {
	"case_00_tutorial":[[0,-2.5]],
	"case_01_4b":[[0,2.25],[1.25,0],[-1.25,-1],[0,-2.25],[3.75,-2.25]],
	"case_02_karasu":[[1.5,0],[-1.5,-.8],[0,-2.25],[4,-2.25]],
	"case_03_relay":[[1.65,.52],[-1.65,.52],[-.52,-1.9],[3.28,-1.9]],
	"case_complex_karasu":[[-12,5],[3,5],[12,5,"door_wing_gen"],[-1,-3.5,"shortcut_study_ward"],
		[-1,-10,"shortcut_bath_isolation"],[9,2.5],[9,-7],[-7,9],[1,9],[-9,2.5],[-5,0],
		[-9,-3.5],[-8,-7],[2,1],[4,-2.5],[3.1,-6,"door_isolation"],[12,0],[12,-5,"door_relay_vault"],[12,-9]]
}
const TARGETS := {
	"duty.hint":"ward_records","duty.take":"ward_records",
	"duty.gate_goal":"ward_records","duty.compare_goal":"ward_isolation",
	"goal.tut.brief":"training_bay","goal.tut.uv":"training_bay","goal.tut.camera":"darkroom_sim",
	"opening.goal":"living_room","goal.source":"study","goal.disconnect":"study","goal.reconnect":"study",
	"goal.listen":"hallway","goal.4b.service_note":"hallway","goal.statement":"study",
	"goal.inventory":"bedroom","goal.instrument":"bedroom","goal.stamp":"bedroom","goal.frequency":"study",
	"goal.seal":"intake_corridor","goal.ward_clock":"observation_ward","goal.ward_fire":"hydrotherapy",
	"goal.ward_archive":"archive_storage","fire.glass_hint":"observation_ward","fire.tune":"physician_office",
	"carbon.goal":"physician_office","goal.ward_ledger":"physician_office","ash.scan":"intake_corridor",
	"relay.seek":"antenna_stairwell","relay.choose":"relay_control","relay.circuit.need":"generator_bay",
	"relay.parts.need":"transmitter_deck","deck.live":"relay_control"
}
var rooms: Array[Dictionary] = []
var gates: Array[Dictionary] = []
var steps: Array[String] = []
var current := ""
var target := ""
var lead := ""
var ready := false
var _rules := ObjectiveRules.new()


func room_at(p: Vector2) -> String:
	for room in rooms:
		if room.rect.has_point(p):
			return room.id
	return ""


func build(world: Node3D, pos: Vector3, state: CaseState, lang: Node) -> void:
	gates.clear()
	steps.clear()
	target = ""
	lead = ""
	rooms = world.get_blueprint_rooms()
	for room in rooms:
		var definition := state.case_data.get_room(room.id)
		if definition.has("name_key"):
			room.label = lang.t(definition.name_key)
	var exits: Array = EXITS[state.case_id].duplicate()
	var bay = world.find_child("FieldAnnex",true,false)
	if bay:
		var entry: Vector3 = world.to_local(bay.global_position)
		var center: Vector3 = world.to_local(bay.to_global(Vector3(0,0,-bay.depth*.5)))
		var extent := Vector2(bay.CONFIG[bay.site][0]*2,bay.depth)
		rooms.append({"id":"annex_"+bay.site,"label":lang.t("annex."+bay.site+".title"),"rect":Rect2(Vector2(center.x,center.z)-extent*.5,extent)})
		exits.append([entry.x,entry.z])
	var p := world.to_local(pos)
	current = room_at(Vector2(p.x,p.z))
	if current.is_empty():
		current = world.get_room_id_at(pos)
	for spec in exits:
		var point := Vector2(spec[0],spec[1])
		for normal in [Vector2.RIGHT,Vector2.DOWN]:
			var a := room_at(point-normal*.19)
			var b := room_at(point+normal*.19)
			if a!=b and a!="" and b!="":
				var locked: bool = spec.size()>2 and world.interactables[spec[2]].is_locked
				gates.append({"a":a,"b":b,"point":point,"locked":locked})
				break
	ready = not state.report_submitted and DeductionEngine.is_ready_to_deduce(state.case_data,state)
	if state.report_submitted or (_rules.loaded_case!=state.case_id and not _rules.load_rules(state,lang)):
		return
	var leads: Array = _rules.evaluate(state).leads
	lead = "opening.report" if ready else (leads.front() if leads else "")
	target = TARGETS.get(lead,"")
	if lead.begins_with("goal.cx."):
		target = state.case_data.get_clue("clue_cx_"+lead.trim_prefix("goal.cx.")).get("room","")
	if lead=="opening.compare":
		target = "bedroom" if state.observations.has("living_dial") else "living_room"
	if lead=="deck.need":
		target = "relay_control" if state.is_clue_discovered("clue_k3_projector_reel") else "archive_vault"
	if lead=="goal.ward_ledger" and state.is_clue_discovered("clue_k2_inventory_ledger"):
		target = "archive_storage"
	if lead=="interrog.n.need":
		target = "antenna_stairwell" if state.is_clue_discovered("clue_k3_safe_manifest") else "relay_control"
	if lead=="relay.await":
		target = "annex_relay"
	if lead=="goal.interval":
		var walk := world.get_node_or_null("WardWalk")
		if walk:
			target = "observation_ward" if walk.step<2 else "intake_corridor"
	steps = path(current,target)


func path(start: String, end: String) -> Array[String]:
	var result: Array[String] = []
	if start=="" or end=="":
		return result
	var queue := [start]
	var parent := {}
	parent[start] = ""
	while queue.size()>0 and not parent.has(end):
		var here: String = queue.pop_front()
		for gate in gates:
			if gate.locked or (here!=gate.a and here!=gate.b):
				continue
			var next: String = gate.b if here==gate.a else gate.a
			if not parent.has(next):
				parent[next] = here
				queue.append(next)
	if parent.has(end):
		while end!="":
			result.push_front(end)
			end = parent[end]
	return result
