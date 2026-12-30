"""Freestanding 09 antenna coupler, Blender Z up, metres. blender -b -P tools/model_antenna_bridge.py"""
import sys
from pathlib import Path
from math import sin, cos, pi
sys.path.insert(0,str(Path(__file__).resolve().parent))
from karasu_fittings import box, pipe, disc, bm, bpy, mesh, obj, finish

obj.name = mesh.name = "AntennaBridge"
iron = finish("Blue steel",(.054,.081,.083),.6,.53)
paint = finish("Safety orange",(.47,.083,.027),.29,.63)
ceramic = finish("Porcelain",(.66,.53,.35),.13,.24)
copper = finish("Bare copper",(.81,.303,.092),.68,.27)
tape = finish("Wrapping",(.009,.013,.017),0,.74)
zinc = finish("Zinc",(.28,.31,.32),.69,.43)
box((0,0,.045),(.81,.58,.09),iron)
disc(0,0,.08,.215,.07,zinc)
disc(0,0,.15,.105,2.85,iron)
for i in range(12):
    a=i*pi/6
    disc(.168*cos(a),.168*sin(a),.15,.019,.029,copper)
for side in [-1,1]:
    x=side*.314
    pipe((x,.142,.085),(x,.142,2.998),.033,zinc)
    for i in range(7):
        z=.10+i*.41
        pipe((x,.142,z),(0,.122,z+.205),.019,iron)
        pipe((0,.122,z+.205),(x,.142,z+.41),.019,iron)
for z in [.26,.62,1.59,2.04,2.41,2.92]:
    disc(0,0,z,.124,.055,paint)
box((0,-.108,1.1),(.86,.158,.81),paint,.016)
box((0,-.195,1.1),(.80,.024,.754),iron,.009)
for side in [-1,1]:
    for z in [.764,1.43]:
        pipe((.36*side,-.20,z),(.36*side,-.227,z),.013,zinc,8)
    x=side*.247
    for z in [.91,1.26]:
        pipe((x,-.204,z),(x,-.34,z),.035,ceramic)
        for i in range(4):
            y=-.218-i*.029
            pipe((x,y,z),(x,y-.011,z),.062,ceramic,24)
        pipe((x,-.34,z),(x,-.382,z),.025,copper)
    for i in range(28):
        def wire(t):
            return (x+side*.067*sin(pi*t),-.359-.043*sin(pi*t),.91+.35*t)
        pipe(wire(i/28),wire((i+1)/28),.015 if 9<=i<=14 else .009,tape if 9<=i<=14 else copper,10)
    pipe((x,-.179,.72),(x,-.179,.1),.019,tape)
    for z in [.704,.12]:
        disc(x,-.179,z,.031,.028,copper)
for z in [.91,1.26]:
    pipe((-.25,-.369,z),(.25,-.369,z),.011,copper)
    pipe((-.043,-.369,z),(.043,-.369,z),.018,tape)
box((0,-.219,1.088),(.296,.025,.137),ceramic)
bm.normal_update()
bm.to_mesh(mesh)
bm.free()
out=Path(__file__).resolve().parents[1]/"assets/original/antenna_bridge.glb"
bpy.ops.export_scene.gltf(filepath=str(out),export_format="GLB",export_yup=True)
