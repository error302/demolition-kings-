"""Author the late district sites and reusable older facade skins for Godot."""
from pathlib import Path
import sys

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from scenery_export import ROOT, beam, export, finish, reset_scene, site


reset_scene()
stone = finish("Pale cast concrete", (.43, .40, .34))
red = finish("Fired brick", (.34, .17, .11))
iron = finish("Charcoal painted steel", (.062, .080, .091), .51, .24)
zinc = finish("Galvanized hardware", (.31, .40, .42), .49, .52)
blue = finish("Blue powder coat", (.14, .25, .30), .41, .22)
glass = finish("Olive-blue glazing", (.092, .20, .23), .25, .32)
cream = finish("Painted timber", (.63, .54, .37))
ochre = finish("Safety stencil ochre", (.79, .46, .12))
green = finish("Clipped leaves", (.19, .29, .17))
wood = finish("Crate slats", (.42, .27, .15))


def window(group, x, y, z, width, height):
    beam(group, "Window casing", (x, y, z), (width + .12, height + .12, .085), cream)
    beam(group, "Recessed glazing", (x, y, z + .052), (width, height, .035), glass)
    beam(group, "Center mullion", (x, y, z + .074), (.055, height, .035), cream)
    beam(group, "Transom", (x, y + height * .18, z + .074), (width, .047, .035), cream)


def bay(group, x, z, width, sill):
    beam(group, "Steel door jamb", (x, sill + 1.18, z), (width + .22, 2.36, .18), iron)
    for row in range(8):
        beam(group, "Insulated shutter slat", (x, sill + .15 + row * .279, z + .12),
             (width, .245, .063), blue, .009)
    beam(group, "Jamb drip edge", (x, sill + 2.39, z + .10), (width + .30, .13, .45), zinc)


def bollard(group, x, z):
    beam(group, "Bollard footing", (x, .09, z), (.29, .18, .27), stone)
    beam(group, "Traffic bollard", (x, .45, z), (.13, .74, .15), ochre, .021)
    beam(group, "Reflector collar", (x, .65, z), (.143, .08, .16), cream, .01)


towers = site("Twin Towers • utilities court")
beam(towers, "Pumping station masonry", (0, 1.29, -5.64), (8.2, 2.58, .26), red)
beam(towers, "Pumping station lintel", (0, 2.63, -5.49), (8.29, .18, .60), stone)
for x in (-3.0, 0, 3.0):
    window(towers, x, 1.72, -5.46, 1.56, .76)
for x in (-3.71, 3.71):
    beam(towers, "Pipe plinth", (x, .22, -3.76), (.96, .44, .72), stone)
    beam(towers, "Vertical header", (x, 1.62, -3.91), (.24, 2.80, .42), zinc)
    beam(towers, "Header elbow box", (x, 3.09, -4.23), (.43, .32, .88), blue)
    for y in (.80, 1.55, 2.31):
        beam(towers, "Clamped pipe flange", (x, y, -3.91), (.39, .09, .55), iron)
    bollard(towers, x + (.46 if x < 0 else -.46), -3.05)
beam(towers, "High service header", (0, 3.12, -4.59), (7.66, .19, .29), zinc)

workshop = site("Workshop Strip • trades yard")
beam(workshop, "Rendered workshop frontage", (0, 1.40, -5.74), (8.75, 2.80, .30), stone)
beam(workshop, "Steel fascia", (0, 2.84, -5.62), (8.88, .18, .53), iron)
for x in (-2.60, .03):
    bay(workshop, x, -5.52, 2.07, .10)
window(workshop, 2.79, 1.59, -5.53, 1.63, .79)
beam(workshop, "Outdoor service bench", (3.43, .81, -4.61), (1.38, .18, .64), cream)
for x in (2.96, 3.89):
    beam(workshop, "Bench leg", (x, .37, -4.61), (.12, .74, .36), iron)
for x in (-3.6, 2.04):
    bollard(workshop, x, -3.40)

