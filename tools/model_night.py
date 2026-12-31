"""blender -b -P tools/model_night.py. Local z up, -y out from wall."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from infirmary_parts import *

# Cast transom and a fanlight with brass spokes. Glass occupies z=.78..2.68.
begin()
for x in [-1.22,1.22]:
    box((x,-.065,1.74),(.14,.13,2.04),oak,.012)
    box((x,-.141,1.74),(.09,.032,1.99),iron)
    box((x,-.16,1.74),(.014,.013,1.96),cu)
    for z in [.85,2.12,2.62]:
        box((x,-.117,z),(.178,.123,.056),cu)
for z,w,h in [(.735,2.75,.11),(2.71,2.69,.116),(2.117,2.34,.069)]:
    box((0,-.103,z),(w,.204,h),oak,.01)
    box((0,-.209,z),(w-.035,.009,.017),cu)
for x in [-.8,-.4,0,.4,.8]:
    box((x,-.081,1.447),(.058 if abs(x)==.4 else .026,.083,1.347),iron)
    if abs(x)==.4:
        box((x,-.124,1.447),(.015,.012,1.342),cu)
for z in [1.13,1.59,1.99]:
    box((0,-.071,z),(2.36,.046,.024),iron)
for r in [1,.89,.27]:
    tube([(1.196*r*cos(i*pi/48),-.088,2.12+.54*r*sin(i*pi/48)) for i in range(49)],.022 if r==1 else .012,cu if r!=1 else iron)
for i in range(1,12):
    a=i*pi/12
    pipe((0,-.07,2.12),(1.19*cos(a),-.07,2.12+.544*sin(a)),.014,iron)
for x in [-.373,.373]:
    box((x,-.141,1.28),(.056,.024,.14),cu)
    tube([(x,-.143,1.32),(x,-.194,1.32),(x,-.199,1.213)],.014,steel)
save("fanlight")

# 1950s relay cabinet with ceramic terminals and bundled patch cords.
begin()
box((0,0,0),(1.46,.115,1.96),iron,.02)
for x in [-.69,.69]:
    box((x,-.069,0),(.053,.081,1.92),paint)
    for i in range(13):bolt(x,.112,-.87+i*.145)
for i in range(6):
    z=.79-i*.315
    box((0,-.065,z),(1.295,.065,.301),paint if i%2 else iron,.008)
    for x in [-.59,.59]:
        tube([(x,y,z+h) for y,h in [(-.1,.1),(-.154,.092),(-.154,-.092),(-.1,-.1)]],.012,steel)
    for x in [-.449,-.285]:
        pipe((x,-.11,z),(x,-.147,z),.063,black,20)
        pipe((x,-.147,z),(x,-.16,z),.043,steel,20)
        box((x,-.162,z+.025),(.009,.006,.029),ivory)
    if i<2:
        box((.12,-.101,z),(.587,.014,.241),black)
    else:
        for j in range(9):
            x=-.137+j*.076
            for h in [-.043,.043]:
                pipe((x,-.102,z+h),(x,-.128,z+h),.026,cu if j%3 else ivory,10)
                pipe((x,-.128,z+h),(x,-.13,z+h),.016,black,10)
    for h in [-.063,.063]:
        pipe((.486,-.109,z+h),(.486,-.128,z+h),.024,amber if i%2 else red,12)
for i in range(7):
    pts=[]
    for j in range(21):
        t=j/20
        pts.append((-.137+.076*(i+(8-i*2)*t),-.126-(.055+.011*i)*sin(pi*t),.203-.315*(i%2+2*t)-(.21+.036*i)*sin(pi*t)))
    tube(pts,.009,[red,black,cu,ivory][i%4],7)
save("patchbay")

# Glazed public notice case with a hooded strip.
begin()
box((0,-.024,0),(2.16,.048,1.34),iron,.012)
box((0,-.054,0),(2.056,.021,1.237),oak)
for x in [-1.042,1.042]:
    box((x,-.063,0),(.056,.065,1.28),paint)
    for h in [-.53,.53]:bolt(x,.098,h)
for h in [-.643,.643]:
    box((0,-.063,h),(2.14,.069,.049),cu)
    box((0,-.096,h),(2.14,.014,.024),iron)
box((0,-.121,.705),(1.17,.231,.071),iron,.014)
pipe((-.51,-.182,.657),(.51,-.182,.657),.032,white)
save("bulletin")
