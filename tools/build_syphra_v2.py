"""Build Syphra's concept-based V2 model with Blender 4.3.

blender -b -t 6 --python tools/build_syphra_v2.py -- SOURCE.blend RUNTIME.glb [RENDER_DIR]
"""

import argparse
import math
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Vector

MESHES = []
PALETTE = {}
BONES = {}
TAU = math.tau


def material(name, rgb, roughness, metallic=0.0, emission=0.0):
    color = []
    for index in (0, 2, 4):
        value = int(rgb[index:index + 2], 16) / 255
        color.append(value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4)
    rgba = (*color, 1.0)
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.diffuse_color = rgba
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = rgba
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Emission Color"].default_value = rgba
    shader.inputs["Emission Strength"].default_value = emission
    PALETTE[name] = mat


def make_palette():
    for props in [
        ("Nightweave", "241b36", .62), ("Lapis", "443580", .33, .38),
        ("Lapis ridge", "644ca0", .33, .36), ("Pharaoh gold", "c99649", .29, .72),
        ("Gold edge", "f9ce82", .27, .64), ("Wing frame", "473264", .49, .12),
        ("Wing membrane", "422363", .55), ("Wing membrane light", "542c75", .52),
        ("Wing membrane dark", "311f51", .54), ("Lavender complexion", "af83d1", .54),
        ("Lip", "75375d", .49), ("Eye shadow", "2a173d", .49), ("Pale enamel", "fff3e1", .37),
        ("Hair", "44236c", .36), ("Hair violet", "7440a1", .37),
        ("Hair magenta", "b252aa", .38), ("Sonar cyan", "4ed9ed", .31, .14, 1.15),
        ("Scarab jewel", "b74eea", .25, .3, .34), ("Khopesh steel", "a79acc", .24, .79),
    ]:
        material(*props)


