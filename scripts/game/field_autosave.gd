extends Node
## One writer per playable scene. A loaded slot or a chapter transfer replaces
## the state object, so a delayed write can never target the incoming case.

var session: Node
var actor: FPSController
var state: CaseState
var last_position: Vector3
var due := -1.0
var travel_time := 0.0
var failed := false
var status := Label.new()
var fade: Tween


func attach(game: Case4BMain) -> void:
	session = game.get_node("/root/GameSession")
	state = session.case_state
	actor = game.player
	last_position = actor.global_position
	process_mode = Node.PROCESS_MODE_ALWAYS
	game.add_child(self)
	# Children exit in reverse order. Flush while the actor is still in the tree.
	game.move_child(self,0)
	session.state_changed.connect(_changed)
	actor.tree_exiting.connect(flush)
	status.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	status.offset_right = -26.
	status.offset_bottom = -24.
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_theme_font_override("font",preload("res://assets/fonts/LiberationMono-Regular.ttf"))
	status.add_theme_font_size_override("font_size",14)
	status.add_theme_constant_override("outline_size",5)
	status.hide()
	game.hud.add_child(status)


func _eligible() -> bool:
	return is_instance_valid(session) and session.case_state == state and not session.free_roam \
		and not session.squad_save and not session.get_node("/root/CoopNet").is_active and not state.report_submitted


func _changed(action: String, result: Dictionary) -> void:
	if action in ["step_tension","set_player_pose","new_case","load_case","submit_report"]:
		return
	if action == "discover_clue" and not (result.get("newly_discovered",false) or result.get("badge_added",false)):
		return
	if _eligible() and result.get("fresh",true) and due < 0.:
		due = .7


func _process(delta: float) -> void:
	if not _eligible():
		return
	if not actor.ui_locked:
		travel_time += delta
	if due >= 0.:
		due -= delta
		if due <= 0.:
			due = 0.
			flush()
	elif travel_time >= 25. and actor.global_position.distance_to(last_position) >= 1.:
		flush()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and is_inside_tree() and state != null:
		flush()


func flush() -> void:
	if not _eligible() or not is_instance_valid(actor) or not actor.is_inside_tree():
		return
	if due < 0. and actor.global_position.distance_to(last_position) < .2:
		return
	var ok: bool = session.save_current_case()
	due = -1. if ok else 10.
	travel_time = 0.
	if ok:
		last_position = actor.global_position
	if not is_inside_tree() or not is_instance_valid(status) or not status.is_inside_tree() or (not ok and failed):
		return
	failed = not ok
	if fade and fade.is_valid():
		fade.kill()
	status.text = get_node("/root/I18n").t("menu.saved_toast" if ok else "save.fail")
	status.modulate = Color("dbc79e") if ok else Color("ff9076")
	status.show()
	fade = create_tween()
	fade.tween_interval(1.5 if ok else 5.)
	fade.tween_property(status,"modulate:a",0.,.45)
	fade.tween_callback(status.hide)
