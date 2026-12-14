"""Export the editable hound from the archived Razor collectible in Blender.

blender -b --disable-autoexec razor.blend --python-exit-code 1 \
    --python tools/export_lockjaw_trial.py -- /path/to/Lockjaw_Trial.glb
"""

import hashlib
from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Vector


SOURCE_SHA = "c7901f2b8aa249881503bf9665506b3150c06441f593fc901366854f877ad3e8"
SECTIONS = (
    "02  Hound anatomy and tail",
    "03  Dorsal bone rails",
    "04  Legs, paws and claws",
    "05  Skull, teeth and yoke",
)
LEG_PIVOTS = {
    "FrontL": Vector((-12.0, -19.7, 49.0)),
    "FrontR": Vector((12.0, -18.7, 49.0)),
    "RearL": Vector((-9.5, 22.0, 43.8)),
    "RearR": Vector((9.4, 20.7, 42.5)),
}
SCALE = 0.024


def classify(obj):
    center = obj.matrix_world @ (sum((Vector(point) for point in obj.bound_box), Vector()) / 8)
    end = "Front" if center.y < 0 else "Rear"
    side = "L" if center.x < 0 else "R"
    return end + side


def export(destination):
    source_path = Path(bpy.data.filepath)
    if hashlib.sha256(source_path.read_bytes()).hexdigest() != SOURCE_SHA:
        raise ValueError("Expected the byte-exact Razor hound collectible source")
    sections = [bpy.data.collections[name] for name in SECTIONS]
    parts = [obj for collection in sections for obj in collection.objects if obj.type == "MESH"]
    if len(parts) != 278:
        raise ValueError(f"Expected 278 editable hound pieces, found {len(parts)}")
    ground = min((obj.matrix_world @ Vector(point)).z for obj in parts for point in obj.bound_box)
    offset = Vector((0, 0, -ground))
    to_meters = Matrix.Scale(SCALE, 4) @ Matrix.Translation(offset)
    bpy.ops.object.select_all(action="DESELECT")
    groups = {name: [] for name in ["HoundBody", *LEG_PIVOTS]}
    legs = set(sections[2].objects)
    for source in parts:
        group = classify(source) if source in legs else "HoundBody"
        mesh = source.data.copy()
        mesh.transform(to_meters @ source.matrix_world)
        trial_part = bpy.data.objects.new("TrialPart", mesh)
        bpy.context.scene.collection.objects.link(trial_part)
        groups[group].append(trial_part)
    joined = []
    for group, objects in groups.items():
        if not objects:
            raise ValueError(f"Missing geometry for {group}")
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        bpy.ops.object.join()
        body = bpy.context.view_layer.objects.active
        body.name = group
        pivot = to_meters @ LEG_PIVOTS[group] if group in LEG_PIVOTS else Vector()
        body.data.transform(Matrix.Translation(-pivot))
        body.location = pivot
        joined.append(body)
        body.select_set(False)
    for body in joined:
        body.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(destination), export_format="GLB", use_selection=True,
                             export_animations=False, export_yup=True)
    print(f"LOCKJAW_TRIAL_EXPORT: {len(parts)} source pieces grouped as {len(joined)} runtime meshes")


export(Path(sys.argv[sys.argv.index("--") + 1]).resolve())
