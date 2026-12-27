@tool
extends Node3D
## The floor is visible while dressing a standalone room. Hide its ceiling in the editor.

@export var definition: RoomDefinition

func _ready() -> void:
	if definition == null:
		push_error("No room definition: " + str(get_path()))
		return
	var mat := PBRMaterialLoader.get_pbr_material(definition.texture_id, definition.uv_scale,
		definition.floor_color, definition.roughness, true, definition.tint, 0.6, true)
	_make_slab("Floor_", -0.05, mat)
	if not Engine.is_editor_hint():
		var ceiling := PBRMaterialLoader.get_pbr_material("dirty_concrete", Vector2(2.5, 2.5), Color(0.26, 0.26, 0.27))
		_make_slab("Ceiling_", definition.height + 0.05, ceiling)


func _make_slab(prefix: String, y: float, mat: Material) -> void:
	var center := definition.footprint.get_center()
	var size := definition.footprint.size
	var body := StaticBody3D.new()
	body.name = prefix + definition.room_id
	body.position = Vector3(center.x, y, center.y)
	body.collision_mask = 0
	body.set_meta("surface_type", definition.surface)
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, 0.1, size.y)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	var mesh := BoxMesh.new()
	mesh.size = shape.size
	var surface := MeshInstance3D.new()
	surface.mesh = mesh
	surface.material_override = mat
	body.add_child(surface)
	add_child(body)
