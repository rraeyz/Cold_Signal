"""Station 09 iron chassis with an air-core copper winding, in metres."""
from math import sin, cos, tau
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, disc, finish, bm, Vector

obj.name = mesh.name = "KS78Return"
iron = finish("Graphite", (.038,.044,.042),.6,.39)
enamel = finish("Marine green",(.047,.106,.101),.31,.36)
brass = finish("Aged brass",(.54,.29,.082),.68,.32)
copper = finish("Lacquered winding",(.78,.235,.064),.67,.28)
edge = finish("Oxide",(.144,.063,.031),.55,.49)
china = finish("Porcelain",(.71,.65,.48),.06,.22)
red = finish("Bakelite",(.33,.023,.011),.13,.24)
rubber = finish("Rubber",(.012,.011,.010),.04,.75)


def tube(points, r, mat, sides=8):
    # Transport the cross-section along the winding instead of stacking tori.
    last = None
    for i, center in enumerate(points):
        center = Vector(center)
        tangent = (Vector(points[min(i+1,len(points)-1)])-Vector(points[max(0,i-1)])).normalized()
        right = tangent.cross(Vector((0,1,0))).normalized()
        up = tangent.cross(right)
        ring = []
        for j in range(sides):
            a = tau*j/sides
            ring.append(bm.verts.new(center+r*(cos(a)*right+sin(a)*up)))
        if last:
            for j in range(sides):
                bm.faces.new([last[j-1],last[j],ring[j],ring[j-1]]).material_index=mat
        last=ring


def axis(x,y,z,r,depth,mat,n=20):
    pipe((x,y,z),(x,y-depth,z),r,mat,n)


for sign in [-1,1]:
    for back in [-1,1]:
        x,y=sign*.542,back*.273
        disc(x,y,0,.08,.056,rubber)
        disc(x,y,.056,.06,.13,brass)
box((0,0,.39),(1.25,.64,.58),enamel,.027)
for z in [.127,.664]:
    box((0,0,z),(1.32,.704,.07),iron,.014)
    box((0,0,z+.029),(1.32,.705,.007),brass)
box((0,-.325,.386),(1.159,.026,.395),iron,.012)
for sign in (-1,1):
    for i in range(9):
        box((sign*.429,-.346,.259+.029*i),(.188,.029,.014),enamel)
    for z in [.216,.551]:
        for x in [.31,.544]:
            axis(x*sign,-.339,z,.01,.009,brass,6)
    # Two analogue meters with non-matching needles.
    x=sign*.138
    axis(x,-.337,.438,.106,.034,brass,36)
    axis(x,-.37,.438,.092,.007,china,36)
    for i in range(-6,7):
        a=i*.224
        inner=.059 if i%3==0 else .07
        pipe((x+sin(a)*inner,-.379,.438+cos(a)*inner),(x+sin(a)*.082,-.379,.438+cos(a)*.082),.002,iron,6)
    pipe((x,-.38,.404),(x+.047*sign,-.38,.494),.003,red)
    axis(x,-.38,.406,.012,.006,iron)
    for n in range(3):
        axis(sign*(.055+.08*n),-.339,.269,.026,.032,red if n==0 else brass)
    # Separate porcelain feedthroughs and guard poles.
    for y in [-.16,.16]:
        x=sign*.527
        disc(x,y,.7,.069,.042,iron)
        disc(x,y,.742,.033,.313,china)
        for j in range(5):
            disc(x,y,.768+j*.054,.059,.02,china)
        disc(x,y,1.055,.043,.048,brass)
        pipe((x,y,1.103),(x,y,1.806),.017,brass)
        disc(x,y,1.806,.028,.036,iron)
    pipe((x,-.16,1.814),(x,.16,1.814),.018,brass)
    tube([(x+.071*sin(tau*i/120),-.16-.136*i/60,1.07-.357*i/60) for i in range(61)],.011,rubber)
# Through bore and bolted ring. Face points toward Godot +Z.
z=1.289
for i in range(16):
    a=i*tau/16
    x,h=.36*sin(a),z+.36*cos(a)
    axis(x,.231,h,.023,.463,iron)
    axis(x,-.233,h,.018,.021,brass,6)
    if i%4==0:
        pipe((x,0,h),(x*.51,0,z+(h-z)*.51),.021,brass)
for y in [-.217,.217]:
    for r,mat,radius in [(.362,iron,.035),(.409,brass,.016),(.331,copper,.009)]:
        tube([(r*cos(tau*i/96),y,z+r*sin(tau*i/96)) for i in range(97)],radius,mat)
for radius,turns,depth,wire in [(.388,16,.38,.0106),(.192,11,.196,.008)]:
    n=turns*64
    tube([(radius*cos(tau*turns*i/n),depth*(i/n-.5),z+radius*sin(tau*turns*i/n)) for i in range(n+1)],wire,copper)
for a in [0,.25,.5,.75]:
    pipe((.403*cos(a*tau),-.216,z+.403*sin(a*tau)),(.403*cos(a*tau),.216,z+.403*sin(a*tau)),.013,edge)
for x in [-.285,.285]:
    pipe((x,0,.69),(x,0,1.041),.047,iron)
    disc(x,0,.695,.081,.035,brass)
box((0,0,1.816),(1.09,.066,.042),iron)
box((0,-.041,1.816),(.462,.031,.112),enamel)
bm.normal_update()
bm.to_mesh(mesh)
bm.free()
output=Path(__file__).resolve().parents[1]/"assets/original/relay_resonator.glb"
bpy.ops.export_scene.gltf(filepath=str(output),export_format="GLB",export_yup=True)
