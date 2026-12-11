"""Model the Industrial sites and shared streetscape for mobile Godot."""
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
glass = finish("Smoke-blue glass", (.12, .25, .30), .30, .30)
safety = finish("Road marking ochre", (.72, .49, .16))
leaf = finish("Drought-tolerant foliage", (.21, .30, .19))


def posts(group, x0, z, count, spacing, y=1.65):
    span = (count - 1) * spacing
    for index in range(count):
        x = x0 + index * spacing
        beam(group, "Perimeter steel post", (x, y / 2, z), (.068, y, .068), zinc, 0)
    for height in (.33, y - .08):
        beam(group, "Perimeter steel rail", (x0 + span / 2, height, z),
             (span, .057, .063), dark, 0)


street = site("Grounded construction block")
beam(street, "Continuous asphalt terrain", (0, -.12, -2), (82, .20, 82), asphalt, 0)
beam(street, "Street center carriageway", (0, -.022, 7.0), (55, .055, 3.52), asphalt, 0)
for side in (-1, 1):
    beam(street, "Long sidewalk", (side * 6.42, -.023, -.55), (.79, .21, 12.22), concrete, .015)
    beam(street, "Sidewalk across frontage", (side * 7.98, .01, 5.06), (2.55, .25, .66), concrete, .018)
    for step in range(4):
        z = -5.13 + step * 2.63
        beam(street, "Longitudinal curb", (side * 6.00, .05, z), (.14, .18, 2.57), concrete, .012)
    for step in range(5):
        x = side * (1.38 + step * 1.79)
        beam(street, "Center line dash", (x, .008, 7.14), (.86, .02, .095), safety, 0)
    for x in (side * 5.65, side * 7.6):
        beam(street, "Traffic barricade base", (x, .075, 4.64), (.52, .15, .36), dark)
        beam(street, "Traffic barricade stem", (x, .34, 4.64), (.10, .64, .095), zinc)
        beam(street, "Traffic barricade reflector", (x, .55, 4.64), (.57, .19, .12), safety)
    x = side * 7.65
    for z in (-4.0, 1.66):
        beam(street, "Street planter", (x, .13, z), (.94, .26, .84), concrete, .054)
        beam(street, "Small tree trunk", (x, .71, z), (.10, 1.2, .10), brick)
        beam(street, "Clipped tree crown", (x, 1.51, z), (1.14, .94, 1.04), leaf, .28)
        beam(street, "Upper crown", (x + .14, 1.91, z + .09), (.74, .67, .72), leaf, .24)
for center in (-8.68, 7.92):
    beam(street, "Neighbor service building", (center, 1.75, -9.06), (6.26, 3.49, 2.35), brick)
    beam(street, "Neighbor parapet", (center, 3.54, -9), (6.38, .21, 2.44), dark)
    for offset in (-1.87, -.62, .63, 1.88):
        beam(street, "Neighbor transom pane", (center + offset, 2.10, -7.84), (.95, .67, .10), glass)
posts(street, -5.75, -6.73, 9, .68, 1.24)
posts(street, .31, -6.73, 9, .68, 1.24)

gate = site("Factory Gatehouse")
beam(gate, "Brick security office", (2.63, 1.19, -4.97), (2.90, 2.37, 1.89), brick)
beam(gate, "Cantilevered office roof", (2.63, 2.43, -4.95), (3.24, .23, 2.19), dark)
beam(gate, "Booth window recess", (2.51, 1.49, -3.98), (1.89, .81, .12), glass)
for x in (1.6, 2.5, 3.43):
    beam(gate, "Window mullion", (x, 1.49, -3.88), (.071, .83, .12), zinc)
beam(gate, "Loading steps", (2.83, .15, -3.78), (2.31, .30, .45), concrete)
posts(gate, -4.24, -4.62, 13, .39)
for x in (-3.1, 3.4):
    beam(gate, "Gate approach bollard", (x, .52, -2.79), (.16, 1.04, .16), safety, .026)

sorting = site("Sorting Yard")
for center in (-2.60, 2.39):
    beam(sorting, "Sorting bay wall", (center, 1.3, -5.41), (2.63, 2.60, .40), concrete)
    beam(sorting, "Covered stock bin", (center, .54, -4.47), (1.73, 1.08, 1.09), teal, .025)
    for offset in (-.63, -.23, .19, .60):
        beam(sorting, "Stock bin stiffener", (center + offset, .52, -3.90), (.083, .88, .09), zinc, .008)
    beam(sorting, "Stock bin lip", (center, 1.09, -4.42), (1.86, .13, 1.26), zinc)
beam(sorting, "Conveyor service platform", (0, 2.24, -5.30), (7.53, .15, .51), zinc)
for x in (-3.51, -.92, .92, 3.51):
    beam(sorting, "Conveyor upright", (x, 1.16, -5.27), (.122, 2.31, .13), dark)
beam(sorting, "Conveyor belt housing", (.12, 2.42, -5.43), (6.55, .28, .73), teal)

annex = site("Machinery Annex")
beam(annex, "Workshop siding", (0, 1.47, -5.49), (8.71, 2.94, .28), teal)
beam(annex, "Workshop lintel", (0, 2.95, -5.43), (8.88, .18, .45), zinc)
for index in range(21):
    beam(annex, "Standing seam", (-4.15 + index * .415, 1.51, -5.31), (.035, 2.73, .048), zinc, 0)
for side in (-1, 1):
    x = side * 3.20
    beam(annex, "Raised extraction duct", (x, 2.19, -4.89), (1.35, .34, .38), zinc)
    beam(annex, "Duct drop", (x + side * .57, 1.31, -4.89), (.28, 1.62, .42), zinc)
    beam(annex, "Extract fan housing", (x + side * .57, .53, -4.88), (.70, 1.05, .84), dark)
beam(annex, "Overhead line", (0, 2.57, -5.10), (6.93, .13, .23), safety)


bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "source_art" / "industrial_streets.blend"))
for group, filename in ((street, "worksite_street.glb"), (gate, "factory_gatehouse.glb"),
                        (sorting, "sorting_yard.glb"), (annex, "machinery_annex.glb")):
    export(group, filename)
