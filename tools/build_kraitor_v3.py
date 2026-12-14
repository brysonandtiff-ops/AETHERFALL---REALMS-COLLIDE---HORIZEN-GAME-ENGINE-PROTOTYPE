"""Rig a winged K.R.A.I.T.O.R. proposal from the existing Meshy armor.

blender -b --python tools/build_kraitor_v3.py -- ARMOR.glb EDITABLE.blend TRIAL.glb [RENDERS]
"""

import argparse
from array import array
import hashlib
import math
from pathlib import Path
import sys

import bpy
from mathutils import Euler, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_syphra_v2 as geometry

ARMOR_HASH = "397494263f1b466ece7b32ba709ab1aeadbf7229b805ab5a5e7cc6cee7d72916"


def smooth(low, high, value):
    t = min(1.0, max(0.0, (value - low) / (high - low)))
    return t * t * (3.0 - 2.0 * t)


def add_materials():
    for properties in (
        ("Wing graphite", "272d4b", .32, .72), ("Wing steel", "8499bd", .28, .67),
        ("Crimson lacquer", "9b1b34", .32, .56), ("Cyan blade", "129ada", .33, .21, .93),
        ("Cyan veins", "80ebff", .29, .12, 2.0), ("Crimson blade", "db183e", .34, .27, .59),
        ("Crimson veins", "ff91a1", .3, .18, 1.45), ("Cape crimson", "77172d", .77),
    ):
        geometry.material(*properties)


def light_armor(material):
    material.name = "Meshy armor with cyan reactor emission"
    nodes = material.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    albedo = shader.inputs["Base Color"].links[0].from_node.image
    pixels = array("f", [0]) * len(albedo.pixels)
    albedo.pixels.foreach_get(pixels)
    for i in range(0, len(pixels), 4):
        red, green, blue = pixels[i:i + 3]
        glow = smooth(.055, .56, min(green, blue) - 1.24 * red)
        pixels[i:i + 4] = array("f", (.055 * glow, .69 * glow, glow, 1.0))
    emission = bpy.data.images.new("Kraitor cyan reactor mask", *albedo.size, alpha=False)
    emission.pixels.foreach_set(pixels)
    emission.pack()
    node = nodes.new("ShaderNodeTexImage")
    node.image = emission
    material.node_tree.links.new(node.outputs["Color"], shader.inputs["Emission Color"])
    shader.inputs["Emission Strength"].default_value = 1.1


def armor_rig(body):
    branch = geometry.branch
    branch("Root", (0, 0, .04), (0, 0, .26))
    branch("Hips", (0, .02, .87), (0, .02, 1.09), "Root")
    branch("Chest", (0, .02, 1.09), (0, .025, 1.50), "Hips")
    branch("Helmet", (0, .015, 1.58), (0, -.02, 1.88), "Chest")
    for s, side in ((1, "L"), (-1, "R")):
        branch(f"UpperArm.{side}", (.315*s, .005, 1.475), (.425*s, .05, 1.155), "Chest")
        branch(f"Forearm.{side}", (.425*s, .05, 1.155), (.493*s, .025, .862), f"UpperArm.{side}")
        branch(f"Thigh.{side}", (.185*s, .02, .93), (.234*s, -.012, .51), "Hips")
        branch(f"Shin.{side}", (.234*s, -.012, .51), (.289*s, .08, .11), f"Thigh.{side}")
        branch(f"Boot.{side}", (.289*s, .08, .11), (.300*s, -.15, .035), f"Shin.{side}")
    groups = {name: body.vertex_groups.new(name=name) for name in geometry.BONES if name != "Root"}
    for vertex in body.data.vertices:
        x, _, z = vertex.co
        side = "L" if x >= 0 else "R"
        x = abs(x)
        arm = smooth(.27, .405, x) * smooth(.68, .79, z) * (1 - smooth(1.54, 1.75, z))
        forearm = 1 - smooth(1.07, 1.225, z)
        leg = (1 - arm) * (1 - smooth(.80, 1.02, z)) * smooth(.055, .155, x)
        shin = 1 - smooth(.46, .60, z)
        boot = 1 - smooth(.095, .18, z)
        body_weight = 1 - arm - leg
        head = smooth(1.54, 1.68, z) * (1 - smooth(.12, .233, x))
        chest = smooth(.96, 1.21, z)
        weights = {
            f"UpperArm.{side}": arm * (1 - forearm), f"Forearm.{side}": arm * forearm,
            f"Thigh.{side}": leg * (1 - shin), f"Shin.{side}": leg * shin * (1 - boot),
            f"Boot.{side}": leg * shin * boot, "Helmet": body_weight * head,
            "Chest": body_weight * (1 - head) * chest, "Hips": body_weight * (1 - head) * (1 - chest),
        }
        largest = sorted(weights, key=weights.get, reverse=True)[:4]
        total = sum(weights[name] for name in largest)
        for name in largest:
            if weights[name] > 0.0:
                groups[name].add([vertex.index], weights[name] / total, "REPLACE")
    geometry.MESHES.append(body)


