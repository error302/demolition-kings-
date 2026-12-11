"""Author the two campaign finale sites and their reusable facade skins."""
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
rust = finish("Oxide red wash", (.30, .14, .09))
soot = finish("Sooted firebrick", (.20, .14, .11))
brass = finish("Aged brass trim", (.52, .40, .16), .38, .62)


def window(group, x, y, z, width, height):
    beam(group, "Window casing", (x, y, z), (width + .12, height + .12, .085), cream)
    beam(group, "Recessed glazing", (x, y, z + .052), (width, height, .035), glass)
    beam(group, "Center mullion", (x, y, z + .074), (.055, height, .035), cream)
    beam(group, "Transom", (x, y + height * .18, z + .074), (width, .047, .035), cream)


def shutter(group, x, z, width, sill, rows=8):
    beam(group, "Steel door jamb", (x, sill + 1.18, z), (width + .22, 2.36, .18), iron)
    for row in range(rows):
        beam(group, "Insulated shutter slat", (x, sill + .15 + row * 2.10 / rows, z + .12),
             (width, 2.10 / rows - .03, .063), blue, .009)
    beam(group, "Jamb drip edge", (x, sill + 2.39, z + .10), (width + .30, .13, .45), zinc)


def bollard(group, x, z):
    beam(group, "Bollard footing", (x, .09, z), (.29, .18, .27), stone)
    beam(group, "Traffic bollard", (x, .45, z), (.13, .74, .15), ochre, .021)
    beam(group, "Reflector collar", (x, .65, z), (.143, .08, .16), cream, .01)


def chimney(group, x, z, height, bands):
    beam(group, "Flue plinth", (x, .28, z), (1.02, .56, 1.02), stone)
    beam(group, "Flue shaft", (x, height * .5 + .5, z), (.78, height, .78), red, .025)
    for index in range(bands):
        band = .70 + index * (height - .7) / max(1, bands - 1)
        beam(group, "Flue band", (x, band, z), (.84, .085, .84), iron, .006)
    beam(group, "Flue crown", (x, height + .56, z), (.92, .16, .92), soot, .012)


def drum(group, x, z, radius=.34):
    beam(group, "Cable drum cheek", (x - .11, radius, z), (.07, radius * 2, radius * 2), cream, .008)
    beam(group, "Cable drum cheek", (x + .11, radius, z), (.07, radius * 2, radius * 2), cream, .008)
    beam(group, "Cable drum core", (x, radius, z), (.16, radius * 1.20, radius * 1.20), iron, .006)


def pallet(group, x, z, tiers=3):
    beam(group, "Pallet deck", (x, .09, z), (.92, .10, .86), cream, .006)
    for tier in range(tiers):
        beam(group, "Stacked crate", (x, .19 + tier * .24, z), (.66, .22, .62), red, .009)


final = site("Final Shift • forge hall")
beam(final, "Forge hall brick frontage", (0, 1.62, -5.72), (9.30, 3.24, .34), red)
beam(final, "Hall coping", (0, 3.30, -5.66), (9.42, .16, .52), stone)
beam(final, "Hall string course", (0, 2.42, -5.50), (9.32, .12, .22), stone, .006)
for x in (-3.62, -1.86):
    window(final, x, 2.02, -5.49, 1.24, .74)
shutter(final, 1.62, -5.53, 2.42, .12, 7)
beam(final, "Charge opening hearth", (-.24, .78, -4.96), (2.52, 1.56, .62), soot)
beam(final, "Hearth lintel", (-.24, 1.62, -4.98), (2.74, .22, .74), iron)
beam(final, "Hearth sill", (-.24, .04, -4.62), (2.54, .10, .82), stone, .006)
for x in (-1.24, -.80, -.36, .08, .52, .74):
    beam(final, "Hearth heat bar", (x, .86, -4.63), (.055, .24, .05), ochre, 0)
chimney(final, -4.16, -5.42, 3.10, 4)
chimney(final, 4.16, -5.34, 2.62, 4)
beam(final, "Overhead charge pipe", (0, 3.66, -4.72), (8.62, .16, .24), zinc)
for x in (-3.10, -1.02, 1.06, 3.12):
    beam(final, "Pipe saddle", (x, 3.50, -4.72), (.22, .34, .40), iron, .008)
    bollard(final, x, -3.36)
drum(final, -3.16, -3.86)
drum(final, 3.30, -3.78, .28)
pallet(final, 3.62, -4.62, 2)
beam(final, "Shift notice board", (-3.62, 1.24, -4.86), (.86, .62, .09), cream, .008)
beam(final, "Notice board frame", (-3.62, 1.24, -4.82), (.94, .70, .05), iron, .006)
for x in (-4.72, 4.72):
    beam(final, "Yard rail post", (x, .52, -3.98), (.11, 1.04, .11), iron, .006)
    beam(final, "Yard rail bar", (x, .86, -4.44), (.09, .08, 1.02), ochre, 0)

