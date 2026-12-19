"""Early Industrial backdrops for the two scenery-less Industrial sites.

Stack Yard is the campaign's showcase and performance site, so the backdrop
stays cheap (single material-batched collection, well under the 3,044-triangle
finale outlier) and sits outside the transfer tower's fall band (z −4.5…−5.9).
Everything is visual only; scenery_export writes meshes without collision.
"""
from pathlib import Path
import sys

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from scenery_export import ROOT, beam, export, finish, reset_scene, site


reset_scene()
asphalt = finish("Muted blue asphalt", (.13, .16, .18))
concrete = finish("Sand-toned concrete", (.48, .44, .36))
brick = finish("Fired warehouse brick", (.34, .17, .10))
dark = finish("Coal enamel", (.063, .082, .091), .56, .28)
teal = finish("Petrol enamel", (.095, .19, .20), .41, .30)
zinc = finish("Galvanized steel", (.35, .43, .43), .48, .38)
safety = finish("Road marking ochre", (.72, .49, .16))


def posts(group, x0, z, count, spacing, y=1.65):
    span = (count - 1) * spacing
    for index in range(count):
        x = x0 + index * spacing
        beam(group, "Yard steel post", (x, y / 2, z), (.068, y, .068), zinc, 0)
    for height in (.33, y - .08):
        beam(group, "Yard steel rail", (x0 + span / 2, height, z),
             (span, .057, .063), dark, 0)


def container(group, name, x, y, z, body, ends):
    """A shipping container: two end caps ride on a ribbed body."""
    beam(group, name + " body", (x, y, z), (5.4, 1.62, 1.34), body, .012)
    for side in (-2.66, 2.66):
        beam(group, name + " end", (x + side, y, z), (.08, 1.62, 1.34), ends, 0)
    for index in range(7):
        beam(group, name + " rib", (x - 2.1 + index * .7, y + .81, z),
             (5.0, .05, 1.3), ends, 0)


# Stack Yard: a freight transfer yard behind the tower. Backdrop at z −6.4,
# past the fall band; side stock only beyond x ±3.9 so released pieces have
# open ground to fall through.
yard = site("Stack Yard")
beam(yard, "Yard asphalt pad", (0, -.11, -3.4), (17.4, .18, 7.2), asphalt, 0)
container(yard, "Backdrop container lower", -2.2, .81, -6.42, teal, dark)
container(yard, "Backdrop container upper", -1.5, 2.43, -6.46, dark, teal)
container(yard, "Backdrop container lower right", 2.75, .81, -6.38, zinc, dark)
container(yard, "Backdrop container upper right", 2.2, 2.43, -6.44, brick, dark)
beam(yard, "Container crane sill", (0, .22, -7.1), (9.4, .44, .56), concrete)
for x in (-4.35, 4.35):
    beam(yard, "Container crane leg", (x, 1.9, -7.1), (.30, 3.8, .30), safety, 0)
beam(yard, "Container crane beam", (0, 3.95, -7.1), (9.6, .34, .46), safety, 0)
for x in (-3.9, 3.9):
    beam(yard, "Yard floodlight mast", (x, 1.55, -6.9), (.16, 3.1, .16), zinc)
    beam(yard, "Floodlight head", (x, 3.18, -6.82), (.5, .2, .26), dark)
for side in (-1, 1):
    beam(yard, "Spur rail", (side * 1.42, .04, -5.05), (.12, .1, 9.2), zinc, 0)
posts(yard, -5.4, -2.75, 12, .55, 1.24)
for index in range(4):
    beam(yard, "Loose pallet", (-4.6 + index * 2.6, .09, -3.05),
         (1.05, .18, .8), brick, index * .04)


bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "source_art" / "early_industrial.blend"))
export(yard, "stack_yard.glb")
