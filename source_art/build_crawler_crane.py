"""Build the editable crane and three Godot models with Blender 5.3.

blender --background --factory-startup --python source_art/build_crawler_crane.py
"""

from math import cos, pi, sin
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "assets" / "models" / "crane"
OUTPUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.unit_settings.system = "METRIC"
bpy.context.preferences.filepaths.save_version = 0
GROUPS = {
    key: bpy.data.collections.new("DK_Crane_" + name)
    for key, name in (("chassis", "Chassis"), ("turret", "Turret"), ("ball", "Ball"))
}
for collection in GROUPS.values():
    bpy.context.scene.collection.children.link(collection)


def point(value):
    x, y, z = value
    return Vector((x, -z, y))


def material(name, rgb, metallic, roughness):
    def linear(channel):
        return ((channel / 255 + 0.055) / 1.055) ** 2.4

    color = (*map(linear, rgb), 1)
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = color
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    return mat


YELLOW = material("Painted construction yellow", (234, 184, 63), 0.22, 0.36)
RUBBER = material("Matte charcoal", (39, 45, 49), 0.08, 0.73)
TRACK = material("Track and counterweight steel", (76, 80, 80), 0.4, 0.62)
STEEL = material("Machined steel", (164, 172, 170), 0.69, 0.32)
GLASS = material("Blue cab glazing", (65, 102, 121), 0.28, 0.22)
LIGHT = material("Work lamp lens", (249, 222, 156), 0.1, 0.26)


def finish(name, group, mat, bevel=0.0):
    obj = bpy.context.object
    obj.name = f"VIS_DK_Crane_{group}_{name}"
    for collection in tuple(obj.users_collection):
        collection.objects.unlink(obj)
    GROUPS[group].objects.link(obj)
    obj.data.materials.append(mat)
    if bevel:
        modifier = obj.modifiers.new("Edge bevel", "BEVEL")
        modifier.width = bevel
        modifier.segments = 1
        modifier.limit_method = "ANGLE"
    return obj


def box(name, group, center, size, mat, bevel=0.015):
    bpy.ops.mesh.primitive_cube_add(size=1, location=point(center))
    obj = bpy.context.object
    obj.dimensions = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(name, group, mat, bevel)


def tube(name, group, start, end, radius, mat, sides=12):
    a, b = point(start), point(end)
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=sides, radius=radius, depth=(b - a).length, location=(a + b) / 2
    )
    obj = finish(name, group, mat)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = (b - a).to_track_quat("Z", "Y")
    for polygon in obj.data.polygons:
        polygon.use_smooth = len(polygon.vertices) == 4
    return obj


def rod(name, group, start, end, width, mat):
    a, b = point(start), point(end)
    center = tuple((x + y) * 0.5 for x, y in zip(start, end))
    obj = box(name, group, center, (width, (b - a).length, width), mat, width * 0.1)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = (b - a).to_track_quat("Z", "Y")


def chassis():
    group = "chassis"
    box("lower_frame", group, (0, 0.40, 3.16), (1.64, 0.30, 1.98), TRACK, 0.06)
    box("deck", group, (0, 0.66, 3.16), (1.82, 0.21, 2.17), YELLOW, 0.04)
    tube("slew_bearing", group, (0, 0.71, 3.16), (0, 0.87, 3.16), 0.66, RUBBER, 24)
    for side in (-1, 1):
        x = 0.97 * side
        box("track_frame", group, (x, 0.31, 3.16), (0.37, 0.32, 2.47), RUBBER, 0.055)
        box("outer_guard", group, (x + 0.19 * side, 0.31, 3.16), (0.09, 0.22, 1.51), TRACK)
        for z in (2.15, 2.53, 2.95, 3.37, 3.79, 4.17):
            radius = 0.258 if z in (2.15, 4.17) else 0.177
            tube("track_roller", group, (x - 0.2, 0.31, z), (x + 0.2, 0.31, z), radius, TRACK)
            tube("roller_hub", group, (x, 0.31, z), (x + 0.247 * side, 0.31, z), radius * 0.44, STEEL)
        for top in (False, True):
            for index in range(15):
                z = 2.15 + (index + 0.5) * (2.02 / 15)
                box("track_shoe", group, (x, 0.58 if top else 0.049, z), (0.56, 0.068, 0.120), RUBBER, 0.006)
        for direction, z in ((-1, 2.15), (1, 4.17)):
            for index in range(7):
                theta = direction * pi * (index + 0.5) / 7
                part = box("curved_track_shoe", group, (x, 0.314 + 0.265 * cos(theta), z + 0.265 * sin(theta)),
                           (0.56, 0.067, 0.112), RUBBER, 0.005)
                part.rotation_euler.x = theta
        for z in (2.40, 3.92):
            box("tie_down", group, (side * 0.67, 0.71, z), (0.15, 0.15, 0.10), TRACK)


