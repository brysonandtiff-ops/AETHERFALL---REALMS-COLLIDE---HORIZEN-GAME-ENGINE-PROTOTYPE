"""Build Syphra V4 from the previous model's source geometry.

blender -b --python tools/build_syphra_v4.py -- SOURCE.blend RUNTIME.glb [RENDER_DIR]
"""

from array import array
import math
from pathlib import Path
import sys

import bpy
from mathutils import Euler, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_syphra_v2 as base
import build_syphra_v3 as previous


def rebuild_armor():
    previous.replace_parts(("Sabatons", "Knee gold frame"))
    # Replace the skin of the harness while keeping its original gold frame.
    harness = next(obj for obj in base.MESHES if obj.name == "Wing harness")
    base.MESHES.remove(harness)
    bpy.data.objects.remove(harness, do_unlink=True)
    base.plate("Scarab harness enamel", [(0, .165, 1.583), (.119, .134, 1.536),
               (.157, .140, 1.474), (.089, .153, 1.406), (0, .163, 1.351),
               (-.089, .153, 1.406), (-.157, .140, 1.474), (-.119, .134, 1.536)],
               "Cobalt enamel", "Spine", -.014, 0)
    for sign, side in ((1, "L"), (-1, "R")):
        def p(x, y, z):
            return (sign * x, y, z)

        foot, shin = "Foot." + side, "Shin." + side
        base.plate("Sculpted sabaton", [p(.195, -.139, .064), p(.234, -.173, .071),
                   p(.278, -.132, .091), p(.269, -.046, .110), p(.214, -.066, .105)],
                   "Lapis ridge", foot, .016, 0)
        base.stroke("Sabaton gold border", [p(.198, -.147, .066), p(.233, -.176, .072),
                    p(.277, -.136, .090), p(.268, -.069, .106)], .005, "Pharaoh gold", foot)
        base.plate("Scarab knee shield", [p(.103, -.068, .579), p(.158, -.085, .632),
                   p(.216, -.073, .584), p(.205, -.076, .516), p(.160, -.093, .477),
                   p(.109, -.074, .521)], "Antique gold", shin, .018, 0)
        base.plate("Scarab knee lacquer", [p(.119, -.081, .576), p(.159, -.097, .611),
                   p(.200, -.085, .580), p(.193, -.087, .530), p(.160, -.107, .505),
                   p(.125, -.087, .537)], "Cobalt enamel", shin, .010, 0)
        base.crystal("Knee scarab stone", p(.161, -.109, .557), .012, .020, "Scarab jewel", shin)
        for ring, material in ((0, "Pharaoh gold"), (1, "Antique gold"), (2, "Cobalt enamel")):
            z = 1.577 - ring * .036
            base.stroke("Collar lapis segment", [p(.062, -.105-ring*.012, z-.037),
                        p(.112, -.109-ring*.014, z-.018), p(.159, -.102-ring*.012, z+.001),
                        p(.179, -.086-ring*.013, z+.021)], .007 - ring*.0009, material, "Spine")
        base.stroke("Temple inlay", [p(.046, -.107, 1.915), p(.071, -.091, 1.932),
                    p(.100, -.067, 1.934), p(.124, -.038, 1.957)], .005, "Antique gold", "Head")


