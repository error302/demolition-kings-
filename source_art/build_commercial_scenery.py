"""Author and export the static Commercial site dressing in Godot world axes."""
from pathlib import Path

import bpy


ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "models" / "environment"
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)


def material(name, color, metallic=0.0):
    appearance = bpy.data.materials.new(name)
    appearance.diffuse_color = (*color, 1.0)
    appearance.use_nodes = True
    shader = appearance.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1.0)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = .65
    return appearance


slate = material("Warehouse slate enamel", (.075, .135, .153), .26)
zinc = material("Weathered zinc", (.32, .40, .415), .35)
concrete = material("Board-formed concrete", (.36, .34, .29))
paint = material("Loading bay yellow", (.74, .47, .10))
timber = material("Pallet timber", (.36, .235, .14))
seal = material("Rubber dock bumpers", (.08, .095, .10))
brick = material("Utility brick", (.40, .21, .155))
blue = material("Blue service enamel", (.11, .235, .34), .20)


def kit(name):
    result = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(result)
    return result


def box(group, label, at, size, finish, bevel=.015):
    x, y, z = at
    width, height, depth = size
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, -z, y))
    model = bpy.context.object
    model.name = label
    model.dimensions = (width, depth, height)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    model.data.materials.append(finish)
    if bevel > 0:
        edge = model.modifiers.new("Edge wear", "BEVEL")
        edge.width = bevel
        edge.segments = 1
        bpy.ops.object.modifier_apply(modifier=edge.name)
    for parent in list(model.users_collection):
        parent.objects.unlink(model)
    group.objects.link(model)
    return model


def shutters(group, x, z, elevated=0.0):
    box(group, "Recessed loading door", (x, 1.26 + elevated, z), (1.80, 2.50, .17), seal)
    for slat in range(9):
        box(group, "Roll-up shutter slat", (x, .18 + slat * .25 + elevated, z + .095),
            (1.55, .208, .052), zinc, .012)
    for edge in (-.91, .91):
        box(group, "Shutter guide", (x + edge, 1.29 + elevated, z + .10), (.13, 2.55, .17), slate)
    box(group, "Shutter head", (x, 2.63 + elevated, z + .12), (2.01, .17, .21), paint)


def pallet(group, x, z, height=0.0):
    for offset in (-.35, 0.0, .35):
        box(group, "Pallet sleeper", (x + offset, height + .06, z), (.12, .12, .72), timber, .008)
    for offset in (-.28, -.09, .10, .29):
        box(group, "Pallet board", (x, height + .149, z + offset), (.91, .055, .145), timber, .008)


def rails(group, center, z, width):
    for height in (.50, .91):
        box(group, "Painted guard bar", (center, height, z), (width, .075, .09), paint)
    for step in range(4):
        x = center + (step / 3.0 - .5) * width
        box(group, "Guardrail post", (x, .49, z), (.10, .98, .11), paint)


warehouse = kit("Warehouse Row • receiving frontage")
box(warehouse, "Far corrugated frontage", (0, 1.71, -5.90), (8.4, 3.40, .30), slate)
box(warehouse, "Raised roof parapet", (0, 3.44, -5.90), (8.60, .15, .48), zinc)
for center in (-2.26, 2.28):
    shutters(warehouse, center, -5.62)
for index in range(19):
    x = (index - 9) * .45
    if abs(x) < 1.12 or abs(x) > 3.35:
        box(warehouse, "Standing wall seam", (x, 1.69, -5.71), (.04, 3.28, .065), zinc, .0)
box(warehouse, "Warehouse nameplate", (0, 2.69, -5.63), (1.09, .47, .12), paint, .03)
for x in (-3.7, 3.7):
    pallet(warehouse, x, -4.14)
    pallet(warehouse, x, -4.14, .20)

drive = kit("Clear the Drive • service approach")
box(drive, "Meter hut facade", (3.40, .98, -5.16), (2.37, 1.95, 1.10), brick)
box(drive, "Utility roof", (3.40, 1.99, -5.16), (2.61, .20, 1.35), slate)
box(drive, "Blue personnel door", (3.32, .84, -4.57), (.72, 1.66, .10), blue)
box(drive, "Door lock", (3.58, .89, -4.50), (.09, .075, .09), zinc)
rails(drive, -2.34, -4.18, 3.0)
for z in (-3.60, -4.34, -5.08, -5.82):
    box(drive, "Center lane marking", (0, .017, z), (.14, .018, .42), paint, .0)
for x in (-1.53, 1.53):
    box(drive, "Curb header", (x, .11, -4.74), (.19, .23, 2.43), concrete)
    for step in range(3):
        box(drive, "Curb warning paint", (x, .235, -3.79 - step * .69), (.20, .025, .29), paint, .0)

dock = kit("Loading Dock • freight platform")
box(dock, "Raised concrete dock apron", (0, .39, -5.24), (7.9, .78, 1.54), concrete)
box(dock, "Dock fascia", (0, .79, -4.46), (8.0, .085, .12), paint)
for center in (-2.25, 1.95):
    shutters(dock, center, -5.73, .82)
    for side in (-.74, .74):
        box(dock, "Heavy rubber bumper", (center + side, .52, -4.43), (.24, .50, .18), seal, .04)
for row in range(4):
    box(dock, "Dock access stair", (3.37, .093 + row * .089, -3.21 - row * .326),
        (.84, .186 + row * .178, .36), concrete)
rails(dock, -3.14, -4.97, 1.44)
pallet(dock, -3.15, -5.38, .81)
pallet(dock, .21, -5.29, .81)


def export(group, name):
    bpy.ops.object.select_all(action="DESELECT")
    batches = {}
    for obj in list(group.objects):
        batches.setdefault(obj.data.materials[0].name, []).append(obj)
    for label, objects in batches.items():
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        if len(objects) > 1:
            bpy.ops.object.join()
        bpy.context.object.name = label
        bpy.context.object.select_set(False)
    for obj in group.objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUT / f"{name}.glb"), export_format="GLB",
                              use_selection=True, export_animations=False)


for group, slug in ((warehouse, "warehouse_row"), (drive, "clear_the_drive"), (dock, "loading_dock")):
    export(group, slug)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "source_art" / "commercial_scenery.blend"))
