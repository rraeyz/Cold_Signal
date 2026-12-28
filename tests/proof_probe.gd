extends SceneTree
## A separately specified truth table catches a missing or swapped primary source.

const RULES := [
	[["clue_radio_tape","call"],["clue_cursed_candle","stamp"],["clue_receipt","sale"]],
	[["clue_k2_ward_broadcast","heat"],["clue_k2_ritual_altar","origin"],["clue_k2_salvage_manifest",""]],
	[["clue_k3_relay_tape",""],["clue_k3_copper_coil",""],["clue_k3_dispatch_order","dates"]]
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures := 0
	var count := 0
	for chapter in 3:
		var data := CaseData.load_from_file("res://data/cases/"+StoryRun.CASES[chapter]+".json")
		var ids := data.get_all_clue_ids()
		for mask in 1<<ids.size():
			var evidence := []
			for i in ids.size():
				if mask & (1<<i):
					evidence.append(ids[i])
			for i in 3:
				var rule: Array = RULES[chapter][i]
				var q: Dictionary = data.final_questions[i]
				var n := 0
				for source in q.supporting_clues:
					n += int(source in evidence)
				for extra in [false,true]:
					var facts := {}
					if rule[1]!="":
						facts[rule[1]] = extra
					var expect: bool = n>=2 and (rule[0] in evidence or (extra and rule[1]!=""))
					if DeductionEngine.supported(q,evidence,facts)!=expect:
						failures += 1
					count += 1
	var gs := root.get_node("GameSession")
	gs.start_case_by_id("case_03_relay")
	var st: CaseState = gs.case_state
	var action := {"type":"date_order","date":"09.11.2026"}
	if gs.dispatch(action).ok:
		failures += 1
	for id in ["clue_k3_burned_badge","clue_k3_safe_manifest"]:
		preload("res://tests/report_fixture.gd").collect(gs.case_state,id)
	if gs.dispatch({"type":"date_order","date":"14.11.2026"}).ok or not gs.dispatch(action).ok:
		failures += 1
	var restored := CaseState.new(gs.case_data)
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(st.serialize()))
	if not restored.deserialize(snapshot) or not DeductionEngine.extra_facts(restored).dates:
		failures += 1
	snapshot.discovered_clues.erase("clue_k3_safe_manifest")
	if restored.deserialize(snapshot):
		failures += 1
	if count!=18432:
		failures += 1
	print("Proof combinations: ",count,", failures: ",failures)
	quit(int(failures>0))
