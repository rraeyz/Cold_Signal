"""Hydrotherapy station in metres. blender -b -P tools/model_karasu_hydro.py"""
from math import sin, cos, tau
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, disc, finish, bm

obj.name = mesh.name = "HydroStation"
iron = finish("Blackened cast iron", (.028,.026,.021),.52,.68)
brass = finish("Dulled brass", (.38,.212,.069),.73,.35)
green = finish("Oxidised copper", (.048,.108,.086),.38,.57)
rust = finish("Burnt enamel", (.265,.032,.012),.34)
ivory = finish("Bakelite", (.62,.57,.448))
steel = finish("Nickel", (.27,.282,.242),.76,.29)


def face(x,y,z,r,d,mat):
    pipe((x,y,z),(x,y-d,z),r,mat,40)


def spoke(x,y,z,a,r,t,mat,width):
    pipe((x+r*sin(a),y,z+r*cos(a)),(x+t*sin(a),y,z+t*cos(a)),width,mat,8)


for side in (-1,1):
    x=.488*side
    # Supply and return with matching compression unions and wall flanges.
    pipe((x,-.065,.09),(x,-.065,3.09),.024,green)
    for z in (.29,.87,1.59,2.35,2.76):
        face(x,0,z,.055,.019,iron)
        face(x,-.019,z,.012,.05,steel)
        disc(x,-.065,z-.021,.034,.042,brass)
        for dz in (-.023,.018):
            disc(x,-.065,z+dz,.037,.005,iron)
    disc(x,-.065,1.04,.05,.144,iron)
    face(x,-.065,1.112,.043,.059,brass)
    face(x,-.124,1.112,.014,.066,steel)
    for i in range(24):
        a,b=tau*i/24,tau*(i+1)/24
        if i%4==0:
            spoke(x,-.17,1.112,a,0,.093,rust,.008)
        pipe((x+.093*sin(a),-.17,1.112+.093*cos(a)),
             (x+.093*sin(b),-.17,1.112+.093*cos(b)),.011,rust,10)
    face(x,-.17,1.112,.019,.024,brass)
    # Manometers, left needle at rest, right pegged against the limit.
    face(x,-.065,1.39,.098,.103,iron)
    face(x,-.168,1.39,.091,.011,steel)
    face(x,-.179,1.39,.081,.002,ivory)
    for i in range(31):
        spoke(x,-.182,1.39,(i-15)*.15,.051 if i%5==0 else .062,.072,
              iron if i<26 else rust,.0016)
    spoke(x,-.186,1.39,side*2.19,-.019,.065,rust,.003)
    face(x,-.185,1.39,.008,.006,iron)
    for z in (.36,.572):
        pipe((x,-.065,z),(0,-.065,z),.021,green)
    # Ash collection tray with retaining rim, slots and rivets.
    box((side*.53,-.56,.742),(.009,.66,.04),brass)
    box((0,-.56+side*.33,.742),(1.08,.009,.04),brass)
    for i in range(20):
        box((-.43+.045*i,-.56+side*.291,.727),(.011,.038,.003),iron,.001)
    for i in range(5):
        disc(-.49+.245*i,-.56+side*.316,.725,.006,.005,steel)
    box((side*.528,-.56,.689),(.03,.68,.058),iron)
    box((0,-.56+side*.33,.689),(1.04,.03,.058),iron)
# Dish underneath the candlestick, patina bands around the impact.
disc(0,-.56,.72,.202,.004,iron)
disc(0,-.56,.724,.183,.001,brass)
disc(0,-.56,.725,.17,.001,green)
disc(0,-.56,.726,.14,.001,iron)
disc(0,-.56,.727,.083,.001,brass)
for i in range(36):
    a=tau*i/36
    disc(.153*cos(a),-.56+.153*sin(a),.726,.004,.002,brass)
bm.normal_update()
bm.to_mesh(mesh)
bm.free()
output = Path(__file__).resolve().parents[1] / "assets/original/karasu_hydro.glb"
bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB", export_yup=True)
