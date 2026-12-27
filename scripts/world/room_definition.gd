@tool
class_name RoomDefinition
extends Resource
## Local XZ footprint shared by room detection, blueprint, hints and shadow priority.

@export var room_id: String
@export var label_key: String
@export var footprint: Rect2
@export var height := 2.8
@export_enum("wood", "carpet", "tile", "concrete", "metal") var surface := "wood"
@export var texture_id: String
@export var uv_scale := Vector2.ONE
@export var floor_color := Color.WHITE
@export var tint := Color.WHITE
@export var roughness := 0.85
@export var doors: Dictionary[String, String] = {}


func contains(point: Vector3, margin := 0.0) -> bool:
	return point.y >= -0.2 and point.y <= height and footprint.grow(margin).has_point(Vector2(point.x, point.z))
