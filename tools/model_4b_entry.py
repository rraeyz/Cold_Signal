"""Build the moving hardware as one mesh in door-leaf space. blender -b -P tools/model_4b_entry.py"""
from pathlib import Path
from math import cos, sin, pi
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, finish, bm

obj.name = mesh.name = "EntryBrass"
bronze = finish("Gunmetal", (.069, .049, .022), .64, .41)
gold = finish("Worn brass", (.58, .327, .112), .57, .36)
charcoal = finish("Ebonite", (.009, .014, .012), .15, .46)
enamel = finish("Bottle green", (.019, .055, .049), .12, .27)
bone = finish("Ivory inlay", (.76, .61, .35), .16, .33)
wood = finish("Oak splinters", (.26, .115, .043), 0, .89)
steel = finish("Scratched edge", (.26, .23, .18), .66, .31)

# The existing slab is 55 mm thick. Godot +Z faces the landing.
def boss(x, z, radius, start, end, mat, sides=32):
    pipe((x, -start, z), (x, -end, z), radius, mat, sides)


def screw(x, z, depth):
    boss(x, z, .0048, depth, depth + .002, steel, 12)
    box((x, -depth-.002, z), (.006, .0008, .001), charcoal, 0)


# Scalloped enamel cartouche, with stepped wings and separate raised numerals.
for side in (-1, 1):
    for i in range(3):
        box((side*.129, -.035, .656 + (i-1)*.021), (.144-.035*abs(i-1), .014, .015), bronze)
        box((side*.129, -.042, .656 + (i-1)*.021), (.14-.035*abs(i-1), .003, .005), gold)
    for z in (.607, .705):
        screw(.108*side, z, .052)
for width, height, depth, mat in [(.26, .156, .037, bronze), (.246, .144, .044, gold),
                                  (.236, .134, .049, enamel)]:
    box((0, -depth, .656), (width, .009, height), mat)
    for side in (-1, 1):
        boss(0, .656+side*(height*.5-.023), .04, depth-.004, depth+.004, mat)
# Peep lens, patina and ridged ring.
for r, a, b, m in [(.032,.027,.032,bronze), (.026,.032,.039,gold), (.022,.039,.043,bronze),
                    (.017,.043,.044,gold), (.014,.044,.045,charcoal), (.009,.045,.048,enamel)]:
    boss(0, .466, r, a, b, m)
for i in range(24):
    a = i*pi/12
    boss(.024*cos(a), .466+.024*sin(a), .0013,.039,.04,bronze,6)
# Inset mail slot with a weighted flap and countersunk fasteners.
box((0,-.035,-.323),(.367,.014,.109),bronze,.005)
box((0,-.044,-.323),(.345,.007,.089),gold)
box((0,-.05,-.323),(.307,.008,.073),charcoal)
box((0,-.055,-.32),(.289,.01,.055),bronze)
pipe((-.15,-.061,-.289),(.15,-.061,-.289),.007,gold)
box((0,-.061,-.345),(.284,.006,.004),gold)
for side in (-1,1):
    for z in (-.353,-.293):
        screw(side*.164,z,.048)
    for h in (.50, -.49):
        for x in (.263,.31):
            box((side*x,-.029,h),(.005,.005,.725),bronze,.001)
        for z in (h-.352,h+.352):
            boss(side*.29,z,.011,.037,.041,gold,8)
# The lock has been forced. Chips lead from the exposed wood to the strike.
box((.402,-.029,-.05),(.076,.004,.207),wood,0)
for i in range(13):
    x = .368 + i*.0056
    for side in (-1,1):
        h = .009 + .042*abs(sin(i*17+side))
        box((x, -.031,-.05+side*(.095+h*.5)),(.0035,.002,h),wood if i%3 else bronze,0)
box((.402,-.035,-.045),(.065,.012,.152),bronze)
for z in (-.1,.009):
    screw(.4,z,.041)
for r,a,b,m in [(.029,.041,.046,gold),(.024,.046,.055,bronze),(.017,.055,.058,steel)]:
    boss(.402,-.046,r,a,b,m)
box((.402,-.059,-.046),(.004,.002,.019),charcoal,0)
bm.normal_update()
bm.to_mesh(mesh)
bm.free()

# Convert the Blender bundled typeface to beveled geometry for raking light.
bpy.ops.object.text_add(location=(0,-.054,.656), rotation=(pi/2,0,0))
text = bpy.context.object
text.data.body = "4B"
text.data.align_x = text.data.align_y = "CENTER"
text.data.size = .139
text.data.space_character = 1.08
text.data.extrude = .0025
text.data.bevel_depth = .001
text.data.bevel_resolution = 2
text.data.materials.append(mesh.materials[bone])
bpy.ops.object.convert(target="MESH")
obj.select_set(True)
bpy.context.view_layer.objects.active = obj
bpy.ops.object.join()
output = Path(__file__).resolve().parents[1]/"assets/original/entry_4b.glb"
bpy.ops.export_scene.gltf(filepath=str(output),export_format="GLB",export_yup=True)
