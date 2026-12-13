"""Create a trial-only derivative of the Meshy Raven printable."""
from pathlib import Path
import hashlib
import sys

import bmesh
import bpy
from mathutils import Vector

source, destination = map(Path, sys.argv[sys.argv.index("--") + 1:])
assert hashlib.sha256(source.read_bytes()).hexdigest() == "625c9df10b17013770064e41afff238199cf0abf67c666f5812a158aac7b3a27"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source))
mesh, = (obj for obj in bpy.context.scene.objects if obj.type == "MESH")
world_to_mesh = mesh.matrix_world.inverted()
plane = world_to_mesh @ Vector((0, 0, -0.66))
normal = mesh.matrix_world.to_3x3().transposed() @ Vector((0, 0, 1))
bm = bmesh.new()
bm.from_mesh(mesh.data)
bmesh.ops.bisect_plane(
    bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces),
    dist=0.00004, plane_co=plane, plane_no=normal, clear_inner=True
)
# Trim disconnected chips left by the printable's platform at the cut.
visited = set()
chips = []
for vertex in bm.verts:
    if vertex in visited:
        continue
    island = [vertex]
    visited.add(vertex)
    for member in island:
        for edge in member.link_edges:
            other = edge.other_vert(member)
            if other not in visited:
                island.append(other)
                visited.add(other)
    if max((mesh.matrix_world @ member.co).z for member in island) < -0.61:
        chips.extend(island)
bmesh.ops.delete(bm, geom=chips, context="VERTS")
bm.to_mesh(mesh.data)
bm.free()
mesh.data.update()
bpy.ops.export_scene.gltf(filepath=str(destination), export_format="GLB", export_animations=False)
