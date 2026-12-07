"""Build the provisional Kumbralo model from the archived owner-approved viewer reference.

Run with Blender in background mode. The original Meshy mesh is a separate asset.
"""

import argparse
import hashlib
import math
from pathlib import Path
import random
import sys

import bpy
from mathutils import Vector


REFERENCE_SHA = "3eee059988ac49f3a4ca11a4081832f6679cb5ec00451f03993cd89f27b242e0"
RNG = random.Random(41996)
GROUPS = {name: [] for name in ("BogBody", "ForeL", "ForeR", "HindL", "HindR")}
PIVOTS = {"ForeL": (-0.91, -0.36, 1.19), "ForeR": (0.91, -0.36, 1.19),
          "HindL": (-0.83, 0.48, 0.70), "HindR": (0.83, 0.48, 0.70)}


def material(name, rgb, roughness, metallic=0.0):
    def linear(channel):
        value = int(rgb[channel:channel + 2], 16) / 255
        return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4
    color = tuple(linear(i) for i in (0, 2, 4)) + (1.0,)
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = color
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    return mat


def assign(obj, name, mat, group):
    obj.name = name
    obj.data.materials.append(mat)
    GROUPS[group].append(obj)
    return obj


def egg(name, position, radius, mat, group="BogBody", segments=20, rings=12):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, location=position)
    obj = bpy.context.object
    obj.scale = radius
    for face in obj.data.polygons:
        face.use_smooth = True
    return assign(obj, name, mat, group)


def limb(name, start, end, width, mat, group="BogBody", segments=18, rings=10):
    axis = Vector(end) - Vector(start)
    obj = egg(name, (Vector(start) + Vector(end)) * 0.5, (width, width, axis.length * 0.5 + width * 0.3),
              mat, group, segments, rings)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(axis.normalized())
    return obj


def line(name, points, width, mat, group="BogBody"):
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = width
    curve.bevel_resolution = 2
    curve.resolution_u = 8
    spline = curve.splines.new("POLY")
    spline.points.add(len(points) - 1)
    for knot, point in zip(spline.points, points):
        knot.co = (*point, 1.0)
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.convert(target="MESH")
    return assign(bpy.context.object, name, mat, group)


def halo(name, center, rx, rz, width, mat, group="BogBody"):
    x, y, z = center
    points = [(x + math.cos(i * math.tau / 24) * rx, y, z + math.sin(i * math.tau / 24) * rz) for i in range(25)]
    return line(name, points, width, mat, group)


def fungus(position, height, radius, mats):
    x, y, z = position
    cream, shade, bright, fleck = mats
    base = (x, y, z)
    head = (x + height * 0.12, y + height * 0.08, z + height)
    limb("Mushroom stem", base, head, radius * 0.19, cream, segments=12, rings=8)
    egg("Ivory gills", head, (radius * 0.94, radius * 0.88, radius * 0.13), cream)
    cap = (head[0], head[1], head[2] + radius * 0.15)
    egg("Violet mushroom cap", cap, (radius, radius * 0.92, radius * 0.48), shade)
    egg("Purple cap crest", (cap[0] - radius * 0.11, cap[1], cap[2] + radius * 0.15),
        (radius * 0.75, radius * 0.69, radius * 0.36), bright, segments=18)
    for i in range(9 if radius > 0.20 else 4):
        angle = RNG.uniform(0, math.tau)
        radial = RNG.uniform(0.2, 0.75)
        x = cap[0] + math.cos(angle) * radius * radial
        y = cap[1] + math.sin(angle) * radius * radial * 0.90
        z = cap[2] + radius * (0.52 * math.sqrt(1.0 - radial ** 2))
        size = radius * RNG.uniform(0.035, 0.09)
        egg("Cap fleck", (x, y, z), (size, size, size * 0.5), fleck, segments=8, rings=5)


