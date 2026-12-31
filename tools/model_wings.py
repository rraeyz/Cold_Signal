"""blender -b -P tools/model_wings.py. x across, -y toward player, z up."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from infirmary_parts import *

# An iron partition with ribbed privacy glazing. The booth uses a low
# transaction slot, writing ledge and overhead sign in place of the glass.
for booth in [False, True]:
    begin()
    for x in [-1,0,1]:
        box((x,0,1.22),(.056,.11,2.44),paint,.008)
        box((x,0,.09),(.09,.14,.18),iron)
        for z in [.18,1.02,2.32]:
            box((x,0,z),(.062,.117,.045),cu)
    for z in [.07,1.01,2.1,2.44]:
        box((0,0,z),(2.06,.104,.082),iron,.008)
    for x in [-.5,.5]:
        box((x,0,.55),(.96,.07,.94),paint)
        for i in range(10):
            box((x+(i-4.5)*.089,0,.56),(.024,.084,.77),iron,.007)
        for z in [.17,.93]:
            box((x,0,z),(.9,.089,.023),cu)
        for i in range(5):
            box((x+(i-2)*.18,0,2.27),(.018,.05,.31),paint)
        if booth:
            for i in range(9):
                xx=x+(i-4)*.106
                pipe((xx,0,1.36),(xx,0,2.1),.011,steel,8)
            box((x,0,1.36),(.97,.061,.042),cu)
        else:
            box((x,0,1.56),(.95,.044,1.05),ivory)
            for i in range(15):
                box((x+(i-7)*.059,0,1.56),(.012,.049,1.03),white,0)
            box((x,0,1.84),(.95,.063,.035),paint)
    if booth:
        box((0,-.03,1.035),(2.08,.57,.07),oak,.012)
        box((0,-.31,1.037),(2.04,.02,.023),cu)
        box((0,-.06,2.25),(1.39,.044,.254),cu)
        box((0,-.085,2.25),(1.354,.014,.221),paint)
    save("intake_grille" if booth else "fluted_wall")

# Three ventilated staff lockers. Different key tags, recessed latch, feet.
begin()
box((0,0,1.04),(1.47,.51,1.9),iron,.017)
for z in [.12,1.98]:
    box((0,0,z),(1.51,.555,.076),paint,.009)
for x in [-.68,.68]:
    for y in [-.22,.22]:
        box((x,y,.05),(.074,.064,.1),iron)
for j,x in enumerate([-.48,0,.48]):
    box((x,-.26,1.045),(.466,.031,1.79),paint,.011)
    for z in [.34,1.59]:
        for i in range(5):
            box((x,-.278,z+.036*i),(.26,.008,.019),black,0)
            box((x,-.284,z+.036*i+.008),(.27,.02,.012),iron)
        box((x-.22,-.281,z),(.022,.02,.108),steel)
    box((x,-.278,1.828),(.17,.016,.069),cu)
    box((x,-.288,1.828),(.14,.008,.053),ivory if j!=1 else red)
    box((x+.155,-.275,1.05),(.1,.016,.215),black)
    tube([(x+.15,y,z) for y,z in [(-.28,.99),(-.33,1),(-.33,1.12),(-.28,1.13)]],.013,steel)
    bolt(x+.155,.284,.966)
save("shift_lockers")

begin()
for x in [-.68,.68]:
    tube([(x,y,z) for y,z in [(-.2,.023),(-.16,.4),(.16,.4),(.2,.023)]],.032,paint)
    for y in [-.2,.2]:
        pipe((x,y,0),(x,y,.056),.041,black)
pipe((-.68,0,.375),(.68,0,.375),.033,iron)
for i in range(5):
    y=(i-2)*.092
    box((0,y,.443),(1.77,.085,.049),oak,.01)
    for x in [-.68,.68]:
        pipe((x,y,.467),(x,y,.47),.009,steel,8)
save("slat_seat")

# Recessed motor control centre. A separate wheel mesh shares the spindle.
def disc(x,d,z,r,depth,material):
    pipe((x,-d,z),(x,-d-depth,z),r,material,32)

begin()
box((0,0,1.05),(1.23,.61,2.1),iron,.025)
box((0,-.297,1.08),(1.16,.041,1.89),paint,.015)
for x in [-.58,.58]:
    for z in [.32,1.83]:
        box((x,-.32,z),(.059,.064,.152),steel)
for x in [-.28,.28]:
    z=1.69
    for d,r,m in [(.317,.218,black),(.342,.195,cu),(.361,.181,ivory)]:
        disc(x,d,z,r,.023,m)
    for i in range(21):
        a=i*pi/20
        tube([(x+r*cos(a),-.389,z+r*sin(a)) for r in [.151,.121 if i%5==0 else .139]],.005,red if i<4 else black,6)
    pipe((x,-.396,z),(x+.14*sin(x*2),-.396,z+.11),.008,red)
    disc(x,.39,z,.032,.01,black)
    for i in range(7):
        box((x,-.323,.24+i*.053),(.417,.019,.032),black)
        box((x,-.341,.251+i*.053),(.432,.058,.015),steel)
    for sign in [-1,1]:
        xx=x+sign*.103
        pipe((xx,0,2.1),(xx,0,2.48),.036,cu)
        for i in range(6):
            pipe((xx,0,2.14+i*.051),(xx,0,2.169+i*.051),.069,ivory)
for x in [-.427,.427]:
    for i in range(4):
        disc(x,.319,.84+.145*i,.056,.04,black)
        disc(x,.36,.84+.145*i,.041,.021,[red,amber,paint,steel][i])
for z in [.653,1.379]:
    box((0,-.324,z),(1.08,.025,.031),steel)
disc(0,.315,1.04,.23,.039,black)
disc(0,.354,1.04,.17,.029,cu)
disc(0,.38,1.04,.06,.106,iron)
save("breaker_bank")

begin()
tube([(.255*cos(i*pi/24),0,.255*sin(i*pi/24)) for i in range(49)],.025,red,10)
for i in range(5):
    a=i*2*pi/5
    pipe((0,0,0),(.251*cos(a),0,.251*sin(a)),.019,red)
disc(0,-.055,0,.064,.114,red)
disc(0,.058,0,.039,.013,steel)
disc(0,0,.252,.024,.12,black)
disc(0,.12,.252,.025,.024,amber)
save("isolator_wheel")

# Water circulating pump with pressure vessel, return bends and brass flanges.
begin()
box((0,0,.103),(1.96,.86,.206),iron,.029)
for x in [-.64,.64]:
    box((x,0,.266),(.163,.71,.18),steel)
for a,b,r,m in [(-.91,.91,.362,paint),(-.64,-.58,.388,cu),(.59,.65,.388,cu),(-.955,-.91,.291,iron),(.91,.955,.291,iron)]:
    pipe((a,0,.653),(b,0,.653),r,m,40)
for x in [-.63,.63]:
    tube([(x,0,1),(x,0,1.49),(x*.85,0,1.6),(x*.69,0,1.6)],.083,cu)
    for z in [1.04,1.13]:
        pipe((x,0,z),(x,0,z+.058),.139,iron)
pipe((-.44,0,1.6),(.44,0,1.6),.241,iron,24)
for i in range(13):
    x=(i-6)*.058
    pipe((x,0,1.6),(x+.031,0,1.6),.284,paint,24)
for x in [-.81,.81]:
    disc(x,.28,.65,.192,.126,iron)
    disc(x,.41,.65,.138,.026,steel)
    for i in range(8):
        bolt(x+.163*cos(i*pi/4),.41,.65+.163*sin(i*pi/4))
    tube([(x,-.431,.65),(x,-.51,.65),(x,-.51,.28)],.047,cu)
disc(0,.36,.653,.183,.052,cu)
disc(0,.41,.653,.162,.024,ivory)
pipe((0,-.44,.653),(.07,-.44,.757),.009,black)
save("circulation_pump")
# Paired wall mailboxes. The paper is a separate moving object in Godot.
begin()
box((0,0,0),(.69,.183,.433),iron,.012)
for x in [-.166,.166]:
    box((x,-.096,0),(.317,.021,.399),paint,.009)
    box((x,-.11,.093),(.26,.012,.063),black)
    box((x,-.129,.129),(.274,.059,.014),cu)
    box((x,-.111,-.029),(.21,.014,.094),cu)
    box((x,-.119,-.029),(.195,.008,.08),ivory)
    pipe((x,-.11,-.13),(x,-.129,-.13),.025,cu,24)
    box((x,-.131,-.13),(.005,.007,.023),black)
    for z in [-.13,.08]:
        box((x-.147,-.112,z),(.017,.014,.048),steel)
for z in [-.209,.209]:
    box((0,-.108,z),(.686,.027,.012),cu)
save("tenement_mail")

# Carved walnut leaves. Brass pin hinges run along the outer stile.
begin()
for x in [-.272,.272]:
    box((x,0,.948),(.051,.069,1.896),oak,.009)
    for z in [.09,.37,1.57,1.86]:
        box((x,0,z),(.057,.076,.042),cu)
    pipe((x,0,1.88),(x,0,1.95),.021,cu)
    pipe((x,0,1.935),(x,0,1.969),.031,oak)
for z in [.19,1.45,1.83]:
    box((0,0,z),(.51,.064,.065),oak,.008)
box((0,0,.82),(.51,.032,1.23),ivory)
for x in [-.22,.22]:
    box((x,0,.82),(.014,.039,1.155),cu)
for z in [.25,1.39]:
    box((0,0,z),(.444,.039,.016),cu)
for i in range(5):
    x=(i-2)*.096
    for y in [-.024,.024]:
        tube([(x,y,1.47),(x-.048,y,1.63),(x,y,1.8),(x+.048,y,1.63),(x,y,1.47)],.01,oak,8)
for s in [-1,1]:
    for i in range(4):
        r=.194-i*.044
        tube([(0,.023*s,.82-r*2),(-r,.023*s,.82),(0,.023*s,.82+r*2),(r,.023*s,.82),(0,.023*s,.82-r*2)],.007,oak if i%2==0 else cu,8)
save("walnut_leaf")
