extends Control
## On-demand guidance. Only track the next reachable portal, then the search
## station. Keep drawing independent of the graph and objective evaluation.
const Route := preload("res://scripts/ui/field_route.gd")
const CONTACTS := {
	"goal.tut.brief":"clue_tut_brief", "goal.tut.uv":"clue_tut_uv", "goal.tut.camera":"clue_tut_camera",
	"opening.goal":"clue_stopped_clocks", "goal.source":"clue_radio_tape", "goal.statement":"drawer_commode",
	"goal.instrument":"clue_cursed_candle", "goal.stamp":"clue_cursed_candle",
	"goal.seal":"clue_k2_evac_order", "goal.ward_clock":"clue_k2_melted_clock",
	"goal.ward_archive":"clue_k2_fire_report", "goal.ward_fire":"clue_k2_ritual_altar",
	"fire.glass_hint":"clue_k2_obs_mirror", "fire.tune":"clue_k2_ward_broadcast",
	"relay.seek":"clue_k3_payphone_slip", "relay.parts.need":"clue_k3_copper_coil",
	"duty.gate_goal":"door_isolation"
}
var world: Node3D
var actor: FPSController
var remaining := 0.
var next_room := ""
var station := ""
var destination := Vector3.ZERO
var caption := ""
var _plan := Route.new()
var _refresh_in := 0.
signal task_changed()
var _search_state: CaseState
var clue := ""
var _tag := Label.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag.add_theme_font_size_override("font_size",15)
	_tag.add_theme_color_override("font_color",Color("ffe1a2"))
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color("111c1cef")
	backing.border_color = Color("cda259")
	backing.border_width_bottom = 2
	backing.set_content_margin_all(6)
	_tag.add_theme_stylebox_override("normal",backing)
	add_child(_tag)
	stop()


func stop() -> void:
	remaining = 0.
	next_room = ""
	station = ""
	if _search_state:
		_search_state.searching_duty_key = false
		_search_state = null
		task_changed.emit()
	clue = ""
	hide()
	set_process(false)


func _exit_tree() -> void:
	if _search_state:
		_search_state.searching_duty_key = false


func guide(key_search := false) -> void:
	var gs := get_node("/root/GameSession")
	if gs.settings.get("mutator_no_map",false) or gs.case_state==null:
		stop()
		return
	if key_search:
		_search_state = gs.case_state
		_search_state.searching_duty_key = true
	remaining = 24.
	set_process(true)
	refresh()


