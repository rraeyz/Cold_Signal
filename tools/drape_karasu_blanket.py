"""Offline cloth pass. Run blender -b -P tools/drape_karasu_blanket.py
after installing the locked CC0 GothicBed_01 from Poly Haven.
Only the original sheet is exported, without the collision model.
"""

import math
from pathlib import Path
import bpy

ROOT = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 30
scene.gravity.z = -9.81
bpy.ops.import_scene.gltf(
    filepath=str(next((ROOT / "assets/models/GothicBed_01").glob("*.gltf")))
)
bed = next(obj for obj in scene.objects if obj.type == "MESH")
bed.dimensions = (1.75, 2.15, 1.5)
bpy.context.view_layer.objects.active = bed
bpy.context.view_layer.update()
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bed.modifiers.new("Bed shell", "COLLISION")
bed.collision.thickness_outer = 0.009
bed.collision.cloth_friction = 12
bpy.ops.mesh.primitive_plane_add(size=5, location=(0, 0, 0))
floor = bpy.context.object
floor.modifiers.new("Floor", "COLLISION")
floor.collision.thickness_outer = 0.01
cols, rows = 69, 39
verts = []
faces = []
for j in range(rows + 1):
    v = j / rows
    for i in range(cols + 1):
        u = i / cols
        x = -0.828 + 1.959 * u
        y = -0.765 + 1.167 * v - 0.065 * math.sin(8 * u) - 0.059 * u
        z = (
            0.673
            + 0.037 * math.cos(34 * u + 4 * v)
            + 0.017 * math.sin(22 * v - 17 * u)
            + 0.014 * math.sin(32 * v + 31 * u)
        )
        verts.append((x, y, z))
        k = len(verts) - 1
        if i * j:
            faces.append((k - cols - 2, k - cols - 1, k, k - 1))
mesh = bpy.data.meshes.new("Wool")
mesh.from_pydata(verts, [], faces)
mesh.uv_layers.new()
for f in mesh.polygons:
    f.use_smooth = True
    for loop in f.loop_indices:
        j, i = divmod(mesh.loops[loop].vertex_index, cols + 1)
        mesh.uv_layers.active.data[loop].uv = (i / cols, j / rows)
blanket = bpy.data.objects.new("Thrown blanket", mesh)
scene.collection.objects.link(blanket)
bpy.ops.object.select_all(action="DESELECT")
blanket.select_set(True)
bpy.context.view_layer.objects.active = blanket
cloth = blanket.modifiers.new("Gravity drape", "CLOTH")
cloth.settings.quality = 6
cloth.settings.mass = 0.23
cloth.settings.bending_stiffness = 0.38
cloth.settings.air_damping = 2.3
cloth.collision_settings.collision_quality = 4
cloth.collision_settings.distance_min = 0.007
cloth.collision_settings.use_self_collision = True
cloth.collision_settings.self_distance_min = 0.009
cloth.point_cache.frame_end = 40
for frame in range(1, 41):
    scene.frame_set(frame)
    if frame % 10 == 0:
        print("Drape", frame, blanket.dimensions[:], flush=True)
bpy.ops.object.modifier_apply(modifier=cloth.name)
assert min(v.co.z for v in mesh.vertices) > -0.005, "Missed the mattress"
assert max(v.co.z for v in mesh.vertices) < 0.75, "Unstable drape"
solid = blanket.modifiers.new("Woven edge", "SOLIDIFY")
solid.thickness = 0.005
solid.use_rim = True
bpy.ops.export_scene.gltf(
    filepath=str(ROOT / "assets/original/karasu_blanket.glb"),
    use_selection=True,
    export_apply=True,
    export_yup=True,
)
