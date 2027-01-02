extends SceneTree
const FIX := preload("res://tests/report_fixture.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func run() -> void:
	var gs := root.get_node("GameSession")
	var lang := root.get_node("I18n")
	gs.settings.guided_play = false
	for locale in ["tr","en"]:
		lang.set_locale(locale)
		for id in ["case_01_4b","case_02_karasu","case_03_relay","case_complex_karasu"]:
			gs.deploy_investigation(id)
			var st: CaseState = gs.case_state
			var book := FieldNotebookOverlay.new()
			root.add_child(book)
			book.open_notebook()
			var key := st.field_question()
			check(not book._compare_button.visible,"Empty archive")
			check(book._notes_log.get_parsed_text().contains(lang.t("field."+key)),id+" opening")
			check(book.request_next_hint()==lang.t(key),"Context")
			check(book.request_next_hint()==lang.t("method."+key),"Method")
			var clues := st.case_data.get_all_clue_ids()
			check(not st.apply_action({"type":"add_note","text":"test","sources":[clues[0],clues[1]]}).ok,"Unknown sources")
			for cid in clues:
				FIX.collect(st,cid)
			book.refresh_notes()
			check(book._compare_button.visible,"Available")
			if st.field_question()!=key:
				check(book._hint_lbl.text.is_empty(),"Old instruction")
			var count := st.action_seq
			book._compare_button.button_pressed = true
			for i in range(2,book._pair.ids.size()):
				book._pair._choose(i,0)
				check(not book._pair.sheets[0].get_parsed_text().is_empty(),"Empty text")
			var pair := book._pair.current()
			check(st.action_seq==count,"Reading changed evidence")
			book._note_input.text = "03.14 [test]"
			book._on_add_note()
			check(not book._pair.visible,"Return")
			var idx := st.board_notes.size()-1
			var save: Dictionary = JSON.parse_string(JSON.stringify(st.serialize()))
			check(st.deserialize(save),"Restore")
			book.free()
			book = FieldNotebookOverlay.new()
			root.add_child(book)
			book.open_notebook()
			book._notes_log.meta_clicked.emit(str(idx))
			check(book._pair.visible and book._pair.current()==pair,"Linked sources "+id)
			book.close_notebook()
			book.open_notebook()
			check(not book._pair.visible and book.anchor_left>.5,"Drawer reset")
			book.free()
			await process_frame
	await create_timer(.6).timeout
	print("Folio failures: ",failures)
	quit(int(failures>0))
