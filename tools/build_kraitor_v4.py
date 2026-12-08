"""Repair the inherited armor and refine K.R.A.I.T.O.R.'s V4 action poses.

blender -b --python tools/build_kraitor_v4.py -- ARMOR.glb EDITABLE.blend TRIAL.glb [RENDERS]
"""

from collections import defaultdict
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Vector
from mathutils.geometry import area_tri

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_kraitor_v3 as previous


def separate_fans(edit):
    """Give each disconnected surface around a shared position its own vertex."""
    coordinates = []
    vertex_index = {}
    for vertex in edit.verts:
        remaining = set(vertex.link_faces)
        while remaining:
            start = min(remaining, key=lambda face: face.index)
            remaining.remove(start)
            fan = [start]
            index = len(coordinates)
            coordinates.append(vertex.co.copy())
            for face in fan:
                vertex_index[vertex, face] = index
                corner = next(loop for loop in face.loops if loop.vert == vertex)
                for edge in (corner.edge, corner.link_loop_prev.edge):
                    for neighbor in edge.link_faces:
                        if neighbor in remaining:
                            remaining.remove(neighbor)
                            fan.append(neighbor)
    return coordinates, vertex_index


def boundary_rings(edit, vertex_index):
    """Walk the loops after the face fans have disjoint vertex indices."""
    boundary = {}
    neighbors = defaultdict(list)
    pending = set()
    for edge in edit.edges:
        if not edge.is_boundary:
            continue
        corner = edge.link_loops[0]
        a = vertex_index[corner.vert, corner.face]
        b = vertex_index[corner.link_loop_next.vert, corner.face]
        boundary[a, b] = boundary[b, a] = corner
        neighbors[a].append(b)
        neighbors[b].append(a)
        pending.update((a, b))
    if any(len(edges) != 2 for edges in neighbors.values()):
        raise ValueError("Armor still has intersecting boundary loops")
    rings = []
    for start in sorted(pending):
        if start not in pending:
            continue
        walk = [start]
        prior, point = start, neighbors[start][0]
        while point != start:
            walk.append(point)
            first, second = neighbors[point]
            prior, point = point, second if first == prior else first
        pending.difference_update(walk)
        rings.append([(a, b, boundary[a, b]) for a, b in zip(walk, walk[1:] + walk[:1])])
    return rings


def cap_center(coordinates, ring, normal):
    center = sum((coordinates[a] for a, _, _ in ring), Vector()) / len(ring)
    directions = (normal, Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)))
    for direction in directions:
        candidate = center + direction * .00016
        if all(area_tri(coordinates[a], coordinates[b], candidate) >= 1e-12 for a, b, _ in ring):
            return candidate
    raise ValueError("Degenerate armor patch")


def refine_armor(body):
    original = body.data
    edit = bmesh.new()
    edit.from_mesh(original)
    edit.faces.ensure_lookup_table()
    source_uv = edit.loops.layers.uv.active
    corner_normal = {
        loop: original.corner_normals[index].vector.copy()
        for face in original.polygons
        for loop, index in zip(edit.faces[face.index].loops, face.loop_indices)
    }
    # Keep one facet per edge direction so each surviving pair has consistent winding.
    removed = set()
    for edge in edit.edges:
        if edge.is_boundary or edge.is_contiguous:
            continue
        for vertex in edge.verts:
            facets = [loop.face for loop in edge.link_loops if loop.vert == vertex and loop.face not in removed]
            removed.update(sorted(facets, key=lambda face: (face.calc_area(), face.index))[:-1])
    bmesh.ops.delete(edit, geom=sorted(removed, key=lambda face: face.index), context="FACES")
    coordinates, lookup = separate_fans(edit)
    rings = boundary_rings(edit, lookup)
    faces, uvs, normals = [], [], []
    for face in edit.faces:
        faces.append(tuple(lookup[loop.vert, face] for loop in face.loops))
        uvs.extend(loop[source_uv].uv.copy() for loop in face.loops)
        normals.extend(corner_normal[loop] for loop in face.loops)
    for ring in rings:
        normal = sum((corner.face.normal for _, _, corner in ring), Vector()).normalized()
        center_index = len(coordinates)
        coordinates.append(cap_center(coordinates, ring, normal))
        for a, b, corner in ring:
            following = corner.link_loop_next
            # Reverse the shared edge to keep the patch winding consistent.
            if lookup[corner.vert, corner.face] == a:
                a, b = b, a
            faces.append((a, b, center_index))
            uv_a, uv_b = following[source_uv].uv.copy(), corner[source_uv].uv.copy()
            # Extend the local UV chart without sampling across a neighboring atlas island.
            tip_uv = uv_a.lerp(uv_b, .5).lerp(corner.link_loop_prev[source_uv].uv, .10)
            uvs.extend((uv_a, uv_b, tip_uv))
            normals.extend((corner_normal[following], corner_normal[corner], normal))
    longest_ring = max(sum((coordinates[a] - coordinates[b]).length for a, b, _ in ring) for ring in rings)
    print(f"Armor repair: {len(removed)} slivers removed, {len(rings)} loops closed, longest loop {longest_ring:.4f} m")
    edit.free()

    repaired = bpy.data.meshes.new("Kraitor armor V4 topology")
    repaired.from_pydata(coordinates, [], faces)
    repaired.materials.append(original.materials[0])
    uv = repaired.uv_layers.new(name=original.uv_layers.active.name)
    for polygon in repaired.polygons:
        polygon.use_smooth = True
    for loop, value in zip(uv.uv, uvs):
        loop.vector = value
    repaired.normals_split_custom_set(normals)
    repaired.update()
    body.data = repaired
    bpy.data.meshes.remove(original)
    repaired.materials[0].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 1.24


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
