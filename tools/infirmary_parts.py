"""Shared palette and export for the Karasu buildings."""
from pathlib import Path
import sys
from math import sin, cos, pi
sys.path.insert(0,str(Path(__file__).resolve().parent))
import karasu_fittings as k
from karasu_fittings import bpy, box, pipe, finish
import bmesh

dst = Path(__file__).resolve().parents[1]/"assets/original"

def begin():
    k.bm = bmesh.new()
    for material in palette:
        finish(*material)

def save(name):
    k.bm.normal_update()
    k.bm.to_mesh(k.mesh)
    k.bm.free()
    k.obj.name = k.mesh.name = name
    bpy.ops.export_scene.gltf(filepath=str(dst/(name+".glb")),export_format="GLB",export_yup=True)
    k.mesh = bpy.data.meshes.new("Parts")
    k.obj.data = k.mesh

palette = [
    ("Cast iron",(.047,.058,.052),.64,.44), ("Bureau enamel",(.048,.138,.123),.34,.42),
    ("Copper",(.46,.206,.084),.73,.39), ("Bolt",(.41,.395,.324),.79,.36),
    ("Bakelite",(.014,.012,.011),.11,.54), ("Porcelain",(.68,.585,.394),.07,.39),
    ("Oxide",(.37,.039,.019),.2,.62), ("Pilot",(.91,.38,.05),.01,.35),
    ("Luminous",(.8,.86,.77),0,.3), ("Oak",(.155,.063,.026),.07,.48)]
iron,paint,cu,steel,black,ivory,red,amber,white,oak=range(10)

def tube(points,r,mat,n=10):
    for p,q in zip(points,points[1:]):
        pipe(p,q,r,mat,n)

def bolt(x,d,z):
    pipe((x,-d,z),(x,-d-.007,z),.009,steel,6)
