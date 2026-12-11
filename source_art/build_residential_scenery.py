"""Build the editable Residential scenery and three collision-free mobile GLBs."""
from pathlib import Path

import bpy


ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "models" / "environment"
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)


def material(name, rgb, roughness=.82):
    value = bpy.data.materials.new(name)
    value.diffuse_color = (*rgb, 1.0)
    value.use_nodes = True
    shader = value.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb, 1.0)
    shader.inputs["Roughness"].default_value = roughness
    return value


brick = material("Weathered clay", (.33, .17, .115))
mortar = material("Light mortar", (.54, .43, .30))
slate = material("Charcoal slate", (.09, .13, .15))
timber = material("Oiled timber", (.36, .24, .14))
green = material("Yew leaves", (.115, .24, .135))
iron = material("Painted iron", (.12, .21, .19))
sand = material("Sandstone paving", (.43, .36, .26))
glass = material("Clouded glass", (.16, .29, .31), .38)


def group(name):
    collection = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(collection)
    return collection


def block(collection, name, center, dims, finish, bevel=0.018):
    # Input conventions match Godot world axes. Blender uses Z up.
    x, y, z = center
    w, h, d = dims
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, -z, y))
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = (w, d, h)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(finish)
    if bevel:
        edge = obj.modifiers.new("Soft edge", "BEVEL")
        edge.width = bevel
        edge.segments = 1
        bpy.ops.object.modifier_apply(modifier=edge.name)
    for old in list(obj.users_collection):
        old.objects.unlink(obj)
    collection.objects.link(obj)
    return obj


def hedge(collection, x, z, length):
    block(collection, "Low masonry planter", (x, .19, z), (length, .38, .55), brick)
    block(collection, "Planter coping", (x, .40, z), (length + .13, .10, .65), mortar)
    for index in range(5):
        offset = (index - 2) * length / 5.0
        block(collection, "Clipped yew", (x + offset, .58 + index % 2 * .065, z),
              (length / 4.0, .38, .51), green, .08)


def rail(collection, x, z, width):
    for level in (.48, .90):
        block(collection, "Iron rail", (x, level, z), (width, .055, .085), iron)
    for index in range(11):
        offset = (index / 10.0 - .5) * width
        block(collection, "Railing picket", (x + offset, .68, z), (.055, .80, .068), iron, .009)


def paving(collection, z, center=0.0):
    for row in range(2):
        for column in range(8):
            x = center + (column - 3.5) * .50
            block(collection, "Individual sandstone paver", (x, .012, z - row * .35),
                  (.46, .027, .31), sand, .008)


def windows(collection, x, z):
    block(collection, "Stone window surround", (x, 1.14, z), (.65, .82, .13), mortar)
    block(collection, "Clouded window pane", (x, 1.15, z + .075), (.52, .68, .04), glass)
    block(collection, "Timber glazing bar", (x, 1.15, z + .107), (.04, .68, .04), timber)
    block(collection, " projecting sill", (x, .72, z + .10), (.72, .07, .24), mortar)


duplex = group("Brick Duplex • rear garden")
block(duplex, "Brick rear boundary", (0, .50, -5.06), (7.20, 1.0, .27), brick)
block(duplex, "Stone wall coping", (0, 1.04, -5.06), (7.35, .09, .40), mortar)
for x in (-3.55, -1.80, 0.0, 1.8, 3.55):
    block(duplex, "Masonry pillar", (x, .61, -5.02), (.33, 1.22, .43), brick)
paving(duplex, -4.22)
hedge(duplex, 2.80, -4.48, 1.48)

corner = group("Corner Row • terrace edge")
block(corner, "Far terrace facade", (-1.68, .96, -5.43), (3.75, 1.92, .38), brick)
block(corner, "Slate parapet", (-1.68, 1.98, -5.43), (3.94, .17, .59), slate)
for x in (-2.72, -1.65, -.58):
    windows(corner, x, -5.19)
rail(corner, 2.14, -4.65, 3.10)
paving(corner, -4.08, .65)

court = group("Courtyard House • courtyard boundary")
paving(court, -4.22)
hedge(court, -2.72, -4.94, 2.03)
hedge(court, 2.72, -4.94, 2.03)
rail(court, 0, -5.31, 3.34)
for x in (-1.74, 1.74):
    block(court, "Sandstone gatehouse pier", (x, .71, -5.13), (.34, 1.42, .42), sand)
    block(court, "Chamfered pier cap", (x, 1.45, -5.13), (.46, .15, .52), mortar, .05)
for x in (-3.68, 3.68):
    block(court, "Timber garden bench", (x, .44, -4.17), (.75, .095, .37), timber)
    for offset in (-.27, .27):
        block(court, "Bench stone leg", (x + offset, .20, -4.17), (.14, .40, .31), sand)


def export(collection, slug):
    bpy.ops.object.select_all(action="DESELECT")
    by_material = {}
    for obj in collection.objects:
        by_material.setdefault(obj.data.materials[0].name, []).append(obj)
    for name, objects in by_material.items():
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        if len(objects) > 1:
            bpy.ops.object.join()
        bpy.context.object.name = name
        bpy.context.object.select_set(False)
    for obj in collection.objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUT / f"{slug}.glb"), export_format="GLB",
                              use_selection=True, export_apply=True, export_animations=False)


for collection, name in [(duplex, "brick_duplex"), (corner, "corner_row"), (court, "courtyard_house")]:
    export(collection, name)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "source_art" / "residential_scenery.blend"))
