"""Mert's shortwave repair bench, metres. Rebuild with blender -b -P tools/model_karasu_lab.py."""
from math import sin, cos, tau, pi
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, disc, finish, bm

mesh.name = obj.name = "Shortwave"
wood = finish("Waxed oak", (.205,.104,.05))
edge = finish("Edge band", (.32,.163,.064))
paint = finish("Service green", (.058,.135,.113),.13)
cream = finish("Enamel", (.54,.475,.327),.1)
tin = finish("Dull aluminium", (.3,.304,.282),.71)
brass = finish("Brass", (.48,.276,.083),.68)
black = finish("Bakelite", (.018,.019,.016),.08)
rubber = finish("Insulation", (.009,.008,.008))
red = finish("Test lead", (.36,.018,.01))
card = finish("Fibreboard", (.31,.195,.117))
paper = finish("Paper", (.61,.51,.33))
blue = finish("Blueprint", (.047,.12,.164))


def dial(x,y,z,r,mat=black):
    pipe((x,y,z),(x,y-.006,z),r*1.2,tin,24)
    pipe((x,y-.006,z),(x,y-.029,z),r,mat,24)
    box((x,y-.03,z+r*.6),(.002,.001,r*.73),cream,0)


def cord(points, radius, mat):
    # Cubic Bezier segments, repeated endpoint at the solder joint.
    for i in range(0,len(points)-1,3):
        a,b,c,d = points[i:i+4]
        prev = a
        for j in range(1,15):
            t = j/14
            s = 1-t
            q = tuple(s**3*a[k]+3*s*s*t*b[k]+3*s*t*t*c[k]+t**3*d[k] for k in range(3))
            pipe(prev,q,radius,mat,8)
            prev = q


box((0,0,.735),(3.52,.62,.05),wood,.007)
box((0,-.308,.735),(3.52,.012,.046),edge)
for x in (-1.27,1.27):
    box((x,0,.369),(.85,.56,.69),paint,.006)
    for i in range(4):
        z = .122+i*.166
        box((x,-.288,z),(.818,.023,.156),paint)
        box((x,-.302,z),(.13,.012,.055),brass)
        box((x,-.31,z),(.114,.003,.038),card)
        for u in (-1,1):
            box((x+.2*u,-.318,z),(.012,.048,.012),tin)
        box((x,-.341,z),(.41,.013,.013),tin)
# Slotted tool backboard, hanging test leads, keyed cutters.
box((-1.292,.286,1.52),(.85,.037,1.46),wood)
for i in range(15):
    box((-1.292,.259,.875+.092*i),(.835,.022,.076),card)
for i in range(5):
    x = -1.586+i*.128
    pipe((x,.25,2.06),(x,.189,2.06),.008,brass)
    mat = [rubber,red,rubber,paint,rubber][i]
    bottom = 1.28+.12*sin(i*3.)
    cord([(x-.036,.207,1.86),(x-.094,.195,2.14),(x+.086,.206,2.14),(x+.047,.197,1.85),
          (x+.04,.187,bottom),(x-.058,.169,bottom),(x-.036,.207,1.86)],.007,mat)
    pipe((x+.026,.183,bottom+.13),(x+.036,.177,bottom+.037),.014,mat)
    pipe((x+.036,.177,bottom+.037),(x+.04,.175,bottom),.003,tin)
box((-1.285,.153,1.26),(.87,.26,.028),wood)
for i in range(7):
    x = -1.626+i*.073
    h = .118+i%3*.032
    disc(x,.143,1.274,.032,h,[paint,brass,red,cream][i%4])
    disc(x,.143,1.274+h,.033,.015,black)
# Parts bins and pliers tray.
box((-1.309,.006,.989),(.834,.418,.458),paint,.009)
for i in range(4):
    for j in range(4):
        x,z = -1.61+i*.201,.829+j*.105
        box((x,-.214,z),(.189,.04,.094),black)
        box((x,-.235,z),(.167,.02,.081),[paint,paint,card][(i+j)%3])
        box((x,-.246,z),(.102,.004,.032),paper)
        box((x,-.253,z-.019),(.109,.017,.009),tin)

# Bench oscilloscope. The phosphor surface is a separate shader in the game.
box((-.425,.004,.941),(.666,.408,.35),paint,.012)
box((-.425,-.201,.941),(.654,.024,.336),cream,.006)
box((-.529,-.219,.948),(.375,.028,.276),black,.01)
for i in range(2):
    for j in range(3):
        dial(-.265+.092*i,-.214,.858+.094*j,.033 if i else .024)
