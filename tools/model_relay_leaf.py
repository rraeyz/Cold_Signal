"""Riveted acoustic steel door. Run blender -b -P tools/model_relay_leaf.py."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, finish, bm
import karasu_fittings as fittings
from math import pi, sin, cos

obj.name = mesh.name = "RelayLeaf"
teal = finish("Petrol enamel", (.036,.116,.119),.39,.36)
edge = finish("Folded lip", (.095,.212,.207),.42,.33)
iron = finish("Blackened steel",(.025,.031,.029),.64,.41)
brass = finish("Oxidised bronze",(.415,.212,.061),.69,.34)
orange = finish("Signal ochre",(.82,.303,.034),.11,.53)
ivory = finish("Ivory paint",(.74,.68,.46),.08,.49)

# Both faces operate a common spindle at the same local pivot.
rotor = bpy.data.meshes.new("Handwheel")
wheel = bpy.data.objects.new("Handwheel",rotor)
bpy.context.collection.objects.link(wheel)
wheel.location = (.228,0,-.112)
for mat in mesh.materials:
    rotor.materials.append(mat)
spokes = fittings.bmesh.new()

box((0,0,0),(1.03,.057,2.229),teal,.009)
for side in (-1,1):
    def plate(x,depth,z,w,t,h,mat):
        box((x,side*depth,z),(w,t,h),mat,.003)
    def bolt(x,z,d=.05,r=.008):
        pipe((x,side*d,z),(x,side*(d+.008),z),r,brass,6)
    for x in (-.454,.454):
        plate(x,.036,0,.079,.019,2.206,edge)
        for i in range(-5,6):
            bolt(x,i*.21,.045)
    for z in (-1.053,-.38,.155,.867,1.053):
        plate(0,.036,z,.836,.018,.079,edge)
    plate(0,.035,.55,.59,.017,.3,iron)
    plate(0,.045,.678,.574,.004,.025,orange)
    for x in (-.272,.272):
        for z in (.43,.65):
            bolt(x,z,.045,.006)
    for x in (-.32,.32):
        plate(x,.039,.515,.024,.02,.617,edge)
    plate(0,.035,-.716,.582,.014,.355,iron)
    for i in range(8):
        plate(0,.047,-.859+i*.04,.55,.031,.014,teal)
    plate(0,.033,.955,.824,.009,.064,orange)
    for x in (-.373,.373):
        plate(x,.039,.955,.033,.003,.062,ivory)
    # Handwheel and locking spindle
    x,z=.228,-.112
    pipe((x,side*.028,z),(x,side*.064,z),.081,iron,24)
    fittings.bm = spokes
    x,z=0,0
    pipe((x,side*.062,z),(x,side*.148,z),.032,brass)
    for i in range(32):
        def rim(k):
            return (x+.155*cos(k*pi/16),side*.128,z+.155*sin(k*pi/16))
        pipe(rim(i),rim(i+1),.012,orange,8)
        if i%8==0:
            pipe((x,side*.128,z),rim(i),.009,iron,8)
    pipe((0,side*.128,.105),(0,side*.128,.158),.014,ivory)
    fittings.bm = bm
    for h in (-.87,0,.87):
        plate(-.441,.053,h,.142,.02,.084,iron)
        pipe((-.509,side*.05,h-.073),(-.509,side*.05,h+.073),.021,brass)
spokes.normal_update()
spokes.to_mesh(rotor)
spokes.free()
bm.normal_update()
bm.to_mesh(mesh)
bm.free()
output=Path(__file__).resolve().parents[1]/"assets/original/relay_leaf.glb"
bpy.ops.export_scene.gltf(filepath=str(output),export_format="GLB",export_yup=True)
