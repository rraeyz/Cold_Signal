"""Blender -b -P tools/model_shift.py. Dimensions in metres, facing -Y."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from infirmary_parts import (begin,save,box,pipe,tube,bolt,iron,paint,cu,steel,
                             black,ivory,red,amber,white,oak,pi,sin,cos)

begin()
# Recessed enamel dispensary with three sizes of labelled bottles.
box((0,-.018,.45),(1.47,.035,.90),iron)
for x in [-.718,0,.718]:
    box((x,-.11,.45),(.034,.22,.9),paint)
for j in range(4):
    z=.015+.29*j
    box((0,-.112,z),(1.46,.224,.029),paint)
    box((0,-.228,z), (1.46,.009,.009),cu,0)
    if j==3: break
    for i in range(12):
        if (i,j) in [(4,1),(8,0),(9,0),(11,2)]:continue
        x=(i-5.5)*.112+(-.02 if i<6 else .02)
        y=-.13+.022*sin(i*7+j)
        h=[.119,.173,.144][(i//3+j)%3]
        a=z+.015
        for low,high,r,m in [(0,h,.045,[oak,paint,ivory,black][(i//4+j)%4]),
                             (.025,.083,.046,white),(h,h+.03,.022,cu),
                             (h+.03,h+.053,.027,red if j==1 else black)]:
            pipe((x,y,a+low),(x,y,a+high),r,m,12)
        box((x,y-.046,a+.056),(.043,.003,.014),red if j else black,0)
save("dispensary")

begin()
# Modular suspended lattice, side rails, insulated steam pipes and cable loop.
for y in [-.17,.17]:
    for z in [-.038,-.302]:
        box((0,y,z),(4,.048,.047),paint)
        box((0,y,z-.024),(4,.08,.009),steel,0)
    for i in range(16):
        x=i*.25-2
        pipe((x,y,-.05),(x+.25,y,-.29),.017,iron,6)
        pipe((x+.25,y,-.29),(x+.25,y,-.05),.013,cu,6)
for y,r,m in [(0,.067,red),(-.108,.029,cu),(.105,.026,steel)]:
    pipe((-2,y,-.17),(2,y,-.17),r,m)
    for x in [-1.82,-.63,.65,1.82]:
        pipe((x-.025,y,-.17),(x+.025,y,-.17),r+.013,iron)
for x in [-1.85,-.64,.65,1.85]:
    box((x,0,-.288),(.045,.34,.026),steel)
for i in range(3):
    tube([(-2+j/8,-.08+.061*i,-.256-(.092+i*.051)*abs(sin(j*pi/16))) for j in range(33)],.012,black,6)
save("service_truss")

begin()
# Twin-sided porcelain wayfinder. Origin at lettering centre.
box((0,0,0),(1.85,.113,.407),iron,.021)
for side in [-1,1]:
    box((0,.059*side,0),(1.786,.01,.352),ivory)
    box((0,.067*side,0),(1.756,.01,.321),paint)
    for x in [-.71,.71]:
        pipe((x,0,.18),(x,0,.63),.015,steel)
        bolt(x,.072,.13)
    box((0,.08*side,.179),(1.67,.028,.018),white)
save("hanging_sign")

begin()
# Art deco brass sconce, ribbed opaline glass.
pipe((0,0,0),(0,-.056,0),.115,oak,24)
pipe((0,-.054,0),(0,-.211,0),.024,cu)
for z,r,h,m in [(-.128,.084,.12,cu),(-.06,.114,.035,iron),(-.04,.101,.232,ivory),
                (.192,.106,.021,cu),(.21,.066,.043,iron),(.25,.026,.032,cu)]:
    pipe((0,-.192,z),(0,-.192,z+h),r,m,24)
for i in range(12):
    x,y=.102*sin(i*pi/6),-.192+.102*cos(i*pi/6)
    pipe((x,y,-.041),(x,y,.199),.005,cu,6)
save("opal_light")

begin()
# Switchboard: two ranks of ceramic terminals and drooping patch leads.
box((0,-.042,.54),(1.55,.084,1.08),iron,.016)
for x in [-.76,.76]:
    box((x,-.079,.54),(.04,.062,1.08),oak)
for j in range(3):
    z=.174+j*.35
    box((0,-.091,z),(1.46,.025,.312),paint)
    for i in range(12):
        x=(i-5.5)*.117
        box((x,-.11,z+.091),(.09,.009,.036),ivory,0)
        pipe((x,-.1,z),(x,-.148,z),.035,steel,10)
        pipe((x,-.149,z),(x,-.159,z),.022,black,10)
        box((x,-.116,z-.091),(.03,.027,.02),amber if (i+j)%5==0 else black,0)
for i in range(9):
    x=(i-5.5)*.117
    tube([(x+.351*t/16,-.155-(.082+.022*(i%3))*sin(t*pi/16),
           .874-.35*(i%2)-.35*(2-i%2)*t/16-.29*sin(t*pi/16)) for t in range(17)],
         .011,[red,black,cu][i%3],6)
save("patch_leads")

begin()
# Packing tray of numbered folders; scaled to spare width of each rack.
box((0,0,.018),(.48,.33,.036),oak)
for i in range(7):
    x=(i-3)*.065
    h=[.24,.268,.221][i%3]
    box((x,0,h/2+.034),(.062,.301,h),[paint,red,iron,oak][i%4])
    box((x,-.153,h-.032),(.049,.007,.073),ivory,0)
    box((x,-.158,h-.016),(.032,.004,.01),black,0)
    pipe((x,-.15,.089),(x,-.16,.089),.013,steel,8)
save("ledger_tray")

begin()
# Folded hospital linen, rolled edges and woven bands.
for i in range(4):
    x=.015*sin(i*2)
    y=.009*cos(i*2)
    z=.036+.067*i
    color=[ivory,paint,ivory,white][i]
    box((x,y,z),(.48,.323,.07),color,.027)
    for side in [-1,1]:
        pipe((x+side*.203,y-.131,z),(x+side*.203,y+.131,z),.037,color,14)
    for j in [-.159,-.128]:
        box((x+j,y,z+.035),(.014,.269,.002),red,0)
        box((x+j,y-.161,z),(.014,.003,.028),red,0)
    box((x,y-.162,z-.006),(.39,.002,.005),oak,0)
save("folded_linen")