def build_geometry():
    blue = material("Deep bog blue", "235c7d", 0.61)
    teal = material("Blue-green hide", "327e96", 0.56)
    dark = material("Dark mouth and pupil", "130e18", 0.55)
    cream = material("Sandstone cream belly", "cfa97c", 0.8)
    belly_mark = material("Belly spiral", "97603e", 0.85)
    golden = material("Amber iris", "efa241", 0.26)
    reflection = material("Eye catchlight", "fff2ca", 0.23)
    moss = material("Olive moss", "575d31", 0.96)
    moss_light = material("Moss tips", "778b42", 0.94)
    purple = material("Mushroom violet", "783685", 0.58)
    magenta = material("Cap magenta", "ad499a", 0.57)
    fleck = material("Cap freckles", "e7bcac", 0.7)
    leather = material("Weathered brown leather", "53392d", 0.83)
    brass = material("Antique brass", "aa7849", 0.53, 0.42)

    egg("Broad blue toad body", (0, 0.05, 1.02), (1.22, 0.92, 0.9), blue, segments=36, rings=24)
    egg("Heavy brow and cheeks", (0, -0.55, 1.56), (1.02, 0.67, 0.54), teal, segments=36, rings=22)
    egg("Moss blanket", (0, 0.20, 1.61), (1.09, 0.74, 0.58), moss, segments=28)
    egg("Cream belly", (0, -0.63, 0.91), (0.76, 0.46, 0.69), cream, segments=28, rings=20)
    egg("Throat pouch", (0, -0.90, 1.36), (0.80, 0.32, 0.36), cream, segments=26)
    mouth = [(i * 0.081, -1.22 + 0.20 * (i / 11) ** 2, 1.49 + 0.10 * (i / 11) ** 2) for i in range(-11, 12)]
    line("Wide mouth", mouth, 0.025, dark)
    line("Cream lower lip", [(x, y + 0.004, z - 0.037) for x, y, z in mouth], 0.022, cream)
    spiral = []
    for i in range(52):
        theta = i * math.tau * 2.0 / 51
        r = 0.02 + i * 0.0049
        x, z = r * math.cos(theta), 0.83 + r * math.sin(theta)
        y = -0.63 - 0.46 * math.sqrt(1.0 - (x / 0.76) ** 2 - ((z - 0.91) / 0.69) ** 2)
        spiral.append((x, y - 0.018, z))
    line("Belly spiral", spiral, 0.020, belly_mark)

    for side, suffix in [(-1, "L"), (1, "R")]:
        x = side * 0.67
        egg("Eye socket", (x, -0.95, 1.88), (0.33, 0.23, 0.30), blue)
        egg("Amber iris", (x, -1.143, 1.893), (0.245, 0.087, 0.207), golden)
        egg("Horizontal slit pupil", (x, -1.224, 1.9), (0.198, 0.026, 0.047), dark)
        egg("Eye reflection", (x - 0.087, -1.242, 1.961), (0.037, 0.017, 0.025), reflection, segments=12)
        line("Heavy brow ridge", [(x - 0.23, -1.15, 1.91), (x - 0.12, -1.17, 2.05),
                                  (x + 0.04, -1.16, 2.087), (x + 0.22, -1.116, 1.97)], 0.047, teal)
        egg("Nostril", (side * 0.25, -1.226, 1.687), (0.061, 0.026, 0.037), dark, segments=12)
        shoulder = [(side * 0.82, -0.32, 1.65), (side * 0.79, -0.65, 1.4),
                    (side * 0.63, -0.925, 1.23), (side * 0.35, -1.045, 1.14), (0, -1.06, 1.12)]
        line("Leather shoulder harness", shoulder, 0.071, leather)
        line("Brass harness edging", [(x, y - 0.020, z + 0.047) for x, y, z in shoulder], 0.014, brass)
        halo("Harness clasp", (side * 0.55, -0.998, 1.23), 0.11, 0.12, 0.024, brass)
        for group, joint, ankle in [
            ("Fore" + suffix, (side * 0.93, -0.37, 1.12), (side * 1.07, -0.94, 0.25)),
            ("Hind" + suffix, (side * 0.97, 0.57, 0.62), (side * 1.18, 0.27, 0.22)),
        ]:
            limb("Blue forelimb or haunch", joint, ankle, 0.32 if group.startswith("Fore") else 0.36, blue, group)
            egg("Webbed paw", ankle, (0.37, 0.35, 0.22), teal, group)
            for i in range(4 if group.startswith("Fore") else 3):
                dx = (i - (1.5 if group.startswith("Fore") else 1.0)) * 0.155
                front = (ankle[0] + dx * 1.4, ankle[1] - 0.36 + abs(dx) * 0.28, 0.106)
                limb("Splayed toe", (ankle[0] + dx, ankle[1] - 0.01, 0.19), front, 0.095, teal, group)
                egg("Pale claw", front, (0.075, 0.103, 0.066), cream, group, segments=12)
            if group.startswith("Fore"):
                halo("Brass bracer", (ankle[0], ankle[1] - 0.22, 0.45), 0.21, 0.17, 0.025, brass, group)
                halo("Bracer spiral setting", (ankle[0], ankle[1] - 0.26, 0.45), 0.13, 0.11, 0.021, purple, group)
    halo("Central brass medallion", (0, -1.125, 1.12), 0.16, 0.15, 0.032, brass)
    egg("Medallion inset", (0, -1.138, 1.12), (0.132, 0.038, 0.122), leather)

    for i in range(60):
        x = RNG.uniform(-0.90, 0.90)
        y = RNG.uniform(-0.30, 0.80)
        surface = 1.0 - (x / 1.09) ** 2 - ((y - 0.20) / 0.74) ** 2
        if surface > 0.11:
            z = 1.61 + 0.58 * math.sqrt(surface)
            width = RNG.uniform(0.037, 0.105)
            egg("Moss tuft", (x, y, z), (width, width * 0.83, width * 0.55),
                moss_light if i % 3 else moss, segments=10, rings=6)
    for i in range(37):
        x = RNG.uniform(-0.84, 0.84)
        z = RNG.uniform(1.49, 1.80)
        surface = 1.0 - (x / 1.02) ** 2 - ((z - 1.56) / 0.54) ** 2
        if surface > 0.15:
            y = -0.55 - 0.67 * math.sqrt(surface)
            radius = RNG.uniform(0.012, 0.036)
            egg("Hide freckles", (x, y - 0.008, z), (radius, radius * 0.6, radius),
                brass if i % 3 else purple, segments=8, rings=5)
    for x, y, z, height, radius in [
        (-0.14, 0.17, 2.15, 0.57, 0.47), (0.51, 0.43, 2.02, 0.47, 0.34),
        (-0.50, 0.59, 1.95, 0.34, 0.28), (0.17, 0.69, 1.99, 0.27, 0.25),
        (-0.83, -0.17, 1.78, 0.39, 0.34), (0.86, 0.04, 1.70, 0.36, 0.28),
        (-1.04, 0.12, 1.41, 0.29, 0.22), (1.06, 0.32, 1.33, 0.25, 0.19),
        (-0.74, 0.73, 1.57, 0.23, 0.18), (0.63, 0.76, 1.57, 0.32, 0.22),
        (0.90, -0.46, 1.62, 0.20, 0.15), (-0.97, -0.46, 1.52, 0.21, 0.16),
    ]:
        fungus((x, y, z), height, radius, (cream, purple, magenta, fleck))


