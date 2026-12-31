extends Node3D
const MONO := preload("res://assets/fonts/LiberationMono-Bold.ttf")
const ART := preload("res://scripts/ui/dossier_art.gd")


func _prop(id: String, pos: Vector3, dimensions: Vector3, yaw: float, collision := true) -> void:
	var slot := AssetSlot.new()
	slot.asset_id = id
	slot.position = pos
	slot.rotation_degrees.y = yaw
	slot.expected_size_m = dimensions
	slot.fit_scale_to_expected = true
	slot.fit_footprint = true
	slot.generate_collision = collision
	add_child(slot)


func _lamp(pos: Vector3, tint: String, radius: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.omni_range = radius
	lamp.light_color = Color(tint)
	lamp.light_energy = .82
	lamp.omni_attenuation = 1.24
	add_child(lamp)


func _mount(pos: Vector3, yaw: float) -> Node3D:
	var frame := Node3D.new()
	frame.position = pos
	frame.rotation_degrees.y = yaw
	add_child(frame)
	return frame


func _panel(parent: Node3D, size: Vector2, tint: Color, depth: float) -> MeshInstance3D:
	var face := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = size
	face.mesh = plane
	face.position.z = depth
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = .68
	face.material_override = mat
	parent.add_child(face)
	return face


func _label(parent: Node3D, text: String, height: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = MONO
	label.font_size = 48
	label.pixel_size = height / 48.
	label.modulate = Color("f6d593")
	label.outline_size = 2
	label.position.z = .009
	parent.add_child(label)
	return label
