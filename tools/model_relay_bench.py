"""Karasu electronics bench, 165 x 72 cm. Origin on floor."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, finish, bm
obj.name = mesh.name = "ServiceBench"
frame=finish("Bent steel",(.072,.107,.101),.51,.42)
zinc=finish("Galvanised",(.26,.284,.242),.73,.36)
oak=finish("Oiled edge",(.326,.137,.044),.03,.51)
light=finish("Bare ply",(.496,.298,.124),.06,.67)
black=finish("Rubber",(.021,.029,.024),.04,.9)
box((0,0,.742),(1.65,.72,.066),oak,.005)
for h in (.721,.726,.763):
    box((0,0,h),(1.651,.721,.002),light,0)
box((0,0,.7775),(1.633,.708,.005),black)
for x in [-.752,.752]:
    for y in [-.279,.279]:
        box((x,y,.36),(.055,.055,.702),frame)
        box((x,y,.012),(.077,.077,.024),black)
        for h in [.199,.667]:
            pipe((x,y,h),(x,y*1.144,h),.011,zinc,6)
    for h in [.187,.666]:
        box((x,0,h),(.054,.549,.067),frame)
    box((x,0,.462),(.028,.49,.289),frame)
    for k in range(-5,6):
        box((x*1.021,k*.038,.462),(.006,.017,.203),black)
for y in [-.279,.279]:
    box((0,y,.663),(1.457,.041,.076),frame)
    box((0,y,.201),(1.457,.041,.068),frame)
for i in range(7):
    box((0,(i-3)*.071,.236),(1.441,.066,.013),zinc)
bm.normal_update()
bm.to_mesh(mesh)
bm.free()
output=Path(__file__).resolve().parents[1]/"assets/original/relay_bench.glb"
bpy.ops.export_scene.gltf(filepath=str(output),export_format="GLB",export_yup=True)
