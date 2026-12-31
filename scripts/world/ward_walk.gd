extends Node3D
## An alternative to comparing the two recovered documents in the notebook.
## Only a continuous investigation needs the transient footprints. The verified
## interval itself is the same durable fact whichever route the player chose.
const STOPS := [Vector3(4.36,.021,.82),Vector3(2.58,.021,.08),Vector3(.31,.021,.71)]
const TIMES := ["03.14","···","04.10"]
var step := 0
var dwell := 0.
var marks: Array[Node3D] = []
var clock := Label3D.new()
var sound := AudioStreamPlayer3D.new()
var session: Node
var actor: FPSController


func _ready() -> void:
	session = get_node("/root/GameSession")
	for i in STOPS.size():
		var pair := Node3D.new()
		add_child(pair)
		pair.position = STOPS[i]
		for side in [-1,1]:
			var print_face := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(.19,.39)
			print_face.mesh = quad
			print_face.rotation = Vector3(-PI*.5,PI*.5+side*.07,0)
			print_face.position = Vector3(side*.08,0,side*.115)
			var ink := StandardMaterial3D.new()
			ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ink.albedo_texture = UVRevealSurface._build_pattern_mask("left_sole" if side<0 else "right_sole")
			ink.albedo_color = Color("a6eee3")
			print_face.material_override = ink
			print_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pair.add_child(print_face)
		marks.append(pair)
	clock.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	clock.font = preload("res://assets/fonts/LiberationMono-Bold.ttf")
	clock.font_size = 42
	clock.pixel_size = .0027
	clock.modulate = Color("caeee5")
	add_child(clock)
	add_child(sound)
	sound.volume_db = -6.
	hide()


func _physics_process(delta: float) -> void:
	if not actor or actor.ui_locked:
		return
	advance(actor.global_position,actor.velocity.length(),delta)


func advance(pos: Vector3, speed: float, delta: float) -> void:
	var state: CaseState = session.case_state
	if not state or not state.can_time_seal() or state.report_submitted:
		hide()
		step = 0
		dwell = 0.
		return
	show()
	for i in marks.size():
		marks[i].visible = i==step
	var here: Vector3 = STOPS[step]
	clock.position = here + Vector3.UP*.39
	var offset := to_local(pos)-here
	if offset.length()<.79 and speed<.22:
		dwell += delta
	else:
		dwell = 0.
	clock.text = TIMES[step]+"   "+("■".repeat(mini(5,int(dwell*5))))+"·".repeat(maxi(0,5-int(dwell*5)))
	if dwell<1.:
		return
	dwell = 0.
	sound.position = here
	var path: String = "res://assets/audio/sfx/"+["footstep_tile_1","wood_knock","door_slam"][step]+".ogg"
	if ResourceLoader.exists(path):
		sound.stream = load(path)
		sound.play()
	var lang := get_node("/root/I18n")
	if step<2:
		session.toast_requested.emit(lang.t("walk."+str(step)),false)
		step += 1
	elif session.dispatch({"type":"verify_ward_gap","minutes":56}).ok:
		hide()
		step = 0
		session.toast_requested.emit(lang.t("ward.gap"),false)
