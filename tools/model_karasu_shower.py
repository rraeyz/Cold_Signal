"""Blender 4.3: blender -b -P tools/model_karasu_shower.py. +Y faces the plumbing wall."""
import sys
from math import sin, cos, pi, tau
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, bm, mesh, obj, box, pipe, disc, finish

mesh.name = obj.name = "Karasu_108"
ivory = finish("Enamel", (.58, .55, .42), .03, .24)
trim = finish("Patinated brass", (.24, .15, .068), .65, .36)
light = finish("Polished edge", (.53, .38, .17), .7, .26)
dark = finish("Gasket", (.015, .022, .018))
cotton = finish("Oxide red terry", (.27, .051, .024), 0, .94)
warp = finish("Unbleached stripe", (.6, .42, .23), 0, .86)

box((0, 0, .052), (1.08, .84, .104), ivory, .024)
for side in (-1, 1):
    box((0, side*.395, .12), (1.08, .05, .063), ivory, .012)
    box((side*.515, 0, .12), (.05, .75, .063), ivory, .012)
    for y in (-.395, .395):
        box((side*.515, y, 1.095), (.028, .028, 1.90), trim)
    for z in (.164, 2.035):
        box((side*.515, 0, z), (.021, .79, .026), trim)
for z in (.164, 2.035):
    box((0, -.395, z), (1.058, .03, .027), trim)
for x in (-.018, .018):
    box((x, -.395, 1.096), (.018, .022, 1.86), trim)
for i in range(10):
    box((.115, -.29+i*.064, .105), (.57, .017, .004), ivory)
disc(-.328, .19, .104, .067, .004, light)
for i in range(9):
    a = tau*i/9
    disc(-.328+.041*cos(a), .19+.041*sin(a), .108, .009, .001, dark)

# Exposed hot/cold valves, riser and curved gooseneck.
pipe((-.34,.307,1.13), (.01,.307,1.13), .029, trim)
for x in (-.30, -.035):
    pipe((x,.455,1.13), (x,.228,1.13), .016, light)
    pipe((x,.447,1.13), (x,.418,1.13), .054, trim)
    for a in (0, pi/2):
        dx, dz = .049*cos(a), .049*sin(a)
        pipe((x-dx,.224,1.13-dz), (x+dx,.224,1.13+dz), .011, ivory)
    pipe((x,.211,1.13), (x,.202,1.13), .014, light)
disc(-.165,.307,1.13,.014,1.02, light)
for z in (1.29, 1.96):
    pipe((-.165,.307,z),(-.165,.45,z),.012,trim)
    disc(-.165,.307,z-.014,.023,.027,trim)
p = (-.165,.307,2.15)
for i in range(1,21):
    a = pi*i/20
    q = (-.165,.122+.185*cos(a),2.15+.145*sin(a))
    pipe(p,q,.014,light)
    p = q
for i in range(8):
    disc(-.165,-.063,2.144-i*.009,.026+.012*i,.01,trim)
disc(-.165,-.063,2.069,.116,.016,light)
disc(-.165,-.063,2.064,.108,.005,dark)
for i in range(20):
    a = tau*i/20
    disc(-.165+.084*cos(a),-.063+.084*sin(a),2.061,.004,.003,light)

# A single continuous towel over the external rail. Model both hems at unequal heights.
for x in (.056,.476):
    pipe((x,-.395,1.29),(x,-.469,1.29),.009,trim)
pipe((.046,-.469,1.29),(.486,-.469,1.29),.012,light)
path = [(.024, -.43*(1-i/30)) for i in range(30)]
path += [(.024*cos(i*pi/12), .024*sin(i*pi/12)) for i in range(13)]
path += [(-.024, -.61*i/42) for i in range(1,43)]
for j, (y,z) in enumerate(path):
    row = []
    for i in range(41):
        u = i/40
        wave = sin(23*u + z*2) + .4*sin(42*u-z*3)
        row.append(bm.verts.new((.098+.329*u+.025*z, -.469+y+(.003+.026*abs(z))*wave,
                                 1.29+z+abs(z)*(.068*u+.015*wave))))
        if i and j:
            face = bm.faces.new((prev[i-1], prev[i], row[i], row[i-1]))
            face.material_index = warp if j in (3,5,78,79,81) else cotton
            face.smooth = True
    prev = row
bm.normal_update()
bm.to_mesh(mesh)
bm.free()
mesh.materials[cotton].use_backface_culling = False
mesh.materials[warp].use_backface_culling = False
output = Path(__file__).resolve().parents[1] / "assets/original/karasu_shower.glb"
bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB", export_yup=True)
