"""1970s Karasu isolation cot, modelled in metres. blender -b -P tools/model_karasu_cot.py"""
from math import sin, cos, pi, exp, copysign
from pathlib import Path
from mathutils.noise import noise
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, disc, finish, bm

obj.name = mesh.name = "Cot04"
enamel = finish("Old ivory",(.54,.482,.344),.17)
rubber = finish("Caster rubber",(.012,.014,.012),0,.8)
steel = finish("Nickel",(.32,.343,.302),.75,.27)
oxide = finish("Oxide",(.125,.055,.021),.23,.66)
duck = finish("Ticking",(.337,.32,.253),0,.82)
cotton = finish("Cotton",(.586,.557,.433),0,.91)
wool = finish("Hospital wool",(.061,.137,.119),0,.95)
hem = finish("Washed stripe",(.256,.297,.224),0,.92)
label = finish("Number plate",(.028,.064,.063),.18)

def bar(a,b,r,mat):
    pipe(a,b,r,mat,12)

def line(points,r,mat):
    for a,b in zip(points,points[1:]):
        bar(a,b,r,mat)

for side in (-1,1):
    # Tubular head and foot boards with swept corners.
    x=side*1.01
    top=1.16 if side>0 else .946
    for sign in (-1,1):
        y=sign*.44
        bar((x,y,.145),(x,y,top-.09),.022,enamel)
        for z in (.154,.45,.535):
            disc(x,y,z,.027,.022,steel)
        line([(x,sign*(.35+.09*cos(i*pi/20)),top-.09+.09*sin(i*pi/20))
              for i in range(11)],.022,enamel)
        for dx in (-.018,.018):
            box((x+dx,y+.012,.104),(.008,.041,.104),steel)
        for r,w,m in [(.062,.032,rubber),(.041,.034,steel),(.013,.054,oxide)]:
            bar((x-w/2,y+.017,.062),(x+w/2,y+.017,.062),r,m)
    for z,r in ((top,.022),(.55,.015),(.354,.013)):
        w=.35 if z==top else .44
        bar((x,-w,z),(x,w,z),r,enamel)
    for i in range(-4,5):
        y=i*.087
        bar((x,y,.55),(x,y,top),.009,enamel)
        disc(x,y,.55,.012,.022,oxide)
    y=.426*side
    box((0,y,.49),(2.02,.043,.067),enamel)
    bar((-.9,y,.39),(.9,y,.39),.015,steel)
    for s in (-1,1):
        bar((s*.87,y,.39),(s*.97,y,.49),.014,steel)
for i in range(14):
    box((-.91+.14*i,0,.497),(.072,.84,.018),steel,0)
box((0,0,.598),(1.975,.865,.169),duck,.063)
for y in (-.426,.426):
    for z in (.553,.635):
        bar((-.94,y,z),(.94,y,z),.004,cotton)

# Enamel ward number plate, with two rivets and raised numerals.
box((-1.043,0,.803),(.016,.31,.157),label,.008)
for y in (-.138,.138):
    bar((-1.054,y,.803),(-1.01,y,.803),.007,steel)
for y,z,w,h in [(.086,.803,.012,.098),(.027,.803,.012,.098),
                 (.057,.757,.066,.012),(.057,.849,.066,.012),
                 (-.088,.803,.012,.098),(-.056,.79,.074,.012),(-.025,.819,.012,.066)]:
    box((-1.053,y,z),(.005,w,h),cotton,.001)

def fabric(n,m,point,material):
    rows=[]
    for i in range(n+1):
        rows.append([bm.verts.new(point(i/n,j/m)) for j in range(m+1)])
    for i in range(n):
        for j in range(m):
            f=bm.faces.new((rows[i][j],rows[i+1][j],rows[i+1][j+1],rows[i][j+1]))
            f.smooth=True
            f.material_index=material(i,j)
    return rows

