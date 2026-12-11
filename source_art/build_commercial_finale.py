"""Build the last three Commercial sites and their batched visual models."""
from pathlib import Path
import sys

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from scenery_export import ROOT, beam, export, finish, reset_scene, site


reset_scene()
stone = finish("Pale precast concrete", (.43, .41, .34))
brick = finish("Weathered terracotta brick", (.38, .20, .135))
dark = finish("Charcoal frame", (.075, .091, .107), .56, .25)
green = finish("Green service enamel", (.12, .27, .25), .49, .26)
gold = finish("Yellow service paint", (.74, .48, .10))
glass = finish("Reflective blue glazing", (.12, .28, .34), .22, .32)
zinc = finish("Galvanized steel", (.36, .44, .46), .48, .39)

lane = site("Narrow Service Lane")
for side in (-1, 1):
    x = side * 3.23
    beam(lane, "Service courtyard retaining wall", (x, .86, -3.45), (.36, 1.68, 3.64), brick)
    beam(lane, "Wall coping", (x, 1.76, -3.45), (.48, .15, 3.79), stone)
    for z in (-2.10, -3.41, -4.72):
        beam(lane, "Square brick pilaster", (x, .87, z), (.51, 1.72, .31), brick)
    beam(lane, "Drainage curb", (side * 2.35, .08, -3.62), (.21, .16, 2.40), stone)
    for z in (-2.64, -3.24, -3.84, -4.44):
        beam(lane, "Delivery edge paint", (side * 1.48, .028, z), (.085, .018, .41), gold, 0)
beam(lane, "Service building return", (0, 1.22, -5.27), (5.96, 2.44, .29), stone)
beam(lane, "Recessed goods door jamb", (0, 1.03, -5.09), (2.19, 2.06, .17), dark)
for y in (.27, .61, .95, 1.29, 1.63, 1.97):
    beam(lane, "Rolled goods door slat", (0, y, -4.98), (1.98, .29, .09), green)
for x in (-1.27, 1.27):
    beam(lane, "Dock protection tube", (x, .38, -4.82), (.13, .76, .13), gold, .024)

store = site("Split-Level Store")
beam(store, "Lower terraced footing", (1.5, .23, -5.25), (4.0, .46, 1.54), stone)
beam(store, "Upper pedestrian terrace", (-1.83, .72, -5.25), (3.26, 1.44, 1.54), stone)
for step in range(5):
    beam(store, "Cast stair tread", (-2.45, .12 + step * .12, -3.49 - step * .23),
         (1.06, .24 + step * .24, .26), stone)
beam(store, "Recessed upper display windows", (-1.74, 2.43, -5.76), (3.20, 1.82, .13), glass)
beam(store, "Lower shop windows", (1.80, 1.49, -5.76), (3.62, 1.98, .13), glass)
for center, lower, higher in ((-1.74, 1.51, 3.34), (1.80, .49, 2.49)):
    beam(store, "Projecting shop fascia", (center, higher, -5.60), (3.64, .22, .45), brick)
    for offset in (-1.56, -.78, 0, .78, 1.56):
        beam(store, "Dark glazing mullion", (center + offset, (lower + higher) / 2, -5.65),
             (.08, higher - lower, .16), dark)
    beam(store, "Brushed metal handrail", (center, lower + .84, -4.52), (3.2, .075, .09), zinc)
    for offset in (-1.49, 0, 1.49):
        beam(store, "Handrail upright", (center + offset, lower + .4, -4.52), (.08, .87, .09), zinc)

depot = site("Deadline Depot")
beam(depot, "Steel frame depot back wall", (0, 1.52, -5.89), (9.0, 3.04, .22), dark)
beam(depot, "Loading platform", (0, .25, -5.30), (8.78, .5, 1.30), stone)
beam(depot, "Roof fascia", (0, 3.13, -5.79), (9.05, .22, .49), zinc)
for center in (-2.67, 0, 2.67):
    beam(depot, "Freight bay jamb liner", (center, 1.69, -5.68), (2.13, 2.37, .17), green)
    for y in (.79, 1.09, 1.39, 1.69, 1.99, 2.29, 2.59):
        beam(depot, "Insulated shutter rib", (center, y, -5.55), (1.90, .245, .11), zinc)
    for offset in (-.71, .71):
        beam(depot, "Dock rubber bumper", (center + offset, .29, -4.59), (.24, .35, .17), dark, .032)
    beam(depot, "Bay warning stripe", (center, .024, -4.12), (1.71, .021, .10), gold, 0)
for x in (-3.92, 3.92):
    beam(depot, "Apron reflector bollard", (x, .49, -4.25), (.15, .98, .15), gold, .022)


bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "source_art" / "commercial_finale.blend"))
for group, filename in ((lane, "narrow_service_lane.glb"),
                        (store, "split_level_store.glb"), (depot, "deadline_depot.glb")):
    export(group, filename)
