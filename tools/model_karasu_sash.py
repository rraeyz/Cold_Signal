"""B4 security sash with a top hopper and ceramic sill. blender -b -P tools/model_karasu_sash.py"""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, disc, finish, bm

obj.name = mesh.name = "WardSash"
metal = finish("Baked graphite",(.042,.055,.048),.43,.48)
paint = finish("Institution green",(.118,.179,.138),.28,.43)
putty = finish("Old putty",(.364,.329,.212),0,.81)
brick = finish("Vitreous porcelain",(.371,.397,.315),.1,.36)
rust = finish("Oxidised edge",(.126,.054,.028),.3,.78)
for x in (-.722,.722):
    box((x,-.022,0),(.064,.129,1.3),paint)
    box((x*.94,-.02,0),(.018,.035,1.26),putty)
    for z in (-.47,-.08,.31,.51):
        pipe((x,-.086,z),(x,-.094,z),.011,rust,8)
for z in (-.62,.298,.619):
    box((0,-.034,z),(1.42,.091,.061),paint)
    box((0,-.063,z-.022),(1.395,.052,.015),metal)
    for s in (-1,1):
        box((0,-.02,z+s*.034),(1.38,.039,.01),putty)
for x in (-.228,.228):
    box((x,-.036,-.16),(.037,.083,.91),paint)
    box((x,-.02,-.16),(.051,.021,.91),putty)
for z in (-.494,.167):
    box((0,-.127,z),(1.46,.024,.036),metal)
    for s in (-1,1):
        box((s*.724,-.109,z),(.069,.061,.102),metal)
        for dz in (-.036,.036):
            pipe((s*.724,-.137,z+dz),(s*.724,-.148,z+dz),.009,rust,8)
for i in range(-4,5):
    x=i*.151
    disc(x,-.144,-.603,.012,.873,metal)
    for z in (-.515,.147):
        disc(x,-.144,z,.019,.04,rust)
for s in (-1,1):
    x=s*.56
    pipe((x-.06,-.077,.322),(x+.06,-.077,.322),.019,metal)
    box((x,-.083,.369),(.083,.013,.078),metal)
box((0,-.087,.574),(.075,.019,.109),metal)
pipe((0,-.096,.566),(0,-.143,.566),.013,rust)
pipe((0,-.143,.566),(.114,-.143,.566),.011,metal)
for i in range(-4,5):
    box((i*.166,-.079,-.637),(.164,.249,.044),brick,.006)
bm.normal_update()
bm.to_mesh(mesh)
bm.free()
output=Path(__file__).resolve().parents[1]/"assets/original/karasu_sash.glb"
bpy.ops.export_scene.gltf(filepath=str(output),export_format="GLB",export_yup=True)
