"""Sun Valley. Build one batched, collision-free neighbourhood for the street."""
import sys
from pathlib import Path
from math import cos, sin, pi
import bpy
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from scenery_export import ROOT, beam, export, finish, reset_scene, site

reset_scene()
group = site("Sun Valley")
grass, lime, pine, ridge, blue, coral, cream, steel, gold = [
    finish(name, tuple(v * .63 for v in color)) for name, color in [
        ("Meadow", (.13,.53,.09)), ("Linden", (.41,.73,.055)),
        ("Orchard", (.035,.32,.125)), ("Foothills", (.09,.39,.38)),
        ("Lake blue", (.016,.33,.53)), ("Clay tile", (.82,.125,.05)),
        ("Limestone", (.96,.78,.51)), ("Blue steel", (.035,.103,.175)),
        ("Calendula", (.99,.51,.018))]]

def box(pos, dims, mat, bevel=0):
    return beam(group, mat.name, pos, dims, mat, bevel)

def round_piece(pos, radii, mat, cylinder=False):
    x,y,z = pos
    if cylinder:
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=1, depth=2, location=(x,-z,y))
    else:
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, location=(x,-z,y))
    obj = bpy.context.object
    obj.scale = radii[0], radii[2], radii[1]
    obj.data.materials.append(mat)
    for parent in list(obj.users_collection):
        parent.objects.unlink(obj)
    group.objects.link(obj)

for i in range(19):
    a = i*2*pi/19
    round_piece((33*cos(a),-1,33*sin(a)), (11,7+(i*7)%10,11), ridge)
    round_piece((25*cos(a+.12),-2,25*sin(a+.12)), (8,5+(i*3)%5,8), pine if i%3 else grass)
box((0,-.05,-18), (43,.17,12), grass)
box((0,-.04,17), (45,.15,16), grass)
for side in [-1,1]:
    box((side*16,-.04,-3.55), (10,.15,17), grass)
    box((side*7.75,.01,-.82),(1.84,.07,10.3),grass)
    for j in range(8):
        box((side*9.9,.004,3.65-2*j),(.096,.02,.92),cream)
    for j in range(12):
        x = side*(7.6 if j<3 else 12.6+(j%2)*1.3)
        z = [-5.55,-1.42,3.51][j] if j<3 else 4.4-(j-3)*2.5
        size = .62 if j<3 else 1.1+.21*(j%3)
        box((x,.67*size,z),(.21*size,1.44*size,.21*size),steel)
        round_piece((x,1.9*size,z),(size,1.22*size,size),pine if j%2 else grass)
        round_piece((x+.19*size,2.4*size,z),(size*.8,size*.86,size*.8),lime if j%2==0 else grass)
    for i in range(10):
        round_piece((side*7.06,.22,-5+i*.91),(.22,.24,.4),pine)
        round_piece((side*7.06,.44,-5+i*.91),(.12,.12,.12),gold if i%2 else coral)
# A charcoal street and edge paint connect the lot to the rest of the valley.
box((0,.007,7.16),(48,.009,3.0),steel)
for z in (5.82,8.47):
    box((0,.017,z),(48,.007,.07),cream)
for i in range(8):
    x,z = -15.5+4.4*i,-15.5-(i%3)*1.15
    y = 2.45+(i%2)*1.75
    box((x,y/2,z),(3.65,y,3.65),[cream,blue,gold,cream][i%4],.08)
    # Close the two gable ends with a solid triangular prism.
    mesh = bpy.data.meshes.new("Gable")
    mesh.from_pydata([(x+dx,-z+dy,y+dz) for dy in [-1.82,1.82]
                       for dx,dz in [(-1.82,0),(1.82,0),(0,.93)]], [],
                     [(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)])
    mesh.materials.append(cream)
    group.objects.link(bpy.data.objects.new("Gable",mesh))
    for side in [-1,1]:
        box((x+side,y+.47,z),(2.35,.24,4.05),coral if i%3 else steel,.06).rotation_euler.y=side*.43
        for floor in range(1+i%2):
            box((x+side,1.48+floor*1.85,z+1.84),(.89,.91,.11),steel)
            box((x+side,1.02+floor*1.85,z+1.93),(1.1,.09,.29),cream)
    box((x,.89,z+1.85),(.78,1.78,.14),coral)
    box((x+1.3,y+.66,z-.7),(.43,1.4,.48),cream)
for x in [-9.12,-7.96]:
    for z in [-11.6,-10.5]:
        box((x,3,z),(.15,6,.15),steel)
for h,r,d,m in [(5.8,1.53,.15,steel),(7,1.4,1.1,blue),(7.1,1.42,.25,cream),(8.14,1.47,.12,coral)]:
    round_piece((-8.54,h,-11.05),(r,d,r),m,True)
round_piece((-8.54,8.16,-11.05),(1.48,.61,1.48),coral)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "source_art/sun_valley.blend"))
export(group, "sun_valley.glb")
