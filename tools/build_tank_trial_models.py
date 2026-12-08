"""Build Reach tank rigs from the archived models and their original materials.

blender -b --python tools/build_tank_trial_models.py -- [--hero ID] [--review PATH]
"""

import argparse
import hashlib
import json
import math
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "game/assets"
# Crops are expressed in each sculpt's own bounds. X grows out from the center,
# Y runs from the front to the back, and Z runs upward from the base.
# The list of gestures follows the order of the live Reach action buttons.
HEROES = {
    "Nyxara": ("Nyxara_V4.glb", "world", (.35, .87, .12, .76, .24, .62),
               ("strike", "brace", "cast", "surge", "pull")),
    "ThornDell": ("ThornDell_Trial.glb", "world", (.46, .98, .18, .85, .27, .52),
                  ("strike", "brace", "cast", "guard")),
    "Dreadhull": ("Dreadhull_Trial.glb", "world", (.36, .98, .04, .75, .25, .63),
                  ("pull", "cast", "brace", "haul", "surge")),
    "Kumbralo": ("Kumbralo_Trial.glb", "world", (.40, .98, .02, .64, .04, .34),
                 ("strike", "brace", "haul", "release")),
    "Murkfin": ("CHR_Murkfin.glb", "preview", (.36, .98, .00, .52, .10, .53),
                ("strike", "guard", "pull", "rush", "surge")),
    "Tidebreaker": ("CHR_Tidebreaker.glb", "preview", (.32, .98, .00, .60, .12, .62),
                    ("strike", "brace", "pull", "rush", "surge")),
    "Mawbriar": ("CHR_Mawbriar.glb", "preview", (.37, .94, .00, .57, .14, .65),
                 ("strike", "cast", "pull", "surge")),
    "Jesterlock": ("CHR_Jesterlock.glb", "preview", (.52, .98, .10, .82, .23, .57),
                   ("strike", "cast", "pull", "rush", "surge")),
    "ZulKari": ("CHR_ZulKari.glb", "preview", (.31, .98, .00, .68, .18, .70),
                ("brace", "rush", "strike", "surge", "guard")),
    "Vellaris_Bloodshield": ("CHR_Vellaris_Bloodshield.glb", "preview", (.35, .98, .02, .76, .29, .69),
                            ("strike", "brace", "strike", "haul", "surge")),
}
BIPEDS = {"ThornDell", "Dreadhull", "Jesterlock", "Vellaris_Bloodshield"}
# First-person movement relative to each ready pose, followed by the windup,
# contact and recovery frames. The asymmetry keeps attacks clear of the reticle.
GESTURES = {
    "strike": ((0, -.035, -.018), (-.13, .16, .12), (0, -.05), (.24, -.24), 14),
    "brace": ((.08, .035, .10), (-.08, .05, .10), (.32, .26), (.14, -.16), 23),
    "cast": ((.025, .028, .035), (-.12, .055, .13), (.13, .32), (.11, -.19), 22),
    "surge": ((.09, .12, .13), (-.09, .12, .13), (.30, .30), (.20, -.20), 28),
    "pull": ((.035, -.04, .025), (-.071, -.14, .09), (.05, -.36), (.10, -.20), 23),
    "haul": ((.035, -.09, .09), (-.035, -.09, .09), (-.32, -.28), (.08, -.08), 24),
    "guard": ((.02, -.02, -.025), (-.04, -.02, .015), (.17, -.16), (.06, -.14), 23),
    "rush": ((.03, -.14, -.08), (-.03, -.14, -.08), (-.26, -.29), (.06, -.06), 21),
    "release": ((-.08, .14, .055), (.08, .14, .055), (.06, .10), (-.28, .28), 23),
}


def rig(name, joints):
    data = bpy.data.armatures.new(name)
    arm = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for joint, point, length, parent in joints:
        bone = data.edit_bones.new(joint)
        bone.head = point
        bone.tail = Vector(point) + Vector((0, length, 0))
        if parent:
            bone.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def bind(mesh, arm):
    mesh.parent = arm
    mesh.modifiers.new("Reach skin", "ARMATURE").object = arm


