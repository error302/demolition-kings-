"""Blender helpers for small static site models in Godot world coordinates."""
from pathlib import Path

import bpy


ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "models" / "environment"


def reset_scene():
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
