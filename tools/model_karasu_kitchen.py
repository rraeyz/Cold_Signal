"""Karasu single-wall kitchenette. Rebuild with blender -b -P tools/model_karasu_kitchen.py
Metres. Origin below counter centre. In Blender +Y is toward the wet wall.
"""

import math
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector, Matrix

bpy.ops.wm.read_factory_settings(use_empty=True)
mesh = bpy.data.meshes.new("Karasu_180")
obj = bpy.data.objects.new("Karasu_180", mesh)
bpy.context.collection.objects.link(obj)
bm = bmesh.new()


def finish(name, color, metal=0.0, rough=0.45):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    node = mat.node_tree.nodes["Principled BSDF"]
    node.inputs["Base Color"].default_value = (*color, 1)
    node.inputs["Metallic"].default_value = metal
    node.inputs["Roughness"].default_value = rough
    mesh.materials.append(mat)
    return len(mesh.materials) - 1


wood = finish("Walnut", (0.15, 0.075, 0.032))
lacquer = finish("TeaGreen", (0.12, 0.22, 0.17))
ivory = finish("Porcelain", (0.68, 0.58, 0.41), 0, 0.24)
glaze = finish("Sage", (0.29, 0.43, 0.36), 0, 0.26)
stone = finish("Soapstone", (0.064, 0.074, 0.071))
iron = finish("Iron", (0.016, 0.02, 0.022), 0.46)
steel = finish("Brushed", (0.42, 0.39, 0.32), 0.64, 0.32)
copper = finish("Copper", (0.44, 0.19, 0.066), 0.66)
coffee = finish("Tea", (0.059, 0.015, 0.004), 0.03, 0.14)


def assign(verts, mat):
    for v in verts:
        for f in v.link_faces:
            f.material_index = mat


def box(center, size, mat, bevel=0.003):
    verts = bmesh.ops.create_cube(bm, size=1)["verts"]
    for v in verts:
        v.co = Vector(center) + Vector([a * b for a, b in zip(v.co, size)])
    assign(verts, mat)
    if bevel:
        edges = list({e for v in verts for e in v.link_edges})
        # Stable order keeps the profile identical on rebuild.
        edges.sort(
            key=lambda e: (
                tuple(e.calc_center_median())
                if hasattr(e, "calc_center_median")
                else tuple(e.verts[0].co + e.verts[1].co)
            )
        )
        bmesh.ops.bevel(
            bm,
            geom=edges,
            offset=min(bevel, min(size) * 0.38),
            segments=2,
            affect="EDGES",
            material=mat,
        )


def pipe(a, b, r, mat, sides=16):
    axis = Vector(b) - Vector(a)
    pose = (
        Matrix.Translation((Vector(a) + Vector(b)) * 0.5)
        @ axis.to_track_quat("Z", "Y").to_matrix().to_4x4()
    )
    verts = bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=sides,
        radius1=r,
        radius2=r,
        depth=axis.length,
        matrix=pose,
    )["verts"]
    assign(verts, mat)


def disc(x, y, z, r, h, mat):
    pipe((x, y, z), (x, y, z + h), r, mat, 48)


def pull(x, z, y):
    for t in [-0.054, 0.054]:
        pipe((x + t, y, z), (x + t, y - 0.028, z), 0.006, copper)
    pipe((x - 0.062, y - 0.028, z), (x + 0.062, y - 0.028, z), 0.0065, copper)


# Painted frame-and-panel doors, rails and recessed plinth.
box((0, 0.02, 0.055), (1.73, 0.46, 0.11), iron)
box((0, 0.012, 0.39), (1.788, 0.52, 0.57), wood)
for i in range(4):
    x = -0.672 + i * 0.448
    box((x, -0.254, 0.486), (0.444, 0.026, 0.748), wood)
    box((x, -0.27, 0.486), (0.423, 0.014, 0.714), lacquer)
    for t in [-1, 1]:
        box((x + t * 0.192, -0.282, 0.486), (0.036, 0.017, 0.71), lacquer)
        box((x, -0.282, 0.486 + t * 0.333), (0.349, 0.017, 0.044), lacquer)
    pull(x, 0.746, -0.276)
# Four sections leave a genuine hole for the sink.
for a, b in [(-0.9, -0.756), (-0.294, 0.9)]:
    box(((a + b) * 0.5, 0, 0.88), (b - a, 0.6, 0.04), stone, 0.006)
for a, b in [(-0.3, -0.202), (0.152, 0.3)]:
    box((-0.525, (a + b) * 0.5, 0.88), (0.462, b - a, 0.04), stone, 0.002)
box((-0.525, -0.025, 0.72), (0.46, 0.356, 0.02), steel)
for sign in [-1, 1]:
    box((-0.525 + 0.225 * sign, -0.025, 0.807), (0.012, 0.35, 0.185), steel)
    box((-0.525, -0.025 + 0.171 * sign, 0.807), (0.46, 0.012, 0.185), steel)
    box((-0.525 + 0.226 * sign, -0.025, 0.902), (0.026, 0.375, 0.008), steel)
    box((-0.525, -0.025 + 0.173 * sign, 0.902), (0.445, 0.026, 0.008), steel)
disc(-0.525, 0.024, 0.73, 0.037, 0.003, iron)
for i in range(6):
    box((-0.24 + i * 0.041, -0.025, 0.903), (0.012, 0.344, 0.006), steel)