def install_clips(arm, sequences):
    arm.animation_data_create()
    for name, keys in sequences.items():
        action = bpy.data.actions.new(name)
        arm.animation_data.action = action
        for frame, poses in keys:
            for bone in arm.pose.bones:
                translation, rotation = poses.get(bone.name, (Vector(), Vector()))
                bone.location = translation
                bone.rotation_mode = "XYZ"
                bone.rotation_euler = rotation
                bone.keyframe_insert("location", frame=frame, group=bone.name)
                bone.keyframe_insert("rotation_euler", frame=frame, group=bone.name)
        arm.animation_data.action = None
        track = arm.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, 1, action)
        track.mute = True
    for bone in arm.pose.bones:
        bone.location = (0, 0, 0)
        bone.rotation_euler = (0, 0, 0)


def volume(points):
    points = list(points)
    lower = Vector(tuple(min(point[i] for point in points) for i in range(3)))
    upper = Vector(tuple(max(point[i] for point in points) for i in range(3)))
    return lower, upper


def combine_source(source):
    bpy.ops.import_scene.gltf(filepath=str(source))
    parts = [ob for ob in bpy.context.scene.objects if ob.type == "MESH" and ob.name != "Icosphere"]
    bpy.ops.object.select_all(action="DESELECT")
    for ob in parts:
        # Keep the imported bind pose, materials, and all original transforms.
        matrix = ob.matrix_world.copy()
        ob.parent = None
        ob.matrix_world = matrix
        ob.modifiers.clear()
        ob.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(parts) > 1:
        bpy.ops.object.join()
    return bpy.context.view_layer.objects.active


def fit_triangle_budget(obj, budget):
    obj.data.calc_loop_triangles()
    triangle_count = len(obj.data.loop_triangles)
    if triangle_count > budget:
        bpy.context.view_layer.objects.active = obj
        modifier = obj.modifiers.new("Reach triangle budget", "DECIMATE")
        modifier.ratio = budget / triangle_count
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        obj.data.validate(clean_customdata=False)
        obj.data.update()


def isolate_weighted_focus(edit, source, bone):
    """Select the faces controlled by a prop or hand on the existing rig."""
    layer = edit.verts.layers.deform.active
    group = source.vertex_groups[bone].index
    remove = [face for face in edit.faces
              if sum(vertex[layer].get(group, 0.0) for vertex in face.verts) / len(face.verts) < .64]
    bmesh.ops.delete(edit, geom=remove, context="FACES")


