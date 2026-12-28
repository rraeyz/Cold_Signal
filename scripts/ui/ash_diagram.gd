extends Control
## Enlarged plan view, reusing the particles on the actual threshold.
const Trace := preload("res://scripts/world/salt_trace.gd")
var points := Trace.ash_grains()


func _draw() -> void:
	var center := size*.5
	var scale_m := minf(size.x/.58,size.y/1.05)
	draw_rect(Rect2(Vector2.ZERO,size),Color("252b31"))
	for i in points.size():
		var p := points[i]
		draw_circle(center+Vector2(p.y,-p.x)*scale_m,1.1 if i%3 else 1.4,Color("f6e9d4") if i%3==0 else Color("887c72"))
