"""Build editable Damage trial rigs and separate world/first-person GLBs.

blender -b --python tools/build_damage_trial_models.py -- [--hero ID] [--review PATH]
"""

import argparse
import hashlib
import json
from math import pi
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_tank_trial_models as common

ROOT = common.ROOT
HEROES = json.loads((ROOT / "docs/art/proposals/DAMAGE_REACH_MODELS.json").read_text())["heroes"]
ARCHIVED = {
    "Lockjaw": ("Lockjaw_Trial.glb", "world", (.24, .98, .00, .54, .06, .55),
                ("strike", "rush", "pull", "guard")),
    "Syphra": ("Syphra_V4.glb", "world", (.21, .63, .00, .66, .33, .69),
               ("strike", "cast", "rush", "lob", "surge", "pull")),
    "Raven": ("CHR_Raven.glb", "preview", (.32, .97, .05, .82, .28, .65),
              ("fire", "rush", "cast", "surge")),
    "Voltex": ("CHR_Voltex.glb", "preview", (.39, .97, .07, .85, .23, .63),
               ("fire", "rush", "cast", "surge")),
    "Vellaris_Bloodshield": ("CHR_Vellaris_Bloodshield.glb", "preview", (.35, .98, .05, .77, .29, .68),
                            ("fire", "pull", "cast", "surge")),
    "BonewheelRider": ("CHR_BonewheelRider.glb", "preview", (.20, .95, .02, .85, .37, .74),
                     ("strike", "rush", "guard", "surge")),
}
common.BIPEDS.update((*HEROES, "Raven", "Voltex"))
common.GESTURES.update({
    "fire": ((0, -.045, .024), (.024, -.13, .064), (-.08, -.31), (.04, -.09), 16),
    "lob": ((.045, .028, .015), (-.038, .10, .18), (.13, .43), (.04, -.20), 24),
    "draw": ((.09, .11, .095), (-.038, -.14, .067), (.10, -.31), (.08, -.12), 25),
})


def rgb(code):
    def linear(value):
        part = int(value, 16) / 255.0
        return part / 12.92 if part < .04045 else ((part + .055) / 1.055) ** 2.4
    return tuple(linear(code[i:i+2]) for i in (0, 2, 4))


def palette(codes):
    values = []
    for i, (name, code) in enumerate(zip(("Cloth", "Plating", "Enamel", "Trim", "Energy"), codes)):
        color = (*rgb(code), 1.0)
        mat = bpy.data.materials.new(name)
        mat.diffuse_color = color
        mat.use_nodes = True
        surface = mat.node_tree.nodes["Principled BSDF"]
        surface.inputs["Base Color"].default_value = color
        surface.inputs["Metallic"].default_value = (.06, .48, .19, .64, .14)[i]
        surface.inputs["Roughness"].default_value = (.81, .47, .35, .40, .36)[i]
        if i == 4:
            surface.inputs["Emission Color"].default_value = color
            surface.inputs["Emission Strength"].default_value = .65
        values.append(mat)
    return values


class Sculpt:
    """Assemble overlapping closed plates, fabrics and equipment with per-part joints."""

    def __init__(self, materials):
        self.materials = materials
        self.parts = []

    def finish(self, name, color, joint):
        mesh = bpy.context.object
        mesh.name = name
        mesh.data.materials.append(self.materials[color])
        self.parts.append((mesh, joint))
        return mesh

    def plate(self, name, at, scale, color, joint, rotation=(0, 0, 0)):
        bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=rotation)
        mesh = self.finish(name, color, joint)
        mesh.scale = scale
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        bevel = mesh.modifiers.new("Plate bevel", "BEVEL")
        bevel.width = min(scale) * .17
        bevel.segments = 2
        bpy.ops.object.modifier_apply(modifier=bevel.name)
        return mesh

    def jewel(self, name, at, size, color, joint, rotation=(0, 0, 0)):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1, location=at, rotation=rotation)
        mesh = self.finish(name, color, joint)
        mesh.scale = size
        return mesh

    def bar(self, name, a, b, width, color, joint, tip=None, corners=8):
        start, end = Vector(a), Vector(b)
        axis = end - start
        rotation = axis.to_track_quat("Z", "Y").to_euler()
        bpy.ops.mesh.primitive_cone_add(vertices=corners, radius1=width, radius2=width if tip is None else tip,
                                       depth=axis.length, location=(start + end) * .5, rotation=rotation)
        return self.finish(name, color, joint)

    def stroke(self, name, points, width, color, joint):
        for a, b in zip(points[:-1], points[1:]):
            self.bar(name, a, b, width, color, joint)


