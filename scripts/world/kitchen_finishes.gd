@tool
extends Node3D

# Project the same physical scale across bevels and door panels. The GLB
# retains its own finishes when the optional texture pack is absent.
const SURFACES := {
	"Walnut":["wood_floor_worn","ac8055",.7,.44],
	"TeaGreen":["blue_plaster_weathered","92bd94",.69,.22],
	"Soapstone":["dirty_concrete","66675e",.74,.32],
}


func _ready() -> void:
	for node in get_node("Cabinetry").find_children("*","MeshInstance3D",true,false):
		var part := node as MeshInstance3D
		for i in part.mesh.get_surface_count():
			var original := part.mesh.surface_get_material(i)
			if original != null and original.resource_name == "Diffuser":
				var tube := original.duplicate() as StandardMaterial3D
				tube.emission_enabled = true
				tube.emission = Color("ffdcad")
				tube.emission_energy_multiplier = 0
				part.set_surface_override_material(i,tube)
				$Strip.set_meta("diffuser",tube)
				continue
			if original == null or not SURFACES.has(original.resource_name):
				continue
			var recipe: Array = SURFACES[original.resource_name]
			var mat := PBRMaterialLoader.get_pbr_material(recipe[0],Vector2.ONE*recipe[2],Color.WHITE,.6,true,Color(recipe[1]),recipe[3])
			if mat.albedo_texture:
				part.set_surface_override_material(i,mat)
