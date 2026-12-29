"""Original handheld instruments. Run Blender once per part with -- meter or camera."""
import sys
from pathlib import Path
from math import pi,sin,cos
sys.path.insert(0,str(Path(__file__).resolve().parent))
from karasu_fittings import bpy,mesh,obj,bm,finish,box,pipe

part=sys.argv[-1]
assert part in ('meter','camera')
obj.name=mesh.name='Visual'
enamel=finish('Slate enamel',(.043,.071,.074),.33,.34)
brass=finish('Scratched champagne',(.44,.32,.18),.64,.36)
iron=finish('Graphite',(.037,.04,.038),.59,.31)
rubber=finish('Weather gasket',(.014,.016,.018),.04,.66)
ivory=finish('Ivory scale',(.75,.685,.47),0,.55)
red=finish('Safety paint',(.57,.047,.019),.17,.39)
glass=finish('Smoked glass',(.009,.021,.024),.31,.15)
steel=finish('Knurled steel',(.345,.331,.299),.74,.32)


def screw(x,z,d):
    pipe((x,d,z),(x,d-.001,z),.0022,steel,12)
    box((x,d-.001,z),(.0026,.0003,.0006),rubber)


def knob(x,y,z,r,h,mat):
    pipe((x,y,z),(x,y,z+h),r,mat,32)
    for i in range(28):
        a=i*pi/14
        u,v=x+r*cos(a),y+r*sin(a)
        pipe((u,v,z+.001),(u,v,z+h-.001),.00055,iron,6)


if part=='meter':
    box((0,0,-.018),(.093,.057,.204),rubber,.009)
    box((0,-.024,-.015),(.089,.018,.193),enamel,.005)
    box((0,-.032,.031),(.078,.006,.052),brass,.004)
    box((0,-.035,.031),(.074,.003,.048),rubber,.003)
    box((0,-.036,.031),(.068,.002,.044),ivory,.002)
    for i in range(-10,11):
        a=i*.07854
        def point(r):return (r*sin(a),-.0372,.009+r*cos(a))
        pipe(point(.031 if i%5==0 else .035),point(.039),.00044 if i%5 else .00076,iron if i<6 else red,8)
    pipe((0,-.037,.009),(0,-.04,.009),.004,iron)
    for x in (-.037,.037):
        for z in (.069,-.054):
            screw(x,z,-.033)
    for i in range(-2,3):
        x=.015*i
        pipe((x,-.033,-.009),(x,-.037,-.009),.0065,iron,24)
        pipe((x,-.037,-.009),(x,-.038,-.009),.0052,brass,24)
    for i in range(9):
        box((0,-.033,-.051-i*.004),(.056,.002,.002),rubber,.0004)
    for side in (-1,1):
        knob(.031*side,0,.081,.011,.012,steel)
        for i in range(11):
            box((side*.046,0,-.032-i*.007),(.004,.05,.004),iron,.001)
    pipe((0,0,.08),(0,0,.089),.011,brass)
    pipe((0,0,.089),(0,0,.101),.007,rubber)
    pipe((0,0,.101),(0,0,.135),.004,iron)
    pipe((0,0,.135),(0,0,.14),.005,brass)
else:
    box((0,0,0),(.169,.067,.114),rubber,.01)
    box((0,0,.052),(.171,.069,.023),steel,.005)
    box((-.021,0,.067),(.066,.075,.024),iron,.004)
    box((-.021,-.039,.06),(.048,.029,.03),rubber,.005)
    box((-.021,-.054,.06),(.034,.004,.019),glass,.002)
    for i in range(4):
        r=.041-i*.001
        pipe((-.014,.03+i*.018,0),(-.014,.05+i*.018,0),r,iron if i%2 else rubber,48)
    box((-.018,-.035,-.005),(.118,.012,.081),iron,.003)
    box((-.018,-.042,-.005),(.109,.003,.073),glass,.002)
    box((.062,-.019,-.004),(.045,.046,.102),enamel,.008)
    for x in [-.061,.046]:
        knob(x,0,.061,.017,.012,iron)
        pipe((x,0,.073),(x,0,.074),.011,steel)
        box((x,-.008,.075),(.002,.005,.001),red)
    knob(.072,.015,.062,.009,.01,red)
    for x in (-.077,.076):
        screw(x,.052,-.035)
    for i in range(3):
        z=.031-.018*i
        pipe((.062,-.038,z),(.062,-.047,z),.0068,steel,24)
        pipe((.062,-.047,z),(.062,-.048,z),.005,iron,24)
    for i in range(6):
        box((.062,-.042,-.025-i*.004),(.028,.003,.002),rubber)
bm.normal_update()
bm.to_mesh(mesh)
bm.free()
out=Path(__file__).resolve().parents[1]/('assets/original/field_'+part+'.glb')
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_yup=True)
