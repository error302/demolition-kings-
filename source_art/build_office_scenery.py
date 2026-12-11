"""Rebuild the editable Commercial sites and their batched Godot scenery."""
from pathlib import Path

import bpy


ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "models" / "environment"
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)


def finish(name, color, roughness=.68, metal=0):
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1)
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    return material


concrete = finish("Warm board-formed concrete", (.42, .38, .31))
band = finish("Dark exposed aggregate", (.24, .23, .20))
slate = finish("Slate powder coat", (.074, .105, .119), .53, .27)
glass = finish("Blue solar glazing", (.105, .25, .30), .23, .33)
zinc = finish("Galvanized steel", (.35, .45, .49), .44, .43)
yellow = finish("Plant safety enamel", (.77, .49, .10))
green = finish("Drought-tolerant planting", (.19, .28, .15))


def site(name):
    group = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(group)
    return group


def beam(group, name, world, dimensions, material, bevel=.012):
    x, height, z = world
    width, tall, depth = dimensions
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, -z, height))
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = (width, depth, tall)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    if bevel:
        edge = obj.modifiers.new("Edge bevel", "BEVEL")
        edge.width = bevel
        edge.segments = 1
        bpy.ops.object.modifier_apply(modifier=edge.name)
    for parent in list(obj.users_collection):
        parent.objects.unlink(obj)
    group.objects.link(obj)
    return obj


office = site("Concrete Office")
beam(office, "Footing", (0, .12, -5.53), (8.6, .24, .98), band)
beam(office, "Office rear glass", (0, 1.54, -5.75), (8.04, 2.64, .15), glass)
for x in (-3.97, -2.66, -1.33, 0, 1.33, 2.66, 3.97):
    beam(office, "Board-formed bay pier", (x, 1.58, -5.48), (.21, 3.0, .49), concrete)
for y in (.37, 1.47, 2.63, 3.04):
    beam(office, "Horizontal spandrel", (0, y, -5.38), (8.33, .22, .62), concrete)
    beam(office, "Recessed drip edge", (0, y - .14, -5.16), (8.28, .041, .16), band)
for x in (-3.65, 3.68):
    beam(office, "Precast seat foot", (x, .20, -3.80), (.78, .40, .54), band)
    beam(office, "Precast seat", (x, .43, -3.80), (1.13, .14, .63), concrete)

gates = site("Three Swings")
beam(gates, "Service boundary plinth", (0, .16, -5.05), (8.65, .32, .36), concrete)
for x in (-4.18, -2.8, -1.4, 0, 1.4, 2.8, 4.18):
    beam(gates, "Galvanized fence post", (x, 1.2, -5.06), (.105, 2.12, .105), zinc)
for y in (.49, 1.27, 2.15):
    beam(gates, "Fence crossmember", (0, y, -5.08), (8.43, .058, .075), zinc)
for i in range(31):
    beam(gates, "Security fence picket", (-4.05 + i * .27, 1.32, -5.13),
         (.028, 1.75, .039), slate, 0)
for x in (-3.6, 3.6):
    beam(gates, "Bollard", (x, .5, -3.27), (.145, 1.0, .145), yellow, .024)
    beam(gates, "Bollard band", (x, .71, -3.27), (.15, .12, .15), slate)
for x in (-2.2, -.74, .74, 2.2):
    beam(gates, "Bay stripe", (x, .025, -3.7), (.074, .025, 1.61), yellow, 0)

annex = site("Glass Annex")
beam(annex, "Curtain wall glazing", (.13, 1.58, -5.67), (7.82, 3.08, .14), glass)
beam(annex, "Terrace footing", (.13, .14, -5.46), (8.2, .28, 1.39), concrete)
for i in range(12):
    beam(annex, "Curtain wall mullion", (-3.72 + i * .70, 1.7, -5.52),
         (.056, 2.89, .13), zinc)
for y in (.36, 1.3, 2.28, 3.15):
    beam(annex, "Curtain wall transom", (.13, y, -5.50), (7.84, .065, .14), zinc)
beam(annex, "Standing canopy plate", (.13, 2.3, -4.98), (4.20, .142, .94), slate)
for x in (-3.09, 3.32):
    beam(annex, "Planter vessel", (x, .19, -4.12), (1.32, .38, .68), band, .045)
    for offset, height in ((-.39, .36), (0, .49), (.36, .39)):
        beam(annex, "Clipped planting", (x + offset, .30 + height / 2, -4.12),
             (.43, height, .46), green, .14)


def export(group, filename):
    bpy.ops.object.select_all(action="DESELECT")
    batches = {}
    for obj in group.objects:
        batches.setdefault(obj.data.materials[0].name, []).append(obj)
    for name, objects in batches.items():
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        if len(objects) > 1:
            bpy.ops.object.join()
        objects[0].name = name
        objects[0].select_set(False)
    for obj in group.objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUT / filename), export_format="GLB",
                              use_selection=True, export_animations=False)


bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "source_art" / "office_scenery.blend"))
for group, filename in ((office, "concrete_office.glb"), (gates, "three_swings.glb"), (annex, "glass_annex.glb")):
    export(group, filename)