def rotor(name, center, radius, bone):
    def axis(*offsets):
        return [(center.x, center.y + y, center.z) for y in offsets]

    geometry.tube(name + " graphite housing", axis(-.051, -.041, .045, .059),
                  [radius*.81, radius, radius, radius*.77], "Wing graphite", bone, 18)
    for sign in (-1, 1):
        geometry.tube(name + " steel rim", axis(sign*.052, sign*.066),
                      [radius*.76, radius*.68], "Wing steel", bone, 18)
        geometry.tube(name + " reactor", axis(sign*.065, sign*.074, sign*.079),
                      [radius*.58, radius*.46, radius*.25], "Cyan blade", bone, 22)
        geometry.tube(name + " reactor lens", axis(sign*.079, sign*.080),
                      [radius*.26, radius*.24], "Cyan veins", bone, 18)


def blade(root, tip, width, bone, red):
    rib = tip - root
    normal = Vector((-rib.z, 0, rib.x)).normalized()
    rim = [root - normal * width*.49, root + normal * width*.35,
           root.lerp(tip, .29) + normal * width*.72, tip,
           root.lerp(tip, .43) - normal * width*.46]
    geometry.plate("Segmented wing blade spar", rim, "Wing graphite", bone, .041, .003)
    core_material, veins = ("Crimson blade", "Crimson veins") if red else ("Cyan blade", "Cyan veins")
    for y, depth in ((-.013, .009), (.052, -.009)):
        off = Vector((0, y, 0))
        outline = [root.lerp(tip, .10) - normal*width*.35, root.lerp(tip, .29) + normal*width*.51,
                   root.lerp(tip, .985), root.lerp(tip, .49) - normal*width*.30]
        geometry.plate("Conductive wing blade", [point + off for point in outline], core_material, bone, depth, 0)
        for k in (0, 1):
            start = root.lerp(tip, .20 + .21*k) + normal*width*(.30 - k*.49)
            middle = root.lerp(tip, .38 + .17*k) + normal*width*(.22 - k*.05)
            end = root.lerp(tip, .75 + .09*k) - normal*width*.14
            geometry.tube("Blade energy channel", [point + off for point in (start, middle, end)],
                          [.0025, .0035, .0009], veins, bone, 6)
    geometry.stroke("Silver blade stile", [rim[1] + Vector((0, -.015, 0)),
                     rim[2] + Vector((0, -.015, 0)), rim[3]], .006, "Wing steel", bone)


