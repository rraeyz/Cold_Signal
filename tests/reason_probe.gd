extends SceneTree
## Test every support pair against the report, partial feedback and hints.

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_01_4b")
	var data: CaseData = gs.case_data
	var hints := DispatchHintService.new()
	var state: CaseState = gs.case_state
	for tier in [1,2,3,3]:
		check(hints.request(data,state).key == "dispatch.stopped_clocks.%d" % tier, "Hint escalation")
	state.apply_action({"type":"observe_source","source":"living_dial","clue_id":"clue_stopped_clocks"})
	check(hints.request(data,state).key == "dispatch.bedside.1", "Observation did not reset hint")
	var first: Dictionary = data.final_questions[0]
	for n in 27:
		var path := CaseState.new(data)
		for i in 3:
			var question: Dictionary = data.final_questions[i]
			var pair: Array = question.supporting_clues.duplicate()
			pair.remove_at(int(n / pow(3, i)) % 3)
			for id in pair:
				path._act_discover_clue({"clue_id":id})
			path.apply_action({"type":"set_answer","question_id":question.id,"option":question.correct_option,
				"evidence":pair,"relation":question.relation})
		var direct := 0
		for q in data.final_questions:
			if q.primary_clue in path.report_answers[q.id].evidence:
				direct += 1
		check(DeductionEngine.evaluate_partial(data,path).locked_count==direct,"Unproven alternatives accepted")
		path.observations.call_match = true
		path.stamp_seen = true
		path.testimony.k_s2 = ["clue_cursed_candle","clue_notebook"]
		check(DeductionEngine.evaluate(data,path).accepted, "Pair combination %d failed" % n)
		check(DeductionEngine.evaluate_partial(data,path).locked_count == 3, "Incorrect partial feedback")
		check(hints.request(data,path).key == "hint.ready_for_board", "Optional clue required")
		for mistake in ["duplicate","unknown","unrelated","missing","wrong"]:
			var ans: Dictionary = path.report_answers[first.id]
			var saved := ans.duplicate(true)
			match mistake:
				"duplicate": ans.evidence = [ans.evidence[0],ans.evidence[0]]
				"unknown": ans.evidence.append("unseen")
				"unrelated": ans.evidence = path.report_answers[data.final_questions[1].id].evidence
				"missing": ans.erase("relation")
				"wrong": ans.relation = "mark"
			check(not DeductionEngine.evaluate(data,path).accepted, "False acceptance " + mistake)
			check(DeductionEngine.evaluate_partial(data,path).locked_count == 2, "False partial " + mistake)
			path.report_answers[first.id] = saved
	for clue in data.clues:
		state._act_discover_clue({"clue_id":clue.id})
	var board := EvidenceBoardUI.new()
	root.add_child(board)
	board.open_board()
	board._relation.select(1)
	board._handle_link_click("clue_radio_tape")
	board._handle_link_click("clue_stopped_clocks")
	check(state.board_links.size() == 1 and state.board_links[0].relation == "signal","Link relation lost")
	board._use_pair(first.id,state.board_links[0])
	var answer: Dictionary = state.report_answers[first.id]
	check(answer.relation == "signal" and answer.evidence.size() == 2, "Pair shortcut did not set both sources")
	var copy := CaseState.new(data)
	check(copy.deserialize(JSON.parse_string(JSON.stringify(state.serialize()))), "Board save rejected")
	check(copy.board_links == state.board_links and copy.report_answers == state.report_answers, "Reasoning lost")
	var old := state.serialize()
	old.board_links[0].erase("relation")
	check(copy.deserialize(old) and copy.board_links[0].relation == "", "Legacy string not restored")
	board._tab_container.current_tab = 2
	for locale in ["tr","en"]:
		root.get_node("I18n").set_locale(locale)
		board.rebuild_all()
		for frame in 3:
			await process_frame
		check(board._question_widgets[first.id].reason.get_selected_metadata() == "signal", "Locale change lost selection")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://report_" + locale + ".png")
	board.free()
	await create_timer(.32).timeout
	print("Reason probe: 27 combinations, ", failures, " failures")
	quit(int(failures > 0))
