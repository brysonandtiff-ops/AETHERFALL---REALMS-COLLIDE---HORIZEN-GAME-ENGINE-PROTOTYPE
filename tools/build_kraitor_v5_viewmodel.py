"""Build the first-person K.R.A.I.T.O.R. gauntlets from the V4 Blender armor.

blender -b --python tools/build_kraitor_v5_viewmodel.py -- V4.blend VIEWMODEL.blend VIEWMODEL.glb
"""

import argparse
import hashlib
from math import pi
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

SOURCE_HASH = "d5b47dc0d6204027205919a837de30691a45412494e054dfe329c72dc6e6333c"


def crop_forearm(edit, sign, group):
    cuts = [((.33 * sign, 0, 0), (sign, 0, 0), False),
            ((0, 0, 1.205), (0, 0, 1), True), ((0, 0, .61), (0, 0, 1), False)]
    for point, normal, outer in cuts:
        bmesh.ops.bisect_plane(edit, geom=list(edit.verts) + list(edit.edges) + list(edit.faces),
                              dist=.000001, plane_co=point, plane_no=normal, clear_outer=outer, clear_inner=not outer)
    # Keep the contiguous armor shell with the most forearm skin influence.
    skin = edit.verts.layers.deform.active
    remaining = set(edit.faces)
    shells = []
    while remaining:
        shell = [remaining.pop()]
        for face in shell:
            for edge in face.edges:
                for other in edge.link_faces:
                    if other in remaining:
                        remaining.remove(other)
                        shell.append(other)
        shells.append(shell)
    chosen = max(shells, key=lambda shell: sum(face.calc_area() *
                 sum(vertex[skin].get(group, 0.0) for vertex in face.verts) / len(face.verts) for face in shell))
    kept = set(chosen)
    bmesh.ops.delete(edit, geom=[face for face in edit.faces if face not in kept], context="FACES")
    bmesh.ops.delete(edit, geom=[vertex for vertex in edit.verts if not vertex.link_edges], context="VERTS")
    caps = bmesh.ops.holes_fill(edit, edges=[edge for edge in edit.edges if edge.is_boundary], sides=0)["faces"]
    bmesh.ops.face_attribute_fill(edit, faces=caps, use_normals=True, use_data=True)


def extract_gauntlet(source, sign, side):
    mesh = source.data.copy()
    arm = bpy.data.objects.new(f"Gauntlet.{side}", mesh)
    bpy.context.collection.objects.link(arm)
    name = f"Forearm.{side}"
    group = source.vertex_groups[name].index
    edit = bmesh.new()
    edit.from_mesh(mesh)
    crop_forearm(edit, sign, group)
    elbow = Vector((.425 * sign, .05, 1.155))
    bottom = min(vertex.co.z for vertex in edit.verts)
    palm = [vertex.co.copy() for vertex in edit.verts if vertex.co.z < bottom + .09]
    wrist = sum(palm, Vector()) / len(palm)
    ready = Vector((.340 * sign, .600, -.256))
    pose = Matrix.Rotation(1.42, 3, "X") @ Matrix.Rotation(pi, 3, "Z")
    anchor = ready + pose @ (elbow - wrist) * .78
    for vertex in edit.verts:
        vertex.co = ready + pose @ (vertex.co - wrist) * .78
    edit.verts.layers.deform.remove(edit.verts.layers.deform.active)
    edit.normal_update()
    edit.to_mesh(mesh)
    edit.free()
    mesh.update()
    # The cropped arms have their own bones and use the V4 baked materials.
    if mesh.has_custom_normals:
        mesh.normals_split_custom_set([(0, 0, 0)] * len(mesh.loops))
    arm.vertex_groups.clear()
    skin = arm.vertex_groups.new(name=name)
    skin.add(range(len(mesh.vertices)), 1, "REPLACE")
    return arm, name, anchor


def make_rig(source):
    gauntlets = [extract_gauntlet(source, sign, side) for sign, side in ((1, "L"), (-1, "R"))]
    data = bpy.data.armatures.new("Kraitor first-person rig")
    rig = bpy.data.objects.new("KraitorViewmodelRig", data)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for _, name, anchor in gauntlets:
        bone = data.edit_bones.new(name)
        bone.head = anchor
        bone.tail = anchor + Vector((0, .25, .0))
    bpy.ops.object.mode_set(mode="OBJECT")
    for arm, _, _ in gauntlets:
        arm.parent = rig
        arm.modifiers.new("Gauntlet skin", "ARMATURE").object = rig
    return rig, [arm for arm, _, _ in gauntlets]


