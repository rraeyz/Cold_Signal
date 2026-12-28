"""Observation port and the figure reflected only on film."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, disc, finish, bm
from math import pi, sin, cos
mesh.name = obj.name = "Port"
iron = finish("Cast steel",(.059,.109,.132),.46,.36)
rim = finish("Nickel",(.31,.37,.4),.73,.32)
seal = finish("Rubber",(.012,.015,.014),.11,.69)
oxide = finish("Ochre",(.73,.254,.026),.25,.44)
for s in [-1,1]:
    box((s*.691,-.034,0),(.127,.158,1.325),iron,.012)
    box((0,-.034,s*.595),(1.29,.158,.122),iron,.012)
    for d,m,x,z in [(.022,seal,.619,.526),(.059,rim,.639,.545)]:
        box((x*s,-d,0),(.034,.067,1.086),m)
        box((0,-d,z*s),(1.25,.067,.034),m)
    for i in range(-4,5):
        for x,z in [(s*.691,i*.142),(i*.138,s*.591)]:
            pipe((x,-.11,z),(x,-.128,z),.016,rim,6)
    for z in [-.41,.41]:
        box((s*.68,-.128,z),(.134,.041,.097),oxide,.01)
        disc(s*.688,-.167,z-.081,.019,.162,rim)
box((0,-.124,-.66),(1.54,.299,.052),rim,.008)
box((0,-.129,.592),(.318,.024,.092),seal,.006)
for s in [-1,1]:
    box((s*.39,-.12,.592),(.272,.016,.027),oxide)
bm.normal_update()
bm.to_mesh(mesh)
bm.free()
output=Path(__file__).resolve().parents[1]/"assets/original"
bpy.ops.export_scene.gltf(filepath=str(output/"relay_port.glb"),export_format="GLB",export_yup=True)

# Negative-only reflection. Sections follow the spine, collar and head.
import bmesh
bm = bmesh.new()
def loft(rings):
    last = []
    for z,x,y,a,b in rings:
        row = []
        for k in range(32):
            t = k*pi/16
            row.append(bm.verts.new((x+a*cos(t),y+b*sin(t),z)))
        if last:
            for i in range(32):
                bm.faces.new([last[i-1],last[i],row[i],row[i-1]])
        else:
            bm.faces.new(row[::-1])
        last=row
    bm.faces.new(last)
loft([(-.72,.025,.02,.208,.124),(-.32,.016,.019,.16,.103),(-.15,0,0,.169,.114),(.036,0,0,.204,.129),(.155,0,0,.218,.109),(.19,-.012,0,.143,.091),(.231,-.018,0,.091,.082),(.283,-.027,0,.061,.056)])
loft([(.19,-.022,-.016,.09,.079),(.254,-.024,-.025,.124,.107),(.284,-.028,-.026,.111,.097)])
loft([(.25,-.028,-.016,.061,.049),(.301,-.025,-.041,.075,.094),(.356,-.037,-.038,.092,.108),(.426,-.055,-.036,.094,.104),(.461,-.064,-.034,.081,.092),(.493,-.07,-.03,.046,.062),(.502,-.071,-.03,.017,.033)])
for s in [-1,1]:
    loft([(-.51,.24*s,.011,.045,.05),(-.227,.24*s,.024,.066,.067),(.021,.211*s,0,.066,.081),(.131,.18*s,.01,.074,.079),(.165,.161*s,.012,.047,.067)])
bm.normal_update()
bm.to_mesh(mesh)
bm.free()
mesh.name = obj.name = "Afterimage"
bpy.ops.export_scene.gltf(filepath=str(output/"relay_afterimage.glb"),export_format="GLB",export_yup=True)
