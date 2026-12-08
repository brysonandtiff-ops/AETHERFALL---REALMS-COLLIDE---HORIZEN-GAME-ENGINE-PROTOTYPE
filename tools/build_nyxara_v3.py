"""Rig Nyxara's established roster armor for the Reach.

blender -b --python tools/build_nyxara_v3.py -- BASE.glb EDITABLE.blend TRIAL.glb [RENDERS]
"""

import argparse
from array import array
import hashlib
import math
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Euler, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_syphra_v2 as geometry

SOURCE_SHA256 = "2d94fa6ab2000056b54205baf8706810da9c3e4463a74dea7b1a07e4b240a681"
SHIELD_OUTLINE = ((.278, 1.50), (.380, 1.34), (.450, 1.10), (.419, .70), (.298, .43),
                  (.187, .16), (.130, .36), (.087, .57), (.056, .86), (.036, 1.025),
                  (.095, 1.17), (.190, 1.32), (.242, 1.43))


def smooth(low, high, value):
    t = min(1.0, max(0.0, (value - low) / (high - low)))
    return t * t * (3 - 2 * t)


def light_eclipse_armor(material):
    material.name = "Nyxara armor · violet eclipse emission"
    nodes = material.node_tree.nodes
    shader = nodes["Principled BSDF"]
    source = shader.inputs["Base Color"].links[0].from_node.image
    pixels = array("f", [0.0]) * len(source.pixels)
    source.pixels.foreach_get(pixels)
    for i in range(0, len(pixels), 4):
        r, g, b = pixels[i:i+3]
        violet = smooth(.06, .42, min(b - 1.35*g, 1.5*r - 1.28*g))
        energy = violet*smooth(.16, .67, b)
        pixels[i:i+4] = array("f", (.42*energy, .075*energy, energy, 1.0))
    image = bpy.data.images.new("Nyxara eclipse channels", *source.size, alpha=False)
    image.pixels.foreach_set(pixels)
    image.pack()
    texture = nodes.new("ShaderNodeTexImage")
    texture.image = image
    material.node_tree.links.new(texture.outputs["Color"], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = 1.23


def build_armature():
    branch = geometry.branch
    branch("Root", (0, -.20, .02), (0, -.20, .27))
    branch("Hips", (0, -.245, .91), (0, -.245, 1.12), "Root")
    branch("Spine", (0, -.245, 1.12), (0, -.26, 1.51), "Hips")
    branch("Head", (0, -.28, 1.575), (0, -.29, 1.83), "Spine")
    branch("Hair", (0, -.07, 1.64), (0, .105, 1.17), "Head")
    for side, sign in (("L", 1), ("R", -1)):
        shoulder = (.211*sign, -.24, 1.44)
        elbow = (.315*sign, -.178, 1.22)
        wrist = (.284, -.312, 1.07) if sign > 0 else (-.365, -.23, 1.03)
        branch(f"UpperArm.{side}", shoulder, elbow, "Spine")
        branch(f"Forearm.{side}", elbow, wrist, f"UpperArm.{side}")
        branch(f"Hand.{side}", wrist, (wrist[0], wrist[1]-.06, wrist[2]-.08), f"Forearm.{side}")
        branch(f"Thigh.{side}", (.116*sign, -.248, .91), (.121*sign, -.26, .485), "Hips")
        branch(f"Shin.{side}", (.121*sign, -.26, .485), (.134*sign, -.27, .104), f"Thigh.{side}")
        branch(f"Boot.{side}", (.134*sign, -.27, .104), (.133*sign, -.423, .035), f"Shin.{side}")
        branch(f"Cape.{side}", (.133*sign, -.035, 1.14), (.35*sign, .358, .29), "Hips")
    branch("Shield", (.302, -.352, 1.12), (.321, -.439, .61), "Forearm.L")


def shield_mask(x, z):
    if x < .0 or x > .49 or z < .12 or z > 1.54:
        return 0.0
    # Trace the visible plate in the exact Meshy armor's front view.
    inside = False
    nearest = float("inf")
    for (a, b), (c, d) in zip(SHIELD_OUTLINE, SHIELD_OUTLINE[1:] + SHIELD_OUTLINE[:1]):
        if (b > z) != (d > z) and x < a + (c - a) * (z - b) / (d - b):
            inside = not inside
        u, v = c - a, d - b
        t = min(1.0, max(0.0, ((x - a)*u + (z - b)*v) / (u*u + v*v)))
        nearest = min(nearest, math.hypot(x - a - t*u, z - b - t*v))
    return 1.0 if inside else 1.0 - smooth(0.0, .032, nearest)


def distribute_skin(body):
    groups = {name: body.vertex_groups.new(name=name) for name in geometry.BONES if name != "Root"}
    # Select the front plate without assigning matching points on the armor behind it.
    front_depth = {}
    for vertex in body.data.vertices:
        x, y, z = vertex.co
        cell = (math.floor(x / .035), math.floor(z / .035))
        front_depth[cell] = min(y, front_depth.get(cell, y))
    for vertex in body.data.vertices:
        x, y, z = vertex.co
        side = "L" if x >= 0 else "R"
        cell = (math.floor(x / .035), math.floor(z / .035))
        shield = shield_mask(x, z) * (1.0 - smooth(.11, .19, y - front_depth[cell]))
        left = 1 - shield
        hair = left*smooth(-.14, .067, y)*smooth(1.06, 1.22, z)*(1-smooth(.19, .29, abs(x)))
        left -= hair
        head = left*smooth(1.51, 1.68, z)*(1-smooth(.141, .232, abs(x)))
        left -= head
        mantle = max(smooth(-.06, .21, y), .92*smooth(.182, .35, abs(x)))
        cape = left*mantle*(1-smooth(.97, 1.25, z))
        left -= cape
        arm = left*smooth(.196, .316, abs(x))*smooth(.86, .99, z)*(1-smooth(1.48, 1.63, z))
        left -= arm
        leg = left*(1-smooth(.72, .96, z))
        body_share = left - leg
        hip = 1-smooth(1.02, 1.26, z)
        upper = smooth(1.14, 1.29, z)
        hand = 1-smooth(.98, 1.075, z)
        thigh = smooth(.38, .57, z)
        boot = 1-smooth(.082, .183, z)
        weights = {"Shield": shield, "Hair": hair, "Head": head, f"Cape.{side}": cape,
                   "Hips": body_share*hip, "Spine": body_share*(1-hip),
                   f"UpperArm.{side}": arm*upper, f"Forearm.{side}": arm*(1-upper)*(1-hand),
                   f"Hand.{side}": arm*(1-upper)*hand, f"Thigh.{side}": leg*thigh,
                   f"Shin.{side}": leg*(1-thigh)*(1-boot), f"Boot.{side}": leg*(1-thigh)*boot}
        active = sorted(weights, key=weights.get, reverse=True)[:4]
        total = sum(weights[name] for name in active)
        for name in active:
            if weights[name] > 0:
                groups[name].add([vertex.index], weights[name]/total, "REPLACE")


def animate(rig, refine_pose=None):
    def pose(step=0, cast=0, guard=0, ward=0, pull=0, turn=0):
        return {"Spine": (.05*guard + .07*pull, .085*cast + .05*ward, turn),
                "Head": (-.035*guard, -.06*cast - .05*ward, -.44*turn),
                "Hair": (.04*step - .09*cast, .05*ward, -.35*turn),
                "Cape.L": (.09*step + .08*guard, .03*ward, .22*turn),
                "Cape.R": (-.09*step + .08*guard, -.05*ward, .22*turn),
                "UpperArm.L": (-.21*guard, .19*guard, -.08*guard),
                "Forearm.L": (-.22*guard, .14*guard, .07*guard),
                "Shield": (.07*guard, .12*guard, -.06*guard),
                "UpperArm.R": (.19*step - .80*cast - .72*ward - .38*pull, .15*cast - .25*pull, .10*ward),
                "Forearm.R": (-.37*cast - .46*ward - .48*pull, -.25*pull, .22*ward),
                "Hand.R": (.20*cast + .24*ward, -.21*ward, -.16*pull),
                "Thigh.L": (.16*step, 0, -.035*guard), "Thigh.R": (-.16*step, 0, .035*guard),
                "Shin.L": (.09*max(0, -step) + .06*guard, 0, 0), "Shin.R": (.09*max(0, step) + .06*guard, 0, 0)}

    rest = pose()
    sequences = {
        "Idle": [(1, rest), (25, pose(guard=.045, turn=.024)), (49, rest)],
        "Stride": [(1, pose(step=1)), (7, pose(turn=.035)), (13, pose(step=-1)),
                   (19, pose(turn=-.035)), (25, pose(step=1))],
        "EclipseCrescent": [(1, rest), (4, pose(cast=-.24, turn=-.09)), (9, pose(cast=1, turn=.15)), (18, rest)],
        "UmbraScreen": [(1, rest), (6, pose(guard=.85, turn=-.13)), (13, pose(guard=1, turn=-.15)), (25, rest)],
        "Moonward": [(1, rest), (8, pose(ward=1, turn=.11)), (14, pose(ward=.65, turn=.08)), (24, rest)],
        "TotalEclipse": [(1, rest), (10, pose(ward=.75, guard=.62, turn=.12)),
                         (20, pose(ward=1, guard=.65)), (34, rest)],
        "VoidGrasp": [(1, rest), (7, pose(cast=.66, turn=-.09)), (14, pose(pull=1, turn=.21)), (25, rest)],
    }
    rig.animation_data_create()
    for name, poses in sequences.items():
        action = bpy.data.actions.new(name)
        rig.animation_data.action = action
        for tick, transforms in poses:
            if refine_pose:
                transforms = refine_pose(name, tick, transforms.copy())
            for joint in rig.pose.bones:
                local = joint.bone.matrix_local.to_quaternion()
                world_rotation = Euler(transforms.get(joint.name, (0, 0, 0))).to_quaternion()
                joint.rotation_mode = "XYZ"
                joint.rotation_euler = (local.inverted() @ world_rotation @ local).to_euler()
                joint.keyframe_insert("rotation_euler", frame=tick, group=joint.name)
        rig.animation_data.action = None
        track = rig.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, 1, action)
        track.mute = True
    for joint in rig.pose.bones:
        joint.rotation_euler = (0, 0, 0)


