"""1970s open-reel bureau recorder, independent hubs and VU needles, dimensions in metres."""
from pathlib import Path
import sys
from math import sin,cos,pi,tau
sys.path.insert(0,str(Path(__file__).resolve().parent))
import karasu_fittings as kit
from karasu_fittings import bpy,box,pipe,finish,mesh,obj

obj.name=mesh.name='Recorder'
black=finish('Bakelite',(.012,.016,.017),.04,.47)
iron=finish('Blued gunmetal',(.038,.05,.051),.68,.38)
alu=finish('Brushed aluminium',(.42,.41,.36),.74,.34)
paint=finish('Hammered enamel',(.101,.154,.141),.32,.54)
cream=finish('Bone',(.76,.68,.49),.07,.5)
oxide=finish('Ferric tape',(.087,.03,.014),.18,.46)
red=finish('Record lacquer',(.68,.03,.011),.3,.36)
wood=finish('Walnut',(.13,.042,.014),.03,.5)
amber=finish('Tungsten',(.91,.46,.17),.05,.56)

def part(name,pos):
    kit.bm.normal_update()
    kit.bm.to_mesh(kit.mesh)
    kit.bm.free()
    kit.mesh=bpy.data.meshes.new(name)
    node=bpy.data.objects.new(name,kit.mesh)
    bpy.context.collection.objects.link(node)
    node.location=pos
    for mat in mesh.materials:
        kit.mesh.materials.append(mat)
    kit.bm=kit.bmesh.new()

def disc(x,z,y,r,d,m):
    pipe((x,-y,z),(x,-y-d,z),r,m,48)

def face(x,z,y,w,h,d,m,bevel=.001):
    box((x,-y,z),(w,d,h),m,bevel)

def screw(x,z,y):
    disc(x,z,y,.003,.001,alu)
    face(x,z,y+.001,.004,.001,.0004,black,0)

box((0,0,.196),(.516,.136,.392),iron,.008)
for side in [-1,1]:
    box((side*.263,0,.2),(.024,.159,.4),wood,.004)
    for y in [-.05,.05]:
        pipe((side*.2,y,0),(side*.2,y,.011),.015,black)
    face(side*.237,.373,.077,.016,.033,.018,black)
    face(side*.237,.373,.089,.011,.027,.007,alu)
face(0,.199,.069,.496,.372,.006,paint,.003)
face(0,.086,.074,.492,.139,.009,iron)
face(0,.17,.077,.487,.006,.005,alu)
for side in [-1,1]:
    for z in [.024,.142,.184,.372]:
        screw(side*.238,z,.08 if z<.18 else .073)
    x=.115*side
    disc(x,.277,.073,.103,.008,black)
    disc(x,.277,.081,.094 if side==-1 else .069,.01,oxide)
    disc(x,.277,.091,.036,.005,iron)
    disc(.164*side,.194,.073,.009,.02,alu)
    disc(.164*side,.194,.093,.007,.002,black)
    for i in range(2):
        xx=side*(.197-i*.046)
        disc(xx,.103,.08,.022,.002,cream)
        disc(xx,.103,.082,.02,.021,black)
        disc(xx,.103,.103,.016,.001,alu)
        face(xx,.114,.105,.002,.01,.001,iron)
    x=side*.058
    face(x,.102,.081,.106,.056,.008,black)
    face(x,.102,.086,.096,.047,.002,amber)
    for i in range(-12,13):
        a=i*.067
        def tick(r):return (x+r*sin(a),-.088,.065+r*cos(a))
        pipe(tick(.044 if i%4 else .041),tick(.049),.0005,red if i>7 else iron,6)
face(0,.192,.092,.201,.053,.039,black,.006)
face(0,.192,.113,.191,.043,.003,alu)
face(0,.192,.116,.129,.02,.003,iron)
for i in range(7):
    face((i-3)*.029,.043,.091,.026,.023,.024,red if i==6 else cream,.002)
    face((i-3)*.029,.047,.104,.012,.003,.001,black)
for i in range(11):
    face(.132+i*.008,.043,.08,.003,.028,.003,black)
disc(-.203,.045,.081,.009,.003,black)
disc(-.203,.045,.084,.006,.002,red)
for side in [-1,1]:
    part('ReelL' if side<0 else 'ReelR',(side*.115,-.096,.277))
    disc(0,0,0,.036,.005,alu)
    disc(0,0,.005,.018,.004,black)
    disc(0,0,.009,.009,.008,alu)
    for i in range(6):
        a=i*tau/6
        def p(r,t):return (r*cos(a)-t*sin(a),-.002,r*sin(a)+t*cos(a))
        verts=kit.bmesh.ops.create_cube(kit.bm,size=1)['verts']
        for v in verts:
            x,y,z=v.co
            v.co=kit.Vector(p(.066+x*.065,z*(.023-.013*x)))+kit.Vector((0,.004*y,0))
        kit.assign(verts,alu)
        screw(.026*cos(a),.026*sin(a),.005)
    for i in range(80):
        def pt(a,r):return (cos(a)*r,-.002,sin(a)*r)
        a=i*tau/80
        pipe(pt(a,.098),pt(a+tau/80,.098),.0026,alu,8)
    face(0,.024,.006,.002,.018,.001,red)
    part('LeftVU' if side<0 else 'RightVU',(side*.058,-.09,.08))
    face(0,.018,0,.0012,.036,.001,black)
kit.bm.normal_update()
kit.bm.to_mesh(kit.mesh)
kit.bm.free()
bpy.ops.export_scene.gltf(filepath=str(Path(__file__).resolve().parents[1]/'assets/archive/deck.glb'),export_format='GLB',export_yup=True)