def equipment(sculpt, hero, at, scale, joint, depth, facing=1):
    """Local equipment axes put the focus away from the reticle in the dedicated view."""
    def p(x, y, z):
        return Vector(at) + Vector((x * scale * facing, y * scale * depth, z * scale))

    def plate(name, coordinate, size, color):
        sculpt.plate(name, p(*coordinate), Vector(size) * scale, color, joint)

    def bar(name, a, b, radius, color, tip=None):
        sculpt.bar(name, p(*a), p(*b), radius * scale, color, joint,
                   None if tip is None else tip * scale)

    def jewel(name, coordinate, shape, color):
        sculpt.jewel(name, p(*coordinate), Vector(shape) * scale, color, joint)

    def stroke(name, points, radius, color):
        sculpt.stroke(name, [p(*point) for point in points], radius * scale, color, joint)

    if hero == "Rookbite":
        plate("Anchor receiver", (0, .20, .064), (.19, .51, .22), 1)
        plate("Brass breech", (.012, .22, .174), (.153, .27, .055), 3)
        plate("Anchor stock", (0, -.23, .052), (.17, .39, .19), 0)
        bar("Long anchor barrel", (0, .45, .095), (0, .88, .095), .074, 2, .046)
        bar("Barrel collar", (0, .76, .095), (0, .83, .095), .102, 3)
        bar("Cyan sight", (0, .27, .225), (0, .47, .225), .043, 4)
        plate("Brace foot", (0, .56, -.040), (.27, .14, .11), 2)
    elif hero == "Bombuckle":
        jewel("Copper bomb shell", (0, .22, .09), (.25, .245, .24), 0)
        for a, b in (((-.22, .22, -.09), (-.22, .22, .24)), ((.22, .22, -.09), (.22, .22, .24)),
                     ((-.17, .045, .22), (.17, .045, .22))):
            bar("Bomb cage", a, b, .033, 3)
        stroke("Fuse", ((0, .19, .25), (.048, .22, .35), (.14, .24, .36)), .026, 2)
        jewel("Fuse spark", (.14, .24, .36), (.056, .047, .058), 4)
    elif hero == "Hexmire":
        bar("Fen staff", (.02, .0, -.36), (-.015, .29, .42), .053, 1, .037)
        for side in (-1, 1):
            stroke("Forked metal vine", ((0,.29,.28), (side*.16,.27,.41), (side*.14,.33,.66),
                  (side*.05,.39,.71)), .035, 3)
        jewel("Fen pearl", (0,.31,.55), (.107,.096,.126), 4)
        bar("Reed knot", (-.10,.18,.067), (.11,.18,.115), .042, 2)
    elif hero == "Solsera":
        limbs = ((.06,.34,.54), (.09,.22,.42), (.04,.12,.24), (-.06,.08,0),
                 (.04,.12,-.24), (.09,.22,-.42), (.06,.34,-.54))
        stroke("Recurved bow limbs", limbs, .045, 3)
        bar("Bowstring", limbs[0], limbs[-1], .009, 4)
        bar("Riser", (-.06,.08,-.13), (-.06,.08,.13), .064, 2)
        bar("Light arrow", (-.064,-.21,.045), (-.064,.53,.045), .016, 4)
    elif hero == "Vandalisk":
        for side in (-1, 1):
            bar("Split prism emitter", (side*.102,.03,.02), (side*.18,.42,.16), .075, 1, .038)
            bar("Emitter trim", (side*.122,.16,.065), (side*.159,.37,.136), .045, 3)
        jewel("Suspended crystal", (0,.33,.13), (.10,.195,.13), 4)
    else:
        stroke("Hooked flame cutter", ((0,.02,.02), (.03,.25,.09), (.10,.46,.16),
               (.19,.49,.18), (.23,.40,.20)), .054, 2)
        stroke("Heated cutting edge", ((.021,.21,.121), (.094,.42,.196), (.18,.48,.21),
               (.23,.39,.20)), .018, 4)
        bar("Cutter guard", (-.11,.115,.06), (.11,.115,.06), .040, 3)