func refresh() -> void:
	var gs := get_node("/root/GameSession")
	var lang := get_node("/root/I18n")
	var state: CaseState = gs.case_state
	_refresh_in = .75
	if state == null or state.report_submitted or gs.settings.get("mutator_no_map",false):
		stop()
		return
	var prior := _plan.lead
	_plan.build(world,actor.global_position,state,lang)
	if prior!=_plan.lead:
		task_changed.emit()
	if _plan.ready:
		stop()
		return
	var searching := _plan.lead in ["duty.hint","duty.take"]
	if clue!="" and state.is_clue_discovered(clue):
		clue = ""
	if clue!="" and clue!="clue_stopped_clocks":
		_plan.target = state.case_data.get_clue(clue).get("room",_plan.target)
		_plan.steps = _plan.path(_plan.current,_plan.target)
	if _plan.steps.is_empty():
		stop()
		return
	station = ""
	next_room = _plan.steps[1] if _plan.steps.size()>1 else _plan.current
	for room in _plan.rooms:
		if room.id == next_room:
			caption = room.label
			break
	if next_room != _plan.current:
		for gate in _plan.gates:
			if not gate.locked and next_room in [gate.a,gate.b] and _plan.current in [gate.a,gate.b]:
				destination = world.to_global(Vector3(gate.point.x,1.65,gate.point.y))
				return
		stop()
		return
	station = CONTACTS.get(_plan.lead,"")
	if _plan.lead.begins_with("goal.cx."):
		station = "clue_cx_"+_plan.lead.trim_prefix("goal.cx.")
	if _plan.lead=="opening.compare":
		station = "clue_stopped_clocks_alarm" if next_room=="bedroom" else "clue_stopped_clocks"
	if _plan.lead=="relay.circuit.need":
		station = "clue_k3_generator_log" if state.is_clue_discovered(CaseState.ORDER) else CaseState.ORDER
	if _plan.lead=="relay.choose":
		station = "dispatch_tank"
	if _plan.lead=="interrog.n.need":
		station = "clue_k3_burned_badge" if next_room=="antenna_stairwell" else "clue_k3_safe_manifest"
	if _plan.lead=="goal.ward_ledger":
		station = "clue_k2_salvage_manifest" if next_room=="archive_storage" else "clue_k2_inventory_ledger"
	if _plan.lead=="carbon.goal":
		station = "clue_k2_inventory_ledger"
	if _plan.lead=="deck.need":
		station = "clue_k3_projector_reel" if next_room=="archive_vault" else "clue_k3_relay_tape"
	if clue!="" and clue!="clue_stopped_clocks":
		station = "drawer_commode" if clue=="clue_receipt" and not state.is_drawer_open("drawer_commode") else clue
	if station.begins_with("clue_"):
		var drawer: String = state.case_data.get_clue(station).get("requires_drawer","")
		if station=="clue_k2_inventory_ledger":
			drawer = "drawer_desk"
		if drawer!="" and not state.is_drawer_open(drawer):
			station = drawer
	var contact: Node3D = world.interactables.get(station)
	if _plan.lead=="goal.interval":
		var walk := world.get_node("WardWalk")
		destination = walk.to_global(walk.STOPS[walk.step])
		caption = lang.t("walk.still")
		station = "WardWalk"
		return
	if _plan.lead=="relay.await":
		contact = world.find_child("Supply_b17",true,false)
		station = "b17"
	if _plan.lead=="relay.choose" and contact:
		# Label the whole dispatch panel. The entrance remains the player's choice.
		contact = contact.get_parent()
		station = "RoofRoutes"
	if searching or _plan.lead=="duty.compare_goal":
		var search = world.find_child("IsolationSearch",true,false)
		if searching:
			contact = search.key if search.key.collision_layer!=0 else search.drawer
		else:
			contact = search.curtain
		station = contact.target_id
	if not contact:
		stop()
		return
	destination = contact.global_position
	if station=="door_isolation":
		destination.y += 1.38
	caption = lang.t("map.search_here") if not searching else lang.t("map."+station)


func _process(delta: float) -> void:
	if actor.ui_locked:
		hide()
		_refresh_in = 0.
		return
	remaining -= delta
	if remaining <= 0.:
		stop()
		return
	_refresh_in -= delta
	var local := world.to_local(actor.global_position)
	if _refresh_in<=0. or _plan.room_at(Vector2(local.x,local.z))!=_plan.current:
		refresh()
		if remaining<=0.:
			return
	var cam := actor.camera
	var offset := cam.to_local(destination)
	var distance := offset.length()
	visible = distance>.49 and (station=="" or actor.current_interactable!=world.interactables.get(station) or actor.current_interactable==null)
	if not visible:
		return
	var point := Vector2(size.x if offset.x>=0. else 0.,size.y*.47)
	if offset.z<-.01:
		point = cam.unproject_position(destination)
	var arrow := "▼"
	if point.x<32.:
		arrow = "◀"
	elif point.x>size.x-32.:
		arrow = "▶"
	elif point.y<size.y*.24:
		arrow = "▲"
	_tag.text = "%s  %s   %.1f m" % [arrow,caption,distance]
	_tag.reset_size()
	_tag.position = Vector2(point.x-_tag.size.x*.5,point.y-60.).clamp(
		Vector2(14.,size.y*.30),size-_tag.size-Vector2(14.,size.y*.21))
	modulate.a = minf(1.,remaining*2.)
