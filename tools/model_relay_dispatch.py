"""Roof dispatch console and thermal counterfoil printer."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, disc, finish, bm
import bmesh
steel = finish("Folded steel",(.063,.083,.078),.53,.33)
blue = finish("Navy enamel",(.014,.058,.11),.29,.44)
paper = finish("Ivory",(.524,.463,.38),.07,.49)
red = finish("Safety vermilion",(.74,.107,.033),.21,.41)
chrome = finish("Nickel plated",(.34,.35,.31),.73,.25)
ink = finish("Carbon",(.014,.012,.011),.04,.7)
out = Path(__file__).resolve().parents[1]/"assets/original"
def part(x,d,z,w,t,h,m):
    box((x,-d,z),(w,t,h),m,min(t*.3,.006))
def pin(x,d,z,r,t,m):
    pipe((x,-d,z),(x,-d-t,z),r,m,24)
def save(id,buffer):
    buffer.normal_update()
    buffer.to_mesh(mesh)
    buffer.free()
    obj.name=mesh.name=id
    bpy.ops.export_scene.gltf(filepath=str(out/(id+".glb")),export_format="GLB",export_yup=True)

part(0,.05,0,1.11,.10,.817,steel)
part(0,.101,.086,1.039,.008,.571,paper)
part(0,.126,-.286,1.03,.056,.174,blue)
part(0,.162,-.287,.252,.022,.081,ink)
for i in range(6):
    part(0,.174,-.287+.009*(i-3),.193,.005,.004,steel)
for s in [-1,1]:
    x=.254*s
    for z in [-.377,0,.377]:
        pin(s*.532,.097,z,.012,.014,chrome)
    for t in [-1,1]:
        part(x+t*.188,.108,.091,.012,.006,.235,blue)
        part(x,.108,.091+t*.118,.382,.004,.009,blue)
    for i in range(-4,5):
        part(x+.037*i,.108,.091,.009,.006,.228,blue)
    # Painted stair direction arrow and contact bezel
    part(x,.112,.091,.276,.003,.011,red)
    for t in [-1,1]:
        pipe((x+.14*s,-.112,.091),(x+.083*s,-.112,.091+t*.033),.008,red)
    pin(x,.147,-.285,.069,.017,chrome)
    pin(x,.164,-.285,.058,.02,ink)
    for t in [-1,1]:
        part(x+t*.082,.173,-.285,.017,.048,.127,steel)
    pin(s*.419,.146,-.285,.029,.022,chrome)
    pin(s*.419,.168,-.285,.021,.007,ink)
save("relay_dispatch",bm)

import karasu_fittings as fittings
fittings.bm = bmesh.new()
part(0,.055,0,.263,.107,.329,blue)
part(0,.107,.027,.238,.048,.25,steel)
part(0,.137,.079,.209,.013,.086,paper)
part(0,.146,-.023,.23,.027,.049,ink)
pipe((-.103,-.164,-.021),(.103,-.164,-.021),.017,chrome)
for s in [-1,1]:
    pin(s*.103,.129,.132,.008,.005,chrome)
# Receipt with perforated edges and a curled lower strip.
part(0,.165,-.157,.174,.003,.247,paper)
for i in range(15):
    for s in [-1,1]:
        pin(s*.081,.166,-.048-i*.015,.003,.001,ink)
for i in range(31):
    part(-.06+.004*i,.167,-.242,.001*(1+i%3),.001,.033,ink)
for i in range(10):
    part(0,.165+.0007*i*i,-.281-i*.006,.174,.004+i*.0013,.007,paper)
save("relay_printer",fittings.bm)

fittings.bm = bmesh.new()
pin(0,-.022,0,.046,.038,red)
pin(0,.016,0,.034,.002,red)
save("relay_key",fittings.bm)
