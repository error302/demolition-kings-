"""Blender 5.3 - painted facade skins for the common demolition modules.

Every contract module is a box with a tint. The five contracts that have a
`facade` already look like buildings; the other 25 are flat tinted boxes.
This script paints a set of reusable skins in the same vertex-colour style as
build_orchard.py, sized to the module shapes that appear most often.

Each skin is authored at a nominal 1x1x1 and scaled by Graybox.add_details to
the module's real size, so one skin covers every module of that shape family.
World axes in metres: X across, Y up, Z toward the player.
"""
from pathlib import Path
from math import pi
from random import Random
import bpy
import bmesh
from mathutils import Vector, Matrix

bpy.ops.wm.read_factory_settings(use_empty=True)
root = Path(__file__).resolve().parents[1]
rng = Random(4419)
bm = bmesh.new()
paint = bm.verts.layers.float_color.new("Color")

# Palette shared with the orchard set so the whole game reads as one world.
cream, gold, amber = "f1c889", "ffc72e", "cb6e16"
red, brick, terracotta = "c93222", "b64121", "d5532d"
pine, leaf, lime, wood = "11655a", "4a9533", "93bf38", "704236"
dark, petrol, aqua, white = "243246", "125364", "138f98", "fff0c2"
stone, slate = "887768", "64818e"


def shape(c, x, y, z, w, h, d, n=0, taper=1, bevel=0, angle=0, tilt=0, turn=0, ao=.78):
    if n < 0:
        v = bmesh.ops.create_icosphere(bm, subdivisions=-n, radius=.5)["verts"]
    elif n:
        v = bmesh.ops.create_cone(bm, segments=n, radius1=.5, radius2=.5 * taper,
                                  depth=1, cap_ends=True)["verts"]
    else:
        v = bmesh.ops.create_cube(bm, size=1)["verts"]
    mat = (Matrix.Translation(Vector((x, -z, y)))
           @ Matrix.Rotation(turn, 4, "Z")
           @ Matrix.Rotation(-angle, 4, "Y")
           @ Matrix.Rotation(tilt, 4, "X")
           @ Matrix.Diagonal((w, d, h, 1)))
    bmesh.ops.transform(bm, verts=v, matrix=mat)
    rgb = [(u / 255) ** 1.83 for u in bytes.fromhex(c)]
    for a in v:
        k = ao + (1 - ao) * max(0, min(1, (a.co.z - y) / h + .5))
        a[paint] = (*[ch * k for ch in rgb], 1)
    if bevel:
        edges = {e for a in v for e in a.link_edges}
        bmesh.ops.bevel(bm, geom=list(edges) + v, offset=bevel, segments=1, affect="EDGES")


def export(name):
    global bm, paint
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(ob)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    mesh.color_attributes.active_color_index = 0
    mesh.materials.append(material)
    bpy.ops.export_scene.gltf(
        filepath=str(root / "assets/models/environment" / (name + ".glb")),
        export_format="GLB", use_selection=True, export_animations=False,
        export_vertex_color="MATERIAL")
    bm = bmesh.new()
    paint = bm.verts.layers.float_color.new("Color")