def mesh(name, vertices, faces, color, bone_name=None, smooth=True, weights=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    data.materials.append(PALETTE[color])
    edit = bmesh.new()
    edit.from_mesh(data)
    bmesh.ops.recalc_face_normals(edit, faces=list(edit.faces))
    edit.to_mesh(data)
    edit.free()
    uv = data.uv_layers.new(name="UVMap")
    bounds = [min(vertex.co[i] for vertex in data.vertices) for i in range(3)]
    spans = [max(vertex.co[i] for vertex in data.vertices) - bounds[i] for i in range(3)]
    u, v = sorted(range(3), key=spans.__getitem__, reverse=True)[:2]
    for face in data.polygons:
        face.use_smooth = smooth
        for loop_index in face.loop_indices:
            point = data.vertices[data.loops[loop_index].vertex_index].co
            uv.data[loop_index].uv = ((point[u] - bounds[u]) / max(spans[u], .001),
                                      (point[v] - bounds[v]) / max(spans[v], .001))
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    if bone_name:
        fixed = obj.vertex_groups.new(name=bone_name)
        if weights is None:
            fixed.add(list(range(len(vertices))), 1.0, "REPLACE")
        else:
            flexible = obj.vertex_groups.new(name=weights[0])
            for index, vertex in enumerate(data.vertices):
                value = weights[1](vertex.co)
                fixed.add([index], 1.0 - value, "REPLACE")
                flexible.add([index], value, "REPLACE")
        MESHES.append(obj)
    return obj


def tube(name, path, radii, color, joint, sides=10, guide=(0, -1, 0), weights=None):
    points = [Vector(point) for point in path]
    vertices = []
    for i, point in enumerate(points):
        tangent = (points[min(len(points) - 1, i + 1)] - points[max(0, i - 1)]).normalized()
        up = Vector(guide)
        if abs(tangent.dot(up)) > .96:
            up = Vector((0, 0, 1))
        axis = tangent.cross(up).normalized()
        up = axis.cross(tangent).normalized()
        width, depth = radii[i] if isinstance(radii[i], tuple) else (radii[i], radii[i])
        for segment in range(sides):
            angle = TAU * segment / sides
            vertices.append(point + axis * (math.cos(angle) * width) + up * (math.sin(angle) * depth))
    faces = []
    for ring in range(len(path) - 1):
        for k in range(sides):
            a, b = k, (k + 1) % sides
            faces.append((ring * sides + a, ring * sides + b, (ring + 1) * sides + b, (ring + 1) * sides + a))
    faces += [tuple(range(sides - 1, -1, -1)), tuple(range(len(vertices) - sides, len(vertices)))]
    return mesh(name, vertices, faces, color, joint, weights=weights)


def stroke(name, points, width, color, joint, weights=None):
    return tube(name, points, [width] * len(points), color, joint, sides=7, weights=weights)


def shell(name, rings, color, joint, sides=24):
    # Closed cross-sections defined by height, X and Y center, then width and depth.
    vertices = [(x + math.cos(TAU * k / sides) * rx,
                 y + math.sin(TAU * k / sides) * ry, z)
                for z, x, y, rx, ry in rings for k in range(sides)]
    faces = [(r * sides + k, r * sides + (k + 1) % sides,
              (r + 1) * sides + (k + 1) % sides, (r + 1) * sides + k)
             for r in range(len(rings) - 1) for k in range(sides)]
    faces += [tuple(range(sides)), tuple(range(len(vertices) - sides, len(vertices)))]
    return mesh(name, vertices, faces, color, joint)


def egg(name, position, scale, color, joint, segments=16, latitude=11):
    x, y, z = position
    w, d, h = scale
    rings = [(z + h * math.cos(math.pi * k / latitude), x, y,
              w * math.sin(math.pi * k / latitude), d * math.sin(math.pi * k / latitude))
             for k in range(1, latitude)]
    rings.insert(0, (z + h, x, y, .0003, .0003))
    rings.append((z - h, x, y, .0003, .0003))
    return shell(name, rings, color, joint, segments)


def plate(name, contour, color, joint, thickness=.018, bevel=.006, weights=None):
    # Preserve the actual shape of curved plates, ears, and saber profiles.
    front = [Vector(point) for point in contour]
    count = len(front)
    vertices = front + [point + Vector((0, thickness, 0)) for point in front]
    faces = [tuple(range(count)), tuple(reversed(range(count, count * 2)))]
    faces += [(k, (k + 1) % count, (k + 1) % count + count, k + count) for k in range(count)]
    obj = mesh(name, vertices, faces, color, joint, smooth=False, weights=weights)
    if bevel > 0.0:
        modifier = obj.modifiers.new("Rounded edges", "BEVEL")
        modifier.width = bevel
        modifier.segments = 2
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    return obj


def inlay(name, contour, joint, core="Lapis", border="Pharaoh gold", shrink=.83, depth=.023):
    plate(name + " trim", contour, border, joint, depth, .006)
    center = sum((Vector(point) for point in contour), Vector()) / len(contour)
    core_contour = [center.lerp(Vector(point), shrink) + Vector((0, -.009, 0)) for point in contour]
    plate(name, core_contour, core, joint, depth * .45, .005)


def crystal(name, point, width, height, color, joint):
    x, y, z = point
    verts = [(x, y, z + height), (x + width, y, z), (x, y, z - height), (x - width, y, z),
             (x, y - width * .8, z), (x, y + width * .5, z)]
    faces = [(tip, a, (a + 1) % 4) for tip in (4, 5) for a in range(4)]
    mesh(name, verts, faces, color, joint, smooth=False)


def branch(name, head, tail, parent=None):
    BONES[name] = (head, tail, parent)


def build_torso():
    branch("Root", (0, 0, .13), (0, 0, .46))
    branch("Pelvis", (0, .02, .92), (0, .02, 1.16), "Root")
    branch("Spine", (0, .02, 1.16), (0, .02, 1.54), "Pelvis")
    branch("Head", (0, -.006, 1.65), (0, -.006, 1.93), "Spine")
    shell("Pelvis suit", [
        (.89, 0, .02, .075, .090), (.95, 0, .026, .196, .117),
        (1.03, 0, .02, .218, .130), (1.11, 0, .014, .193, .116),
        (1.19, 0, .008, .145, .094),
    ], "Nightweave", "Pelvis")
    shell("Tailored bodysuit", [
        (1.09, 0, .014, .172, .111), (1.18, 0, .010, .146, .101),
        (1.27, 0, .008, .156, .108), (1.38, 0, -.013, .193, .135),
        (1.48, 0, -.002, .226, .146), (1.54, 0, .015, .234, .111),
        (1.62, 0, .009, .125, .076), (1.645, 0, .003, .062, .061),
    ], "Nightweave", "Spine")
    tube("Neck", [(0, 0, 1.57), (0, -.005, 1.71)], [.065, .064],
         "Lavender complexion", "Head", 18)
    shell("Armored gorget", [(1.574, 0, .007, .090, .076), (1.615, 0, .004, .083, .071),
                             (1.648, 0, .002, .071, .065)], "Lapis", "Spine", 26)
    shell("Gorget gold edge", [(1.638, 0, .004, .075, .070), (1.653, 0, .001, .071, .066)],
          "Pharaoh gold", "Spine", 26)
    for sign in (-1, 1):
        def p(x, y, z):
            return (x * sign, y, z)
        inlay("Breastplate fan", [p(0, -.154, 1.45), p(.086, -.148, 1.52), p(.206, -.112, 1.55),
                                 p(.229, -.129, 1.473), p(.152, -.152, 1.389),
                                 p(.084, -.130, 1.338), p(.028, -.132, 1.373)], "Spine", "Lapis ridge")
        for i in range(3):
            at = 1.536 - i * .022
            stroke("Pharaoh collar braid", [p(.017, -.109, at - .039), p(.102, -.107, at - .007),
                    p(.164, -.068, at + .048), p(.165, -.012, at + .080)], .008, "Gold edge", "Spine")
        for i in range(3):
            at = 1.32 - i * .047
            inlay("Waist lamella", [p(.008, -.119, at - .017), p(.127, -.088, at + .032),
                                    p(.163, -.050, at), p(.119, -.089, at - .051)],
                  "Spine", "Lapis", shrink=.77)
        inlay("High hip guard", [p(.053, -.125, 1.136), p(.197, -.086, 1.12), p(.257, -.051, 1.04),
                                 p(.205, -.097, .924), p(.138, -.133, .964)], "Pelvis",
              "Lapis ridge")
        inlay("Side skirt", [p(.18, -.045, 1.021), p(.25, .011, .980), p(.309, .028, .797),
                             p(.24, -.022, .710), p(.161, -.088, .922)], "Pelvis",
              "Hair", shrink=.92)
        stroke("Skirt trim", [p(.187, .073, 1.04), p(.26, .103, .92), p(.272, .132, .823)],
               .012, "Pharaoh gold", "Pelvis")
    inlay("Scarab belt", [(-.065, -.142, 1.133), (0, -.167, 1.173), (.065, -.141, 1.133),
                           (.051, -.149, 1.073), (0, -.168, 1.044), (-.050, -.149, 1.074)],
          "Pelvis", "Lapis ridge", shrink=.70)
    crystal("Scarab waist stone", (0, -.185, 1.111), .033, .049, "Scarab jewel", "Pelvis")
    inlay("Lapis tabard", [(-.057, -.125, 1.06), (.053, -.130, 1.06), (.089, -.140, .864),
                           (.048, -.141, .707), (0, -.157, .656), (-.067, -.156, .778)],
          "Pelvis", "Lapis", shrink=.91)
    for i in range(3):
        z = .82 + i * .061
        crystal("Tabard stitching", (0, -.177, z), .015, .016, "Gold edge", "Pelvis")
    crystal("Sonar collar gem", (0, -.161, 1.494), .029, .053, "Sonar cyan", "Spine")


def build_face():
    shell("Sculpted head", [
        (1.695, 0, -.020, .028, .034), (1.724, 0, -.018, .056, .057),
        (1.765, 0, -.009, .086, .081), (1.815, 0, -.001, .101, .098),
        (1.858, 0, .004, .108, .107), (1.901, 0, .010, .107, .106),
        (1.942, 0, .017, .091, .095), (1.974, 0, .021, .058, .064),
        (1.991, 0, .026, .010, .014),
    ], "Lavender complexion", "Head", 34)
    egg("Nose", (0, -.103, 1.807), (.020, .025, .039), "Lavender complexion", "Head", 14, 8)
    stroke("Smile", [(-.030, -.090, 1.765), (-.016, -.103, 1.759), (0, -.106, 1.756),
                      (.016, -.103, 1.759), (.030, -.088, 1.768)], .005,
           "Lip", "Head")
    for sign in (-1, 1):
        def p(x, y, z):
            return (x * sign, y, z)
        silhouette = [p(.011, -.104, 1.836), p(.036, -.111, 1.859), p(.066, -.089, 1.864),
                      p(.091, -.063, 1.858), p(.070, -.085, 1.838), p(.042, -.109, 1.826)]
        plate("Eclipse eyeliner", silhouette, "Eye shadow", "Head", .005, .003)
        eye = [p(.019, -.108, 1.838), p(.042, -.114, 1.853), p(.072, -.088, 1.856),
               p(.061, -.099, 1.843), p(.038, -.112, 1.831)]
        plate("Sonar eye", eye, "Sonar cyan", "Head", .004, .0015)
        egg("Pupil", p(.044, -.116, 1.842), (.007, .004, .011), "Eye shadow", "Head", 12, 7)
        egg("Catchlight", p(.042, -.120, 1.846), (.0036, .0024, .0036), "Pale enamel", "Head", 10, 6)
        stroke("Arched brow", [p(.025, -.107, 1.874), p(.057, -.094, 1.887),
                               p(.085, -.070, 1.882)], .006, "Hair", "Head")
        plate("Fang", [p(.018, -.106, 1.763), p(.027, -.100, 1.765), p(.023, -.101, 1.751)],
              "Pale enamel", "Head", .003, .001)
        inlay("Gilded swept ear", [p(.080, .019, 1.911), p(.096, -.003, 2.005),
               p(.175, .019, 2.080), p(.205, .049, 2.175), p(.190, .084, 2.265),
               p(.256, .084, 2.205), p(.275, .058, 2.111), p(.247, .035, 2.022),
               p(.185, .014, 1.950), p(.143, .011, 1.903)],
              "Head", "Wing frame", "Gold edge", .74, .044)
        stroke("Ear relief", [p(.116, -.008, 1.954), p(.179, .007, 2.040),
               p(.222, .027, 2.134), p(.220, .052, 2.209)], .008, "Pharaoh gold", "Head")
        crystal("Temple jewel", p(.103, -.038, 1.899), .014, .026, "Scarab jewel", "Head")
    egg("Hair crown", (0, .045, 1.925), (.115, .103, .084), "Hair", "Head", 24, 15)
    for i in range(6):
        x = -.093 + i * .036
        end = -.122 + i * .046
        tube("Tapered back curl", [(x * .58, .061, 1.975), (x, .114, 1.923),
             (x * 1.36, .134, 1.821), (end, .117, 1.716 - i * .019),
             (end + .026, .075, 1.646 - i * .019)],
             [(.033, .036), (.046, .033), (.038, .032), (.030, .021), .003],
             ["Hair", "Hair violet", "Hair"][i % 3], "Head", sides=12)
    for i in range(5):
        shift = i * .021
        tube("Side-swept violet fringe", [(-.066 + shift, -.048, 1.975), (-.024 + shift, -.103, 1.984),
             (.030 + shift, -.106 + shift * .36, 1.959), (.074 + shift * .84, -.092, 1.921),
             (.108 + shift * .45, -.068 - shift * .33, 1.848),
             (.132 + shift * .40, -.039, 1.762 - i * .012)],
             [.011, (.023, .022), (.025, .021), (.025, .017), (.018, .014), .002],
             ["Hair violet", "Hair", "Hair violet", "Hair magenta", "Hair"][i], "Head", sides=12)
    tube("Long violet face lock", [(-.078, -.060, 1.986), (-.100, -.065, 1.917), (-.123, -.021, 1.823),
         (-.115, -.018, 1.704), (-.095, -.063, 1.646)], [.021, .032, .029, .020, .002],
         "Hair violet", "Head", sides=12)
    stroke("Brow circlet", [(-.099, -.048, 1.933), (-.065, -.079, 1.922),
          (-.027, -.112, 1.912), (0, -.117, 1.897), (.037, -.106, 1.917), (.087, -.061, 1.946)],
          .007, "Gold edge", "Head")
    crystal("Forehead jewel", (0, -.125, 1.91), .016, .024, "Scarab jewel", "Head")


def build_limbs(sign, side):
    def p(x, y, z):
        return (x * sign, y, z)

    upper = "UpperArm." + side
    lower = "Forearm." + side
    hand = "Hand." + side
    shoulder = p(.210, .010, 1.543)
    elbow = p(.362, -.009, 1.349)
    wrist = p(.491, -.082, 1.184)
    branch(upper, shoulder, elbow, "Spine")
    branch(lower, elbow, wrist, upper)
    branch(hand, wrist, p(.547, -.101, 1.146), lower)
    tube("Upper arm", [shoulder, p(.275, .008, 1.497), p(.32, .0, 1.434), elbow],
         [.062, .071, .060, .043], "Nightweave", upper, 16)
    tube("Forearm armor", [elbow, p(.399, -.020, 1.301), p(.454, -.060, 1.231), wrist],
         [.050, .059, .052, .041], "Lapis", lower, 16)
    egg("Armored hand", p(.513, -.092, 1.166), (.048, .034, .053), "Nightweave", hand)
    for i in range(3):
        contour = [p(.203 + .018 * i, -.054, 1.565 - .022 * i),
                   p(.290 + .021 * i, -.041, 1.613 - .028 * i),
                   p(.347 + .018 * i, -.033, 1.546 - .041 * i),
                   p(.291 + .025 * i, -.065, 1.476 - .033 * i),
                   p(.238 + .019 * i, -.076, 1.495 - .023 * i)]
        inlay("Tiered shoulder lamella", contour, upper, "Lapis ridge", shrink=.83)
    inlay("Forearm hieroglyph guard", [p(.365, -.056, 1.362), p(.442, -.089, 1.292),
          p(.497, -.13, 1.195), p(.449, -.149, 1.187), p(.399, -.095, 1.260)],
          lower)
    crystal("Gauntlet sonar lens", p(.433, -.125, 1.27), .013, .024, "Sonar cyan", lower)
    for i in range(3):
        offset = i * .019
        stroke("Finger armor", [p(.505 + offset, -.119, 1.198),
             p(.520 + offset, -.124, 1.169), p(.512 + offset, -.118, 1.153)],
             .0065, "Lapis ridge", hand)
    build_khopesh(sign, hand)

    thigh, shin, foot = "Thigh." + side, "Shin." + side, "Foot." + side
    hip, knee, ankle = p(.121, .026, 1.008), p(.162, -.013, .550), p(.232, .051, .115)
    branch(thigh, hip, knee, "Pelvis")
    branch(shin, knee, ankle, thigh)
    branch(foot, ankle, p(.236, -.134, .053), shin)
    tube("Thigh suit", [hip, p(.131, .020, .904), p(.140, .023, .748), knee],
         [(.098, .089), (.107, .101), (.084, .077), (.059, .062)], "Nightweave", thigh, 20)
    tube("Tapered boot", [knee, p(.178, .019, .466), p(.202, .036, .300), ankle],
         [.065, .081, .060, .045], "Lapis", shin, 18)
    build_boot(sign, foot)
    inlay("Sabatons", [p(.197, -.152, .058), p(.230, -.176, .068), p(.284, -.113, .088),
                        p(.272, -.028, .113), p(.215, -.061, .113)], foot, "Lapis ridge")
    inlay("Thigh blade plate", [p(.088, -.066, .924), p(.175, -.08, .949), p(.237, -.04, .844),
          p(.209, -.060, .739), p(.147, -.077, .673), p(.101, -.081, .747)], thigh, "Lapis", shrink=.87)
    inlay("Knee gold frame", [p(.106, -.066, .587), p(.165, -.095, .633),
          p(.219, -.072, .585), p(.213, -.074, .499), p(.16, -.097, .471), p(.105, -.062, .529)],
          shin, "Lapis ridge")
    inlay("Greave blade", [p(.135, -.067, .487), p(.195, -.079, .525), p(.244, -.044, .438),
          p(.251, -.039, .164), p(.222, -.021, .098), p(.175, -.041, .280)], shin, "Lapis ridge", shrink=.89)
    stroke("Greave spine", [p(.192, -.091, .463), p(.198, -.083, .35), p(.222, -.025, .148)],
           .008, "Pharaoh gold", shin)


def build_boot(sign, joint):
    sections = [(-.187, .039, .062), (-.151, .064, .080), (-.089, .065, .101),
                (-.025, .060, .126), (.043, .060, .143), (.105, .046, .109)]
    ankle_profile = [(-.72, 0), (.72, 0), (1, .17), (.93, .64),
                     (.62, .93), (-.62, .93), (-.93, .64), (-1, .17)]
    vertices = [((.235 + x * width) * sign, y, .004 + top * height)
                for y, width, height in sections for x, top in ankle_profile]
    faces = [(r * 8 + i, r * 8 + (i + 1) % 8, (r + 1) * 8 + (i + 1) % 8, (r + 1) * 8 + i)
             for r in range(len(sections) - 1) for i in range(8)]
    faces += [tuple(range(8)), tuple(range(len(vertices) - 8, len(vertices)))]
    mesh("Tapered armored boot", vertices, faces, "Nightweave", joint)
    stroke("Boot sole trim", [((.235 + x) * sign, y, .026)
           for x, y in [(-.035, -.174), (.033, -.176), (.057, -.140), (.063, -.063), (.046, .087)]],
           .006, "Pharaoh gold", joint)


def build_khopesh(sign, joint):
    def p(x, y, z):
        return (x * sign, y, z)

    tube("Khopesh leather grip", [p(.446, -.089, 1.149), p(.510, -.105, 1.169),
          p(.605, -.110, 1.159)], [.026, .031, .030], "Nightweave", joint, 12)
    for i in range(4):
        x = .462 + i * .032
        tube("Khopesh gold grip bands", [p(x, -.104, 1.165), p(x + .012, -.104, 1.165)],
             [.031, .031], "Pharaoh gold", joint, 10)
    contour = [p(.573, -.109, 1.185), p(.668, -.114, 1.246), p(.807, -.095, 1.226),
               p(.931, -.086, 1.154), p(1.042, -.076, 1.075), p(1.155, -.069, 1.026),
               p(1.286, -.062, 1.045), p(1.374, -.055, 1.150), p(1.345, -.075, 1.011),
               p(1.247, -.084, .934), p(1.145, -.092, .908), p(1.044, -.10, .950),
               p(.941, -.119, 1.044), p(.811, -.129, 1.120), p(.676, -.130, 1.146)]
    inlay("Khopesh crescent", contour, joint, "Khopesh steel", "Pharaoh gold", .91, .033)
    stroke("Luminous cutting edge", [p(.703, -.139, 1.154), p(.817, -.142, 1.121),
            p(.949, -.133, 1.047), p(1.052, -.124, .959), p(1.149, -.109, .925),
            p(1.238, -.102, .947), p(1.329, -.090, 1.014), p(1.369, -.062, 1.139)],
           .009, "Sonar cyan", joint)
    crystal("Scarab hilt", p(.642, -.150, 1.197), .030, .040, "Scarab jewel", joint)
    stroke("Guard quillon", [p(.546, -.117, 1.229), p(.584, -.135, 1.253),
           p(.649, -.149, 1.197), p(.622, -.142, 1.110), p(.650, -.124, 1.090)],
           .015, "Gold edge", joint)


def curve(a, mid, b, steps=7):
    a, mid, b = Vector(a), Vector(mid), Vector(b)
    return [a.lerp(mid, k / steps).lerp(mid.lerp(b, k / steps), k / steps) for k in range(steps + 1)]


def build_wing(sign, side):
    def p(x, y, z):
        return (x * sign, y, z)

    bone, outer = "Wing." + side, "WingTip." + side
    root = p(.151, .122, 1.495)
    elbow = p(.526, .280, 1.809)
    wrist = p(.985, .302, 2.110)
    hook = p(1.56, .214, 2.275)
    cut = p(1.775, .159, 2.133)
    tip1 = p(1.590, .291, 1.416)
    tip2 = p(1.375, .417, .928)
    tip3 = p(.997, .467, .787)
    tip4 = p(.603, .374, .834)
    tip5 = p(.280, .197, .985)
    branch(bone, root, wrist, "Spine")
    branch(outer, wrist, cut, bone)

    def outer_weight(position):
        return max(.0, min(1.0, (abs(position.x) - .64) / .58))

    weights = (outer, outer_weight)
    bays = [
        (curve(elbow, p(.961, .335, 2.260), hook)[:-1] +
         curve(hook, p(1.747, .189, 2.32), cut), "Wing membrane dark"),
        (curve(cut, p(1.730, .236, 1.800), tip1), "Wing membrane light"),
        (curve(tip1, p(1.230, .452, 1.47), tip2), "Wing membrane"),
        (curve(tip2, p(1.036, .500, 1.193), tip3), "Wing membrane light"),
        (curve(tip3, p(.765, .443, 1.107), tip4), "Wing membrane"),
        (curve(tip4, p(.41, .360, 1.109), tip5), "Wing membrane dark"),
    ]
    hand = Vector(wrist)
    for index, (edge, tint) in enumerate(bays):
        if index == 0:
            hand = Vector(root)
        elif index == 1:
            hand = Vector(wrist)
        paths = [hand]
        for ratio in (.30, .60, 1.0):
            paths.extend(hand.lerp(Vector(point), ratio) + Vector((0, .11 * math.sin(math.pi * ratio), 0))
                         for point in edge)
        width = len(edge)
        front = [(0, k + 1, k + 2) for k in range(width - 1)]
        for row in range(2):
            start = 1 + row * width
            front += [(start + k, start + k + 1, start + k + 1 + width, start + k + width)
                      for k in range(width - 1)]
        panel_size = len(paths)
        paths += [point + Vector((0, .012, 0)) for point in paths]
        sides = [0] + list(range(1, panel_size, width)) + list(range(1 + 2 * width + 1, panel_size)) + [2 * width, width]
        walls = [(a, b, b + panel_size, a + panel_size) for a, b in zip(sides, sides[1:] + sides[:1])]
        back = [tuple(point + panel_size for point in reversed(face)) for face in front]
        mesh("Wing membrane bay", paths, front + back + walls, tint, bone, weights=weights)
        stroke("Tensioned wing hem", edge, .009, "Wing frame", bone, weights=weights)
    tube("Wing leading spar", [root, elbow, wrist, hook, cut],
         [(.073, .046), (.042, .035), (.039, .027), (.023, .020), .005],
         "Wing frame", bone, weights=weights)
    for index, tip in enumerate((tip1, tip2, tip3, tip4, tip5)):
        shoulder = Vector(wrist) if index < 4 else Vector(elbow)
        end = Vector(tip)
        rib = curve(shoulder, shoulder.lerp(end, .58) + Vector((.045 * sign, .078, .083)), end)
        tube("Wing finger", rib, [(.027 - i * .0032, .023 - i * .0027) for i in range(len(rib))],
             "Wing frame", bone, sides=9, weights=weights)
        stroke("Lapis wing ridge", [point - Vector((0, .018, 0)) for point in rib[:6]],
               .006, "Lapis ridge", bone, weights=weights)
        if index == 0:
            middle = rib[2]
            crystal("Wing joint inlay", middle - Vector((0, .030, 0)), .013, .021,
                    "Gold edge", outer if outer_weight(middle) > .5 else bone)
    tube("Wing claw", [hook, p(1.696, .202, 2.291), p(1.794, .162, 2.236), cut],
         [.025, .021, .014, .004], "Pharaoh gold", bone, weights=weights)
    tube("Wing-root armor", [root, p(.270, .174, 1.608), p(.468, .251, 1.777)],
         [.070, .040, .011], "Lapis ridge", bone)
    plate("Inner wing webbing", [root, elbow, p(.539, .292, 1.475), tip5, p(.233, .176, 1.105)],
          "Wing membrane dark", bone, .014, .004)
    tube("Wing-root gold band", [p(.252, .158, 1.587), p(.276, .169, 1.615)],
         [.048, .051], "Pharaoh gold", bone)


def build_rig():
    bpy.ops.object.select_all(action="DESELECT")
    for part in MESHES:
        part.select_set(True)
    bpy.context.view_layer.objects.active = MESHES[0]
    bpy.ops.object.join()
    character = bpy.context.object
    character.name = "Syphra_V2"
    bpy.ops.object.armature_add(enter_editmode=True)
    rig = bpy.context.object
    rig.name = "SyphraRig"
    edit_bones = rig.data.edit_bones
    edit_bones.remove(edit_bones[0])
    for name, (head, tail, parent) in BONES.items():
        bone = edit_bones.new(name)
        bone.head, bone.tail = head, tail
        if parent:
            bone.parent = edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    rig.show_in_front = True
    character.parent = rig
    skin = character.modifiers.new("Syphra skin", "ARMATURE")
    skin.object = rig
    return rig, character


def animate(rig, refine_pose=None, root_offset=None):
    # Euler rotations are authored in each bone's local axes.
    calm = {"Spine": (.012, 0, 0), "Head": (0, 0, .025),
            "Wing.L": (.025, 0, -.04), "Wing.R": (.025, 0, .04),
            "WingTip.L": (.0, .0, -.05), "WingTip.R": (.0, .0, .05)}
    glide = {"Spine": (.115, 0, 0), "Head": (-.09, 0, 0),
             "Wing.L": (-.10, -.15, -.15), "Wing.R": (-.10, .15, .15),
             "WingTip.L": (.06, -.08, -.13), "WingTip.R": (.06, .08, .13),
             "Thigh.L": (-.19, 0, 0), "Thigh.R": (.13, 0, 0),
             "Shin.L": (.37, 0, 0), "Shin.R": (.27, 0, 0),
             "UpperArm.L": (-.10, .19, 0), "UpperArm.R": (-.10, -.19, 0)}
    perch = {"Spine": (.11, 0, 0), "Head": (-.23, .03, 0),
             "Wing.L": (.36, -.20, .30), "Wing.R": (.36, .20, -.30),
             "WingTip.L": (.10, -.18, .37), "WingTip.R": (.10, .18, -.37),
             "Shin.L": (.28, 0, 0), "Shin.R": (.30, 0, 0)}
    windup = {"Spine": (0, -.17, -.23), "UpperArm.L": (.22, .13, -.34),
              "UpperArm.R": (-.30, -.13, -.25), "Forearm.R": (-.48, 0, 0),
              "Forearm.L": (.24, 0, 0), "Wing.L": (.14, 0, -.20)}
    strike = {"Spine": (.10, .18, .19), "UpperArm.L": (-.4, .14, .38),
              "UpperArm.R": (-.33, -.10, -.39), "Forearm.L": (-.54, 0, .25),
              "Forearm.R": (-.62, 0, -.26), "Wing.L": (-.10, 0, .13), "Wing.R": (.13, 0, -.19)}

    def stride(cycle):
        return {"Thigh.L": (.41 * cycle, 0, 0), "Thigh.R": (-.41 * cycle, 0, 0),
                "Shin.L": (.33 * max(0, -cycle), 0, 0), "Shin.R": (.33 * max(0, cycle), 0, 0),
                "UpperArm.L": (-.24 * cycle, 0, 0), "UpperArm.R": (.24 * cycle, 0, 0),
                "Spine": (.09, 0, .05 * cycle), "WingTip.L": (.09 * cycle, 0, .06),
                "WingTip.R": (-.09 * cycle, 0, -.06)}

    sequences = {
        "Idle": [(1, {}), (25, calm), (49, {})],
        "Stride": [(1, stride(1)), (7, stride(0)), (13, stride(-1)), (19, stride(0)), (25, stride(1))],
        "Glide": [(1, glide), (14, glide | {"WingTip.L": (.12, -.15, -.20),
                    "WingTip.R": (.12, .15, .20)}), (27, glide)],
        "Perch": [(1, perch), (17, perch | {"Head": (-.25, -.04, 0)}), (33, perch)],
        "CrossSlash": [(1, {}), (4, windup), (8, strike), (17, {})],
    }
    rig.animation_data_create()
    for name, keys in sequences.items():
        action = bpy.data.actions.new(name)
        rig.animation_data.action = action
        for frame, poses in keys:
            if refine_pose:
                poses = refine_pose(rig, name, frame, poses)
            for bone in rig.pose.bones:
                bone.rotation_mode = "XYZ"
                bone.rotation_euler = poses.get(bone.name, (0.0, 0.0, 0.0))
                bone.keyframe_insert("rotation_euler", frame=frame, group=bone.name)
            if root_offset:
                root = rig.pose.bones["Root"]
                root.location = root.bone.matrix_local.to_quaternion().inverted() @ root_offset(name)
                root.keyframe_insert("location", frame=frame, group=root.name)
        rig.animation_data.action = None
        track = rig.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, 1, action)
        track.mute = True
    for bone in rig.pose.bones:
        bone.rotation_euler = (0.0, 0.0, 0.0)
    if root_offset:
        rig.pose.bones["Root"].location = (0.0, 0.0, 0.0)