def pigment_and_normal():
    size = 512
    coat = array("f")
    normal = array("f")

    def skin(u, v):
        angle = math.atan2(v - .84, u - .54)
        ribs = (.5 + .5 * math.cos(27 * angle + 4 * u)) ** 7
        grain = math.sin(97 * u + 35 * v + 1.5 * math.sin(14 * v)) * math.sin(38 * u - 42 * v)
        return .001 * ribs + .00014 * grain

    delta = 1.0 / (size - 1)
    for row in range(size):
        v = row * delta
        for column in range(size):
            u = column * delta
            ridge = math.exp(-((v - (.60 - .24 * u)) / .24) ** 2)
            hem = max(0, 1 - v) ** 1.8
            shimmer = 48 * skin(u, v)
            coat.extend((.22 + .25 * hem + .09 * ridge + shimmer,
                         .13 + .08 * ridge + .5 * shimmer,
                         .39 + .16 * ridge + .08 * u + shimmer, 1))
            du = (skin(u + delta, v) - skin(u - delta, v)) / (2 * delta)
            dv = (skin(u, v + delta) - skin(u, v - delta)) / (2 * delta)
            scale = .5 / math.sqrt(1 + du * du + dv * dv)
            normal.extend((.5 - du * scale, .5 - dv * scale, .5 + scale, 1))

    material = base.PALETTE["V3 membrane"]
    material.name = "Eclipse silk"
    nodes = material.node_tree.nodes
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = .66
    shader.inputs["Metallic"].default_value = 0
    texture = next(node for node in nodes if node.type == "TEX_IMAGE")
    texture.image.name = "Eclipse silk pigment"
    texture.image.pixels.foreach_set(coat)
    texture.image.pack()
    relief = bpy.data.images.new("Eclipse silk vein relief", size, size, alpha=False)
    relief.colorspace_settings.name = "Non-Color"
    relief.pixels.foreach_set(normal)
    relief.pack()
    detail = nodes.new("ShaderNodeTexImage")
    detail.image = relief
    tangent = nodes.new("ShaderNodeNormalMap")
    tangent.inputs["Strength"].default_value = .55
    material.node_tree.links.new(detail.outputs["Color"], tangent.inputs["Color"])
    material.node_tree.links.new(tangent.outputs["Normal"], shader.inputs["Normal"])


def refine_geometry():
    previous.refine_geometry()
    rebuild_armor()
    pigment_and_normal()


def local_turn(rig, bone, angles):
    rest = rig.data.bones[bone].matrix_local.to_quaternion()
    return (rest.inverted() @ Euler(angles).to_quaternion() @ rest).to_euler()


def refine_pose(rig, clip, frame, original):
    poses = previous.refine_pose(rig, clip, frame, original)
    fold, tip, pitch = {
        "Idle": (.80, .45, -.09), "Stride": (.84, .47, -.08),
        "Glide": (.035, .045, .15), "Perch": (1.02, .29, -.23),
        "CrossSlash": (.30, .21, .04),
    }[clip]
    beating = math.sin((frame - 1) * math.tau / (26 if clip == "Glide" else 48))
    if clip == "Glide":
        pitch += .18 * math.sin((frame - 1) * math.pi / 26)
        poses["Hand.L"] = (.12, .20, .12)
        poses["Hand.R"] = (.12, -.20, -.12)
    if clip == "Perch":
        # Roll around the model's forward axis. The root offset holds the boot soles at the ledge.
        poses["Root"] = local_turn(rig, "Root", (0, math.pi, 0))
        poses.update({"Spine": (.028, 0, 0), "Head": (-.14, .03 * beating, 0),
                      "Thigh.L": (-.07, 0, .03), "Thigh.R": (-.07, 0, -.03),
                      "Shin.L": (.11, 0, 0), "Shin.R": (.11, 0, 0),
                      "Forearm.L": (-.27, 0, .18), "Forearm.R": (-.27, 0, -.18)})
    if clip == "CrossSlash":
        fold += .25 * math.sin((frame - 1) * math.pi / 16)
    for sign, side in ((1, "L"), (-1, "R")):
        wing = "Wing." + side
        tip_bone = "WingTip." + side
        poses[wing] = local_turn(rig, wing, (pitch, -.045 * sign, (fold + .04 * beating) * sign))
        poses[tip_bone] = local_turn(rig, tip_bone, (.09 * beating, -.04 * sign, tip * sign))
    return poses


def root_offset(clip):
    return Vector((0, 0, 2.24 if clip == "Perch" else 0))


if __name__ == "__main__":
    base.main(refine_geometry, refine_pose, "Syphra_V4", root_offset)
