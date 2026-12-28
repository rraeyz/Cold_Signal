class_name CarbonSheet
extends RefCounted
## All measurements are in the original sheet's 600-unit registration space.
const PINS := [Vector2(-256,-154),Vector2(-222,-154),Vector2(246,146)]
const ROW_HEIGHT := 64.
var turn := 2
var row := 1
var verified := false


func pose() -> Transform2D:
	return Transform2D(turn*PI*.5,Vector2(0,row*ROW_HEIGHT))


func aligned() -> bool:
	var transform := pose()
	var seated := 0
	for pin in PINS:
		if pin.distance_to(transform*pin) <= 6.:
			seated += 1
	return seated >= 2


func change(command: String) -> bool:
	if verified:
		return false
	match command:
		"rotate": turn = (turn+1)%4
		"up","down":
			var step := -1 if command=="up" else 1
			if absi(row+step)>1:
				return false
			row += step
		"hydrotherapy":
			if not aligned():
				return false
			verified = true
		_: return false
	return true


func snapshot() -> Dictionary:
	return {"turn":turn,"row":row,"verified":verified}


func restore(raw: Variant, unlocked: bool) -> bool:
	if not raw is Dictionary:
		return false
	var rotation: Variant = raw.get("turn",2)
	var shift: Variant = raw.get("row",1)
	var done: Variant = raw.get("verified",false)
	# JSON stores numbers as floats. Validate without truncating fractional input.
	if not (rotation is int or rotation is float) or not (shift is int or shift is float) or not done is bool:
		return false
	if rotation<0 or rotation>3 or shift< -1 or shift>1 or int(rotation)!=rotation or int(shift)!=shift:
		return false
	if not unlocked and (done or rotation!=2 or shift!=1):
		return false
	if done and (rotation!=0 or shift!=0):
		return false
	turn = int(rotation)
	row = int(shift)
	verified = done
	return true
