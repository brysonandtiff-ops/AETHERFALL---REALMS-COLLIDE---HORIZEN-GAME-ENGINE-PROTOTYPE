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

    def jewel(self, name, at, size, color, joint, rotation=(0, 0, 0), subdivisions=2):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=1, location=at, rotation=rotation)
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

    legs_are_visible = name != "Hexmire"
    arm_width = {"Rookbite": .126, "Bombuckle": .138, "Hexmire": .073,
                 "Solsera": .084, "Vandalisk": .103, "Emberlyn": .082}[name]
    for side, sign in (("Left", -1), ("Right", 1)):
        leg = "Rear" + side
        x = sign * (.23 if name == "Bombuckle" else .17)
        knee = .44 if name == "Bombuckle" else .55
        if legs_are_visible:
            sculpt.bar("Trousers", p(x, .03, .20), p(x*.82,.03,.97), .104*width, 0, leg, .129)
            sculpt.plate("Boot", p(x,-.069,.133), p(.23 if name == "Emberlyn" else .28,.31,.235), 1, leg)
            sculpt.plate("Tapered greave", p(x,-.090,knee-.15), p(.173,.10,.36), 2, leg, (.14,.13*sign,0))
            if name in {"Rookbite", "Vandalisk"}:
                sculpt.jewel("Knee guard", p(x,-.173,knee+.044), p(.108,.061,.128), 3, leg, subdivisions=1)
        else:
            sculpt.plate("Boot under robe", p(x,-.071,.084), p(.26,.27,.16), 1, leg)
            sculpt.plate("Split reed robe", p(x,.012,.48), p(.28,.43,.76), 0, leg, (-.13,.12*sign,0))
            sculpt.stroke("Reed embroidery", [p(x*.65,-.214,.24),p(x*1.1,-.226,.51),p(x*.82,-.218,.83)], .014, 3, leg)

        shoulder = p(.34*sign, 0, 1.49)
        wrist = p(.44*sign, -.20, 1.02)
        sculpt.bar("Arm sleeve", shoulder, wrist, arm_width, 0, side, arm_width*.78)
        if name in {"Rookbite", "Vandalisk"} or (name == "Solsera" and sign < 0):
            pauldron = (.24,.20,.19) if name == "Rookbite" else (.183,.157,.132)
            sculpt.jewel("Angular pauldron", shoulder, p(*pauldron), 1, side, (0,.36*sign,0), subdivisions=1)
            sculpt.jewel("Pauldron trim", p(.379*sign,-.064,1.56),p(.119,.081,.090),3,side, subdivisions=1)
        else:
            sculpt.bar("Sleeve cuff", p(.40*sign,-.10,1.26),p(.43*sign,-.16,1.15),
                       arm_width*1.14, 2, side, arm_width*.93)
        sculpt.plate("Forearm plate", p(.438*sign, -.124, 1.178), p(arm_width*1.70,.15,.255),
                     2 if name != "Rookbite" else 1, side, (.43,-.18*sign,0))
        sculpt.jewel("Glove", wrist, p(.084,.106,.084), 1, side)
        carries_focus = side == ("Left" if name == "Solsera" else "Right") or name == "Emberlyn"
        if carries_focus:
            focus_scale = {"Rookbite": 1.08, "Bombuckle": .79, "Hexmire": .93,
                           "Solsera": .93, "Vandalisk": .76, "Emberlyn": .81}[name]
            equipment(sculpt, name, wrist, focus_scale, side, -1, sign)

    if name == "Rookbite":
        sculpt.plate("Field armor", p(0,.04,1.21),p(.60,.44,.56),0,"Body",(.06,0,0))
        for i in range(3):
            sculpt.plate("Lamellar rig", p(0,-.213,1.16+i*.12),p(.61-i*.04,.08,.115),1,"Body",(.08,0,0))
            sculpt.plate("Attachment",p(-.223,-.279,1.16+i*.12),p(.056,.04,.065),3,"Body")
        sculpt.plate("Rook helmet",p(0,-.03,1.789),p(.36,.32,.40),1,"Crown",(-.09,0,0))
        sculpt.plate("Narrow viewing slit",p(0,-.209,1.81),p(.29,.035,.046),0,"Crown")
        sculpt.bar("Cyan range lens", p(.082,-.246,1.82),p(.158,-.24,1.82), .018,4,"Crown")
        for x in (-.126,0,.126):
            sculpt.plate("Rook crest",p(x,.005,2.016),p(.082,.196,.16),2,"Crown")
        sculpt.plate("Asymmetric travel cloak",p(-.27,.178,1.10),p(.38,.11,.91),1,"Back",(-.21,-.12,0))
    elif name == "Bombuckle":
        sculpt.jewel("Padded artillery coat",p(0,.012,1.22),p(.37,.29,.41),1,"Body")
        sculpt.plate("Forged apron",p(0,-.242,1.01),p(.39,.095,.35),2,"Body",(.06,0,0))
        sculpt.jewel("Goblin head",p(0,-.06,1.755),p(.237,.174,.199),1,"Crown")
        sculpt.jewel("Heavy round nose",p(0,-.233,1.75),p(.081,.099,.058),1,"Crown")
        sculpt.jewel("Lower jaw",p(0,-.135,1.62),p(.185,.131,.082),1,"Crown")
        for sign in (-1,1):
            sculpt.jewel("Amber eye",p(sign*.069,-.206,1.797),p(.047,.029,.032),4,"Crown")
            sculpt.bar("Brow",p(sign*.04,-.235,1.851),p(sign*.137,-.197,1.834),.024,2,"Crown")
            sculpt.bar("Pointed goblin ear",p(sign*.16,.001,1.75),p(sign*.382,.014,1.93),.093,1,"Crown",.006)
            sculpt.bar("Tusk",p(sign*.105,-.226,1.625),p(sign*.119,-.259,1.683),.022,3,"Crown",.002)
            sculpt.bar("Powder drum",p(sign*.21,.246,1.00),p(sign*.21,.26,1.52),.137,2,"Back")
            sculpt.bar("Drum band",p(sign*.21,.26,1.43),p(sign*.21,.26,1.49),.146,3,"Back")
            sculpt.stroke("Drum strap",[p(sign*.23,.14,1.49),p(sign*.23,-.19,1.47),p(sign*.12,-.263,1.05)],.030,0,"Body")
    elif name == "Hexmire":
        sculpt.bar("Layered reed cloak",p(0,-.004,.835),p(0,.03,1.52),.303,1,"Body",.183)
        sculpt.bar("Travel cloak hem",p(0,-.003,.788),p(0,.003,.838),.318,2,"Body",.293)
        sculpt.jewel("Shadowed hood",p(0,-.008,1.765),p(.187,.169,.229),0,"Crown")
        sculpt.plate("Mask below brim",p(0,-.145,1.743),p(.156,.122,.29),2,"Crown",(-.11,0,0))
        sculpt.plate("Fen glyph",p(0,-.212,1.777),p(.039,.018,.087),4,"Crown")
        sculpt.bar("Hat brim",p(0,.024,1.894),p(0,.029,1.944),.345,1,"Crown",.299)
        sculpt.bar("Bent cap",p(0,.025,1.92),p(.123,.070,2.18),.235,0,"Crown",.078)
        sculpt.bar("Fallen hat tip",p(.123,.070,2.18),p(.239,.115,2.18),.078,0,"Crown",.008)
        for x in (-.20,.22):
            sculpt.jewel("Vial tied at waist",p(x,-.174,.971),p(.063,.058,.137),4,"Body")
    elif name == "Solsera":
        sculpt.bar("Archer's coat",p(0,0,.845),p(0,.001,1.47),.248,0,"Body",.239)
        sculpt.plate("Solar breastplate",p(.035,-.167,1.35),p(.353,.109,.40),1,"Body",(.18,.20,0))
        sculpt.stroke("Saffron sash",[p(-.21,-.065,1.49),p(-.10,-.206,1.33),p(.191,-.22,1.035)],.037,2,"Body")
        sculpt.jewel("Veiled helm",p(0,-.03,1.789),p(.161,.156,.207),1,"Crown")
        sculpt.plate("Gold face veil",p(0,-.158,1.746),p(.238,.073,.152),3,"Crown",(.20,0,0))
        sculpt.bar("Eye line",p(-.096,-.203,1.827),p(.096,-.203,1.827),.012,4,"Crown")
        sculpt.stroke("Helm crescent",[p(-.171,.024,1.786),p(-.204,.021,1.982),p(-.12,.020,2.097),
                     p(.025,.026,2.14),p(.15,.051,2.08)],.039,3,"Crown")
        sculpt.plate("Long solar pennant",p(-.16,.15,1.17),p(.196,.044,.99),3,"Back",(-.25,.20,.12))
        for i in range(4):
            sculpt.bar("Light quiver shaft",p(.19+i*.034,.235,1.175),p(.268+i*.034,.258,1.64+i*.03),.018,2,"Back")
    elif name == "Vandalisk":
        sculpt.jewel("Quartz carapace",p(0,.003,1.19),p(.353,.213,.449),0,"Body",subdivisions=1)
        for sign in (-1,1):
            sculpt.jewel("Prism chest plate",p(sign*.125,-.182,1.386),p(.164,.092,.266),
                         1,"Body",(0,.54*sign,0),subdivisions=1)
        sculpt.jewel("Crystal mask",p(0,-.033,1.77),p(.170,.159,.276),2,"Crown",(0,.24,0),subdivisions=1)
        sculpt.jewel("Prism visor",p(0,-.192,1.805),p(.104,.056,.125),4,"Crown",subdivisions=1)
        for i in range(4):
            x = -.29-i*.093
            sculpt.bar("Shoulder quartz spire",p(x,.067,1.44),p(x-.045,.079,1.996-i*.089),
                       .109-i*.017,3 if i%2==0 else 4,"Left",.003,5)
        sculpt.plate("Crystal talus",p(.162,.196,1.115),p(.17,.105,.691),2,"Back",(-.22,.33,0))
    else:
        sculpt.bar("Dancer's wrap",p(0,.012,.872),p(0,0,1.449),.217,0,"Body",.233)
        sculpt.plate("Ember waist girdle",p(0,-.104,.982),p(.41,.309,.106),3,"Body",(.085,0,-.18))
        sculpt.jewel("Ember hood",p(0,-.028,1.776),p(.157,.146,.204),2,"Crown")
        sculpt.plate("Lower steel mask",p(0,-.15,1.703),p(.186,.071,.119),3,"Crown",(.14,0,0))
        sculpt.stroke("Glowing brow",[p(-.112,-.133,1.832),p(0,-.178,1.876),p(.112,-.14,1.833)],.015,4,"Crown")
        for sign in (-1,1):
            sculpt.bar("Flared dancer collar",p(sign*.095,.05,1.40),p(sign*.29,.061,1.79),.081,2,"Body",.009)
            sculpt.stroke("Split coat ribbon",[p(sign*.15,.104,1.006),p(sign*.217,.168,.761),
                          p(sign*.326,.232,.526),p(sign*.478,.294,.458)],.054,2,"Back")
        sculpt.stroke("Swept hood tail",[p(.067,.047,1.932),p(.147,.17,1.917),p(.24,.244,1.799),
                      p(.324,.31,1.704)],.066,2,"Crown")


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
