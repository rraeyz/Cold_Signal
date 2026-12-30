extends "res://tests/coop_rejoin.gd"
## Two real peers and report widgets. Evidence is seeded to isolate review behavior.
var board: EvidenceBoardUI
var receipts := {}


func _track_review() -> void:
	# An objection and the next revision can arrive in one ENet poll.
	if not net.objections.is_empty():
		receipts[net.review_revision] = true


func _fill_board() -> void:
	for q in gs.case_data.final_questions:
		var widgets: Dictionary = board._question_widgets[q.id]
		var menu: OptionButton = widgets.option_btn
		for i in menu.item_count:
			if menu.get_item_metadata(i)==q.correct_option:
				menu.select(i)
		for key in q.supporting_clues:
			widgets.checks[key].button_pressed = true


func _lead(training: bool) -> bool:
	if net.host_listen_server(port)!=OK:
		return false
	print("Host ready")
	if not await _until(func(): return net.squad_peers.size()==2,"connect"):
		return false
	net.choose_mission(CoopNetwork.TRAINING if training else CoopNetwork.COMPLEX)
	if not net.deploy():
		return false
	for id in gs.case_data.get_all_clue_ids():
		gs.dispatch({"type":"discover_clue","clue_id":id})
	board.open_board()
	board._submit_btn.pressed.emit()
	if not board._report_error_box.visible or not net.review_answers.is_empty():
		return false
	_fill_board()
	board._submit_btn.pressed.emit()
	if not board._confirm_squad.visible or gs.case_state.report_submitted:
		return false
	if not await _until(func(): return receipts.has(net.review_revision),"objection"):
		return false
	if not training and not board._squad_note.text.contains("Guest"):
		return false
	if training:
		if not await _until(func(): return net.squad_peers.size()==1,"leaving guest"):
			return false
		if not net.objections.is_empty():
			return false
	else:
		var first: Dictionary = gs.case_data.final_questions.front()
		var menu: OptionButton = board._question_widgets[first.id].option_btn
		var old := net.review_revision
		menu.select(0)
		board._sync_question_to_state(first.id)
		if not net.review_answers.is_empty() or not net.objections.is_empty() or net.can_confirm(old):
			return false
		_fill_board()
		board._submit_btn.pressed.emit()
		if not await _until(func(): return receipts.has(net.review_revision),"second objection"):
			return false
		if not await _until(func(): return net.objections.is_empty(),"withdrawal"):
			return false
	board._confirm_squad.pressed.emit()
	if not gs.case_state.report_submitted or not gs.save_current_case():
		return false
	if not training and not await _until(func(): return net.squad_peers.size()==1,"result delivered"):
		return false
	return gs.case_state.report_result.accepted


func _member(training: bool) -> bool:
	if net.join_listen_server("127.0.0.1",port,"Guest")!=OK:
		return false
	if not await _until(func(): return not net.review_answers.is_empty(),"proposal"):
		return false
	board.open_board()
	if board._confirm_squad.visible or board._submit_btn.disabled or not board._squad_note.visible:
		return false
	if gs.dispatch({"type":"submit_report","review_revision":net.review_revision}).ok:
		return false
	var revision := net.review_revision
	board._submit_btn.pressed.emit()
	if not await _until(func(): return receipts.has(revision),"objection receipt"):
		return false
	if training:
		return not gs.case_state.report_submitted
	if not await _until(func(): return net.review_revision>revision and not net.review_answers.is_empty(),"revision"):
		return false
	board._submit_btn.pressed.emit()
	if not await _until(func(): return not net.objections.is_empty(),"new receipt"):
		return false
	board._submit_btn.pressed.emit()
	if not await _until(func(): return gs.case_state.report_submitted,"closure"):
		return false
	return gs.case_state.report_result.accepted and gs.case_state.report_answers.size()==gs.case_data.final_questions.size()


func _run() -> void:
	net = root.get_node("CoopNet")
	net.review_changed.connect(_track_review)
	gs = root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	board = EvidenceBoardUI.new()
	root.add_child(board)
	var args := OS.get_cmdline_user_args()
	port = int(args[1])
	var training := args[2]=="training"
	var ok := await _lead(training) if args[0]=="host" else await _member(training)
	print(args[0]," report passed: ",ok)
	net.disconnect_session()
	board.free()
	await process_frame
	quit(int(not ok))
