"""Repair Nyxara's imported armor mesh and refine her guard and pull poses.

blender -b --python tools/build_nyxara_v4.py -- BASE.glb EDITABLE.blend TRIAL.glb [RENDERS]
"""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_nyxara_v3 as previous
from repair_armor_surface import repair_surface


def refine_armor(body):
    repair_surface(body, "Nyxara armor V4 topology")


def refine_pose(clip, tick, pose):
    if clip == "UmbraScreen" and tick in (6, 13):
        brace = .75 if tick == 6 else 1.0
        x, y, z = pose["Shield"]
        pose["Shield"] = (x + .15*brace, y + .08*brace, z)
        x, y, z = pose["UpperArm.L"]
        pose["UpperArm.L"] = (x - .08*brace, y, z)
    if clip == "VoidGrasp" and tick in (7, 14):
        x, y, z = pose["Forearm.R"]
        pose["Forearm.R"] = (x - .12, y + .17, z) if tick == 7 else (x - .29, y - .12, z - .14)
        x, y, z = pose["Spine"]
        pose["Spine"] = (x, y, z + .08) if tick == 14 else (x - .04, y, z)
    return pose


if __name__ == "__main__":
    previous.main("Nyxara_V4", refine_armor, refine_pose)
