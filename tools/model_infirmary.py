"""blender -b -P tools/model_infirmary.py. Metres, front faces -Y."""
from pathlib import Path
import sys
from math import sin, cos, pi
sys.path.insert(0,str(Path(__file__).resolve().parent))
import karasu_fittings as k
from karasu_fittings import bpy, box, pipe, finish
import bmesh

dst = Path(__file__).resolve().parents[1]/"assets/original"

def begin():
    k.bm = bmesh.new()
    for material in palette:
        finish(*material)

def save(name):
    k.bm.normal_update()
    k.bm.to_mesh(k.mesh)
    k.bm.free()
    k.obj.name = k.mesh.name = name
    bpy.ops.export_scene.gltf(filepath=str(dst/(name+".glb")),export_format="GLB",export_yup=True)
    k.mesh = bpy.data.meshes.new("Parts")
    k.obj.data = k.mesh

palette = [
    ("Cast iron",(.047,.058,.052),.64,.44), ("Bureau enamel",(.048,.138,.123),.34,.42),
    ("Copper",(.46,.206,.084),.73,.39), ("Bolt",(.41,.395,.324),.79,.36),
    ("Bakelite",(.014,.012,.011),.11,.54), ("Porcelain",(.68,.585,.394),.07,.39),
    ("Oxide",(.37,.039,.019),.2,.62), ("Pilot",(.91,.38,.05),.01,.35),
    ("Luminous",(.8,.86,.77),0,.3), ("Oak",(.155,.063,.026),.07,.48)]
iron,paint,cu,steel,black,ivory,red,amber,white,oak=range(10)

def tube(points,r,mat,n=10):
    for p,q in zip(points,points[1:]):
        pipe(p,q,r,mat,n)

def bolt(x,d,z):
    pipe((x,-d,z),(x,-d-.007,z),.009,steel,6)

# Layered steel reveal, kick plates, brass inlay, joint covers and vitreous sign.
begin()
for s in (-1,1):
    x=.625*s
    box((x,-.021,1.143),(.15,.05,2.286),iron,.006)
    box((x,-.05,1.15),(.113,.034,2.3),paint,.006)
    box((x+.042*s,-.07,1.15),(.008,.01,2.27),cu)
    box((x-.057*s,-.064,1.15),(.016,.016,2.276),black)
    box((x,-.049,.206),(.154,.059,.412),iron,.006)
    box((x,-.08,.21),(.108,.006,.356),steel)
    for z in (.056,.36,.48,1.4,2.21):
        bolt(x,.084 if z<.4 else .068,z)
    for z in (.54,1.91):
        box((x,-.078,z),(.128,.019,.051),cu)
        bolt(x-.04,.09,z)
        bolt(x+.04,.09,z)
box((0,-.038,2.322),(1.45,.085,.096),iron,.008)
box((0,-.085,2.306),(1.428,.023,.016),cu)
box((0,-.025,2.554),(1.49,.065,.332),iron,.013)
box((0,-.066,2.554),(1.446,.028,.285),cu,.012)
box((0,-.078,2.554),(1.419,.016,.255),paint,.006)
for x in (-.675,.675):
    for z in (2.465,2.642):
        bolt(x,.087,z)
box((0,-.048,2.727),(1.535,.145,.033),iron,.007)
save("ward_surround")

# Wall lantern with wire guard and porcelain standoffs.
begin()
box((0,-.028,0),(.196,.055,.335),iron,.016)
for s in (-1,1):
    z=.128*s
    pipe((0,-.105,z-.022),(0,-.105,z+.022),.093,iron,20)
    pipe((0,-.105,z-.006),(0,-.105,z+.006),.094,cu,20)
pipe((0,-.105,-.122),(0,-.105,.122),.068,amber,24)
for i in range(11):
    a=i*pi/10
    x,y=.091*cos(a),-.105-.091*sin(a)
    pipe((x,y,-.128),(x,y,.128),.004,iron,6)
for z in (-.068,0,.068):
    tube([(.093*cos(i*pi/16),-.105-.093*sin(i*pi/16),z) for i in range(17)],.0035,iron,6)
for x in (-.077,.077):
    for z in (-.149,.149):bolt(x,.063,z)
save("ward_lantern")

begin()
# Suspended twin fluorescent fixture, separate ballast and diffusers.
box((0,0,-.07),(1.55,.32,.12),paint,.018)
box((0,0,-.137),(1.53,.308,.028),ivory,.008)
for side in (-1,1):
    x=.59*side
    pipe((x,0,-.06),(x,0,.21),.012,iron)
    box((x,0,.20),(.125,.174,.022),iron)
    y=.076*side
    pipe((-.683,y,-.197),(.683,y,-.197),.029,white,16)
    for xx in (-.71,.71):
        box((xx,y,-.183),(.06,.085,.094),black,.005)
    pipe((-.77,y*1.84,-.239),(.77,y*1.84,-.239),.005,iron)
