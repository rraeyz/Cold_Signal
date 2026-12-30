extends SceneTree
## Run via tools/test_coop.sh with separate profiles and real ENet sockets.
const KEY := "clue_cx_keycard_log"
const CHART := "clue_cx_ward_chart"
const SALT := "clue_cx_salt_threshold"
const DOOR := "door_wing_gen"
var net: CoopNetwork
var gs: Node
var port: int
var launches := 0
var lobby: CoopLobbyOverlay


func _initialize() -> void:
	call_deferred("_run")


func _until(test: Callable, label: String) -> bool:
	var limit := Time.get_ticks_msec()+12000
	while not test.call():
		if Time.get_ticks_msec()>limit:
			push_error("Timed out: "+label)
			return false
		await process_frame
	return true


func _resolved(id: String) -> bool:
	var rules := ObjectiveRules.new()
	return rules.load_rules(gs.case_state,root.get_node("I18n")) and rules.evaluate(gs.case_state).status[id]=="resolved"


func _training(host: bool) -> bool:
	if host:
		lobby._mission.select(1)
		lobby._select_mission(1)
		if net.host_listen_server(port)!=OK:
			return false
		print("Host ready")
		if not await _until(func(): return net.squad_peers.size()==2,"trainee"):
			return false
		lobby._launch_btn.pressed.emit()
		gs.dispatch({"type":"discover_clue","clue_id":"clue_tut_brief"})
		if not await _until(func(): return gs.case_state.is_clue_discovered("clue_tut_uv"),"UV"):
			return false
		return _resolved("TUT02") and gs.save_current_case()
	if net.join_listen_server("127.0.0.1",port)!=OK:
		return false
	if not await _until(func(): return launches==1 and gs.case_state.is_clue_discovered("clue_tut_brief"),"brief"):
		return false
	if lobby._mission.selected!=1 or not _resolved("TUT01"):
		return false
	gs.dispatch({"type":"discover_clue","clue_id":"clue_tut_uv","badge":"uv"})
	return await _until(func(): return not net.is_active,"training exit") and _resolved("TUT02")


func _host() -> bool:
	if net.host_listen_server(port)!=OK or lobby._launch_btn.disabled:
		return false
	print("Host ready")
	if not await _until(func(): return net.squad_peers.size()==2,"first join"):
		return false
	lobby._launch_btn.pressed.emit()
	if launches!=1 or gs.active_case_id!=CoopNetwork.COMPLEX:
		return false
	gs.dispatch({"type":"add_note","text":"private"})
	gs.dispatch({"type":"discover_clue","clue_id":KEY})
	if not await _until(func(): return gs.case_state.is_door_open(DOOR),"client door"):
		return false
	if not gs.case_state.get_clue_badges(SALT).has("uv"):
		return false
	gs.dispatch({"type":"discover_clue","clue_id":"clue_cx_stopped_clock"})
	if not await _until(func(): return net.squad_peers.size()==1,"guest departure"):
		return false
	gs.dispatch({"type":"discover_clue","clue_id":CHART})
	gs.dispatch({"type":"set_power_on","on":true})
	if not await _until(func(): return gs.case_state.is_clue_discovered("clue_cx_relay_log"),"rejoin proof"):
		return false
	if not gs.case_state.is_door_open("shortcut_study_ward") or not gs.save_current_case() or not _resolved("CX01"):
		return false
	net.disconnect_session()
	gs.start_case_by_id("case_01_4b")
	lobby.open_lobby()
	if net.host_listen_server(port)!=OK or lobby._resume.disabled:
		return false
	lobby._resume.pressed.emit()
	return launches==2 and gs.case_state.get_discovered_clue_count()==5 and gs.case_state.board_notes.size()==1 and gs.case_state.is_door_open(DOOR) and gs.case_state.power_on and _resolved("CX01")


func _guest() -> bool:
	if net.join_listen_server("127.0.0.1",port)!=OK or not lobby._launch_btn.disabled:
		return false
	if not await _until(func(): return launches==1 and gs.case_state.is_clue_discovered(KEY),"deployment"):
		return false
	if not gs.case_state.board_notes.is_empty() or not _resolved("CX01"):
		return false
	# The study shortcut must remain shut until the ward chart is recorded.
	gs.dispatch({"type":"set_door_open","door_id":"shortcut_study_ward","open":true})
	if not await _until(func(): return not gs.case_state.is_door_open("shortcut_study_ward"),"shortcut rejected"):
		return false
	gs.dispatch({"type":"discover_clue","clue_id":SALT,"badge":"uv"})
	gs.dispatch({"type":"set_door_open","door_id":DOOR,"open":true})
	if not await _until(func(): return gs.case_state.is_clue_discovered("clue_cx_stopped_clock"),"host receipt"):
		return false
	net.disconnect_session()
	if not gs.case_state.is_clue_discovered(KEY) or not net.squad_peers.is_empty():
		return false
	await create_timer(.5).timeout
	gs.start_case_by_id("case_01_4b")
	lobby.open_lobby()
	if net.join_listen_server("127.0.0.1",port)!=OK:
		return false
	if not await _until(func(): return launches==2,"second deployment"):
		return false
	var state: CaseState = gs.case_state
	if not state.power_on or not _resolved("CX01") or not state.is_clue_discovered(CHART) or not state.is_clue_discovered(KEY) or not state.is_door_open(DOOR):
		return false
	if not state.get_clue_badges(SALT).has("uv") or not state.board_notes.is_empty():
		return false
	gs.dispatch({"type":"set_door_open","door_id":"shortcut_study_ward","open":true})
	gs.dispatch({"type":"discover_clue","clue_id":"clue_cx_relay_log"})
	return await _until(func(): return not net.is_active,"host departure") and state.get_discovered_clue_count()==5


func _run() -> void:
	net = root.get_node("CoopNet")
	gs = root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	lobby = CoopLobbyOverlay.new()
	root.add_child(lobby)
	lobby.launch_requested.connect(func(): launches+=1)
	lobby.open_lobby()
	var args := OS.get_cmdline_user_args()
	port = int(args[1])
	var ok := false
	if args[2]=="training":
		ok = await _training(args[0]=="host")
	elif args[0]=="host":
		ok = await _host()
	else:
		ok = await _guest()
	var sm := root.get_node("SaveManager")
	if sm.has_save(sm.get_save_path_for_case(gs.active_case_id)):
		ok = false
	net.disconnect_session()
	print(args[0]," rejoin passed: ",ok)
	lobby.free()
	await process_frame
	quit(int(not ok))
