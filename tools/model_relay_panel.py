"""Karasu dual feeder panel, cut knife switch and live bypass."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, finish, bm
import karasu_fittings as fittings

from math import pi, sin, cos

mesh.name = obj.name = "Feeder"
steel = finish("Steel",(.04,.054,.071),.62,.42)
paint = finish("Oxide",(.224,.061,.037),.25,.44)
copper = finish("Copper",(.68,.249,.082),.73,.32)
ceramic = finish("Porcelain",(.73,.69,.56),.05,.28)
black = finish("Cable jacket",(.008,.011,.014),.1,.43)
paper = finish("Manila",(.79,.69,.49),0,.89)
blue = finish("Return",(.04,.18,.24),.15,.54)

def part(x,d,z,w,t,h,m):
    box((x,-d,z),(w,t,h),m,min(t*.19,.006))

def pin(x,d,z,r,m,t=.009):
    pipe((x,-d,z),(x,-d-t,z),r,m,16)

part(0,.047,0,.842,.094,1.2,steel)
part(0,.098,0,.808,.02,1.165,paint)
part(0,.115,.245,.74,.024,.58,steel)
for x in [-.383,.383]:
    for i in range(7):
        pin(x,.108,.54-.18*i,.009,copper)
for side in [-1,1]:
    x=.18*side
    # Twin overhead conduits with threaded unions
    for k in [-1,1]:
        a=x+.044*k
        pipe((a,-.062,.6),(a,-.062,1.58),.021,steel)
        for h in [.61,.69,1.17,1.52]:
            pipe((a,-.062,h),(a,-.062,h+.046),.03,copper,8)
    part(x,.145,.467,.245,.047,.08,ceramic)
    for k in [-1,1]:
        a=x+.073*k
        for z in [.102,.335]:
            pin(a,.125,z,.061,black,.03)
            for i in range(4):
                pin(a,.153+.014*i,z,.046 if i%2 else .036,ceramic,.014)
            pin(a,.209,z,.026,copper,.033)
        # Left blades hang open. Right blades bridge both contacts.
        end=.335 if side>0 else .246
        depth=.235 if side>0 else .38
        pipe((a,-.235,.102),(a,-depth,end),.012,copper,8)
        for i in range(18):
            def point(j):
                return (a+k*.052*sin(pi*j/18),-.153-.023*sin(pi*j/18),.102-.198*j/18)
            pipe(point(i),point(i+1),.009,black if side<0 else blue,8)
    pipe((x-.11,-depth,end),(x+.11,-depth,end),.02,black)
    for h in [-.104,-.513]:
        part(x,.135,h,.30,.058,.035,steel)
    part(x,.124,-.305,.287,.019,.38,paper)
    part(x,.144,-.134,.09,.031,.036,copper)
    for i in range(9):
        part(x,.135,-.284-i*.019,.236,.002,.002,steel)
    if side<0:
        pin(x+.072,.136,-.425,.032,paint)
    else:
        for i in range(22):
            part(x-.117+i*.011,.137,-.356,.006,.003,.171 if i==15 else .017+.02*abs(sin(i)),blue)
bm.normal_update()
bm.to_mesh(mesh)
bm.free()
output=Path(__file__).resolve().parents[1]/"assets/original/relay_panel.glb"
bpy.ops.export_scene.gltf(filepath=str(output),export_format="GLB",export_yup=True)
