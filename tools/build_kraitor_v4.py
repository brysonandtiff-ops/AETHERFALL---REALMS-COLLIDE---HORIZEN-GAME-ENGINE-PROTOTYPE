"""Repair the inherited armor and refine K.R.A.I.T.O.R.'s V4 action poses.

blender -b --python tools/build_kraitor_v4.py -- ARMOR.glb EDITABLE.blend TRIAL.glb [RENDERS]
"""

from pathlib import Path
import sys

import bmesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_kraitor_v3 as previous
from repair_armor_surface import repair_surface


def refine_armor(body):
    repair_surface(body, "Kraitor armor V4 topology")
    armor = body.data.materials[0].node_tree.nodes["Principled BSDF"]
    armor.inputs["Emission Strength"].default_value = 1.24


def remove_loose_vertices(mesh):
    edit = bmesh.new()
    edit.from_mesh(mesh)
    bmesh.ops.delete(edit, geom=[vertex for vertex in edit.verts if not vertex.link_edges], context="VERTS")
    edit.to_mesh(mesh)
    edit.free()
    mesh.update()


def refine_pose(clip, frame, pose):
    brace = {6: .58, 14: 1.0}.get(frame, 0.0) if clip == "GuardianIntercept" else 0.0
    surge = {6: 1.0, 10: .52}.get(frame, 0.0) if clip == "VaultDrive" else 0.0
    if brace:
        chest_x, chest_y, chest_z = pose["Chest"]
        pose["Chest"] = (chest_x + .10*brace, chest_y, chest_z)
    for side, sign in (("L", 1), ("R", -1)):
        if brace:
            for joint, amount in (("UpperArm", .41), ("Forearm", .32), ("Shin", 0.0)):
                name = f"{joint}.{side}"
                x, y, z = pose[name]
                pose[name] = (x + (.20*brace if joint == "Shin" else 0), y + sign*amount*brace, z)
        x, y, z = pose[f"WingFan.{side}"]
        pose[f"WingFan.{side}"] = (x + .18*surge, y + sign*.08*surge, z + sign*(.17*brace - .23*surge))
        x, y, z = pose[f"Cape.{side}"]
        pose[f"Cape.{side}"] = (x + .22*surge, y, z + sign*.08*brace)
    return pose


if __name__ == "__main__":
    previous.main("Kraitor_V4", refine_armor, refine_pose, remove_loose_vertices)