def wings():
    for sign, side in ((1, "L"), (-1, "R")):
        def p(x, y, z):
            return Vector((sign*x, y, z))

        hinge, fan = f"WingHinge.{side}", f"WingFan.{side}"
        mount, hub, upper = p(.247, .245, 1.419), p(.585, .277, 1.593), p(.498, .281, 1.734)
        geometry.branch(hinge, mount, hub, "Chest")
        geometry.branch(fan, hub, p(.918, .37, 1.64), hinge)
        geometry.inlay("Scapular wing mount", [p(.229,.211,1.59), p(.431,.207,1.713), p(.539,.249,1.673),
                       p(.588,.292,1.505), p(.440,.247,1.392), p(.303,.232,1.427)],
                       hinge, "Wing graphite", "Wing steel", .79, .101)
        geometry.plate("Recessed rear wing panel", [p(.310,.335,1.577), p(.423,.329,1.674),
                       p(.528,.365,1.642), p(.556,.399,1.512), p(.445,.356,1.425), p(.336,.339,1.473)],
                       "Wing graphite", hinge, -.012, .004)
        geometry.stroke("Rear mount crimson trim", [p(.351,.344,1.570), p(.432,.343,1.62),
                        p(.483,.379,1.577), p(.522,.399,1.518)], .008, "Crimson lacquer", hinge)
        geometry.tube("Wing actuator", [mount, p(.371,.282,1.548), hub],
                      [(.074,.050), (.061,.050), (.092,.066)], "Wing graphite", hinge, 12)
        rotor("Wing pivot", hub, .092, hinge)
        rotor("Wing auxiliary turbine", upper, .062, hinge)
        geometry.plate("Crimson upper wing fin", [p(.450,.269,1.735), p(.393,.292,1.887),
                       p(.542,.301,1.826), p(.595,.304,1.727)], "Crimson lacquer", fan, .045, .003)
        for i, (end_x, end_z, width) in enumerate(((1.38,1.848,.085), (1.38,1.655,.087), (1.36,1.461,.098),
                                                   (1.30,1.279,.096), (1.22,1.092,.088), (1.086,.944,.075))):
            root = hub + p(.007 + .016*i, .022 + .010*i, .063 - .033*i)
            end = p(end_x, .397 + .020*i, end_z)
            blade(root, end, width, fan, i % 2 == 1)
        geometry.stroke("Wing upper spar", [p(.443,.205,1.719), p(.678,.254,1.729), p(.831,.278,1.787),
                        p(1.028,.307,1.827)], .019, "Wing steel", hinge)
        geometry.tube("Forearm thruster housing", [p(.484,.025,1.115), p(.535,.11,1.019), p(.564,.145,.981)],
                      [.026,.034,.026], "Wing graphite", f"Forearm.{side}", 14)
        geometry.tube("Forearm cyan exhaust", [p(.548,.139,.990), p(.593,.191,.948), p(.658,.263,.882)],
                      [.025,.015,.0013], "Cyan blade", f"Forearm.{side}", 12)
        geometry.stroke("Thruster core", [p(.564,.129,.981), p(.600,.181,.947), p(.633,.222,.914)],
                        .007, "Cyan veins", f"Forearm.{side}")


def dye_cape():
    size = 384
    pixels = array("f")
    for row in range(size):
        v = row / (size - 1)
        for column in range(size):
            u = column / (size - 1)
            threads = math.sin(u*763 + .9*math.sin(v*42)) * math.sin(v*602)
            dye = .64 + .24*v + .13*math.sin(u*18 + v*11)*math.sin(u*40 - v*26)
            worn = .028 * threads + .035 * (1 - v)**3
            pixels.extend((.20*dye + worn, .019*dye + .10*worn, .042*dye + .19*worn, 1.0))
    texture = bpy.data.images.new("Kraitor worn crimson cloth", size, size, alpha=False)
    texture.pixels.foreach_set(pixels)
    texture.pack()
    material = geometry.PALETTE["Cape crimson"]
    nodes = material.node_tree.nodes
    image = nodes.new("ShaderNodeTexImage")
    image.image = texture
    material.node_tree.links.new(image.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])


def cape():
    dye_cape()
    for sign, side in ((1, "L"), (-1, "R")):
        bone = f"Cape.{side}"
        geometry.branch(bone, (.183*sign,.278,1.43), (.420*sign,.50,.54), "Chest")
        columns, rows = 15, 20
        vertices = []
        for row in range(rows):
            v = row/(rows - 1)
            for col in range(columns):
                u = col/(columns - 1)
                rag = .10*abs(math.sin(u*37 + sign)) + .055*math.sin(u*96 + sign)
                spread = (.296 + .390*v) * u + .025 + .017*v
                vertices.append((spread*sign,
                                 .277 + .332*v + .07*math.sin(u*14 + v*2) * math.sin(math.pi*(v*.77)),
                                 1.49 - .104*u - v*(1.14 - .14*u) + v**6 * rag))
        tears = {(17,1), (18,1), (18,2), (15,8), (15,9), (16,9), (18,10), (16,13), (17,13), (18,13)}
        faces = []
        for row in range(rows - 1):
            for col in range(columns - 1):
                if (row, col) not in tears:
                    a = row*columns + col
                    faces.append((a, a+1, a+1+columns, a+columns))
        cloth = geometry.mesh("Split torn crimson cape", vertices, faces, "Cape crimson", "Chest",
                              weights=(bone, lambda p: 1 - smooth(.59, 1.46, p.z)))
        panel = cloth.modifiers.new("Cape thickness", "SOLIDIFY")
        panel.thickness = .008
        bpy.context.view_layer.objects.active = cloth
        bpy.ops.object.modifier_apply(modifier=panel.name)