def join_groups():
    joined = []
    for group, objects in GROUPS.items():
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            obj.select_set(True)
        active = objects[0]
        bpy.context.view_layer.objects.active = active
        bpy.ops.object.join()
        transform = active.matrix_world.copy()
        pivot = Vector(PIVOTS.get(group, (0, 0, 0)))
        active.data.transform(transform)
        for vertex in active.data.vertices:
            vertex.co -= pivot
        active.location = pivot
        active.rotation_mode = "XYZ"
        active.rotation_euler = (0, 0, 0)
        active.scale = (1, 1, 1)
        active.name = group
        joined.append(active)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in joined:
        obj.select_set(True)
    return joined


def render_views(folder):
    folder.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 680
    scene.render.resolution_y = 540
    scene.render.resolution_percentage = 100
    scene.world = bpy.data.worlds.new("Kumbralo review sky")
    scene.world.use_nodes = True
    background = scene.world.node_tree.nodes.get("Background")
    background.inputs["Color"].default_value = (0.16, 0.19, 0.24, 1.0)
    background.inputs["Strength"].default_value = 0.45
    aim = Vector((0, 0, 1.52))
    for loc, energy, size in [((2.7, -4.0, 5.5), 680, 4), ((-3.5, 0.5, 3.8), 320, 3), ((0.5, 3.0, 4.9), 470, 3)]:
        bpy.ops.object.light_add(type="AREA", location=loc)
        light = bpy.context.object
        light.data.energy = energy
        light.data.size = size
        light.rotation_euler = (aim - light.location).to_track_quat("-Z", "Y").to_euler()
    bpy.ops.object.camera_add()
    camera = bpy.context.object
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 5.05
    scene.camera = camera
    for label, loc in [("front", (0, -7, 2.2)), ("side", (7, 0, 2.25)),
                       ("back", (0, 7, 2.3)), ("three-quarter", (4, -6, 2.9))]:
        camera.location = loc
        camera.rotation_euler = (aim - camera.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(folder / (label + ".png"))
        bpy.ops.render.render(write_still=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--reference", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--views", type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    if hashlib.sha256(args.reference.read_bytes()).hexdigest() != REFERENCE_SHA:
        raise ValueError("Expected the exact owner-approved Kumbralo viewer reference 41996.webp")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build_geometry()
    groups = join_groups()
    bpy.ops.export_scene.gltf(filepath=str(args.output.resolve()), export_format="GLB", use_selection=True,
                             export_animations=False, export_yup=True)
    triangles = sum(len(poly.vertices) - 2 for obj in groups for poly in obj.data.polygons)
    print(f"KUMBRALO_TRIAL_EXPORT: {len(groups)} rigid groups, {triangles} triangles")
    if args.views:
        render_views(args.views.resolve())


main()