for j in range(11):
    x=j*.15-.75
    tube([(x,-.153,-.122),(x,-.14,-.24),(x,.14,-.24),(x,.153,-.122)],.004,iron,6)
save("ward_strip")

# Curtain trolley and brass rings. Fabric mesh is displaced by a wind shader.
begin()
pipe((-1.39,0,0),(1.39,0,0),.024,steel,16)
for s in [-1,1]:
    x=1.31*s
    pipe((x,0,0),(x,0,.51),.013,iron)
    box((x,0,.498),(.13,.09,.022),iron)
for i in range(19):
    x=-1.26+i*.14
    tube([(x,.041*cos(j*pi/6),.065*sin(j*pi/6)-.022) for j in range(13)],.004,cu,6)
save("ward_rail")

# Transom with security bars and radiator. Origin on wall at floor.
begin()
box((0,-.038,1.776),(3.34,.075,1.87),black,.01)
for x in [-1.61,-.537,.537,1.61]:
    box((x,-.1,1.78),(.078,.13,1.87),paint,.007)
    box((x,-.168,1.78),(.023,.014,1.85),steel)
for z in [.875,2.21,2.67]:
    box((0,-.095,z),(3.32,.14,.064),paint,.008)
for x in [i*.267 for i in range(-5,6) if i not in (-2,2)]:
    pipe((x,-.177,.89),(x,-.177,2.67),.012,iron)
box((0,-.153,.828),(3.56,.33,.082),oak,.011)
for i in range(21):
    x=(i-10)*.105
    box((x,-.177,.414),(.082,.167,.56),ivory,.026)
    box((x,-.263,.421),(.028,.007,.424),iron)
for z in (.19,.65):
    pipe((-1.27,-.169,z),(1.28,-.169,z),.04,iron)
for s in [-1,1]:
    pipe((s*1.24,-.17,.68),(s*1.24,-.17,0),.027,cu)
    pipe((s*1.24,-.17,.641),(s*1.24,-.17,.726),.049,red)
save("ward_window")

# Galvanised pipes and braided cables. Span = 1m along X.
begin()
for z,r,mat in [(0,.035,iron),(.086,.021,cu),(.143,.013,black)]:
    pipe((-.5,-.07,z),(.5,-.07,z),r,mat,16)
    for x in [-.434,.434]:
        pipe((x-.012,-.07,z),(x+.012,-.07,z),r+.008,steel,12)
for x in (-.434,.434):
    box((x,-.031,.06),(.05,.048,.283),iron)
    box((x,-.112,.055),(.027,.01,.226),cu)
    for z in [-.045,.155]:bolt(x,.118,z)
tube([(-.435+.87*i/18,-.066,-.045-.128*sin(i*pi/18)) for i in range(19)],.009,black,8)
save("service_runs")

# Riveted kick guard, inset inspection grid and mortise plate. Each face is
# mounted relative to the centre of a door, not relative to its hinge.
begin()
box((0,-.006,-.89),(.884,.015,.297),paint,.005)
for z in (-1.01,-.77):
    for i in range(-3,4): bolt(i*.132,.014,z)
for x in [-.392,.392]:
    box((x,-.008,.127),(.042,.021,1.716),iron,.004)
    box((x,-.02,.127),(.008,.005,1.716),cu)
for z in [-.707,.982,.097]:
    box((0,-.008,z),(.785,.021,.042),iron,.004)
    box((0,-.02,z),(.785,.005,.008),cu)
box((0,-.009,.54),(.486,.024,.39),iron,.012)
box((0,-.024,.54),(.454,.01,.352),cu)
box((0,-.031,.54),(.415,.006,.317),black)
for i in range(-3,4):
    box((0,-.04,.54+i*.043),(.409,.026,.013),paint)
for x in [-.145,0,.145]:
    box((x,-.057,.54),(.013,.011,.32),iron)
for x in [-.22,.22]:
    for z in [.37,.71]:bolt(x,.03,z)
box((.321,-.012,-.113),(.082,.025,.239),cu,.008)
for z in [-.21,-.016]: bolt(.321,.025,z)
pipe((.321,-.026,-.158),(.321,-.043,-.158),.023,black,16)
pipe((.321,-.043,-.158),(.321,-.046,-.158),.016,steel,16)
box((.321,-.047,-.158),(.004,.005,.02),black)
save("ward_face")

begin()
pipe((0,0,0),(0,-.06,0),.021,cu,16)
pipe((0,-.062,0),(-.158,-.062,0),.017,cu,16)
pipe((-.045,-.062,0),(-.147,-.062,0),.019,black,16)
pipe((-.153,-.062,0),(-.16,-.062,0),.021,steel,16)
save("ward_handle")