def hero_sculpt(sculpt, name, scale):
    width, depth, height = scale
    def p(x, y, z):
        return (x*width, y*depth, z*height)
    for side, x_sign in (("Left", -1), ("Right", 1)):
        leg = "Rear" + side
        x = x_sign * .19
        sculpt.bar("Trouser leg", p(x, .02, .23), p(x, .015, .96), .134*width, 0, leg, .153)
        sculpt.plate("Sabaton", p(x, -.065, .12), p(.26,.36,.24), 1, leg)
        sculpt.plate("Greave", p(x, -.098, .38), p(.224,.17,.44), 2, leg, (.08,0,0))
        sculpt.jewel("Knee inset", p(x,-.19,.61), p(.098,.075,.101), 3, leg)
        shoulder = p(.34*x_sign, 0, 1.49)
        wrist = p(.46*x_sign, -.22, 1.02)
        sculpt.bar("Arm sleeve", shoulder, wrist, .111, 0, side, .087)
        sculpt.jewel("Pauldron", shoulder, p(.23,.19,.19), 1, side, (0,.36*x_sign,0))
        sculpt.plate("Forearm plate", p(.45*x_sign, -.125, 1.215), p(.20,.20,.30), 2, side, (.45,-.18*x_sign,0))
        sculpt.jewel("Glove", wrist, p(.108,.118,.108), 1, side)
        if side == "Right" or name == "Emberlyn":
            equipment(sculpt, name, wrist, .87 if name == "Rookbite" else .71, side, -1, x_sign)

    sculpt.jewel("Coat body", p(0,.01,1.18), p(.32,.228,.44), 0, "Body")
    sculpt.plate("Girdle", p(0,-.013,.96), p(.62,.37,.11), 3, "Body")
    sculpt.jewel("Cuirass", p(0,-.15,1.33), p(.30,.13,.32), 1, "Body")
    sculpt.jewel("Center inlay", p(0,-.267,1.39), p(.091,.029,.118), 4, "Body")
    sculpt.bar("High collar", p(0,0,1.50), p(0,0,1.66), .164*width, 3, "Body")
    sculpt.jewel("Helmet", p(0,-.018,1.79), p(.189,.174,.217), 2, "Crown")
    sculpt.plate("Visor", p(0,-.177,1.78), p(.294,.06,.123), 0, "Crown")
    for x in (-.069,.069):
        sculpt.plate("Lens", p(x,-.211,1.795), p(.087,.045,.033), 4, "Crown")
    for side in (-1, 1):
        angle = side * (.29 if name in {"Emberlyn","Solsera"} else .15)
        sculpt.plate("Split coat panel", p(side*.21,.15,.80), p(.29,.10,.64), 2, "Back", (-.21,angle,0))

    if name == "Rookbite":
        for x in (-.126, 0, .126):
            sculpt.plate("Rook crest", p(x,.005,1.993), p(.095,.205,.16), 1, "Crown")
        sculpt.plate("Long split stock guard", p(-.33,.13,1.23), p(.44,.16,.75), 1, "Back", (.08,0,-.16))
    elif name == "Bombuckle":
        for sign in (-1,1):
            sculpt.bar("Pointed goblin ear", p(sign*.14,.015,1.75), p(sign*.344,.02,1.93),
                       .096, 1, "Crown", .006)
            sculpt.bar("Powder drum", p(sign*.195,.23,.98), p(sign*.195,.24,1.48), .124, 2, "Back")
            sculpt.bar("Drum band", p(sign*.195,.24,1.39), p(sign*.195,.24,1.47), .136, 3, "Back")
    elif name == "Hexmire":
        sculpt.bar("Hat brim", p(0,.015,1.882), p(0,.015,1.929), .338, 1, "Crown", .304)
        sculpt.bar("Bent cap", p(0,.003,1.902), p(.124,.065,2.24), .237, 0, "Crown", .019)
        for x in (-.20,.22):
            sculpt.jewel("Fen vial", p(x,-.16,.90), p(.075,.064,.141), 4, "Body")
    elif name == "Solsera":
        sculpt.stroke("Crescent helm", [p(-.18,.03,1.82),p(-.205,.0,1.97),p(-.12,.02,2.085),
                     p(.025,.026,2.14),p(.15,.051,2.08)], .043, 3, "Crown")
        sculpt.plate("Solar pennant", p(.05,.19,1.16), p(.18,.035,.91), 3, "Back", (-.22,.16,0))
    elif name == "Vandalisk":
        for i in range(3):
            x = -.29 - i*.105
            sculpt.bar("Crown of quartz", p(x,.05,1.46), p(x-.04,.08,1.95-i*.09),
                       .108-i*.018, 3 if i == 0 else 4, "Left", .003, 5)
    else:
        for sign in (-1,1):
            sculpt.bar("Flared collar", p(sign*.104,.035,1.45), p(sign*.30,.065,1.81),
                       .104, 2, "Body", .01)
        sculpt.stroke("Loose flame sash", [p(.12,.16,.98),p(.33,.23,.88),p(.37,.34,.69),
                     p(.44,.38,.65)], .075, 2, "Back")