kings = site("King's Contract • crown foundry")
beam(kings, "Foundry gate masonry", (0, 1.74, -5.86), (9.36, 3.48, .40), stone)
for x in (-3.24, 3.24):
    beam(kings, "Crown gate pier", (x, 2.02, -5.30), (1.16, 4.04, 1.02), red)
    beam(kings, "Pier plinth", (x, .22, -5.28), (1.34, .44, 1.20), stone)
    beam(kings, "Pier capital", (x, 4.10, -5.28), (1.42, .22, 1.22), stone, .014)
    beam(kings, "Pier brass band", (x, 3.62, -4.78), (1.05, .09, .08), brass, .004)
    for row in range(3):
        beam(kings, "Pier mortar course", (x, .98 + row * .92, -4.78),
             (1.02, .045, .055), cream, 0)
beam(kings, "Crown lintel", (0, 4.24, -5.24), (8.34, .34, 1.12), iron, .016)
beam(kings, "Crown lintel cap", (0, 4.46, -5.24), (8.52, .12, 1.22), stone, .008)
# An original crown emblem: three stepped points over a laurel band.
for x in (-.54, -.18, .18, .54):
    beam(kings, "Emblem point", (x, 3.86 + (.18 if abs(x) < .3 else 0.0), -4.66),
         (.16, .34 + (.12 if abs(x) < .3 else 0.0), .07), brass, .006)
beam(kings, "Emblem band", (0, 3.62, -4.66), (1.62, .14, .07), brass, .006)
for x in (-.70, .70):
    beam(kings, "Emblem laurel", (x, 3.62, -4.66), (.16, .42, .07), brass, .006)
beam(kings, "Ceremonial portal", (0, 1.62, -5.52), (4.06, 3.24, .30), iron)
shutter(kings, 0, -5.36, 3.34, .16, 9)
for x in (-2.86, 2.86):
    window(kings, x, 2.36, -5.62, 1.02, .68)
beam(kings, "Weighbridge plate", (0, .03, -3.72), (3.44, .06, 1.24), iron, .008)
for x in (-1.72, 1.72):
    beam(kings, "Weighbridge rail", (x, .10, -3.72), (.11, .09, 1.30), ochre, .004)
for x in (-1.05, -.35, .35, 1.05):
    beam(kings, "Weighbridge tread", (x, .075, -3.72), (.10, .05, 1.10), zinc, 0)
beam(kings, "Tally hut floor", (3.62, .12, -4.34), (1.52, .24, 1.34), stone)
beam(kings, "Tally hut body", (3.62, .92, -4.34), (1.42, 1.40, 1.24), cream)
beam(kings, "Tally hut roof", (3.62, 1.68, -4.34), (1.62, .14, 1.42), iron)
window(kings, 3.62, .98, -3.72, .68, .56)
for x in (-4.24, 4.24):
    beam(kings, "Ceremonial chain post", (x, .54, -4.02), (.14, 1.08, .14), brass, .008)
    for index in range(4):
        beam(kings, "Chain link", (x, .34 + index * .21, -3.80), (.09, .12, .16), zinc, 0)
    bollard(kings, x, -3.16)

# Skins use a one-unit face. Godot scales it to each existing physics module.
forge_skin = site("Forge module skin")
for y in (-.34, -.06, .22):
    beam(forge_skin, "Riveted plate seam", (0, y, .006), (.94, .035, .022), iron, .004)
for x, y in ((-.28, -.20), (.04, .02), (.28, .30), (-.10, .40)):
    beam(forge_skin, "Plate rivet", (x, y, .014), (.045, .045, .028), zinc, 0)
beam(forge_skin, "Soot wash", (0, -.42, .004), (.92, .10, .012), soot, 0)

crown_skin = site("Crown module skin")
beam(crown_skin, "Crown panel frame", (0, 0, .006), (.94, .06, .026), brass, .004)
beam(crown_skin, "Crown panel frame", (0, .34, .006), (.94, .06, .026), brass, .004)
beam(crown_skin, "Crown inlay band", (0, -.30, .006), (.94, .05, .026), brass, .004)
for x in (-.30, .30):
    beam(crown_skin, "Crown inlay upright", (x, .02, .006), (.055, .62, .026), brass, .004)
beam(crown_skin, "Crown inlay point", (0, .40, .006), (.16, .18, .030), brass, .004)


bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "source_art" / "final_shift.blend"))
for group, filename in (
    (final, "final_shift"), (kings, "kings_contract"),
    (forge_skin, "facade_forge_skin"), (crown_skin, "facade_crown_skin")
):
    export(group, filename + ".glb")