access = site("Clear Access • emergency approach")
beam(access, "Utility station return", (0, 1.39, -5.69), (7.97, 2.78, .34), stone)
bay(access, -.12, -5.46, 3.15, .13)
beam(access, "Red exit canopy", (-.12, 2.62, -5.04), (3.69, .17, 1.24), red)
for x in (-2.58, 2.59):
    beam(access, "Emergency route curb", (x, .08, -3.68), (.25, .16, 2.21), stone)
    for i in range(3):
        beam(access, "Curb reflector", (x, .17, -2.94 - i * .63), (.24, .025, .25), ochre, 0)
    bollard(access, x, -4.66)
for x in (-1.0, -.53, -.06, .42, .89):
    beam(access, "Exit threshold marking", (x, .02, -4.09), (.23, .02, .44), cream, 0)

practice = site("First Swing • training yard")
beam(practice, "Training courtyard wall", (0, 1.02, -4.77), (7.61, 2.04, .27), red)
beam(practice, "Coping course", (0, 2.08, -4.74), (7.75, .14, .45), stone)
for x in (-3.71, -2.23, 2.23, 3.71):
    beam(practice, "Wall return pier", (x, 1.00, -4.63), (.31, 2.00, .49), red)
    beam(practice, "Cast pier cap", (x, 2.08, -4.56), (.45, .16, .51), stone)
for x in (-3.37, 3.37):
    bollard(practice, x, -3.16)

cedar = site("Cedar House • residential frontage")
beam(cedar, "Clapboard neighbor", (1.05, 1.30, -5.42), (6.05, 2.60, 1.67), cream)
beam(cedar, "Roof shingle fascia", (1.05, 2.61, -5.42), (6.31, .19, 1.94), iron)
for x in (-1.03, 1.00, 3.21):
    window(cedar, x, 1.36, -4.54, .93, 1.12)
for y in (.26, .52, .79, 2.10, 2.35):
    beam(cedar, "Clapboard course", (1.05, y, -4.56), (5.93, .057, .053), wood, 0)
for x in (-3.43, 3.33):
    beam(cedar, "Garden bed curb", (x, .19, -3.84), (1.43, .38, .86), stone)
    beam(cedar, "Low clipped hedge", (x, .57, -3.83), (1.26, .52, .69), green, .18)

loading = site("Loading Bay • freight frontage")
beam(loading, "Raised dock platform", (0, .35, -5.18), (8.66, .7, 1.44), stone)
beam(loading, "Corrugated loading wall", (0, 1.76, -5.85), (8.68, 3.50, .29), iron)
for x in (-2.56, .01, 2.59):
    bay(loading, x, -5.67, 2.04, .71)
    for xoff in (-.71, .71):
        beam(loading, "Dock bumper", (x+xoff, .42, -4.39), (.26, .49, .18), iron, .026)
beam(loading, "Continuous loading lip", (0, .74, -4.44), (8.57, .08, .15), ochre, .012)

# Skins use a one-unit face. Godot scales it to each existing physics module.
wall_skin = site("Practice wall panel skin")
for y in (-.28, .05, .38):
    beam(wall_skin, "Inset masonry joint", (0, y, .002), (.95, .015, .016), wood, 0)
for x, y in ((-.13, -.40), (.19, -.12), (-.16, .22), (.13, .43)):
    beam(wall_skin, "Staggered head joint", (x, y, .003), (.018, .20, .018), wood, 0)

house_skin = site("Cedar House window skin")
for x in (-.35, 0, .35):
    window(house_skin, x, .04, .025, .26, .59)
beam(house_skin, "Projecting sill", (0, -.39, .072), (.99, .12, .11), cream)

cargo_skin = site("Loading Bay freight crate skin")
for x in (-.36, .36):
    beam(cargo_skin, "Crate edge strap", (x, 0, .035), (.086, .95, .075), iron, .008)
for y in (-.28, .04, .34):
    beam(cargo_skin, "Raised freight slat", (0, y, .017), (.83, .11, .048), wood, .007)


bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "source_art" / "late_industrial.blend"))
for group, filename in (
    (towers, "twin_towers"), (workshop, "workshop_strip"), (access, "clear_access"),
    (practice, "training_courtyard"), (cedar, "cedar_house_frontage"), (loading, "loading_bay_frontage"),
    (wall_skin, "facade_masonry_skin"), (house_skin, "facade_window_skin"), (cargo_skin, "facade_freight_skin")
):
    export(group, filename + ".glb")