def turret():
    group = "turret"
    box("turntable", group, (0, 0.12, 0.04), (1.88, 0.24, 2.04), YELLOW, 0.07)
    box("engine_bonnet", group, (-0.20, 0.48, 0.45), (1.38, 0.58, 1.18), YELLOW, 0.075)
    box("counterweight", group, (0, 0.40, 1.01), (1.76, 0.55, 0.36), TRACK, 0.09)
    box("counterweight_trim", group, (0, 0.57, 1.17), (1.48, 0.09, 0.052), YELLOW)
    for z in (0.26, 0.35, 0.44, 0.53, 0.62, 0.71, 0.80):
        box("engine_vent", group, (-0.902, 0.52, z), (0.027, 0.19, 0.045), RUBBER, 0.006)
        box("bonnet_louver", group, (-0.23, 0.785, z), (0.64, 0.018, 0.038), RUBBER, 0.003)
    tube("exhaust", group, (-0.67, 0.68, 0.80), (-0.67, 1.07, 0.80), 0.053, TRACK)
    tube("exhaust_cap", group, (-0.67, 1.06, 0.80), (-0.67, 1.09, 0.80), 0.064, RUBBER)
    box("cab", group, (0.62, 0.79, -0.48), (0.67, 1.04, 0.87), RUBBER, 0.06)
    box("cab_lower_panel", group, (0.62, 0.51, -0.47), (0.69, 0.45, 0.88), YELLOW, 0.045)
    box("cab_roof", group, (0.61, 1.31, -0.50), (0.75, 0.10, 0.94), YELLOW, 0.035)
    box("windscreen", group, (0.62, 1.02, -0.920), (0.56, 0.43, 0.03), GLASS, 0.011)
    for side in (-1, 1):
        x = 0.62 + 0.337 * side
        for z, width in ((-0.67, 0.365), (-0.23, 0.33)):
            box("side_glazing", group, (x, 1.01, z), (0.027, 0.43, width), GLASS, 0.009)
    box("wiper", group, (0.69, 0.922, -0.942), (0.35, 0.018, 0.022), RUBBER, 0.004)
    box("door_handle", group, (0.976, 0.733, -0.52), (0.026, 0.028, 0.11), STEEL, 0.005)
    for y in (0.18, 0.31):
        box("tread_step", group, (0.99, y, -0.48), (0.21, 0.045, 0.39), TRACK)
    for z in (-0.70, -0.26):
        tube("access_grab", group, (0.967, 0.42, z), (0.967, 0.65, z), 0.023, STEEL)
    for x in (0.41, 0.80):
        box("work_light", group, (x, 1.25, -0.98), (0.15, 0.11, 0.08), RUBBER, 0.018)
        box("work_light_lens", group, (x, 1.25, -1.027), (0.107, 0.070, 0.021), LIGHT, 0.008)
    tube("beacon", group, (0.87, 1.34, -0.25), (0.87, 1.44, -0.25), 0.052, LIGHT)

    heel = Vector((-0.23, 0.58, -0.01))
    tip = Vector((0.0, 3.80, -2.16))
    tube("boom_heel_pin", group, (-0.59, 0.57, -0.03), (0.12, 0.57, -0.03), 0.112, STEEL)
    for x in (-0.55, 0.09):
        box("heel_cheek", group, (x, 0.45, -0.03), (0.11, 0.40, 0.41), TRACK, 0.04)

    def corner(t, side, depth):
        center = heel.lerp(tip, t)
        half = 0.245 * (1 - t) + 0.104 * t
        return center + Vector((side * half, depth * half * 0.55, depth * half))

    for side in (-1, 1):
        for depth in (-1, 1):
            rod("boom_chord", group, corner(0, side, depth), corner(1, side, depth), 0.075, YELLOW)
        for segment in range(6):
            start, end = segment / 6, (segment + 1) / 6
            direction = (-1) ** segment
            rod("boom_web", group, corner(start, side, direction), corner(end, side, -direction), 0.046, YELLOW)
            rod("boom_rung", group, corner(end, side, -1), corner(end, side, 1), 0.05, YELLOW)
    for t in (0.0, 0.34, 0.67, 1.0):
        for depth in (-1, 1):
            rod("boom_crossmember", group, corner(t, -1, depth), corner(t, 1, depth), 0.052, YELLOW)
    for x in (-0.48, -0.03):
        tube("boom_ram", group, (x, 0.41, 0.56), (x, 1.43, -0.53), 0.083, TRACK)
        tube("boom_ram_piston", group, (x, 1.28, -0.36), (x + 0.06, 1.91, -0.88), 0.044, STEEL)
        junction = (x - .105, .68, .32)
        tube("hydraulic_hose_manifold", group, (x - .105, .50, .62), junction, .020, RUBBER, 8)
        tube("hydraulic_hose_return", group, junction, (x - .095, .95, .02), .020, RUBBER, 8)
        tube("hydraulic_fitting", group, (x - .095, .95, .02), (x - .068, 1.01, -.04), .029, STEEL, 8)
    tube("boom_head_pin", group, (-0.149, 3.80, -2.16), (0.149, 3.80, -2.16), 0.112, TRACK, 16)


