extends Node
## Right-hand flight glove, in metres. Each phalanx rotates around its own
## proximal joint. Separate depth prevents the wrist intersecting walls.
const LENGTHS := [[.041,.025,.019],[.044,.028,.020],[.041,.026,.019],[.034,.021,.016]]
var panel: SubViewportContainer
var wrist: Node3D
var joints: Array[Node3D] = []
var thumb: Node3D
var tip: Node3D
var key: DirectionalLight3D
var strength := 0.
var time := 0.
var gesture := ""
var pulling := false
var _leather := StandardMaterial3D.new()
var _grain := StandardMaterial3D.new()
var _canvas := StandardMaterial3D.new()
var _band := StandardMaterial3D.new()


func _material(mat: StandardMaterial3D, shade: String, rough: float) -> void:
	mat.albedo_color = Color(shade)
	mat.roughness = rough
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true


# Elliptical cross-sections, from the cuff toward the fingers along -Z.
func _shell(parent: Node3D, material: Material, sections: Array, segments := 16) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	for j in sections.size():
		var row: Array = sections[j]
		for i in segments:
			var a := TAU*i/segments
			var shade := .94+.045*sin(7.*a+float(j)*.43)
			surface.set_color(Color(shade,shade,shade))
			surface.add_vertex(Vector3(row[1]*cos(a),row[2]*sin(a),-float(row[0])))
			if j>0:
				var k := j*segments+i
				var l := j*segments+(i+1)%segments
				for vertex in [k-segments,l-segments,k,k,l-segments,l]:
					surface.add_index(vertex)
	surface.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)


func _segment(joint: Node3D, length: float, width: float, last: bool) -> void:
	var r := width
	_shell(joint,_leather,[
		[-r*.76,r*.16,r*.16],[-r*.47,r*.84,r*.8],[.001,r,r],
		[length*.28,r*.97,r*.95],[length*.36,r*.88,r*.88],
		[length*.46,r*.94,r*.91],[length*.78,r*.9,r*.92],
		[length,r*.74,r*.72],[length+r*.33,r*.4,r*.4],[length+r*.42,.0001,.0001]])
	if not last:
		_shell(joint,_grain,[[.001,r*1.01,r*1.01],[.003,r*1.02,r*1.02],[.004,r*.97,r*.96]])


func _mount() -> void:
	key = DirectionalLight3D.new()
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	panel = SubViewportContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(panel)
	panel.anchor_left = .29
	panel.anchor_top = .34
	panel.anchor_right = 1.
	panel.anchor_bottom = 1.
	panel.stretch = true
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	panel.add_child(vp)
	var lens := Camera3D.new()
	lens.fov = 52.
	lens.near = .012
	lens.far = 1.
	vp.add_child(lens)
	vp.add_child(key)
	key.rotation_degrees = Vector3(-42,-36,0)
	key.light_color = Color("ffe2b8")
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(24,138,-10)
	rim.light_color = Color("9ccae1")
	rim.light_energy = .78
	vp.add_child(rim)
	build_glove(vp)


func build_glove(socket: Node) -> void:
	wrist = Node3D.new()
	thumb = Node3D.new()
	tip = Node3D.new()
	socket.add_child(wrist)
	_material(_leather,"57483c",.54)
	_material(_grain,"251f1a",.77)
	_material(_canvas,"39413c",.94)
	_material(_band,"987651",.62)
	_shell(wrist,_canvas,[[-.29,.067,.065],[-.135,.059,.05],[-.099,.052,.047],[-.09,.055,.05],[-.071,.048,.043],[-.06,.054,.049],[-.041,.046,.04],[-.034,.038,.032]])
	_shell(wrist,_leather,[[-.052,.041,.039],[-.04,.046,.043],[-.02,.042,.034],[0.,.036,.027],[.024,.039,.024],[.055,.046,.021],[.081,.045,.018],[.093,.038,.013],[.098,.001,.001]])
	_shell(wrist,_grain,[[-.021,.043,.036],[-.018,.044,.036],[-.004,.04,.032],[.002,.038,.029]])
	_shell(wrist,_band,[[-.016,.044,.036],[-.014,.044,.036]])
	for i in 4:
		var parent := wrist
		for j in 3:
			var joint := Node3D.new()
			parent.add_child(joint)
			joints.append(joint)
			if j==0:
				joint.position = Vector3(-.032+i*.021,.002,-[.083,.087,.084,.077][i])
				joint.rotation.y = (.95-i)*.08
			else:
				joint.position.z = -LENGTHS[i][j-1]
			_segment(joint,LENGTHS[i][j],.0117-.0007*j-.00045*i,j==2)
			parent = joint
	wrist.add_child(thumb)
	thumb.position = Vector3(-.027,-.008,-.029)
	thumb.rotation.y = .85
	_segment(thumb,.044,.016,false)
	thumb.add_child(tip)
	tip.position.z = -.044
	_segment(tip,.03,.013,true)


func touch(kind: String, is_pull: bool) -> void:
	gesture = kind
	pulling = is_pull
	time = .56


func advance(delta: float, actor: FPSController) -> void:
	if actor.ui_locked or actor.active_tool!=FPSController.TOOL_INSPECT:
		strength = 0.
		time = 0.
		if panel:
			panel.hide()
		return
	var hold := actor.examination
	time = maxf(0.,time-delta)
	if time<=0. and hold<=0. and strength<.005:
		if panel:
			panel.hide()
		return
	if not panel:
		_mount()
	panel.show()
	if hold>0.:
		gesture = "search"
		pulling = false
	var press := clampf((.56-time)/.56,0.,1.)
	var reach := smoothstep(.0,.58,hold) if hold>0. else sin(PI*press)
	strength = lerpf(strength,reach,1.-exp(-delta*24.))
	var grasp := smoothstep(.34,.9,hold) if hold>0. else sin(PI*smoothstep(.21,.97,press))
	pose(strength,grasp,actor.flashlight_on)


func pose(reach: float, grasp: float, lit: bool) -> void:
	if key:
		key.light_energy = 1.45 if lit else .42
	var pull := .055*grasp if pulling else 0.
	wrist.position = Vector3(.11-.118*reach,-.235+.196*reach,-.215-.074*reach+pull)
	wrist.rotation = Vector3(.44+reach*.24,.46+.07*reach,.24+.16*grasp)
	for i in 4:
		var curl := .1+i*.05+grasp*(.68+i*.052)
		if i==0 and gesture in ["breaker","light_switch","faucet"]:
			curl = .06
		joints[i*3].rotation.x = -curl*.66
		joints[i*3+1].rotation.x = -curl
		joints[i*3+2].rotation.x = -curl*.58
	thumb.rotation.y = .86-.47*grasp
	thumb.rotation.x = -.3-.36*grasp
	tip.rotation.y = -.48-.42*grasp


func hold(slr: bool, pressure: float) -> void:
	pose(1.,1.15,true)
	wrist.position = Vector3(.111,-.092,.060) if slr else Vector3(.071,-.105,.076)
	wrist.rotation = Vector3(.62,.12,-1.52)
	if slr:
		joints[0].rotation.x = -.31-.23*pressure
		joints[1].rotation.x = -.72-.4*pressure
		thumb.rotation.y = .48