material = bpy.data.materials.new("Facade enamel")
material.use_nodes = True
material.use_backface_culling = True
tint = material.node_tree.nodes.new("ShaderNodeVertexColor")
tint.layer_name = "Color"
material.node_tree.links.new(tint.outputs["Color"],
                             material.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
material.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .82


def brick_course(y, rows, cols, jitter=0.0):
    """A band of staggered brick courses across the full width."""
    step = 1.0 / rows
    for j in range(rows):
        edge = -.5
        while edge < .5:
            span = .34 if j % 2 else .5
            end = min(.5, edge + span)
            col = rng.choice([terracotta, "dd6239", "c54b27", "df6843", "c64b32"])
            shape(col, (end + edge) / 2, y + j * step, .012,
                  end - edge - .022, step * .86, .024, bevel=.004)
            edge = end


def window(cx, cy, w, h):
    """A framed window: dark recess, glazing bars, pale surround."""
    shape(petrol, cx, cy, .022, w, h, .03)
    shape(aqua, cx, cy, .034, w * .86, h * .86, .022)
    shape(cream, cx, cy, .046, w * 1.14, h * 1.12, .03, bevel=.006)
    shape(petrol, cx, cy, .05, w * .92, h * .92, .026)
    shape(aqua, cx, cy, .058, w * .78, h * .78, .018)
    # Glazing bars.
    shape(cream, cx, cy, .066, .022, h * .8, .012)
    shape(cream, cx, cy, .066, w * .8, .022, .012)
    # Sill.
    shape(white, cx, cy - h * .56, .058, w * 1.22, .036, .055, bevel=.006)


def door(cx, cy, w, h):
    shape(wood, cx, cy, .028, w, h, .04, bevel=.008)
    shape(cream, cx, cy + h * .34, .05, w * .72, h * .22, .022)
    shape(gold, cx + w * .28, cy, .056, .028, .028, .02, n=8, tilt=pi / 2)


# --- Skin A: brick wall panel (small modules) ---
# Mostly masonry, with one small vent so a wall of these reads as a wall.
brick_course(-.46, 8, 4)
shape(stone, 0, -.47, .02, 1.0, .07, .1, bevel=.01)
shape(dark, .22, .28, .03, .16, .12, .03, bevel=.004)
for j in range(3):
    shape(slate, .22, .24 + j * .04, .042, .13, .014, .02)
export("facade_brick_small")

# --- Skin B: rendered wall with a sign band (shop modules) ---
shape(cream, 0, 0, .01, .96, .92, .02)
shape(stone, 0, -.44, .02, 1.0, .08, .1, bevel=.01)
shape(amber, 0, .34, .03, .96, .12, .04, bevel=.008)
shape(petrol, 0, .34, .046, .7, .06, .02)
for j in range(3):
    shape(slate, -.3 + j * .3, -.2, .03, .2, .03, .02)
export("facade_shop_small")

# --- Skin C: wide brick band with a stone string course ---
brick_course(-.44, 7, 4)
shape(stone, 0, .1, .03, 1.0, .09, .06, bevel=.008)
shape(stone, 0, -.46, .02, 1.0, .07, .1, bevel=.01)
export("facade_brick_wide")

# --- Skin D: stone block with a quoin edge ---
shape(cream, 0, 0, .01, .96, .92, .02)
for j in range(5):
    shape(stone, -.42, -.36 + j * .18, .03, .12, .12, .06, bevel=.008)
shape(stone, 0, -.44, .02, 1.0, .08, .1, bevel=.01)
shape(dark, .2, .2, .03, .18, .1, .03, bevel=.004)
export("facade_stone_large")

# --- Skin E: timber door with a fanlight ---
shape(cream, 0, 0, .01, .96, .92, .02)
door(0, -.06, .42, .66)
shape(petrol, 0, .34, .03, .44, .2, .03)
shape(gold, 0, .34, .046, .2, .07, .022, bevel=.004)
shape(stone, 0, -.44, .02, 1.0, .08, .1, bevel=.01)
export("facade_door")

# --- Skin F: concrete lintel with a hazard band ---
shape(slate, 0, 0, .01, .98, .8, .02)
for i in range(7):
    shape(gold if i % 2 == 0 else dark, -.42 + i * .14, 0, .03, .14, .5, .03)
shape(stone, 0, .36, .03, 1.0, .08, .06)
shape(stone, 0, -.36, .03, 1.0, .08, .06)
export("facade_lintel")

# --- Skin G: floor slab edge ---
shape(slate, 0, 0, .01, .98, .8, .02)
shape(dark, 0, .3, .026, .98, .06, .03)
shape(amber, 0, -.28, .026, .98, .07, .03)
export("facade_slab")

# --- Skin H: timber crate with steel banding ---
shape(wood, 0, 0, .01, .96, .88, .02)
for j in range(4):
    shape("8a5a34", 0, -.3 + j * .2, .026, .96, .03, .02)
for side in (-1, 1):
    shape(slate, side * .36, 0, .03, .07, .9, .03)
shape(white, 0, .02, .04, .28, .2, .02, bevel=.004)
shape(red, 0, .02, .05, .16, .08, .02)
export("facade_crate")

print("facade skins exported")