def wrecking_ball():
    group = "ball"
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=0.46)
    body = finish("forged_ball", group, TRACK)
    for polygon in body.data.polygons:
        polygon.use_smooth = True
    tube("tapered_neck", group, (0, 0.40, 0), (0, 0.52, 0), 0.115, STEEL, 16)
    bpy.ops.mesh.primitive_torus_add(
        major_segments=18, minor_segments=6, location=point((0, 0.55, 0)),
        rotation=(0, pi / 2, 0), major_radius=0.073, minor_radius=0.026
    )
    eye = finish("lifting_eye", group, STEEL)
    for polygon in eye.data.polygons:
        polygon.use_smooth = True


def export(group, collection):
    bpy.ops.object.select_all(action="DESELECT")
    parts = {}
    for obj in collection.objects:
        if group == "chassis" and obj.name.startswith(("VIS_DK_Crane_chassis_track_shoe",
                                                      "VIS_DK_Crane_chassis_curved_track_shoe")):
            continue
        bpy.context.view_layer.objects.active = obj
        for modifier in list(obj.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
        parts.setdefault(obj.data.materials[0].name, []).append(obj)
    merged = []
    for index, objects in enumerate(parts.values()):
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        bpy.ops.object.join()
        obj = bpy.context.object
        obj.name = f"DK_machine_crawler_{group}_{index}"
        merged.append(obj)
    for obj in merged:
        obj.select_set(True)
        obj.data.calc_loop_triangles()
    path = OUTPUT / f"crawler_{group}.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(path), export_format="GLB", use_selection=True,
        export_animations=False, export_yup=True, export_texcoords=False,
    )
    print(path.name, sum(len(obj.data.loop_triangles) for obj in merged), "triangles", len(merged), "meshes")


chassis()
turret()
wrecking_ball()
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "source_art" / "crawler_crane.blend"))
for group, collection in GROUPS.items():
    export(group, collection)
