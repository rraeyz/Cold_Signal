extends SceneTree
const FIX := preload("res://tests/report_fixture.gd")
var failures := 0
var gs: Node
var st: CaseState


func _initialize() -> void:
	call_deferred("run")


func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)


func act(a: Dictionary) -> void:
	check(st.apply_action(a).ok,str(a))


func run() -> void:
	gs = root.get_node("GameSession")
	for id in ["case_01_4b","case_02_karasu","case_03_relay","case_complex_karasu"]:
		check(gs.deploy_investigation(id),id)
		st = gs.case_state
		var old := st.serialize()
		old.erase("field_work")
		var saved := CaseState.new(gs.case_data)
		check(saved.deserialize(old) and not saved.field_work,"Existing file")
		for clue in gs.case_data.get_all_clue_ids():
			FIX.collect(st,clue)
		check(not DeductionEngine.is_ready_to_deduce(gs.case_data,st),"Cards bypassed work")
		check(st.field_question() in DeductionEngine.evaluate(gs.case_data,st).hints,"Missing report prompt")
		match id:
			"case_01_4b":
				act({"type":"set_radio_plug","connected":false})
				st.radio_test.advance(9.,"study",false)
				var game := load("res://scenes/game/case_4b_main.tscn").instantiate() as Case4BMain
				root.add_child(game)
				await physics_frame
				var node := game.get_node("FieldIncident")
				node.set_process(false)
				node._scan("reference",.7)
				node._scan("",.1)
				node._scan("reference",.7)
				check(st.field_question()=="work.zero","Interrupted reading")
				node._scan("reference",.6)
				check(st.field_question()=="work.induction","Reference")
				node._scan("induction",1.3)
				game.free()
				await process_frame
			"case_02_karasu":
				act({"type":"locate_fire","room":"hydrotherapy"})
				act({"type":"verify_ward_gap","minutes":56})
				for view in CaseState.ASH_VIEWS:
					act({"type":"trace_ash","view":view})
				act({"type":"match_ash","toward":"intake"})
				act({"type":"date_ward_event","event":"fire","year":"1978"})
				act({"type":"date_ward_event","event":"shipment","year":"1984"})
			"case_03_relay":
				for a in [{"command":"move","row":1,"offset":-15},{"command":"move","row":2,"offset":10},{"command":"isolate"},{"command":"send","pattern":st.relay_test.options()[0],"request_id":1},{"command":"send","pattern":st.relay_test.options()[1],"request_id":2},{"command":"identify","channel":st.relay_test.live_channel()}]:
					a.type = "relay_test"
					act(a)
				act({"type":"trace_call","origin":"B-17"})
				act({"type":"dispatch_team","entrance":"adjacent"})
			"case_complex_karasu":
				act({"type":"add_note","note_id":"double_bed","text":"04"})
				check(st.field_question()=="work.mirror","Mirror negative")
				act({"type":"record_photo","photo_id":"plate","path":"user://plate.png","clue_id":"clue_cx_mirror_echo","has_silhouette":true,"framing_quality":"CLEAR"})
		check(st.field_question().is_empty(),id+" "+st.field_question())
		check(saved.deserialize(JSON.parse_string(JSON.stringify(st.serialize()))) and saved.field_work and saved.field_question().is_empty(),"Restore "+id)
		check(DeductionEngine.is_ready_to_deduce(gs.case_data,st),"Readiness "+id)
	await create_timer(.55).timeout
	print("Field work failures: ",failures)
	quit(int(failures>0))