def view_sections(source, lower, upper, crop, name, focus_bones=None):
    minimum, maximum, front, back, bottom, top = crop
    span = upper - lower
    center = (upper + lower) * .5
    parts = []
    joints = []
    for sign, side in ((-1, "Left"), (1, "Right")):
        mesh = source.data.copy()
        part = bpy.data.objects.new(side + " focus", mesh)
        bpy.context.collection.objects.link(part)
        edit = bmesh.new()
        edit.from_mesh(mesh)
        if focus_bones:
            isolate_weighted_focus(edit, source, focus_bones[side])
        elif name == "Nyxara":
            isolate_weighted_focus(edit, source, "Shield" if side == "Right" else "Forearm.R")
        else:
            initial_x = center.x + sign * minimum * span.x * .5
            final_x = center.x + sign * maximum * span.x * .5
            limits = ((0, min(initial_x, final_x), max(initial_x, final_x)),
                      (1, lower.y + front * span.y, lower.y + back * span.y),
                      (2, lower.z + bottom * span.z, lower.z + top * span.z))
            for axis, low, high in limits:
                normal = Vector(tuple(float(i == axis) for i in range(3)))
                for position, outer in ((low, False), (high, True)):
                    bmesh.ops.bisect_plane(edit, geom=list(edit.verts) + list(edit.edges) + list(edit.faces),
                                          dist=.000001, plane_co=normal * position, plane_no=normal,
                                          clear_outer=outer, clear_inner=not outer)
        loose = [vertex for vertex in edit.verts if not vertex.link_faces]
        bmesh.ops.delete(edit, geom=loose, context="VERTS")
        if not edit.faces:
            raise ValueError(f"Empty {side} viewmodel section on {source.name}")
        # Fill short cut edges with neighboring UV and material values.
        rim = [edge for edge in edit.edges if edge.is_boundary]
        caps = bmesh.ops.holes_fill(edit, edges=rim, sides=48)["faces"]
        bmesh.ops.face_attribute_fill(edit, faces=caps, use_normals=True, use_data=True)
        cut_min, cut_max = volume(vertex.co for vertex in edit.verts)
        extent = cut_max - cut_min
        cut_center = (cut_max + cut_min) * .5
        scale = min(.40 / max(.04, extent.x), .53 / max(.04, extent.y), .38 / max(.04, extent.z))
        anchor = Vector((sign * .350, .72, -.30))
        for vertex in edit.verts:
            vertex.co = anchor + (vertex.co - cut_center) * scale
        deform = edit.verts.layers.deform.active
        if deform:
            edit.verts.layers.deform.remove(deform)
        edit.normal_update()
        edit.to_mesh(mesh)
        edit.free()
        mesh.update()
        if mesh.has_custom_normals:
            mesh.normals_split_custom_set([(0, 0, 0)] * len(mesh.loops))
        if name in {"Tidebreaker", "ZulKari"}:
            fit_triangle_budget(part, 17000)
        weights = part.vertex_groups.new(name=side)
        weights.add(range(len(part.data.vertices)), 1, "REPLACE")
        joints.append((side, anchor, .18, None))
        parts.append(part)
    arm = rig("FirstPersonRig", joints)
    for part in parts:
        bind(part, arm)
    return arm, parts


def first_person_motion(arm, gestures, hero):
    bob = {"Left": ((0, 0, .012), (0, 0, .018)), "Right": ((0, 0, .014), (0, 0, -.018))}
    step = {"Left": ((0, .022, .018), (0, 0, 0)), "Right": ((0, -.010, -.013), (0, 0, 0))}
    mirror = {"Left": step["Right"], "Right": step["Left"]}
    sequences = {
        "Idle": [(1, {}), (23, bob), (45, {})],
        "March": [(1, step), (7, {}), (13, mirror), (19, {}), (25, step)],
    }
    for index, name in enumerate(gestures, 1):
        left, right, tilt, twist, end = GESTURES[name]
        if hero == "Nyxara" and name in {"strike", "cast", "pull"}:
            left, right = (-right[0], right[1], right[2]), (-left[0], left[1], left[2])
            tilt, twist = tilt[::-1], tuple(-rotation for rotation in twist[::-1])
        contact = {side: (delta, (pitch, 0, roll)) for side, delta, pitch, roll
                   in zip(("Left", "Right"), (left, right), tilt, twist)}
        windup = {side: (Vector(delta) * -.31, Vector(rotation) * -.38)
                  for side, (delta, rotation) in contact.items()}
        follow = {side: (Vector(delta) * .56, Vector(rotation) * .61)
                  for side, (delta, rotation) in contact.items()}
        sequences[f"Cast{index}"] = [(1, {}), (4, windup), (9, contact), (end - 3, follow), (end, {})]
    install_clips(arm, sequences)


def smooth(low, high, value):
    t = max(0.0, min(1.0, (value - low) / (high - low)))
    return t * t * (3.0 - 2.0 * t)