def main(asset_name="Nyxara_V3", refine_armor=None, refine_pose=None):
    parser = argparse.ArgumentParser(description=__doc__)
    for output in ("source", "editable", "export"):
        parser.add_argument(output, type=Path)
    parser.add_argument("renders", nargs="?", type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    if hashlib.sha256(args.source.read_bytes()).hexdigest() != SOURCE_SHA256:
        parser.error("Use Nyxara's verified roster armor export.")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.world = bpy.data.worlds.new("World")
    scene.unit_settings.system = "METRIC"
    scene.render.fps = 24
    bpy.ops.import_scene.gltf(filepath=str(args.source.resolve()), merge_vertices=True)
    body = next(obj for obj in scene.objects if obj.type == "MESH")
    transform = body.matrix_world.copy()
    floor = min((transform @ vertex.co).z for vertex in body.data.vertices)
    for vertex in body.data.vertices:
        vertex.co = transform @ vertex.co + Vector((0, 0, -floor))
    body.matrix_world.identity()
    edit = bmesh.new()
    edit.from_mesh(body.data)
    bmesh.ops.delete(edit, geom=[vertex for vertex in edit.verts if not vertex.link_edges], context="VERTS")
    edit.to_mesh(body.data)
    edit.free()
    light_eclipse_armor(body.data.materials[0])
    if refine_armor:
        refine_armor(body)
    build_armature()
    distribute_skin(body)
    geometry.MESHES.append(body)
    rig, model = geometry.build_rig()
    rig.name, model.name = "NyxaraRig", asset_name
    animate(rig, refine_pose)
    scene.frame_set(1)
    bpy.ops.file.pack_all()
    bpy.context.preferences.filepaths.save_version = 0
    for path in (args.editable, args.export):
        path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(args.editable.resolve()), compress=True)
    rig.select_set(True)
    model.select_set(True)
    for track in rig.animation_data.nla_tracks:
        track.mute = False
    bpy.ops.export_scene.gltf(filepath=str(args.export.resolve()), export_format="GLB", use_selection=True,
                              export_animation_mode="NLA_TRACKS", export_force_sampling=True)
    for track in rig.animation_data.nla_tracks:
        track.mute = True
    if args.renders:
        geometry.render_views(args.renders, asset_name)


if __name__ == "__main__":
    main()