for i in range(7):
    dial(-.688+i*.049,-.216,.791,.008,red if i==1 else black)
for i in range(14):
    box((-.68+i*.028,.032,1.117),(.011,.213,.002),black,0)
cord([(-.639,-.239,.79),(-.606,-.426,.732),(-.407,-.397,.808),(-.288,-.32,.77),
      (-.124,-.282,.76),(-.17,-.18,.728),(-.173,-.246,.855)],.004,red)
# Receiver rack with two analogue gauges, selector, heat vents.
for unit in range(2):
    z = .854+.194*unit
    box((.38,.012,z),(.836,.386,.188),black,.008)
    box((.38,-.189,z),(.813,.022,.17),tin)
    for x in (.067,.234):
        box((x,-.204,z+.018),(.142,.014,.089),black)
        box((x,-.212,z+.02),(.127,.004,.07),cream)
        for j in range(11):
            a = -.96+j*.19
            pipe((x+.056*sin(a),-.217,z-.013+.056*cos(a)),
                 (x+.062*sin(a),-.217,z-.013+.062*cos(a)),.001,black,6)
        pipe((x,-.219,z-.009),(x-.023,-.219,z+.044),.0016,red)
    dial(.414,-.203,z,.055)
    for j in range(9):
        box((.56,-.202,z-.056+j*.014),(.11,.006,.006),black,0)
    for j in range(2):
        dial(.701,-.204,z-.04+j*.08,.021)
# Reel deck, bridge and head block. Reels are exported with independent pivots.
box((1.301,.034,1.158),(.796,.334,.796),wood,.014)
box((1.301,-.147,1.158),(.767,.046,.766),black)
box((1.301,-.176,.901),(.745,.028,.227),tin)
for i in range(6):
    box((1.138+i*.063,-.205,.915),(.057,.042,.114),black if i!=5 else red,.005)
for x in (1.034,1.56):
    dial(x,-.191,.903,.054)
    pipe((x,-.163,1.099),(x,-.233,1.099),.024,tin)
box((1.3,-.198,1.081),(.27,.081,.098),paint,.008)
cord([(1.018,-.205,1.3),(.9,-.205,1.02),(1.173,-.205,1.04),(1.304,-.205,1.044),
      (1.6,-.205,1.04),(1.677,-.205,1.02),(1.593,-.205,1.304)],.005,card)
# A row of indexed repair log binders above the tape transport.
box((1.294,.134,1.742),(.87,.329,.028),wood)
for i in range(12):
    x = .925+i*.066
    h = .29+.028*cos(i*5.)
    box((x,.135,1.756+h/2),(.061,.24,h),[blue,paint,card,red,wood][(i//3)%5])
    box((x,.012,1.756+h*.7),(.046,.008,.069),paper)
    pipe((x,.016,1.814),(x,.005,1.814),.009,black)
for x in (.948,1.635):
    box((x,.296,1.453),(.042,.034,1.336),wood)
    box((x,.31,1.453),(.043,.056,1.336),wood)

bm.normal_update()
bm.to_mesh(mesh)
bm.free()
import karasu_fittings as kit
for i,x in enumerate((1.119,1.486)):
    kit.bm = kit.bmesh.new()
    reel = bpy.data.meshes.new("Spool")
    rotor = bpy.data.objects.new(["Feed","Takeup"][i],reel)
    bpy.context.collection.objects.link(rotor)
    rotor.location = (x,-.221,1.337)
    for mat in mesh.materials:
        reel.materials.append(mat)
    pipe((0,.021,0),(0,-.008,0),.129 if not i else .087,wood,48)
    pipe((0,.024,0),(0,-.019,0),.069,tin,48)
    pipe((0,-.021,0),(0,-.038,0),.03,black,24)
    for k in range(48):
        a,b = k*tau/48,(k+1)*tau/48
        pipe((.158*cos(a),-.014,.158*sin(a)),(.158*cos(b),-.014,.158*sin(b)),.012,tin,8)
        if k%16==0:
            for n in range(-2,3):
                u = a+n*.12
                pipe((.053*cos(u),-.014,.053*sin(u)),(.155*cos(u),-.014,.155*sin(u)),.012,tin,8)
    kit.bm.normal_update()
    kit.bm.to_mesh(reel)
    kit.bm.free()
output = Path(__file__).resolve().parents[1] / "assets/original/karasu_lab.glb"
bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB", export_yup=True)
