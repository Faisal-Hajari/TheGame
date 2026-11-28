"""Inspect a 3D model headlessly with Blender and optionally render a preview PNG.

Usage:
  blender -b --factory-startup -P inspect_model.py -- MODEL [--png OUT.png] [--size 512]

MODEL: .glb/.gltf, .fbx, .obj or .blend. Prints per-object triangle counts, UV maps,
materials, bounds in metres, origin offset from the bottom-centre, and warnings for
the usual export mistakes (unapplied scale, missing UVs, origin not at the base,
huge or tiny size, n-gons are fine since glTF triangulates). Exit code 1 on warnings
that break a Godot import (no mesh, missing UVs on textured materials).
"""

import math
import sys

import bpy
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if not argv:
    print(__doc__)
    sys.exit(2)
model = argv[0]
png = argv[argv.index("--png") + 1] if "--png" in argv else None
size = int(argv[argv.index("--size") + 1]) if "--size" in argv else 512

# Start empty.
bpy.ops.wm.read_factory_settings(use_empty=True)
ext = model.lower().rsplit(".", 1)[-1]
if ext in ("glb", "gltf"):
    bpy.ops.import_scene.gltf(filepath=model)
elif ext == "fbx":
    bpy.ops.import_scene.fbx(filepath=model)
elif ext == "obj":
    bpy.ops.wm.obj_import(filepath=model)
elif ext == "blend":
    bpy.ops.wm.open_mainfile(filepath=model)
else:
    print(f"unsupported format: {ext}")
    sys.exit(2)

meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
warnings: list[str] = []
errors: list[str] = []
if not meshes:
    errors.append("no mesh objects found")

total_tris = 0
lo = Vector((math.inf,) * 3)
hi = Vector((-math.inf,) * 3)
deps = bpy.context.evaluated_depsgraph_get()
print(f"{'object':<28}{'tris':>8}  uv_maps  materials")
for obj in meshes:
    me = obj.evaluated_get(deps).to_mesh()
    me.calc_loop_triangles()
    tris = len(me.loop_triangles)
    total_tris += tris
    for v in me.vertices:
        w = obj.matrix_world @ v.co
        lo = Vector(map(min, lo, w))
        hi = Vector(map(max, hi, w))
    mats = [s.material.name for s in obj.material_slots if s.material]
    uvs = [uv.name for uv in me.uv_layers]
    print(f"{obj.name[:27]:<28}{tris:>8}  {len(uvs):>7}  {', '.join(mats) or '-'}")
    textured = any(
        s.material and s.material.use_nodes
        and any(n.type == "TEX_IMAGE" for n in s.material.node_tree.nodes)
        for s in obj.material_slots
    )
    if textured and not uvs:
        errors.append(f"{obj.name}: textured material but no UV map")
    sc = obj.scale
    if any(abs(c - 1.0) > 1e-3 for c in sc) and ext == "blend":
        warnings.append(f"{obj.name}: unapplied scale {tuple(round(c, 3) for c in sc)} (Ctrl+A > Scale)")
    obj.evaluated_get(deps).to_mesh_clear()

if meshes:
    dims = hi - lo
    base_centre = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    print(f"\ntotal triangles: {total_tris}")
    # Blender is Z-up; Godot is Y-up (glTF export converts). Report in Godot terms.
    print(f"size (m, Godot X x Y(up) x Z): {dims.x:.3f} x {dims.z:.3f} x {dims.y:.3f}")
    print(f"bottom-centre offset from origin (m): ({base_centre.x:.3f}, {base_centre.y:.3f}, {base_centre.z:.3f})")
    if max(dims) > 200 or max(dims) < 0.01:
        warnings.append(f"size {max(dims):.3f} m looks wrong (1 Godot unit = 1 m); check export scale")
    if base_centre.length > 0.05 * max(max(dims), 0.01) and base_centre.length > 0.01:
        warnings.append("origin is not at the bottom-centre; props snap and rest more easily if it is")
    anims = [a.name for a in bpy.data.actions]
    if anims:
        print(f"animations: {', '.join(anims)}")

if png and meshes:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.render.film_transparent = True
    centre = (lo + hi) / 2
    radius = max((hi - lo).length / 2, 0.01)
    cam_data = bpy.data.cameras.new("preview_cam")
    cam_data.lens = 50
    cam = bpy.data.objects.new("preview_cam", cam_data)
    scene.collection.objects.link(cam)
    direction = Vector((1.0, -1.2, 0.8)).normalized()
    cam.location = centre + direction * radius * 3.2
    cam.rotation_euler = (centre - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam_data.clip_end = radius * 20
    scene.camera = cam
    scene.render.filepath = png
    bpy.ops.render.render(write_still=True)
    print(f"preview: {png}")

for w in warnings:
    print(f"WARNING: {w}")
for e in errors:
    print(f"ERROR: {e}")
sys.exit(1 if errors else 0)