def render_views(directory, asset_name="Syphra_V2"):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 1100
    scene.render.resolution_y = 820
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.world.use_nodes = True
    scene.world.node_tree.nodes.get("Background").inputs[0].default_value = (.18, .13, .28, 1.0)
    scene.world.node_tree.nodes.get("Background").inputs[1].default_value = .23
    material("Studio slate", "201933", .68)
    mesh("Studio floor", [(-200, -200, 0), (200, -200, 0), (200, 200, 0), (-200, 200, 0)],
         [(0, 1, 2, 3)], "Studio slate")
    focus = Vector((0, 0.10, 1.13))

    def area(name, location, target, energy, color, size):
        source = bpy.data.lights.new(name, "AREA")
        source.energy, source.color, source.size = energy, color, size
        obj = bpy.data.objects.new(name, source)
        scene.collection.objects.link(obj)
        obj.location = location
        obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()

    area("Warm portrait key", (-3, -4, 5), focus, 460, (1.0, .87, .78), 3.15)
    area("Cyan fill", (3.0, -1.8, 2.9), focus, 340, (.63, .81, 1), 2.3)
    area("Magenta rim", (0, 3.7, 4.1), focus, 740, (.71, .39, 1), 2.5)
    area("Back fill", (-3, 2, 2.4), focus, 175, (.59, .76, 1), 1.9)
    optics = bpy.data.cameras.new("Orthographic review")
    optics.type = "ORTHO"
    camera = bpy.data.objects.new("Orthographic review", optics)
    scene.collection.objects.link(camera)
    scene.camera = camera
    directory.mkdir(parents=True, exist_ok=True)
    for name, location in [
        ("Front", (0, -6.0, 1.39)), ("Three_Quarter", (3.5, -6.0, 2.08)),
        ("Profile", (6.6, 0, 1.45)), ("Back", (0, 6.0, 1.38)),
        ("Detail", (1.3, -3.9, 1.94)),
    ]:
        optics.ortho_scale = 4.18 if name != "Profile" else 3.48
        aim = focus if name != "Detail" else Vector((0, .025, 1.77))
        if name == "Detail":
            optics.ortho_scale = 1.19
        camera.location = location
        camera.rotation_euler = (aim - camera.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = str(directory / (asset_name + "_" + name + ".png"))
        bpy.ops.render.render(write_still=True)


def main(refine_geometry=None, refine_pose=None, asset_name="Syphra_V2", root_offset=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("export", type=Path)
    parser.add_argument("renders", nargs="?", type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.render.fps = 24
    if scene.world is None:
        scene.world = bpy.data.worlds.new("World")
    make_palette()
    build_torso()
    build_face()
    for sign, side in ((1, "L"), (-1, "R")):
        build_limbs(sign, side)
        build_wing(sign, side)
    if refine_geometry:
        refine_geometry()
    rig, character = build_rig()
    character.name = asset_name
    animate(rig, refine_pose, root_offset)
    scene.frame_set(1)
    for path in (args.source, args.export):
        path.parent.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(args.source.resolve()), compress=True)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    character.select_set(True)
    for track in rig.animation_data.nla_tracks:
        track.mute = False
    bpy.ops.export_scene.gltf(filepath=str(args.export.resolve()), export_format="GLB",
                              use_selection=True, export_animation_mode="NLA_TRACKS",
                              export_force_sampling=True, export_draco_mesh_compression_enable=False)
    for track in rig.animation_data.nla_tracks:
        track.mute = True
    if args.renders:
        render_views(args.renders, asset_name)


if __name__ == "__main__":
    main()
