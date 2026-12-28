"""Galvanized triangular aerial mast and exterior maintenance catwalk."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from karasu_fittings import bpy, mesh, obj, box, pipe, disc, finish, bm
from math import pi, sin, cos
obj.name = mesh.name = "Aerial09"
zinc = finish("Weathered galvanizing",(.118,.164,.18),.67,.48)
rust = finish("Red oxide primer",(.42,.053,.018),.34,.6)
enamel = finish("Pale bands",(.67,.64,.47),.19,.45)
rubber = finish("Rubber sheath",(.016,.021,.027),.04,.52)
# Right handed. A viewer at the aperture looks along Blender +Y.
def corner(i,z):
    return (.51*cos(i*2*pi/3),.51*sin(i*2*pi/3),z)
for step in range(-5,7):
    color = rust if step%4<2 else enamel
    z=step*1.24
    for j in range(3):
        pipe(corner(j,z),corner(j,z+1.24),.045,color,10)
        pipe(corner(j,z),corner(j+1,z),.029,zinc,8)
        pipe(corner(j,z),corner(j+1,z+1.24),.023,color,8)
        pipe(corner(j+1,z),corner(j,z+1.24),.023,color,8)
        pipe(corner(j,z-.04),corner(j,z+.04),.064,zinc,8)
for x in [-.49,-.12]:
    pipe((x,-.5,-6.2),(x,-.5,8.68),.023,zinc)
for i in range(-19,28):
    pipe((-.49,-.5,i*.31),(-.12,-.5,i*.31),.015,zinc,8)
for i in range(4):
    x=.15+.048*i
    pipe((x,-.116,-6),(x,-.116,8),.021,rubber,8)
for z in [-3.1,.36,2.88]:
    pipe((.34,0,z),(1.45,0,z),.036,zinc)
    pipe((.51,0,z-.55),(1.19,0,z),.022,zinc)
    for m in range(5):
        pipe((.9+.11*m,0,z-.43),(.9+.11*m,0,z+.43),.016,enamel)
    for s in [-1,1]:
        pipe((s*.28,0,z),(s*8,2,z-4.72),.014,rubber)
# Service catwalk and guard rails
for y in range(11):
    box((0,-2.28+y*.128,-1.28),(7,.111,.066),zinc)
for x in [-3,-1.5,0,1.5,3]:
    pipe((x,-1.0,-1.33),(x,-1.0,-.154),.03,rust)
    box((x,-1.68,-1.37),(.098,1.55,.118),zinc)
for z in [-.154,-.72]:
    pipe((-3.5,-1,z),(3.5,-1,z),.033,rust)
bm.normal_update()
bm.to_mesh(mesh)
bm.free()
output=Path(__file__).resolve().parents[1]/"assets/original/relay_mast.glb"
bpy.ops.export_scene.gltf(filepath=str(output),export_format="GLB",export_yup=True)
