"""Counterweighted archive hatch with independent sliding keypad face."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, finish, bm
import karasu_fittings as fittings

obj.name = mesh.name = "Housing"
iron = finish("Blued steel", (.023,.032,.038),.59,.38)
paint = finish("Kiln enamel",(.062,.186,.179),.32,.35)
rim = finish("Rubbed edges",(.17,.29,.27),.55,.3)
brass = finish("Brass",(.56,.301,.078),.68,.31)
ivory = finish("Bakelite",(.77,.67,.47),.04,.54)
paper = finish("Onion skin",(.82,.763,.61),0,.91)
red = finish("Sealing wax",(.48,.031,.013),.14,.32)

def plate(x,d,z,w,t,h,m):
    box((x,-d,z),(w,t,h),m,min(.005,t*.22))
def bolt(x,d,z,m=brass,r=.009):
    pipe((x,-d,z),(x,-d-.009,z),r,m,8)

plate(0,.11,-.25,.88,.22,1.08,iron)
plate(0,.284,-.5,.81,.143,.54,paint)
for i in range(9):
    plate(0,.36,-.35-i*.044,.64,.025,.019,iron)
for x in [-.411,.411]:
    plate(x,.305,-.25,.077,.204,1.06,paint)
    plate(x,.431,-.25,.054,.06,1.06,rim)
    for i in range(6):
        bolt(x,.461,.238-i*.194)
for z in [-.245,.25]:
    plate(0,.30,z,.76,.209,.062,paint)
plate(0,.414,.25,.53,.02,.053,brass)
plate(0,.242,-.014,.30,.04,.392,brass)
plate(0,.265,-.012,.276,.012,.372,paper)
plate(0,.28,.165,.131,.023,.043,iron)
bolt(.083,.273,-.134,red,.031)
for i in range(6):
    plate(-.042,.272,-.088-.013*i,.139,.002,.003,iron)
for x in [-.25,.25]:
    for i in range(4):
        plate(x,.258,-.164+i*.107,.14,.073,.096,iron)
        plate(x,.297,-.164+i*.107,.094,.007,.034,ivory)
        plate(x,.309,-.164+i*.107,.048,.019,.008,brass)

front = bpy.data.meshes.new("Shutter")
panel = bpy.data.objects.new("Shutter",front)
bpy.context.collection.objects.link(panel)
for mat in mesh.materials:
    front.materials.append(mat)
fittings.bm = fittings.bmesh.new()
plate(0,.43,0,.763,.048,.453,paint)
plate(0,.46,0,.704,.015,.403,rim)
plate(0,.47,0,.684,.012,.384,paint)
plate(.174,.49,0,.253,.035,.348,iron)
for i in range(12):
    plate(.102+.072*(i%3),.514,.116-.077*(i//3),.059,.022,.059,red if i==9 else ivory)
plate(-.143,.48,.093,.302,.013,.115,brass)
for x in [-.26,-.026]:
    pipe((x,-.475,-.082),(x,-.57,-.082),.019,iron)
    bolt(x,.568,-.082,brass,.022)
pipe((-.26,-.57,-.082),(-.026,-.57,-.082),.019,brass)
for x in [-.325,.325]:
    for z in [-.173,.173]:
        bolt(x,.476,z)
for buffer, target in [(fittings.bm,front),(bm,mesh)]:
    buffer.normal_update()
    buffer.to_mesh(target)
    buffer.free()
output=Path(__file__).resolve().parents[1]/"assets/original/relay_safe.glb"
bpy.ops.export_scene.gltf(filepath=str(output),export_format="GLB",export_yup=True)
