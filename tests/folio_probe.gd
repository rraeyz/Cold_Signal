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
	var storage := root.get_node("SaveManager")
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
			book._note_input.text = "03.14 [test] ".repeat(90)
			book._on_add_note()
			check(not book._pair.visible,"Return")
			for frame in 5:
				await process_frame
			var scroll := book._notes_log.get_v_scroll_bar()
			check(scroll.value+scroll.page>=scroll.max_value-1.,"Citation below fold")
			var idx := st.board_notes.size()-1
			var path := "user://folio_%s_%s.json" % [id,locale]
			check(storage.save_state(st,path),"Save "+id)
			var restored: CaseState = storage.load_state(st.case_data,path)
			check(restored!=null and restored!=st and restored.field_work,"Restore "+id)
			gs.case_state = restored
			storage.delete_save(path)
			lang.set_locale("en" if locale=="tr" else "tr")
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
			lang.set_locale(locale)
			await process_frame
	await create_timer(.6).timeout
	print("Folio failures: ",failures)
	quit(int(failures>0))