# Drawsheet and a compressed pillow. Both shells meet at the piping.
box((0,0,.681),(1.944,.857,.024),cotton,.012)
def pillow(u,v,sign):
    a,b=u*2-1,v*2-1
    loft=((1-a*a)*(1-b*b))**.52
    sink=.051*exp(-8*((a+.15)**2+(b-.18)**2))
    wrinkle=.008*sin(37*b+5*a)*abs(a)**3+.006*sin(42*a+3*b)*b**4
    return (.717+.228*a+.045*b,.31*b-.019*a,.742+.019*a+.005*cos(b*8)+loft*((.101-sink if sign>0 else -.042)+wrinkle))

for sign in (-1,1):
    fabric(32,42,lambda u,v:pillow(u,v,sign) if sign>0 else pillow(1-u,v,sign),lambda i,j:cotton)

# Blanket pulled diagonally towards the aisle, two woven bands around the end.
def drape(u,v):
    x=-.946+1.29*u+.082*u*sin(v*5.5+1)+.012*sin(15*v)
    y=-.753+1.278*v+.049*sin(u*6)+.022*sin(u*14)
    over=max(0,abs(y)-.396)
    theta=min(pi/2,over/.063)
    fall=max(0,over-.063*pi/2)
    z=.72+.019*(1-u)+.016*sin(14*x+7*y)*sin(4*y)+.006*cos(38*x-12*y)
    z+=.038*exp(-((u-.932)/.05)**2)+.038*exp(-((y-.14-.17*sin(x*3))/.115)**2)
    z-=.063*(1-cos(theta))+fall
    folds=(.019*sin(27*x+8*y)+.013*sin(53*x+5*y))*(1+fall*1.65)
    if over>0:
        y=copysign(.396+.063*sin(theta)+(folds+.043+fall*.075)*sin(theta)**2,y)
    return (x,y,z)

cloth=fabric(94,82,drape,lambda i,j:hem if i in (5,8,9,10,86,87) else wool)
for row in (cloth[0],cloth[-1]):
    line([v.co for v in row],.004,wool)

# Clamp-mounted IV pole, bottle cage and flexible line ending on the sheet.
x,y=.86,-.433
disc(x,y,.5,.014,1.50,steel)
disc(x,y,1.19,.022,.048,oxide)
bar((x,y-.16,1.98),(x,y+.12,1.98),.008,steel)
y-=.128
for dx in (-.046,.046):
    line([(x,y,1.98),(x+dx,y,1.89),(x+dx,y,1.71),(x,y,1.68)],.003,steel)
amber=finish("Amber bottle",(.127,.056,.014),.19,.19)
disc(x,y,1.7,.043,.18,amber)
disc(x,y,1.745,.044,.07,cotton)
disc(x,y,1.665,.017,.04,amber)
disc(x,y,1.65,.019,.018,rubber)
disc(x,y,1.55,.011,.077,duck)
line([(x,y,1.65),(x,y,1.55)]+[(x-.85*t*t,y+.36*t**3,1.55-1.61*t+.82*t*t)
                               for t in [i/36 for i in range(1,37)]],.0034,duck)
bm.normal_update()
bm.to_mesh(mesh)
bm.free()

# Bake wear, stains and contact darkening into the glTF vertex colours.
colors=mesh.color_attributes.new(name="Wear",type="FLOAT_COLOR",domain="POINT")
mesh.color_attributes.active_color=colors
for v in mesh.vertices:
    x,y,z=v.co
    grain=noise(v.co*67)
    mottling=noise(v.co*8)
    a=.83+.10*grain+.14*mottling
    stain=exp(-((x-.68)**2+(y-.07)**2)*32)*(.36+.19*mottling+.12*grain)
    if .69<z<.92 and abs(y)<.4:
        a*=1.-.26*exp(-((x-.45)*30)**2)
    if z<.3:
        a*=.62+z
    colors.data[v.index].color=(a*(1-.51*stain),a*(1-.78*stain),a*(1-stain),1.)

output=Path(__file__).resolve().parents[1]/"assets/original/karasu_cot.glb"
bpy.ops.export_scene.gltf(filepath=str(output),export_format="GLB",export_yup=True)
