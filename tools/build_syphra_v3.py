"""Build the Syphra V3 review model with Blender.

blender -b --python tools/build_syphra_v3.py -- SOURCE.blend RUNTIME.glb [RENDER_DIR]
"""

from array import array
import math
from pathlib import Path
import sys

import bpy
from mathutils import Euler, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_syphra_v2 as base


def add_materials():
    for name, rgb, roughness, metallic, glow in (
        ("V3 membrane", "4a286b", .58, .04, .0),
        ("Antique gold", "b57842", .38, .56, .0),
        ("Cobalt enamel", "364a92", .32, .28, .0),
        ("Scarab carapace", "3d768c", .30, .42, .05),
        ("Plum silk", "6f2c79", .61, .02, .0),
        ("Bright violet silk", "a852af", .60, .0, .05),
        ("Pale steel fuller", "aeb9df", .26, .55, .0),
        ("Muted sheen", "43223e", .43, .06, .0),
        ("Cloak stitching", "8368ab", .53, .08, .07),
    ):
        base.material(name, rgb, roughness, metallic, glow)


def membrane_pigment():
    """Paint a joint-to-hem gradient, striations and fan lines in membrane UVs."""
    size = 512
    pixels = array("f")
    for row in range(size):
        v = row / (size - 1)
        for column in range(size):
            u = column / (size - 1)
            fan = math.atan2(v - .84, u - .55)
            fan_line = .5 + .5 * math.cos(29 * fan + 2.8 * u)
            small = .5 + .5 * math.sin(137 * u + 39 * v + 1.9 * math.sin(v * 14))
            vein = .5 + .5 * math.cos(8.8 * fan + .75 * math.sin(v * 22))
            mottle = math.sin(39 * u + 11 * v) * math.sin(23 * v - 6 * u)
            shimmer = fan_line ** 9 * .081 + vein ** 18 * .047 + (small + mottle) * .017
            ridge = math.exp(-((v - (.74 - .26 * u)) / .33) ** 2)
            warm = (1 - v) ** 1.8
            pixels.extend((.19 + .13 * warm + .10 * ridge + shimmer,
                           .12 + .085 * ridge + shimmer * .50,
                           .35 + .19 * ridge + .05 * u + shimmer, 1))
    coat = bpy.data.images.new("Syphra V3 membrane pigment", width=size, height=size, alpha=False)
    coat.pixels.foreach_set(pixels)
    coat.pack()
    material = base.PALETTE["V3 membrane"]
    texture = material.node_tree.nodes.new("ShaderNodeTexImage")
    texture.image = coat
    material.node_tree.links.new(texture.outputs["Color"],
                                 material.node_tree.nodes["Principled BSDF"].inputs["Base Color"])


def replace_parts(prefixes):
    for obj in tuple(base.MESHES):
        if obj.name.startswith(prefixes):
            base.MESHES.remove(obj)
            bpy.data.objects.remove(obj, do_unlink=True)


def polish_face():
    replace_parts(("Neck", "Smile", "Nose", "Fang", "Long violet face lock"))
    base.shell("Sculpted throat", [
        (1.565, 0, .003, .075, .062), (1.627, 0, .004, .062, .055),
        (1.675, 0, -.005, .055, .051), (1.706, 0, -.016, .044, .040),
        (1.727, 0, -.018, .046, .043),
    ], "Lavender complexion", "Head", 28)
    base.tube("Sculpted nose bridge", [(0, -.087, 1.857), (0, -.104, 1.838),
              (0, -.122, 1.811), (0, -.113, 1.797)],
              [(.015, .011), (.018, .018), (.021, .018), (.015, .010)],
              "Lavender complexion", "Head", 20)
    base.tube("Lower lip", [(-.034, -.087, 1.769), (-.016, -.106, 1.758),
              (0, -.112, 1.755), (.017, -.104, 1.759), (.034, -.084, 1.774)],
              [.0015, (.005, .004), (.0055, .0048), (.005, .004), .001], "Lip", "Head", 12)
    base.tube("Upper lip", [(-.034, -.086, 1.769), (-.012, -.104, 1.769),
              (0, -.112, 1.765), (.015, -.101, 1.769), (.034, -.084, 1.774)],
              [.0014, .0037, .004, .0034, .0014], "Muted sheen", "Head")
    for side in (-1, 1):
        base.plate("Ivory fang", [(side * .019, -.108, 1.767), (side * .026, -.102, 1.770),
                   (side * .023, -.107, 1.753)], "Pale enamel", "Head", .004, .0015)
        base.stroke("Lid lower edge", [(side * .025, -.110, 1.836), (side * .043, -.115, 1.830),
                    (side * .067, -.099, 1.840), (side * .082, -.075, 1.853)],
                    .0032, "Eye shadow", "Head")
        base.tube("Temple gold clasp", [(side * .107, -.019, 1.918), (side * .116, -.046, 1.900),
                  (side * .111, -.052, 1.878)], [.007, .010, .006], "Gold edge", "Head")
    for i in range(4):
        offset = i * .014
        base.tube("Raked violet side-lock", [(-.061 - offset, -.046, 1.981 - offset * .14),
                  (-.099 - offset * .54, -.071, 1.928 - offset),
                  (-.130 - offset * .44, -.044 + offset, 1.840 - offset),
                  (-.134 - offset * .61, -.037 + offset * .84, 1.732 - offset *.6),
                  (-.166 + offset, -.081 + offset, 1.647 - offset)],
                  [.014, (.018, .023), (.022, .017), (.016, .013), .0018],
                  ("Hair", "Hair violet", "Hair magenta", "Hair")[i], "Head", 14)
    base.stroke("Helix of the ear veil", [(-.107, .008, 1.993), (-.169, .029, 2.083),
                (-.225, .052, 2.17), (-.208, .066, 2.223)], .0055, "Antique gold", "Head")


