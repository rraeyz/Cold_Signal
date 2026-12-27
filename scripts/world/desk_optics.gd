extends RefCounted
## Physical coordinates of the luminous surface in the locked desk_lamp_arm_01.
## Local long axis measured from the lamp's bulb, pointing out through the shade.
const AXIS := Vector3(-.25139,-.87119,-.42170)
const FILAMENT := Vector3(-.0016,.69132,-.17456)


static func mount(slot: AssetSlot) -> SpotLight3D:
	var beam := SpotLight3D.new()
	beam.name = "DeskLamp_Study"
	var socket := slot.get_node("Socket") as Node3D
	socket.add_child(beam)
	var source := Vector3(-.001,.454,-.102)
	var direction := AXIS.normalized()
	if slot.loaded_real_asset:
		var body := slot.find_child("desk_lamp_arm_01",true,false) as MeshInstance3D
		if body != null and body.mesh.get_surface_count() > 1:
			var local := socket.global_transform.affine_inverse() * body.global_transform
			source = local * FILAMENT
			direction = (local.basis * AXIS).normalized()
			var bulb := body.get_active_material(1).duplicate() as StandardMaterial3D
			bulb.emission_enabled = true
			bulb.emission = Color("ffd395")
			bulb.emission_energy_multiplier = 0.
			body.set_surface_override_material(1,bulb)
			beam.set_meta("diffuser",bulb)
	# Keep the shadow camera just outside the bulb and metal rim.
	beam.position = source + direction*.048
	beam.basis = Basis.looking_at(direction,Vector3.UP)
	beam.light_color = Color("ffc182")
	beam.spot_range = 1.42
	beam.spot_angle = 51.
	beam.spot_angle_attenuation = 1.8
	beam.spot_attenuation = 1.6
	beam.light_specular = .43
	beam.shadow_bias = .025
	beam.shadow_normal_bias = .45
	beam.set_meta("base_energy",.55)
	beam.set_meta("shadow_candidate",true)
	return beam
