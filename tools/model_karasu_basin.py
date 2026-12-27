"""Rebuild our 1970s ceramic basin with Blender 4.3 (blender -b -P tools/model_karasu_basin.py).
Origin at counter center. Metres. +Y points toward the mirror.
"""
from math import cos, sin, pi, tau
from pathlib import Path
import bpy
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
vertices, faces, finishes = [], [], []
materials = []


def finish(name, rgb, metal, roughness):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (*rgb, 1)
    shader.inputs['Metallic'].default_value = metal
    shader.inputs['Roughness'].default_value = roughness
    materials.append(material)
    return len(materials)-1


ivory = finish('Ivory enamel', (.61,.56,.43), .03,.23)
brass = finish('Worn brass', (.36,.23,.105), .74,.31)
oxide = finish('Waterline', (.095,.083,.057), .54,.58)
drain = finish('Drain recess', (.009,.012,.011), .05,.89)
hot = finish('Hot', (.37,.023,.012), 0,.34)
cold = finish('Cold', (.012,.086,.159), 0,.34)


def sweep(rings, mat, count=24):
    start = len(vertices)
    for step, (center, u, v) in enumerate(rings):
        for i in range(count):
            a = tau*i/count
            vertices.append(Vector(center) + Vector(u)*cos(a) + Vector(v)*sin(a))
            if step:
                k = start+step*count+i
                j = start+step*count+(i+1)%count
                faces.append((k-count,j-count,j,k))
                finishes.append(mat)


def lathe(x,y,profile,mat,aspect=1.,count=32):
    sweep([((x,y,z),(r,0,0),(0,r*aspect,0)) for r,z in profile],mat,count)


# Continuous double-walled vessel. The final lip turns into the drain recess.
lathe(0,-.046,[(.114,0),(.118,.003),(.118,.012),(.124,.016),(.146,.02),
    (.173,.032),(.195,.049),(.213,.072),(.222,.096),(.225,.112),
    (.224,.118),(.221,.121),(.217,.122),(.212,.12),(.21,.116),
    (.209,.103),(.203,.085),(.19,.067),(.168,.051),(.137,.04),
    (.096,.033),(.041,.029),(.025,.028),(.019,.022)],ivory,.788,88)
lathe(0,-.046,[(.025,.027),(.023,.029),(.018,.029),(.016,.025)],brass)
lathe(0,-.046,[(.017,.026),(.016,.013),(.0001,.013)],drain)
for i in range(3):
    a = i*pi/3
    sweep([((cos(a)*t,-.046+sin(a)*t,.022),(-sin(a)*.001,cos(a)*.001,0),
            (0,0,.001)) for t in [-.017,.017]],oxide,8)

# Hot and cold valves on stepped escutcheons with porcelain inserts.
for x, insert in [(-.109,hot),(.109,cold)]:
    lathe(x,.18,[(.034,0),(.034,.005),(.03,.009),(.027,.01),
        (.027,.013),(.019,.02),(.016,.033),(.016,.043),(.012,.045),
        (.009,.046),(.009,.077),(.014,.08),(.015,.094),(.013,.098),(.001,.098)],brass)
    lathe(x,.18,[(.012,.098),(.01,.1),(.001,.1)],insert)
    for i in range(4):
        a = i*pi/2+x*2
        sweep([((x+cos(a)*t,.18+sin(a)*t,.087),(-sin(a)*r,cos(a)*r,0),
                (0,0,r)) for t,r in [(.011,.007),(.03,.005),(.039,.008),
                                     (.044,.007),(.047,.004),(.048,.0001)]],brass,12)

lathe(0,.18,[(.033,0),(.033,.005),(.029,.008),(.023,.009),(.021,.016),
             (.019,.017),(.016,.027),(.015,.132),(.017,.134),
             (.017,.145),(.012,.15)],brass)
sweep([((0,.091+.089*cos(a),.148+.089*sin(a)),(.012,0,0),
        (0,.012*cos(a),.012*sin(a))) for a in [i*pi/32 for i in range(33)]],brass)
lathe(0,.002,[(.015,.137),(.016,.139),(.016,.153),(.012,.156)],brass)
lathe(0,.002,[(.0001,.136),(.014,.136),(.015,.138)],oxide)
mesh = bpy.data.meshes.new('Karasu basin')
mesh.from_pydata(vertices, [], faces)
for mat in materials:
    mesh.materials.append(mat)
for poly, idx in zip(mesh.polygons, finishes):
    poly.material_index = idx
    poly.use_smooth = True
obj = bpy.data.objects.new('Karasu basin',mesh)
bpy.context.collection.objects.link(obj)
output = Path(__file__).resolve().parents[1]/'assets/original/karasu_basin.glb'
bpy.ops.export_scene.gltf(filepath=str(output),export_format='GLB',export_yup=True)