def animate(rig, refine_pose=None):
    def pose(stride=0, attack=0, shield=0, lean=0, flare=0):
        frames = {"Chest": (lean, 0, -.12*attack), "Helmet": (-.35*lean, 0, .08*attack)}
        for side, sign in (("L", 1), ("R", -1)):
            punch = attack if sign < 0 else attack*.20
            frames[f"UpperArm.{side}"] = (.26*stride*sign - .95*punch - .63*shield, 0, sign*(-.17*attack + .12*shield))
            frames[f"Forearm.{side}"] = (-.37*punch - .48*shield, .09*shield*sign, 0)
            frames[f"Thigh.{side}"] = (.31*stride*sign - lean*.14, 0, 0)
            frames[f"Shin.{side}"] = (.19*max(0, -sign*stride), 0, 0)
            frames[f"WingHinge.{side}"] = (.20*flare, .05*flare*sign, (.24 - .30*flare)*sign)
            frames[f"WingFan.{side}"] = (.22*flare, .06*flare*sign, (.20 - .27*flare)*sign)
            frames[f"Cape.{side}"] = (.09*stride*sign + .24*flare, .035*flare*sign, 0)
        return frames

    rest = pose()
    actions = {
        "Idle": [(1, rest), (23, pose(lean=.022, flare=.13)), (45, rest)],
        "March": [(1, pose(stride=1)), (7, pose(lean=.04, flare=.15)), (13, pose(stride=-1)),
                  (19, pose(lean=.04, flare=.15)), (25, pose(stride=1))],
        "RiftKnuckles": [(1, rest), (4, pose(attack=-.34)), (8, pose(attack=1, lean=.14, flare=.37)), (15, rest)],
        "VaultDrive": [(1, rest), (6, pose(stride=.52, lean=.29, flare=1)), (10, pose(lean=.20, flare=.64)), (15, rest)],
        "GuardianIntercept": [(1, rest), (6, pose(shield=.7, lean=.22, flare=.85)), (14, pose(shield=1, flare=.53)), (24, rest)],
        "Breakthrough": [(1, rest), (6, pose(shield=.6, stride=.55, lean=.32, flare=.9)),
                         (12, pose(attack=.8, lean=.24, flare=1)), (24, rest)],
        "Rescue": [(1, rest), (8, pose(shield=1, flare=1)), (18, pose(shield=.78, flare=.75)), (29, rest)],
    }
    rig.animation_data_create()
    for name, keys in actions.items():
        action = bpy.data.actions.new(name)
        rig.animation_data.action = action
        for frame, transforms in keys:
            if refine_pose:
                transforms = refine_pose(name, frame, transforms.copy())
            for bone in rig.pose.bones:
                rest_orientation = bone.bone.matrix_local.to_quaternion()
                action_orientation = Euler(transforms.get(bone.name, (0, 0, 0))).to_quaternion()
                bone.rotation_mode = "XYZ"
                bone.rotation_euler = (rest_orientation.inverted() @ action_orientation @ rest_orientation).to_euler()
                bone.keyframe_insert("rotation_euler", frame=frame, group=bone.name)
        rig.animation_data.action = None
        track = rig.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, 1, action)
        track.mute = True
    for bone in rig.pose.bones:
        bone.rotation_euler = (0, 0, 0)


def main(asset_name="Kraitor_V3", refine_armor=None, refine_pose=None, refine_mesh=None):
    parser = argparse.ArgumentParser(description=__doc__)
    for target in ("armor", "editable", "export"):
        parser.add_argument(target, type=Path)
    parser.add_argument("renders", nargs="?", type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    if hashlib.sha256(args.armor.read_bytes()).hexdigest() != ARMOR_HASH:
        parser.error("Use the exact earlier K.R.A.I.T.O.R. armor in the roster asset archive.")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.render.fps = 24
    scene.world = bpy.data.worlds.new("World")
    bpy.ops.import_scene.gltf(filepath=str(args.armor.resolve()), merge_vertices=True)
    body = next(obj for obj in scene.objects if obj.type == "MESH")
    transform = body.matrix_world.copy()
    floor = min((transform @ vertex.co).z for vertex in body.data.vertices)
    for vertex in body.data.vertices:
        vertex.co = transform @ vertex.co + Vector((0, 0, -floor))
    body.matrix_world.identity()
    light_armor(body.data.materials[0])
    if refine_armor:
        refine_armor(body)
    add_materials()
    armor_rig(body)
    wings()
    cape()
    rig, model = geometry.build_rig()
    rig.name, model.name = "KraitorRig", asset_name
    if refine_mesh:
        refine_mesh(model.data)
    animate(rig, refine_pose)
    scene.frame_set(1)
    bpy.ops.file.pack_all()
    bpy.context.preferences.filepaths.save_version = 0
    for target in (args.editable, args.export):
        target.parent.mkdir(parents=True, exist_ok=True)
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