def world_skin(source, bounds, hero):
    lower, upper = bounds
    span = upper - lower
    middle = (upper + lower) * .5
    quadruped = hero not in BIPEDS
    joints = [("Body", (middle.x, middle.y, lower.z + span.z * .4), .22, None)]
    for name, x, y, z in (("Crown", .5, .24, .73), ("Left", .25, .30, .48), ("Right", .75, .30, .48),
                          ("RearLeft", .25, .70, .32), ("RearRight", .75, .70, .32), ("Back", .50, .80, .55)):
        joints.append((name, lower + Vector((span.x*x, span.y*y, span.z*z)), .17, "Body"))
    arm = rig("WorldRig", joints)
    groups = {name: source.vertex_groups.new(name=name) for name, *_ in joints}
    for vertex in source.data.vertices:
        x, y, z = ((vertex.co[i] - lower[i]) / span[i] for i in range(3))
        side = "Left" if x < .5 else "Right"
        outer = smooth(.19, .45, abs(x - .5))
        weight = {"Crown": smooth(.57, .91, z) * (1.0 - outer) * (1.0 - smooth(.30, .72, y)),
                  side: outer * (1.0 - smooth(.47, .78, y) if quadruped else smooth(.24, .45, z)),
                  "Rear" + side: smooth(.05, .30, abs(x - .5)) *
                  (smooth(.32, .79, y) if quadruped else 1.0 - smooth(.23, .47, z)),
                  "Back": smooth(.48, .97, y) * (1.0 - outer) * (.87 if quadruped else .13)}
        weight["Body"] = max(0.0, 1.0 - sum(weight.values()))
        dominant = sorted(weight.items(), key=lambda group: group[1], reverse=True)[:4]
        total = sum(value for _, value in dominant)
        for joint, value in dominant:
            if value > 1e-6:
                groups[joint].add([vertex.index], value / total, "REPLACE")
    bind(source, arm)
    return arm


def world_motion(arm, gestures, hero):
    factor = .50 if hero in BIPEDS else .36
    def angle(x=0.0, y=0.0, z=0.0):
        return (Vector(), (x, y, z))
    step = {"Body": ((0, 0, .020), (0, 0, 0)),
            "Left": angle(.20), "Right": angle(-.20), "RearLeft": angle(-.21), "RearRight": angle(.21),
            "Back": angle(z=.08)}
    other_step = {joint: (value[0], -Vector(value[1])) for joint, value in step.items()}
    sequences = {
        "Idle": [(1, {}), (24, {"Body": ((0, 0, .019), (0, 0, 0)), "Crown": angle(-.047)}), (47, {})],
        "March": [(1, step), (8, {}), (15, other_step), (22, {}), (29, step)],
    }
    for index, name in enumerate(gestures, 1):
        left, right, tilt, twist, end = GESTURES[name]
        contact = {"Body": angle(-(left[1]+right[1])*.42, z=(left[0]+right[0])*.45),
                   "Crown": angle((left[2]+right[2])*.50), "Back": angle(z=(left[0]-right[0])*.66)}
        for side, shift, pitch, roll in zip(("Left", "Right"), (left, right), tilt, twist):
            contact[side] = (Vector(shift) * factor, (-pitch * .72, 0, roll * .65))
        windup = {key: (Vector(value[0])*-.27, Vector(value[1])*-.35) for key, value in contact.items()}
        sequences[f"Cast{index}"] = [(1, {}), (4, windup), (9, contact), (end, {})]
    install_clips(arm, sequences)


def export(arm, meshes, output):
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    for obj in meshes:
        obj.select_set(True)
    for track in arm.animation_data.nla_tracks:
        track.mute = False
    bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB", use_selection=True,
                              export_animation_mode="NLA_TRACKS", export_force_sampling=True)
    for track in arm.animation_data.nla_tracks:
        track.mute = True