def rear_inlay(name, perimeter, bone, fill, inset=.85):
    base.plate(name + " frame", perimeter, "Antique gold", bone, -.019, .006)
    middle = sum((Vector(point) for point in perimeter), Vector()) / len(perimeter)
    inner = [middle.lerp(Vector(point), inset) + Vector((0, .009, 0)) for point in perimeter]
    base.plate(name, inner, fill, bone, -.008, .004)


def sculpt_armor():
    rear_inlay("Wing harness", [(0, .147, 1.61), (.148, .116, 1.542), (.181, .125, 1.467),
               (.099, .143, 1.395), (0, .153, 1.324), (-.099, .143, 1.395),
               (-.181, .125, 1.467), (-.148, .116, 1.542)], "Spine", "Cobalt enamel", .87)
    base.egg("Scarab elytra", (0, .172, 1.479), (.054, .037, .083),
             "Scarab carapace", "Spine", 24, 15)
    base.stroke("Scarab central seam", [(0, .192, 1.546), (0, .209, 1.481), (0, .192, 1.413)],
                .0075, "Gold edge", "Spine")
    base.crystal("Scarab wing conduit", (0, .197, 1.546), .024, .033, "Scarab jewel", "Spine")
    for side in (-1, 1):
        def p(x, y, z):
            return (side * x, y, z)

        for i in range(3):
            z = 1.488 - i * .032
            base.stroke("Scarab leg engraving", [p(.037, .196, z), p(.084, .167, z - .018),
                        p(.116, .150, z + .009)], .005, "Pharaoh gold", "Spine")
        for i in range(3):
            z = 1.31 - i * .054
            rear_inlay("Segmented spine lamella", [p(0, .124, z + .040), p(.098, .112, z + .064),
                       p(.123, .094, z + .020), p(.087, .110, z - .032), p(0, .136, z - .050)],
                       "Spine", "Lapis ridge", .78)
        rear_inlay("Split hip silk", [p(.021, .160, 1.11), p(.124, .149, 1.086),
                   p(.18, .153, .873), p(.146, .185, .721), p(.067, .179, .762), p(.038, .160, .883)],
                   "Pelvis", "Plum silk", .94)
        base.stroke("Silk stepped stitching", [p(.111, .157, .933), p(.109, .166, .882),
                    p(.139, .175, .866), p(.123, .184, .821), p(.145, .192, .766)],
                    .006, "Cloak stitching", "Pelvis")
        for i in range(3):
            z = 1.452 - i * .029
            base.tube("Collar rivet", [p(.125 + i*.014, -.166 + i * .006, z),
                      p(.134 + i*.014, -.167 + i * .006, z + .010)], [.006, .006],
                      "Gold edge", "Spine", 8)
        joint = "Forearm.L" if side == 1 else "Forearm.R"
        for i in range(2):
            z = 1.285 + i * .022
            base.stroke("Gauntlet inlay", [p(.401, -.113, z + .027), p(.422, -.133, z + .021),
                        p(.445, -.128, z - .013)], .0055, "Gold edge", joint)
    base.tube("Curved front collar", [(-.061, -.060, 1.638), (-.029, -.071, 1.635),
              (0, -.075, 1.627), (.029, -.071, 1.635), (.061, -.060, 1.638)],
              [.009, .010, .010, .010, .009], "Antique gold", "Spine")


def crescent_edge(points):
    # Use a continuous in-plane contour and keep the last tip sharp.
    shaped = []
    for start, control, end in points:
        shaped.extend(base.curve(start, control, end, steps=7)[:-1])
    shaped.append(Vector(points[-1][-1]))
    return shaped


