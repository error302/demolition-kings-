"""Crawler dozer upper works and curved moldboard. Godot metres, blade facing -Z."""
from pathlib import Path
import sys
import bpy
from math import pi
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from scenery_export import ROOT, beam, export, finish, reset_scene, site

reset_scene()
cab = site("D65 crawler")
blade = site("Hydraulic blade")
yellow = finish("Painted construction yellow", (.99,.51,.013), .42,.18)
iron = finish("Graphite enamel", (.032,.048,.065),.55,.32)
glass = finish("Solar glass", (.026,.177,.243),.22,.4)
edge = finish("Wear steel", (.39,.45,.48),.39,.63)
light = finish("Work lamp", (.99,.86,.54))
orange = finish("Amber beacon", (.98,.19,.009))

def tube(group, name, pos, r, length, mat, horizontal=False):
    x,h,z = pos
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=r, depth=length,
        location=(x,-z,h), rotation=(0,pi/2 if horizontal else 0,0))
    obj=bpy.context.object
    obj.name=name
    obj.data.materials.append(mat)
    for parent in list(obj.users_collection):
        parent.objects.unlink(obj)
    group.objects.link(obj)

def box(name, pos, dim, mat=yellow, bevel=.018):
    return beam(cab,name,pos,dim,mat,bevel)

box("Belly",(0,.84,0),(1.84,.29,2.55),iron,.08)
box("Power pack",(0,1.23,-.69),(1.41,.75,1.36),yellow,.095)
box("Hood seam",(0,1.58,-.76),(1.4,.085,1.16),yellow,.04)
box("Grille",(0,1.23,-1.36),(1.12,.58,.082),iron)
for i in range(7):
    box("Radiator louver",(0,1.01+i*.071,-1.412),(1.04,.021,.025),edge,0)
box("Rear ballast",(0,1.13,1.04),(1.88,.64,.65),yellow,.11)
box("Rear strip",(0,1.17,1.366),(1.53,.186,.028),iron,.01)
for i in range(7):
    box("Safety chevron",(-.61+i*.20,1.17,1.388),(.09,.173,.018),yellow,0).rotation_euler.y=.46
box("Hitch",(0,.91,1.42),(.36,.18,.22),iron)
tube(cab,"Tow pin",(0,.94,1.48),.056,.22,edge)
box("Operator cell",(0,1.75,.46),(1.32,1.33,1.19),iron,.075)
box("Wrap glazing",(0,1.966,.447),(1.34,.82,1.21),glass,.06)
box("ROPS canopy",(0,2.43,.46),(1.63,.155,1.52),yellow,.062)
box("Visor",(0,2.34,-.25),(1.45,.044,.19),iron)
tube(cab,"Beacon foot",(.51,2.54,.91),.108,.079,iron)
tube(cab,"Beacon",(.51,2.65,.91),.087,.155,orange)
tube(cab,"Heat shield",(.46,1.79,-.77),.105,.51,iron)
tube(cab,"Exhaust",(.46,2.11,-.77),.072,.25,edge)
tube(cab,"Rain cap",(.46,2.247,-.77),.096,.041,iron)
for side in [-1,1]:
    box("Track guard",(side*.97,.802,0),(.58,.108,2.7),yellow,.041)
    box("Step",(side*.88,1.015,.33),(.26,.067,.83),edge)
    for z in [-.11,.46,1.01]:
        box("Pillar",(side*.656,1.95,z),(.072,.92,.074),iron)
    box("Cab rail",(side*.699,1.62,.47),(.045,.07,1.22),yellow)
    box("Roll bar",(side*.748,1.74,.95),(.088,1.34,.11),yellow)
    for z in [-.257,1.158]:
        box("Lamp pod",(side*.54,2.32,z),(.29,.16,.166),iron)
        box("Lens",(side*.54,2.32,z+(-.084 if z<0 else .084)),(.205,.091,.018),light,.008)
    for i in range(6):
        box("Air intake",(side*.709,1.27,-1.06+i*.112),(.02,.33,.055),iron,.006)
    box("Tilt pivot",(side*.69,1.00,-1.22),(.19,.39,.21),iron)
    tube(cab,"Lift pin",(side*.77,1.08,-1.22),.1,.16,edge,True)
    box("Rear stop",(side*.842,1.18,1.345),(.134,.147,.053),orange)
    # Grab rail over the rear steps
    for z in [.02,.66]:
        tube(cab,"Grab upright",(side*1.07,1.28,z),.023,.64,iron)
    box("Grab rail",(side*1.07,1.59,.34),(.05,.05,.69),iron)

# A rolled concave steel profile with end caps, reinforced ribs and bolted cutting edge.
profile=[(-.175,.04),(-.06,.19),(.016,.38),(.037,.6),(.013,.82),(-.065,1.03),
         (.028,1.04),(.121,.82),(.144,.59),(.125,.37),(.041,.14),(-.084,.04)]
verts=[(x,-z,h) for x in [-1.53,1.53] for z,h in profile]
n=len(profile)
faces=[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n)),tuple(range(n,2*n))]
mesh=bpy.data.meshes.new("Rolled moldboard")
mesh.from_pydata(verts,[],faces)
mesh.update()
import bmesh
bm=bmesh.new()
bm.from_mesh(mesh)
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
bm.to_mesh(mesh)
bm.free()
shell=bpy.data.objects.new("Formed blade",mesh)
blade.objects.link(shell)
mesh.materials.append(yellow)
beam(blade,"Hardened edge",(0,.074,-.169),(3.14,.14,.111),edge,.019)
beam(blade,"Spill guard",(0,1.045,-.018),(3.12,.089,.163),iron,.018)
for i in range(13):
    beam(blade,"Bolt",(-1.435+i*.239,.093,-.228),(.047,.046,.018),iron,0)
for x in [-1.5,-.96,-.69,0,.69,.96,1.5]:
    beam(blade,"Web",(x,.53,.108),(.084,.823,.142),yellow,.018)
for side in [-1,1]:
    beam(blade,"Wing",(1.524*side,.508,-.066),(.086,.978,.35),yellow,.035)
    beam(blade,"End bit",(1.527*side,.125,-.189),(.115,.211,.164),iron)
    tube(blade,"Blade clevis",(.69*side,.49,.177),.094,.18,iron,True)
    tube(blade,"Arm pin",(1.256*side,.27,.134),.101,.169,edge,True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/"source_art"/"bulldozer.blend"))
export(cab,"dozer_body.glb")
export(blade,"dozer_blade.glb")
