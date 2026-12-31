extends "res://scripts/world/field_fittings.gd"
## Positions refer to the finished wall face, not the wall centre.
const TRUSS := preload("res://assets/original/service_truss.glb")
const SIGN := preload("res://assets/original/hanging_sign.glb")
const DRUGS := preload("res://assets/original/dispensary.glb")
const PATCH := preload("res://assets/original/patch_leads.glb")
const OPAL := preload("res://assets/original/opal_light.glb")


func _fit(scene: PackedScene, pos: Vector3, yaw: float, width := 1.) -> Node3D:
	var frame := _mount(pos,yaw)
	var model := scene.instantiate() as Node3D
	frame.add_child(model)
	model.scale.x = width
	return frame


func _pool(pos: Vector3, target: Vector3, tint: String, reach := 5.) -> void:
	var beam := SpotLight3D.new()
	add_child(beam)
	beam.look_at_from_position(pos,target)
	beam.light_color = Color(tint)
	beam.light_energy = 2.6
	beam.spot_range = reach
	beam.spot_angle = 59.
	beam.spot_attenuation = 1.6


func _sconce(x: float, z: float, yaw: float, h := 1.91) -> void:
	var frame := _fit(OPAL,Vector3(x,h,z),yaw)
	_lamp(frame.transform*Vector3(0,.05,.36),"ffbc73",3.62)


func _cabinet(x: float, z: float, yaw: float, width := 1.) -> void:
	var frame := _fit(DRUGS,Vector3(x,1.21,z),yaw,width)
	_pool(frame.transform*Vector3(0,1.32,1.03),frame.transform*Vector3(0,.19,.07),"bdf7dd",2.86)


func _span(x: float, z: float, yaw: float, length_m: float, h: float, code := "") -> void:
	var frame := _fit(TRUSS,Vector3(x,h,z),yaw,length_m/4.)
	if code.is_empty():
		return
	var board := _fit(SIGN,Vector3(x,h-.59,z),yaw)
	for side in [-1,1]:
		var label := _label(board,code,.198)
		label.position.z = .076*side
		label.rotation.y = 0. if side==1 else PI
		label.no_depth_test = false
		label.shaded = false
	_pool(frame.transform*Vector3(.04,-.37,.28),Vector3(x,.25,z),"ffe1ae",5.6)


func build(site: String) -> void:
	match site:
		"complex":
			_central()
			_residence()
			_hospital()
			_generation()
		"training":
			_sconce(-3.39,.21,90)
			_cabinet(-3.387,-4.04,90,.79)
			_pool(Vector3(2.34,2.62,-4.94),Vector3(.97,.44,-5.97),"fc4122")
			_span(1.,4.67,0,4.28,2.9,"03   /   UV")
		"ward":
			_sconce(1.03,-2.134,0,2.08)
			_cabinet(5.083,-2.132,0,.74)
			_sconce(1.44,-6.132,0)
			_pool(Vector3(4.19,2.72,-3.7),Vector3(3,.76,-5.63),"ffca8c")
			_cabinet(-2.83,-2.135,0,.82)
			_span(4.65,4.49,0,4.88,2.9,"B4   /   04")
		"relay":
			_fit(PATCH,Vector3(-4.28,1.08,.38),90,.88)
			_span(.04,.99,0,3.04,3.2,"09   /   A")
			_fit(PATCH,Vector3(5.19,.82,-1.781),0,.79)
			_span(-.2,-4.17,0,3.98,3.2)
			_pool(Vector3(-.6,2.69,-3.55),Vector3(.15,.6,-5.52),"accbe6")
			_span(3.95,-4.37,0,3.87,3.2)
			_pool(Vector3(4.74,2.67,-3.1),Vector3(3.78,.43,-5.64),"ffac63")
			_span(0,-9.51,0,4.19,2.9,"B–17")
			_fit(PATCH,Vector3(-2.084,1.15,-9.63),90)


func _central() -> void:
	_fit(PATCH,Vector3(-14.88,1.15,9.06),90)
	_span(-11,7.12,0,7.79,3.)
	_pool(Vector3(-10.16,2.57,7.29),Vector3(-11,.36,11.12),"ffdb9d",6.)
	_span(-2.81,9.,90,7.79,3.,"KS   /   78")
	_fit(PATCH,Vector3(-5.11,1.04,5.116),0)
	for x in [2.64,11.32]:
		_span(x,9.,90,7.79,3.)
		_pool(Vector3(x,2.47,9.),Vector3(x-.19,.19,9.56),"9ddbea",6.2)
	_span(6.8,9.08,90,7.78,3.,"04    /    09")
	_pool(Vector3(6.1,2.58,9.16),Vector3(6.52,.84,7.31),"ffbe6c")
	_pool(Vector3(10.01,2.58,10.1),Vector3(7.33,.69,12.32),"ffcd8b")
	_pool(Vector3(4.12,2.58,9.81),Vector3(2.61,.89,12.41),"ffcd8b")
	_sconce(14.88,11.68,-90)
	_span(9.65,15.43,0,6.08,2.9,"KS   /   78")


func _residence() -> void:
	for x in [-13.88,-10.12]:
		_sconce(x,.117,0)
	_sconce(-6.37,.118,0)
	_sconce(-1.118,3.21,-90)
	_sconce(-14.88,-1.58,90)
	_sconce(-8.88,-1.78,90)
	_sconce(-2.04,-6.88,0)
	_pool(Vector3(-5.18,2.48,2.31),Vector3(-4.87,.5,2.92),"ffcb89",5.84)
	_pool(Vector3(-5.51,2.37,-2.76),Vector3(-4.93,.66,-4.88),"ffcd97",5.3)
	_pool(Vector3(-2.76,2.53,-2.36),Vector3(-2.83,.75,-.6),"ffb577")
	_cabinet(-7.08,-12.88,0,.67)
	_pool(Vector3(-12.15,2.69,-9.35),Vector3(-14.18,.42,-10.85),"a7dbe5",6.)
	_pool(Vector3(-4.48,2.69,-10.74),Vector3(-3.38,.79,-7.42),"ffca84",6.)
	_pool(Vector3(-8,2.63,-9.05),Vector3(-8.1,.27,-11.61),"b4e1dd")


func _hospital() -> void:
	_cabinet(8.88,3.14,-90)
	_sconce(.19,-5.88,0)
	_pool(Vector3(1.92,2.38,-1.13),Vector3(2.28,.67,-3.46),"ffd097")
	_cabinet(5.3,-5.88,0,.89)
	_cabinet(-.883,-9.37,90)
	_pool(Vector3(4.21,2.67,-8.19),Vector3(4.08,.23,-10.23),"b9deee")


func _generation() -> void:
	for z in [1.24,-2.99,-6.09,-10.53]:
		_span(12,z,0,5.78,3.)
		_pool(Vector3(11.51,2.46,z+.24),Vector3(12.7,.3,z-.43),"ffbe72" if z>-5 else "8ec8f6")
	_fit(PATCH,Vector3(9.12,1.07,2.89),90)
	_fit(PATCH,Vector3(13.72,1.14,-4.88),0)
	_fit(PATCH,Vector3(13.71,1.12,-9.12),180)
