extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)


func _run() -> void:
	var block := ReceiverSupply.new()
	root.add_child(block)
	var cable := block.lead
	var original := cable.mesh
	var deviation := 0.
	var overlaps := 0
	for frame in 201:
		block._pose(1.-absf(100.-frame)/100.)
		var tip := block.plug.transform*Vector3(0,.036,0)
		check(cable.points[0].is_equal_approx(tip) and cable.points[-1]==ReceiverLead.RADIO,"Detached endpoint")
		var length := 0.
		for i in range(1,ReceiverLead.SEGMENTS+1):
			var p := cable.points[i]
			length += p.distance_to(cable.points[i-1])
			check(p.y>=ReceiverLead.RADIUS,"Cable through desk")
			if absf(p.x)<.081 and absf(p.z)<.046 and p.y<.036:
				overlaps += 1
		deviation = maxf(deviation,absf(length-ReceiverLead.LENGTH))
		check(is_same(original,cable.mesh) and original.get_surface_count()==1,"New mesh")
	print("Maximum cable error (mm) ",deviation*1000.," socket overlaps ",overlaps)
	check(deviation<.0002 and overlaps==0,"Cable constraint")
	block.free()
	print("Lead failures: ",failures)
	quit(int(failures>0))