# Two shelves of folded buff case files, with uneven tabs and ink labels.
begin()
for i in range(9):
    x = (i-4)*.048
    h = .224+.018*sin(i*4.62)
    box((x,0,h*.5),(.044,.266,h),ivory,.003)
    box((x,-.135,h*.5),(.045,.008,h+.006),[oak,paint,red,iron][i%4],.002)
    box((x,-.14,h-.065),(.031,.002,.093),ivory)
    for j in range(4):
        box((x,-.142,h-.04-j*.014),(.019,.002,.004),black)
    pipe((x,-.136,.034),(x,-.142,.034),.009,cu,12)
    pipe((x,-.142,.034),(x,-.144,.034),.006,black,12)
save("ward_files")

# The isolation gate is see-through at eye height. It swings about the left jamb.
begin()
for x in [-.476,.476]:
    box((x,0,1.14),(.069,.069,2.235),iron,.008)
    box((x,-.036,1.14),(.011,.007,2.19),cu)
for h in [.06,1.12,2.214]:
    box((0,0,h),(.92,.069,.082),iron,.007)
box((0,0,.59),(.91,.041,1.02),paint,.008)
for x in [-.363,.363]:
    box((x,-.024,.586),(.025,.02,.83),iron)
    for z in [.21,.96]:bolt(x,.036,z)
for z in [.174,.998]:
    box((0,-.024,z),(.754,.021,.024),iron)
for x in range(-4,5):
    pipe((x*.094,0,1.14),(x*.094,0,2.2),.012,steel,12)
    for h in [1.249,2.1]:
        pipe((x*.094,0,h-.021),(x*.094,0,h+.021),.016,cu,12)
for z in [1.25,2.1]:
    box((0,0,z),(.93,.026,.022),iron)
for s in [-1,1]:
    box((.327,.038*s,1.029),(.132,.029,.257),cu,.007)
    pipe((.327,.052*s,.973),(.327,.062*s,.973),.028,black,16)
    box((.327,.064*s,.968),(.006,.01,.022),steel)
    box((-.062,.026*s,.671),(.493,.019,.301),iron,.014)
    box((-.062,.037*s,.671),(.468,.008,.276),ivory,.012)
save("isolation_gate")

begin()
# Nurse's case file cabinet. Hollow top drawer, two lower card bins, open shelves.
for s in [-1,1]:
    box((s*.536,0,1.),(.052,.56,1.98),paint,.005)
    box((s*.536,-.282,1.),(.018,.014,1.92),cu)
    box((s*.48,0,.056),(.09,.47,.112),black)
box((0,.259,1.),(1.07,.034,1.95),iron)
for z in [.124,.473,.796,1.032,1.376,1.684,1.998]:
    box((0,0,z),(1.09,.552,.034),iron,.006)
    box((0,-.281,z),(1.05,.017,.012),cu)
for z in [.296,.634]:
    for s in [-1,1]:
        x=s*.254
        box((x,-.25,z),(.498,.063,.29),paint,.009)
        box((x,-.29,z+.054),(.213,.019,.082),cu)
        box((x,-.301,z+.054),(.193,.007,.059),ivory)
        for i in range(2):
            box((x,-.305,z+.05+i*.014),(.126-.02*i,.003,.004),oak)
        tube([(x-.075,-.28,z-.046),(x-.075,-.341,z-.046),(x+.075,-.341,z-.046),(x+.075,-.28,z-.046)],.012,steel)
save("duty_cabinet")

begin()
# Centre of the drawer front lies at y = .913 m in the cabinet.
box((0,0,-.082),(.982,.498,.018),oak)
box((0,.242,-.014),(.98,.021,.151),oak)
for side in [-1,1]:
    box((.482*side,0,-.014),(.02,.49,.151),oak)
    x = .375*side
    tube([(x-.074,-.285,0),(x-.074,-.342,0),(x+.074,-.342,0),(x+.074,-.285,0)],.012,cu)
box((0,-.265,0),(1.002,.054,.189),red,.007)
box((0,-.298,0),(.521,.019,.104),cu)
box((0,-.309,0),(.495,.008,.083),ivory)
for i in range(5):
    box((-.303+i*.009,.004,-.07+i*.004),(.208,.273,.004),ivory)
save("duty_tray")

begin()
# A brass bow key on a vermilion enamel tag, lying along X.
tube([(-.05+.032*cos(i*pi/12),.032*sin(i*pi/12),.008) for i in range(25)],.006,cu)
pipe((-.021,0,.008),(.094,0,.008),.006,cu,12)
for x in [.064,.086]:
    box((x,-.012,.008),(.012,.028,.009),cu)
box((-.141,0,.007),(.122,.077,.009),red,.006)
box((-.141,0,.012),(.104,.064,.003),ivory)
save("duty_key")