def render_angles(name, model, bounds, target):
    lower, upper = bounds
    focus = (lower + upper) * .5
    span = upper - lower
    scene = bpy.context.scene
    for obj in scene.objects:
        obj.hide_render = obj != model
    bpy.ops.object.camera_add()
    camera = bpy.context.object
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = max(span) * 1.17
    scene.camera = camera
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.studiolight_rotate_z = .38
    scene.display.shading.background_type = "WORLD"
    scene.world = bpy.data.worlds.new("Reach review background")
    scene.world.color = (.035, .027, .055)
    scene.render.resolution_x = 480
    scene.render.resolution_y = 480
    scene.render.resolution_percentage = 100
    for label, degrees in (("front", 0), ("three-quarter", 38), ("side", 90), ("back", 180)):
        angle = math.radians(degrees)
        camera.location = focus + Vector((math.sin(angle), -math.cos(angle), .17)) * max(span) * 2.8
        camera.rotation_euler = (focus - camera.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(target / f"{name}-{label}.png")
        bpy.ops.render.render(write_still=True)


def build(name, review):
    filename, location, crop, gestures = HEROES[name]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    asset_id = f"CHR_{name}"
    runtime = ASSETS / "characters/heroes" / asset_id
    source_path = (runtime if location == "world" else ASSETS / "ui/roster/models") / filename
    source = combine_source(source_path)
    source.name = f"{name} world mesh"
    lower, upper = volume(vertex.co for vertex in source.data.vertices)
    bounds = lower, upper
    arm, arms = view_sections(source, lower, upper, crop, name)
    first_person_motion(arm, gestures, name)
    runtime.mkdir(parents=True, exist_ok=True)
    export(arm, arms, runtime / "Reach_FirstPerson.glb")
    world_rig = None
    if name != "Nyxara":
        fit_triangle_budget(source, 69000)
        if name == "Dreadhull":
            # Retain the scale and base offset from DreadhullModel.tscn.
            for vertex in source.data.vertices:
                vertex.co = vertex.co * 1.44 + Vector((0, 0, 1.373))
            source.data.update()
            bounds = volume(vertex.co for vertex in source.data.vertices)
        world_rig = world_skin(source, bounds, name)
        world_motion(world_rig, gestures, name)
        export(world_rig, [source], runtime / "Reach_World.glb")
    # Remove references to the imported character's original rig/collision shell
    # inside this derivative file while keeping the original GLB bytes intact.
    kept = {source, arm, *arms}
    if world_rig:
        kept.add(world_rig)
    for obj in list(bpy.context.scene.objects):
        if obj not in kept:
            bpy.data.objects.remove(obj, do_unlink=True)
    bpy.context.scene.frame_set(1)
    bpy.ops.file.pack_all()
    editable = ROOT / "art/blender/characters" / asset_id / "Reach_Tank.blend"
    editable.parent.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(editable), compress=True)
    if review:
        for ob in [source, *arms]:
            ob.data.calc_loop_triangles()
        record = {
            "source": str(source_path.relative_to(ROOT)),
            "source_sha256": hashlib.sha256(source_path.read_bytes()).hexdigest(),
            "world_triangles": len(source.data.loop_triangles),
            "world_uv_layers": len(source.data.uv_layers),
            "first_person_triangles": sum(len(ob.data.loop_triangles) for ob in arms),
            "first_person_joints": len(arm.data.bones),
            "first_person_clips": len(arm.animation_data.nla_tracks),
            "world_joints": len(world_rig.data.bones) if world_rig else 20,
            "world_export": "Reach_World.glb" if world_rig else "Nyxara_V4.glb",
            "first_person_sha256": hashlib.sha256((runtime / "Reach_FirstPerson.glb").read_bytes()).hexdigest(),
            "world_sha256": hashlib.sha256((runtime / ("Reach_World.glb" if world_rig else filename)).read_bytes()).hexdigest(),
            "editable_sha256": hashlib.sha256(editable.read_bytes()).hexdigest(),
        }
        (review / f"{name}-model.json").write_text(json.dumps(record, indent=2) + "\n")
        render_angles(name, source, bounds, review)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--hero", choices=HEROES)
    parser.add_argument("--review", type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    if args.review:
        args.review.mkdir(parents=True, exist_ok=True)
    for hero in (args.hero,) if args.hero else HEROES:
        build(hero, args.review)


if __name__ == "__main__":
    main()
