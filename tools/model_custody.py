"""Portable Faraday evidence chest and contact probe. Blender 4.3, metres."""
import sys
from pathlib import Path
from math import sin, cos, pi
sys.path.insert(0,str(Path(__file__).resolve().parent))
import karasu_fittings as kit
from karasu_fittings import bpy, box, pipe, finish, obj, mesh

obj.name = mesh.name = 'FieldKit'
paint = finish('Hammered petrol',(.033,.107,.105),.46,.41)
iron = finish('Blued steel',(.021,.027,.033),.69,.31)
nickel = finish('Nickel trim',(.35,.32,.27),.72,.3)
copper = finish('Copper mesh',(.45,.17,.054),.73,.37)
foam = finish('Anthracite foam',(.016,.023,.024),.01,.93)
tan = finish('Aged ivory',(.76,.68,.48),.03,.64)
red = finish('Red lacquer',(.47,.031,.013),.16,.32)
wood = finish('Walnut',(.096,.046,.022),.01,.56)


def part(name, location):
    kit.bm.normal_update()
    kit.bm.to_mesh(kit.mesh)
    kit.bm.free()
    kit.mesh = bpy.data.meshes.new(name)
    model = bpy.data.objects.new(name, kit.mesh)
    bpy.context.collection.objects.link(model)
    model.location = location
    for mat in mesh.materials:
        kit.mesh.materials.append(mat)
    kit.bm = kit.bmesh.new()


for i in range(-6,7):
    box((0,i*.129,-.022),(2.4,.128,.043),wood,.002)
box((0,0,.025),(.55,.36,.05),paint,.006)
box((0,0,.052),(.514,.329,.014),foam,.004)
for side in (-1,1):
    box((.266*side,0,.064),(.018,.357,.069),paint,.003)
    box((0,.172*side,.064),(.537,.016,.069),paint,.003)
    box((.266*side,0,.094),(.022,.367,.01),nickel,.001)
    box((0,.173*side,.094),(.55,.022,.01),nickel,.001)
    for at in (-.235,.235):
        box((at,.184*side,.04),(.052,.012,.078),iron,.005)
        for z in (.018,.058):
            pipe((at,.188*side,z),(at,.193*side,z),.004,nickel)
    pipe((.176*side-.044,.182,.1),(.176*side+.044,.182,.1),.008,nickel)
    box((side*.145,-.188,.066),(.043,.015,.055),nickel,.003)
    box((side*.145,-.197,.065),(.028,.007,.031),iron,.002)
    for x in (-.201,.201):
        box((x,side*.13,.067),(.084,.045,.028),foam,.005)
for r,mat in [(.115,iron),(.108,copper),(.104,foam)]:
    pipe((-.041,0,.057),(-.041,0,.064-.016*r),r,mat,64)
# Outboard ballistic meter, its dial lies flat in the top panel.
box((.426,-.019,.05),(.23,.317,.1),iron,.012)
box((.426,-.019,.101),(.216,.303,.005),paint,.003)
box((.426,.047,.106),(.189,.122,.009),nickel,.005)
box((.426,.047,.111),(.177,.111,.003),tan,.002)
for i in range(-10,11):
    a=i*.079
    def ray(r): return (.426+sin(a)*r,-.008+cos(a)*r,.113)
    pipe(ray(.093 if i%5 else .086),ray(.101),.001,iron if i<6 else red,8)
for x in (.361,.483):
    for r,z,mat in [(.037,.108,nickel),(.032,.128,iron),(.026,.129,nickel)]:
        pipe((x,-.073,.102),(x,-.073,z),r,mat,32)
    box((x,-.055,.13),(.003,.018,.003),iron)
for x in (.332,.518):
    for y in (-.156,.118):
        pipe((x,y,.1),(x,y,.106),.004,nickel)
        box((x,y,.106),(.007,.001,.001),iron)
part('Shield', (0,.18,.1))
box((0,-.18,.21),(.55,.36,.018),paint,.006)
box((0,-.18,.198),(.51,.322,.008),copper,.002)
for i in range(-11,12):
    box((.021*i,-.18,.191),(.011,.301,.012),iron,.004)
for side in (-1,1):
    box((side*.266,-.18,.105),(.018,.36,.208),paint,.004)
    box((side*.266,-.18,.006),(.02,.365,.01),nickel,.002)
    box((0,-.18+side*.172,.105),(.536,.016,.208),paint,.004)
    box((0,-.18+side*.172,.006),(.55,.02,.01),nickel,.002)
    for z in (.026,.195):
        box((side*.247,-.365,z),(.05,.012,.042),iron,.002)
        pipe((side*.246,-.37,z),(side*.246,-.374,z),.004,nickel)
    box((side*.145,-.365,.023),(.044,.012,.04),nickel,.002)
    box((side*.145,-.373,.016),(.033,.009,.028),iron,.002)
box((0,-.363,.11),(.204,.008,.085),iron,.003)
box((0,-.367,.11),(.193,.003,.075),tan,.002)
for i in (-1,1):
    box((i*.154,-.18,.222),(.025,.35,.008),nickel,.003)
part('Probe',(.179,.01,.06))
pipe((0,0,0),(0,0,.018),.046,iron,32)
pipe((0,0,.018),(0,0,.115),.007,nickel)
pipe((-.023,0,.12),(.041,0,.12),.025,iron,32)
for i in range(10):
    x=-.026+i*.005
    pipe((x,0,.12),(x+.002,0,.12),.027,nickel,32)
pipe((.026,0,.12),(.047,0,.12),.021,copper)
part('Pointer',(.426,-.008,.114))
pipe((0,0,0),(0,.097,0),.0016,red,10)
pipe((0,0,0),(0,0,.005),.008,iron,24)
kit.bm.normal_update()
kit.bm.to_mesh(kit.mesh)
kit.bm.free()
out=Path(__file__).resolve().parents[1]/'assets/original/custody.glb'
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_yup=True)
# Offline prop, hidden when the licensed photographic model is present.
bpy.ops.wm.read_factory_settings(use_empty=True)
kit.mesh = bpy.data.meshes.new('Spindle')
stem = bpy.data.objects.new('Spindle',kit.mesh)
bpy.context.collection.objects.link(stem)
kit.bm = kit.bmesh.new()
gold = finish('Aged brass',(.51,.26,.06),.78,.32)
black = finish('Patina',(.118,.063,.026),.63,.48)
profile=[(0,.056),(.008,.056),(.011,.049),(.014,.049),(.023,.031),(.025,.03),(.029,.019),(.036,.014),(.044,.019),(.05,.019),(.055,.015),(.06,.015),(.064,.012),(.12,.009),(.128,.015),(.131,.014),(.143,.025),(.147,.024),(.151,.036),(.154,.036),(.158,.016),(.18,.018),(.185,.021),(.188,.021)]
for i,((z,r),(h,s)) in enumerate(zip(profile,profile[1:])):
    verts=kit.bmesh.ops.create_cone(kit.bm,cap_ends=True,cap_tris=False,segments=48,radius1=r,radius2=s,depth=h-z,matrix=kit.Matrix.Translation((0,0,(h+z)/2)))['verts']
    kit.assign(verts,black if i in (2,7,15,20) else gold)
kit.bm.normal_update()
kit.bm.to_mesh(kit.mesh)
kit.bm.free()
bpy.ops.export_scene.gltf(filepath=str(out.with_name('custody_brass.glb')),export_format='GLB',export_yup=True)