# Exposed feed and waste behind the cabinet, gooseneck faucet.
for x, r, m in [
    (-0.525, 0.026, iron),
    (-0.633, 0.009, copper),
    (-0.419, 0.009, copper),
]:
    pipe((x, 0.252, 0.005), (x, 0.252, 0.703), r, m)
    pipe((x, 0.252, 0.703), (x, 0.024 if m == iron else 0.19, 0.703), r, m)
    pipe(
        (x, 0.024 if m == iron else 0.19, 0.703),
        (x, 0.024 if m == iron else 0.19, 0.72 if m == iron else 0.91),
        r,
        m,
    )
for x in [-0.633, -0.419]:
    disc(x, 0.19, 0.9, 0.024, 0.022, steel)
    disc(x, 0.19, 0.922, 0.012, 0.035, steel)
    box((x, 0.19, 0.958), (0.063, 0.015, 0.012), ivory)
pipe((-0.633, 0.19, 0.915), (-0.419, 0.19, 0.915), 0.011, steel)
disc(-0.525, 0.19, 0.90, 0.016, 0.186, steel)
last = (-0.525, 0.19, 1.086)
for i in range(1, 21):
    a = math.pi * i / 20
    point = (-0.525, 0.09 + 0.1 * math.cos(a), 1.086 + 0.1 * math.sin(a))
    pipe(last, point, 0.012, steel)
    last = point
disc(-0.525, -0.01, 1.064, 0.016, 0.024, steel)
# Staggered glazed backsplash and boxed surface conduit to the dry side.
box((0, 0.281, 1.24), (1.8, 0.024, 0.68), stone)
for row in range(7):
    for i in range(10):
        left = max(-0.9, -0.9 + 0.2 * i - 0.1 * (row % 2))
        right = min(0.9, left + (0.1 if i == 0 and row % 2 else 0.2))
        if right > left + 0.01:
            box(
                ((left + right) / 2, 0.263, 0.949 + 0.096 * row),
                (right - left - 0.004, 0.015, 0.092),
                glaze if row == 4 else ivory,
                0.002,
            )
pipe((0.819, 0.239, 0.027), (0.819, 0.239, 2.46), 0.01, iron)
box((0.819, 0.215, 1.135), (0.088, 0.052, 0.14), ivory)
for z in [1.105, 1.166]:
    pipe((0.819, 0.19, z), (0.819, 0.184, z), 0.025, iron)
# Single hot plate, coiled heating element, control and cable.
box((0.514, -0.027, 0.933), (0.364, 0.393, 0.065), ivory, 0.012)
disc(0.514, -0.012, 0.965, 0.153, 0.008, iron)
for i in range(6):
    disc(
        0.514,
        -0.012,
        0.973 + i * 0.001,
        0.14 - i * 0.02,
        0.001,
        steel if i % 2 else iron,
    )
pipe((0.61, -0.224, 0.933), (0.61, -0.25, 0.933), 0.024, iron)
pipe((0.673, 0.117, 0.928), (0.818, 0.165, 0.93), 0.005, iron)
pipe((0.818, 0.165, 0.93), (0.819, 0.165, 1.105), 0.005, iron)
pipe((0.819, 0.165, 1.105), (0.819, 0.19, 1.105), 0.012, iron)
# Tea left in a single cup.
disc(0.1, -0.137, 0.9, 0.072, 0.01, ivory)
disc(0.1, -0.137, 0.91, 0.042, 0.07, ivory)
disc(0.1, -0.137, 0.98, 0.039, 0.001, coffee)
for z in [0.927, 0.972]:
    pipe((0.139, -0.137, z), (0.165, -0.137, z), 0.006, ivory)
pipe((0.165, -0.137, 0.927), (0.165, -0.137, 0.972), 0.006, ivory)
# Wall units flank an open shelf. Differing cup heights and gaps.
box((0, 0.111, 1.608), (1.796, 0.355, 0.055), wood)
box((0, 0.111, 2.296), (1.796, 0.355, 0.04), wood)
for x in [-0.88, -0.308, 0.308, 0.88]:
    box((x, 0.115, 1.954), (0.03, 0.348, 0.654), wood)
for x in [-0.594, 0.594]:
    box((x, -0.078, 1.953), (0.566, 0.033, 0.627), lacquer, 0.009)
    box((x, -0.1, 1.953), (0.493, 0.022, 0.545), lacquer, 0.007)
    pull(x, 1.739, -0.11)
box((0, 0.123, 1.935), (0.593, 0.303, 0.025), wood)
for i, x in enumerate([-0.196, -0.066, 0.113, 0.207]):
    disc(x, 0.052, 1.636, 0.04, 0.094 if i < 2 else 0.071, ivory)
for i in range(4):
    disc(0.058, 0.094, 1.948 + i * 0.015, 0.128, 0.014, ivory)
box((0, 0.048, 1.56), (0.92, 0.068, 0.041), iron)
tube = finish("Diffuser", (0.82, 0.79, 0.68))
box((0, 0.041, 1.536), (0.87, 0.052, 0.018), tube)
bm.normal_update()
bm.to_mesh(mesh)
bm.free()
output = Path(__file__).resolve().parents[1] / "assets/original/karasu_kitchen.glb"
bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB", export_yup=True)