def merge_parts(parts, name):
    bpy.ops.object.select_all(action="DESELECT")
    for mesh, joint in parts:
        group = mesh.vertex_groups.new(name=joint)
        group.add(range(len(mesh.data.vertices)), 1, "REPLACE")
        mesh.select_set(True)
    bpy.context.view_layer.objects.active = parts[0][0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    mesh = bpy.context.object
    mesh.name = name
    return mesh


def build_prototype(name, info):
    materials = palette(info["palette"])
    body = Sculpt(materials)
    scale = info["scale"]
    hero_sculpt(body, name, scale)
    width, depth, height = scale
    points = [("Body", (0, 0, .94*height), None), ("Crown", (0, 0, 1.63*height), "Body"),
              ("Back", (0, .12*depth, 1.34*height), "Body")]
    for sign, side in ((-1, "Left"), (1, "Right")):
        points.extend(((side, (sign*.34*width,0,1.49*height), "Body"),
                       ("Rear"+side, (sign*.19*width,0,.96*height), "Body")))
    world = common.rig("WorldRig", [(joint, origin, .2, parent) for joint, origin, parent in points])
    mesh = merge_parts(body.parts, name + " world mesh")
    common.bind(mesh, world)

    arms = Sculpt(materials)
    pivots = []
    for sign, side in ((-1,"Left"),(1,"Right")):
        anchor = Vector((sign*.329, .56, -.269))
        pivots.append((side, anchor, .16, None))
        arms.bar("Armored sleeve", anchor+Vector((sign*.10,-.23,-.21)),
                 anchor+Vector((0,.11,-.022)), .103, 1, side, .080)
        arms.jewel("Forearm guard", anchor+Vector((sign*.043,-.02,.021)),
                   (.106,.172,.089), 2, side)
        arms.jewel("Handle grip", anchor+Vector((0,.12,0)), (.083,.078,.068), 0, side)
        if (name == "Solsera" and side == "Left") or (name != "Solsera" and side == "Right") or name == "Emberlyn":
            equipment(arms, name, anchor+Vector((-.015*sign,.175,-.008)), .60, side, 1, sign)
    focus = merge_parts(arms.parts, name + " viewmodel mesh")
    first = common.rig("FirstPersonRig", pivots)
    common.bind(focus, first)
    return mesh, world, first, [focus]


def build(name, review):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    folder = common.ASSETS / "characters/heroes" / ("CHR_" + name)
    if name in HEROES:
        info = HEROES[name]
        source = ROOT / "docs/art/proposals/DAMAGE_REACH_MODELS.json"
        gestures = info["gestures"]
        model, world, first, arms = build_prototype(name, info)
    else:
        file, source_type, crop, gestures = ARCHIVED[name]
        source = (folder if source_type == "world" else common.ASSETS / "ui/roster/models") / file
        model = common.combine_source(source)
        bounds = common.volume(vertex.co for vertex in model.data.vertices)
        focus_bones = {"Left": "Hand.R", "Right": "Hand.L"} if name == "Syphra" else None
        first, arms = common.view_sections(model, *bounds, crop, name, focus_bones)
        world = None
        if name != "Syphra":
            model.vertex_groups.clear()
            common.fit_triangle_budget(model, 69000)
            world = common.world_skin(model, bounds, name)
    common.first_person_motion(first, gestures, name)
    folder.mkdir(parents=True, exist_ok=True)
    first_file = folder / "Damage_FirstPerson.glb"
    common.export(first, arms, first_file)
    world_file = source
    if world:
        common.world_motion(world, gestures, name)
        world_file = folder / "Damage_World.glb"
        common.export(world, [model], world_file)

    keep = {model, first, *arms}
    if world:
        keep.add(world)
    for obj in list(bpy.context.scene.objects):
        if obj not in keep:
            bpy.data.objects.remove(obj, do_unlink=True)
    bpy.context.scene.frame_set(1)
    bpy.ops.file.pack_all()
    editable = ROOT / "art/blender/characters" / ("CHR_" + name) / "Reach_Damage.blend"
    editable.parent.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(editable), compress=True)
    if review:
        def describe(file):
            return {"path": str(file.relative_to(ROOT)), "sha256": hashlib.sha256(file.read_bytes()).hexdigest()}
        record = {"source": describe(source), "world": describe(world_file), "first_person": describe(first_file),
                  "editable": describe(editable), "cast_clips": len(gestures), "prototype": name in HEROES}
        (review / (name + "-model.json")).write_text(json.dumps(record, indent=2) + "\n")
        bounds = common.volume(vertex.co for vertex in model.data.vertices)
        common.render_angles(name, model, bounds, review)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    identifiers = (*ARCHIVED, *HEROES)
    parser.add_argument("--hero", choices=identifiers)
    parser.add_argument("--review", type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    if args.review:
        args.review.mkdir(parents=True, exist_ok=True)
    for name in (args.hero,) if args.hero else identifiers:
        build(name, args.review)


if __name__ == "__main__":
    main()
