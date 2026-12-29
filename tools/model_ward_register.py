"""Open 1978 register in metres. blender -b -P tools/model_ward_register.py"""
from pathlib import Path
from math import sin, cos, pi
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, finish, bm

obj.name = mesh.name = "DischargeArchive"
cloth = finish("Oxblood binding", (.136,.019,.013), 0, .77)
paper = finish("Manila", (.68,.54,.33), 0, .88)
edges = finish("Paper edges", (.365,.247,.135), 0, .91)
brass = finish("Brass", (.47,.24,.071), .71,.33)
ink = finish("Iron gall", (.023,.032,.048))
red = finish("Carmine", (.38,.014,.017))

for side in (-1,1):
    x = .115*side
    box((x,0,.004),(.228,.323,.008), cloth)
    for i in range(4):
        box((x,0,.0105+i*.005),(.211-i*.0008,.308-i*.001,.005),edges if i%2==0 else paper,.0008)
    for end in (-1,1):
        box((.219*side,.15*end,.006),(.023,.026,.011), brass,.001)
    for i in range(15):
        box((x,.092-i*.014,.0283),(.19,.0008,.00045),red if i==0 else edges,0)
    for col in [-.068,.041]:
        box((x+col,-.006,.0283),(.0007,.197,.0005),red,0)
    for i in range(12):
        if side==1 and i in (4,5,6):
            continue
        for col, width in [(-.081,.016),(-.02,.069+.018*sin(i*7+side)),(.067,.028)]:
            box((x+col,.085-i*.014,.0286),(width,.002,.0004),ink,0)
    for y in [-.113,-.051,.051,.113]:
        for j in range(8):
            def point(k):
                return (.018*cos(k*pi/8),y,.029+.013*sin(k*pi/8))
            if side==1:
                pipe(point(j),point(j+1),.0014,brass,8)
pipe((0,-.16,.015),(0,.16,.015),.014,cloth)
box((-.055,-.142,.029),(.012,.095,.001),red,0)
for i in range(32):
    a,b = i*pi/16,(i+1)*pi/16
    pipe((.17+.027*cos(a),.014+.027*sin(a),.029),(.17+.027*cos(b),.014+.027*sin(b),.029),.0014,red,6)
for j in range(18):
    def pen(k):
        return (.033+.006*k,.016+.011*sin(2.32*k)+.004*cos(k),.029)
    pipe(pen(j),pen(j+1),.0011,ink,6)
bm.normal_update()
bm.to_mesh(mesh)
bm.free()
output = Path(__file__).resolve().parents[1]/"assets/original/ward_register.glb"
bpy.ops.export_scene.gltf(filepath=str(output),export_format="GLB",export_yup=True)