def forge_khopesh():
    replace_parts(("Khopesh crescent", "Luminous cutting edge"))
    for side in (-1, 1):
        joint = "Hand.L" if side == 1 else "Hand.R"

        def p(x, z, y=-.132):
            return (x * side, y, z)

        inner = crescent_edge([(p(.595, 1.174), p(.707, 1.213), p(.830, 1.151)),
                               (p(.830, 1.151), p(.969, 1.085), p(1.057, .985)),
                               (p(1.057, .985), p(1.254, .854), p(1.412, 1.153))])
        outer = crescent_edge([(p(1.412, 1.153), p(1.350, .838), p(1.161, .878)),
                               (p(1.161, .878), p(1.014, .894), p(.883, 1.038)),
                               (p(.883, 1.038), p(.735, 1.167), p(.595, 1.130))])
        shape = inner + outer[1:]
        base.inlay("Forged khopesh", shape, joint, "Pale steel fuller", "Antique gold", .93, .027)
        cutting_edge = [Vector(point) + Vector((0, -.010, .007)) for point in outer[:-3]]
        base.tube("Cold sonar blade edge", cutting_edge,
                  [max(.0016, .0068 * math.sin(math.pi * k / len(cutting_edge))) for k in range(len(cutting_edge))],
                  "Sonar cyan", joint, 8)
        fuller = crescent_edge([(p(.628, 1.163, -.151), p(.763, 1.189, -.152), p(.905, 1.085, -.153)),
                               (p(.905, 1.085, -.153), p(1.070, .898, -.153), p(1.250, .951, -.152))])
        base.stroke("Recessed blade channel", fuller, .005, "Cobalt enamel", joint)
        for i in range(3):
            base.crystal("Khopesh etched scarab", p(.694 + .055 * i, 1.176 - .025 * i, -.154),
                         .008, .012, "Scarab jewel", joint)


def wing_shape(point):
    x, y, z = point
    along = min(1, max(0, (abs(x) - .20) / 1.57))
    hanging = max(0, min(1, (1.56 - z) / .74))
    return Vector((x * (1 - .025 * along),
                   y + .118 * math.sin(math.pi * along) * (.75 + .25 * hanging),
                   z - .097 * along * hanging + .051 * math.sin(math.pi * along) * (1 - hanging)))


def refine_wings():
    membrane_pigment()
    for side in (-1, 1):
        wing = "Wing.L" if side == 1 else "Wing.R"
        tip = "WingTip.L" if side == 1 else "WingTip.R"

        def p(x, y, z):
            return Vector((side * x, y, z))

        def tip_share(position):
            return max(.0, min(1.0, (abs(position.x) - .64) / .58))

        blends = (tip, tip_share)
        stroke_a = base.curve(p(.33, .213, 1.69), p(.559, .247, 1.919), p(.93, .295, 2.125), 12)
        stroke_b = base.curve(p(.93, .295, 2.125), p(1.322, .215, 2.300), p(1.65, .172, 2.267), 12)
        base.stroke("Wing spar enamel channel", stroke_a + stroke_b[1:], .006, "Cloak stitching", wing, weights=blends)
        for name in (wing, tip):
            head, tail, parent = base.BONES[name]
            base.BONES[name] = tuple(wing_shape(head)), tuple(wing_shape(tail)), parent
    for obj in base.MESHES:
        if not any(group.name.startswith(("Wing.", "WingTip.")) for group in obj.vertex_groups):
            continue
        # A single continuous UV pattern spans each fan from root to wingtip.
        if obj.name.startswith(("Wing membrane bay", "Inner wing webbing")):
            obj.data.materials[0] = base.PALETTE["V3 membrane"]
            for loop in obj.data.loops:
                x, _, z = obj.data.vertices[loop.vertex_index].co
                obj.data.uv_layers.active.data[loop.index].uv = ((abs(x) - .15) / 1.64, (z - .74) / 1.58)
        for vertex in obj.data.vertices:
            vertex.co = wing_shape(vertex.co)
        obj.data.update()


def refine_geometry():
    add_materials()
    polish_face()
    sculpt_armor()
    forge_khopesh()
    refine_wings()


def refine_pose(rig, clip, frame, original):
    poses = original.copy()
    posture = {
        "Idle": (.62, .43, .04),
        "Stride": (.65, .37, .01),
        "Glide": (.025, .015, -.02),
        "Perch": (.82, .43, .02),
        "CrossSlash": (.28, .17, .08),
    }
    fold, tip, sweep = posture[clip]
    wave = math.sin((frame - 1) * math.pi / 24)
    if clip == "Glide":
        sweep += .14 * wave
        tip += .08 * wave
    elif clip == "Stride":
        sweep += .063 * math.cos((frame - 1) * math.pi / 12)
    elif clip == "Idle":
        fold += .056 * abs(wave)
    elif clip == "CrossSlash":
        fold += .20 * math.sin((frame - 1) * math.pi / 16)
    for side, suffix in ((1, "L"), (-1, "R")):
        for bone, orientation in (
            ("Wing." + suffix, (0, -sweep * side, fold * side)),
            ("WingTip." + suffix, (.06 * wave, -.04 * side, tip * side)),
        ):
            rest = rig.data.bones[bone].matrix_local.to_quaternion()
            poses[bone] = (rest.inverted() @ Euler(orientation).to_quaternion() @ rest).to_euler()
    return poses


if __name__ == "__main__":
    base.main(refine_geometry, refine_pose, "Syphra_V3")
