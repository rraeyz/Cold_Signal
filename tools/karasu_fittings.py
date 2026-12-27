"""Shared Blender geometry for the Karasu kitchen and shower."""
import bpy
import bmesh
from mathutils import Vector, Matrix

bpy.ops.wm.read_factory_settings(use_empty=True)
mesh = bpy.data.meshes.new("Karasu")
obj = bpy.data.objects.new("Karasu", mesh)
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


