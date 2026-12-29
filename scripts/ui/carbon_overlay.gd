class_name CarbonOverlay
extends VBoxContainer
## Shares the reader's zoom, paper coordinates and controller focus chain.
signal feedback(key: String)
var buttons := {}
var _hint_step: int = 0


func _ready() -> void:
	for command in ["rotate","up","down","boiler","hydrotherapy"]:
		var button := Button.new()
		button.custom_minimum_size.y = 38
		button.pressed.connect(_act.bind(command))
		buttons[command] = button
		add_child(button)
	var hint_btn := Button.new()
	hint_btn.custom_minimum_size.y = 34
	hint_btn.modulate = Color(0.92, 0.80, 0.50)
	hint_btn.pressed.connect(_show_hint)
	buttons["hint"] = hint_btn
	add_child(hint_btn)


func refresh() -> void:
	var state: CaseState = get_node("/root/GameSession").case_state
	var sheet := state.carbon
	var i18n := get_node("/root/I18n")
	if sheet.verified:
		_hint_step = 0
	for key in buttons:
		var button: Button = buttons[key]
		button.text = i18n.t("carbon."+key)
		button.disabled = sheet.verified or (key=="up" and sheet.row==-1) or (key=="down" and sheet.row==1)
	feedback.emit("carbon.done" if sheet.verified else ("carbon.select" if sheet.aligned() else "carbon.align"))


func _show_hint() -> void:
	var state: CaseState = get_node("/root/GameSession").case_state
	if state == null or state.carbon.verified:
		return
	_hint_step = mini(3, _hint_step + 1)
	feedback.emit("carbon.hint_%d" % _hint_step)


func _act(command: String) -> void:
	if not is_visible_in_tree():
		return
	var gs := get_node("/root/GameSession")
	var result: Dictionary = gs.dispatch({"type":"align_carbon","command":command})
	if not result.ok:
		feedback.emit("carbon.wrong" if gs.case_state.carbon.aligned() else "carbon.offset")
		return
	refresh()
	if buttons[command].disabled and not gs.case_state.carbon.verified:
		buttons.rotate.grab_focus()


func draw_sheet(canvas: Control, page: Rect2) -> void:
	var sheet: CarbonSheet = get_node("/root/GameSession").case_state.carbon
	var i18n := get_node("/root/I18n")
	var font := canvas.get_theme_default_font()
	var ink := Color("1a3545")
	var red := Color("913322")
	var zoom := page.size.x/700.
	var base := Transform2D(0.,Vector2.ONE*zoom,0.,page.get_center())
	canvas.draw_set_transform_matrix(base)
	canvas.draw_string(font,Vector2(-285,-334),"B4   /   14 XI 1978                  03",HORIZONTAL_ALIGNMENT_LEFT,560,24,red)
	canvas.draw_string(font,Vector2(-285,-277),i18n.t("carbon.title"),HORIZONTAL_ALIGNMENT_LEFT,570,30,ink)
	for pin in CarbonSheet.PINS:
		canvas.draw_circle(pin,12.,red)
		canvas.draw_circle(pin,6.,Color("ede8d3"))
	var grid := Color("375869")
	for y in [-118,-54,10,74,138]:
		canvas.draw_line(Vector2(-275,y),Vector2(275,y),grid,2.)
	for x in [-275,-105,85,275]:
		canvas.draw_line(Vector2(x,-118),Vector2(x,138),grid,2.)
	for i in 3:
		canvas.draw_string(font,Vector2(-260,-10+i*64),"03:%02d"%(12+i),HORIZONTAL_ALIGNMENT_LEFT,138,30,ink)
	for i in 2:
		var key: String = ["carbon.col_boiler","carbon.col_niche"][i]
		canvas.draw_string(font,Vector2(-105+190*i,-76),i18n.t(key),HORIZONTAL_ALIGNMENT_CENTER,190,23,ink)
	canvas.draw_string(font,Vector2(-274,333),"%03d°        %+d"%[sheet.turn*90,sheet.row],HORIZONTAL_ALIGNMENT_LEFT,540,26,red)
	# Torn lower corner moves with the copy. The printed room names stay put.
	canvas.draw_set_transform_matrix(base*sheet.pose())
	var border := PackedVector2Array([Vector2(-298,-182),Vector2(298,-182),Vector2(298,119),
		Vector2(274,123),Vector2(278,140),Vector2(259,154),Vector2(267,166),Vector2(241,182),
		Vector2(-298,182),Vector2(-298,-182)])
	canvas.draw_colored_polygon(border,Color("377cb43c"))
	canvas.draw_polyline(border,Color("345376"),2.)
	for pin in CarbonSheet.PINS:
		canvas.draw_arc(pin,13.,0.,TAU,32,ink,3.,true)
	for y in [-54,10,74,138]:
		canvas.draw_dashed_line(Vector2(-105,y),Vector2(275,y),Color("2c497f"),2.,8.)
	for i in 3:
		for j in 2:
			var value: String = "18 °C" if j==0 else ["18 °C","4 °C","×"][i]
			canvas.draw_string(font,Vector2(-105+190*j,-10+i*64),value,HORIZONTAL_ALIGNMENT_CENTER,190,32,red if j==1 and sheet.verified else ink)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
