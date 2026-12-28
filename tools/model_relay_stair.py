"""Antenna access stair and charred punched personnel pass."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, disc, finish, bm
import bmesh
import karasu_fittings as fittings
from random import Random
rng=Random(314)
out=Path(__file__).resolve().parents[1]/"assets/original"
steel=finish("Steel",(.068,.089,.096),.62,.44)
ochre=finish("Edge",(.81,.373,.058),.21,.5)
iron=finish("Rubber",(.018,.021,.024),.09,.74)
rim=finish("Nickel",(.32,.35,.32),.75,.29)
red=finish("Iron oxide",(.266,.056,.022),.41,.55)
bone=finish("Fibre",(.71,.627,.451),.02,.77)
char=finish("Char",(.057,.027,.014),.01,.95)
def save(id,buffer):
    buffer.normal_update()
    buffer.to_mesh(mesh)
    buffer.free()
    obj.name=mesh.name=id
    bpy.ops.export_scene.gltf(filepath=str(out/(id+".glb")),export_format="GLB",export_yup=True)

for k in range(11):
    d=k*.27
    h=(k+1)*.17
    box((0,-d-.135,h-.02),(1.926,.27,.04),steel,.004)
    box((0,-d-.023,h-.098),(1.916,.034,.152),red,.003)
    box((0,-d-.026,h-.001),(1.905,.049,.004),ochre,.001)
    for a in range(5):
        box((0,-d-.07-.036*a,h), (1.77,.014,.005),iron,.001)
    for s in [-1,1]:
        disc(.73*s,-d-.225,h,.012,.009,rim)
        pipe((.757*s,-d-.041,h-.091),(.757*s,-d-.049,h-.091),.013,rim,6)
    for j in range(9):
        box((rng.uniform(-.82,.82),-d-.021,h+.002), (rng.uniform(.006,.037),.035,.002),steel)
for s in [-1,1]:
    x=.824*s
    # The upper rail extends horizontally through the change in pitch.
    for z,r in [(.63,.017),(1.11,.029)]:
        pipe((x,.15,z-.094),(x,-2.88,z+1.813),r,ochre,12)
        pipe((x,-2.88,z+1.813),(x,-3.9,z+1.813),r,ochre,12)
        pipe((x,-3.9,z+1.813),(s*.968,-3.9,z+1.813),r,ochre,12)
    pipe((x,.15,1.016),(x,.15,.68),.029,ochre)
    for k in range(0,11,2):
        d=.135+.27*k
        h=.17*(k+1)
        disc(x,-d,h,.068,.036,steel)
        pipe((x,-d,h),(x,-d,h+1.03),.024,steel)
        disc(x,-d,h+.99,.034,.062,rim)
    pipe((x,-3.57,1.87),(x,-3.57,2.91),.024,steel)
    # Power runs under handrails
    for j in range(3):
        z=.24+.052*j
        pipe((s*.93,0,z),(s*.93,-2.97,1.87+z),.02,iron,8)
        pipe((s*.93,-2.97,z+1.87),(s*.93,-4.2,z+1.87),.02,iron,8)
# Cable risers, bulkhead guards and a blocking bar at the isolated roof access.
lens=finish("Frosted tube",(.81,.762,.61),.12,.23)
for sign,d,z in [(-1,.62,2.39),(1,3.46,3.93)]:
    x=.954*sign
    for j in range(2):
        pipe((x,-d-.18*j,.28),(x,-d-.18*j,4.8),.016,steel)
        for i in range(5):
            disc(x,-d-.18*j,.46+.95*i,.023,.046,rim)
    box((x*.968,-d,z),(.062,.256,.548),steel,.013)
    disc(x*.892,-d,z-.201,.078,.402,lens)
    for i in range(7):
        h=z+.065*(i-3)
        pipe((x*.981,-d-.103,h),(x*.793,-d-.103,h),.007,iron,8)
        pipe((x*.981,-d+.103,h),(x*.793,-d+.103,h),.007,iron,8)
        pipe((x*.793,-d+.103,h),(x*.793,-d-.103,h),.007,iron,8)
    for dy in [-.098,0,.098]:
        pipe((x*.793,-d+dy,z-.228),(x*.793,-d+dy,z+.228),.007,iron,8)
    for h in [z-.228,z+.228]:
        box((x*.89,-d,h),(.223,.239,.051),iron)
for x in [-.57,.57]:
    box((x,-4.207,2.58),(.125,.11,.271),steel)
    box((x,-4.091,2.58),(.092,.191,.051),rim)
box((0,-4.048,2.68),(1.31,.068,.138),ochre)
for k in range(-6,7):
    box((k*.096,-4.012,2.68),(.047,.006,.121),iron,.002)
box((0,-4,2.68),(.34,.031,.129),red)
save("relay_stair",bm)

fittings.bm=bmesh.new()
box((0,0,0),(.105,.006,.146),bone,.002)
box((0,.003,0),(.103,.002,.143),steel,.0008)
box((0,-.003,.051),(.101,.001,.012),red)
box((0,-.003,-.028),(.082,.001,.001),char)
for i in range(22):
    box((-.036+i*.0023,-.003,-.05),(.0006*(1+i%3),.001,.019),iron)
for i in range(55):
    q=rng.random()
    x=.05-.032*q
    z=-.07+.052*(1-q)*rng.random()
    pipe((x,.003,z),(x,-.004-rng.random()*.001,z),rng.uniform(.002,.007),char if i<23 else iron,7)
box((0,0,.071),(.033,.016,.024),rim,.002)
box((0,-.009,.074),(.017,.004,.006),steel)
save("relay_pass",fittings.bm)
