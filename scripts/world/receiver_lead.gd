class_name ReceiverLead
extends MeshInstance3D

## Flexible front loop followed by a fixed tail behind the desk guide.
## The loop uses a length constraint, a smooth sideways bow and a table stop.
const GUIDE := Vector3(-.110,.01,-.027)
const RADIO := Vector3(-.095,.015,-.145)
const LENGTH := .213
const SEGMENTS := 24
const TAIL := 10
const SIDES := 8
const COUNT := SEGMENTS+TAIL+1
const RADIUS := .0035
var points := PackedVector3Array()
var rig := Skeleton3D.new()
var _base := PackedVector3Array()
var _bow := PackedFloat32Array()


func _ready() -> void:
	points.resize(COUNT)
	_base.resize(SEGMENTS+1)
	_bow.resize(SEGMENTS+1)
	for i in SEGMENTS+1:
		var u := float(i)/SEGMENTS
		_bow[i] = 16.*u*u*(1.-u)*(1.-u)
	for i in TAIL+1:
		points[SEGMENTS+i] = GUIDE.bezier_interpolate(GUIDE+Vector3(0,0,-.055),RADIO+Vector3(-.027,0,.025),RADIO,float(i)/TAIL)
	rig.name = "CableSpine"
	add_child(rig)
	skeleton = get_path_to(rig)
	var bind := Skin.new()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in COUNT:
		rig.add_bone("R"+str(i))
		var rest := Transform3D(Basis.IDENTITY,Vector3(0,0,i*.01))
		rig.set_bone_rest(i,rest)
		bind.add_bind(i,rest.inverse())
		for j in SIDES:
			var radial := Vector3.RIGHT.rotated(Vector3.BACK,TAU*j/SIDES)
			surface.set_normal(radial)
			surface.set_bones(PackedInt32Array([i,0,0,0]))
			surface.set_weights(PackedFloat32Array([1.,0.,0.,0.]))
			surface.add_vertex(rest.origin+radial*RADIUS)
			if i>0:
				var a := (i-1)*SIDES+j
				var b := (i-1)*SIDES+(j+1)%SIDES
				for idx in [a,a+SIDES,b,b,a+SIDES,b+SIDES]:
					surface.add_index(idx)
	mesh = surface.commit()
	skin = bind
	custom_aabb = AABB(Vector3(-.32,-.01,-.2),Vector3(.4,.25,.36))


func _length_at(bow: float) -> float:
	var result := 0.
	var prev := _base[0]
	for i in range(1,SEGMENTS+1):
		var pos := _base[i]+Vector3.LEFT*(_bow[i]*bow)
		result += prev.distance_to(pos)
		prev = pos
	return result


func place(tip: Vector3, direction: Vector3) -> void:
	for i in SEGMENTS+1:
		var u := float(i)/SEGMENTS
		var pos := tip.bezier_interpolate(tip+direction*.045,GUIDE+Vector3.BACK*.068,GUIDE,u)
		pos.y = maxf(RADIUS+.001,pos.y-.026*_bow[i])
		_base[i] = pos
	var lo := 0.
	var hi := .145
	for step in 12:
		var mid := (lo+hi)*.5
		if _length_at(mid)>LENGTH:
			hi = mid
		else:
			lo = mid
	for i in SEGMENTS:
		points[i] = _base[i]+Vector3.LEFT*(_bow[i]*lo)
	var axis := Vector3.RIGHT
	for i in COUNT:
		var tangent := (points[mini(COUNT-1,i+1)]-points[maxi(0,i-1)]).normalized()
		axis = axis.slide(tangent).normalized()
		var frame := Basis(axis,tangent.cross(axis),tangent)
		rig.set_bone_pose_position(i,points[i])
		rig.set_bone_pose_rotation(i,frame.get_rotation_quaternion())
