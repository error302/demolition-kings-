"""Fixed perimeter dressing, outside the playable crane lane. Blender 5.3."""
from pathlib import Path
from random import Random
import sys
import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from scenery_export import ROOT, beam, export, finish, reset_scene, site

reset_scene()
rng = Random(302)
yard = site("Reclamation bays")
iron = finish("Powder coated rails", (.052, .086, .104), .55, .35)
gold = finish("Traffic amber", (.86, .35, .038))
slab = finish("Broken aggregate", (.35, .31, .255))
brick = finish("Old clay", (.48, .142, .067))
for sign, z in [(-1, 1.8), (1, 3.3)]:
    x = 5.15 * sign
    # A stack of reclaimed masonry and an open-ended striped barricade.
    for dz in (-.74, .74):
        beam(yard, "Foot", (x, .07, z+dz), (.68,.14,.21), iron)
        beam(yard, "Stanchion", (x,.49,z+dz), (.105,.97,.11), iron)
        beam(yard, "Reflector", (x,1,z+dz), (.13,.13,.13), gold)
    for y in (.36, .78):
        beam(yard, "Board", (x,y,z), (.1,.23,1.94), gold)
        for i in range(5):
            stripe = beam(yard, "Inclined stripe", (x,y,z-.74+i*.365), (.109,.244,.166), iron, 0)
            stripe.rotation_euler.x = .43
    for i in range(25):
        radius = rng.uniform(.08, .74)
        dx, dz = rng.uniform(-.48,.48), rng.uniform(-.72,.72)
        height = .09 + .32 * (1 - max(abs(dx)*2, abs(dz)*1.35))
        stone = beam(yard, "Spall", (x+dx,height/2,z-2.23+dz),
                     (.18+radius*.27,height,.14+radius*.24), brick if i%3==0 else slab,.036)
        for vert in stone.data.vertices:
            vert.co.x *= rng.uniform(.77,1.12)
            vert.co.y *= rng.uniform(.82,1.11)
        stone.rotation_euler.z = rng.uniform(-2,2)
    for j in range(4):
        beam(yard, "Lane dash", (sign*4.52,.008,z-j*.83), (.078,.014,.49),gold,0)

bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/"source_art"/"reclamation.blend"))
export(yard,"reclamation.glb")