def animate(rig):
    # X shifts the gauntlet toward the center and Y reaches down the camera axis.
    neutral = ((0, 0, 0), (0, 0, 0))
    def frame(left=(0, 0, 0), right=(0, 0, 0), pitch=(0, 0)):
        return ((-left[0], left[1], left[2]), (pitch[0], 0, 0)), ((-right[0], right[1], right[2]), (pitch[1], 0, 0))

    rest = (neutral, neutral)
    sequences = {
        "Idle": [(1, rest), (23, frame((0, 0, .019), (0, 0, .019))), (45, rest)],
        "March": [(1, frame((0, .025, .022), (0, -.015, 0))), (7, rest),
                  (13, frame((0, -.015, 0), (0, .025, .022))), (19, rest),
                  (25, frame((0, .025, .022), (0, -.015, 0)))],
        "RiftKnuckles": [(1, rest), (4, frame((0, 0, -.025), (.065, -.062, -.048), (-.10, -.26))),
                         (8, frame((0, 0, -.025), (-.165, .190, .152), (0, .16))), (15, rest)],
        "VaultDrive": [(1, rest), (6, frame((-.084, -.041, -.034), (.084, -.041, -.034), (-.20, -.20))),
                       (10, frame((-.048, -.020, -.021), (.048, -.020, -.021))), (15, rest)],
        "GuardianIntercept": [(1, rest), (6, frame((.068, .052, .090), (-.068, .052, .090), (.24, .24))),
                              (14, frame((.092, .086, .131), (-.092, .086, .131), (.39, .39))), (24, rest)],
        "Breakthrough": [(1, rest), (6, frame((.027, -.012, .064), (-.036, -.022, .064))),
                         (12, frame((.076, .131, .090), (-.086, .151, .112), (.15, .18))), (24, rest)],
        "Rescue": [(1, rest), (8, frame((.101, .091, .126), (.012, .013, .043), (.35, .10))),
                   (18, frame((.078, .067, .106), (0, .012, .033), (.29, .04))), (29, rest)],
    }
    rig.animation_data_create()
    for name, keys in sequences.items():
        action = bpy.data.actions.new(name)
        rig.animation_data.action = action
        for tick, arms in keys:
            for side, (location, rotation) in zip(("L", "R"), arms):
                bone = rig.pose.bones[f"Forearm.{side}"]
                bone.location = location
                bone.rotation_mode = "XYZ"
                bone.rotation_euler = rotation
                bone.keyframe_insert("location", frame=tick, group=bone.name)
                bone.keyframe_insert("rotation_euler", frame=tick, group=bone.name)
        rig.animation_data.action = None
        track = rig.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, 1, action)
        track.mute = True
    for bone in rig.pose.bones:
        bone.location = (0, 0, 0)
        bone.rotation_euler = (0, 0, 0)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for target in ("source", "editable", "export"):
        parser.add_argument(target, type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    if hashlib.sha256(args.source.read_bytes()).hexdigest() != SOURCE_HASH:
        parser.error("Use the verified K.R.A.I.T.O.R. V4 Blender source.")
    bpy.ops.wm.open_mainfile(filepath=str(args.source.resolve()))
    source = bpy.data.objects["Kraitor_V4"]
    original_rig = source.parent
    rig, arms = make_rig(source)
    bpy.data.objects.remove(source, do_unlink=True)
    bpy.data.objects.remove(original_rig, do_unlink=True)
    for action in tuple(bpy.data.actions):
        bpy.data.actions.remove(action)
    bpy.data.orphans_purge(do_recursive=True)
    animate(rig)
    bpy.context.scene.frame_set(1)
    bpy.ops.file.pack_all()
    bpy.context.preferences.filepaths.save_version = 0
    for path in (args.editable, args.export):
        path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(args.editable.resolve()), compress=True)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    for arm in arms:
        arm.select_set(True)
    for track in rig.animation_data.nla_tracks:
        track.mute = False
    bpy.ops.export_scene.gltf(filepath=str(args.export.resolve()), export_format="GLB", use_selection=True,
                              export_animation_mode="NLA_TRACKS", export_force_sampling=True)


if __name__ == "__main__":
    main()
