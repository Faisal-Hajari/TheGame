"""Template: build a low-poly prop in headless Blender and export it as .glb for Godot.

Usage:
  blender -b --factory-startup -P blender_prop_example.py -- OUT.glb

Copy this file next to the asset (e.g. assets/models/src/crate.py), edit build(), and
re-run it whenever the asset changes; the script is the asset's source of truth.
Conventions it follows: metres, origin at the bottom-centre, transforms applied,
flat palette materials (no textures, so no UVs needed), named meshes, and
Godot import-hint suffixes on helper objects (here "-convcolonly" for an invisible convex collider).
"""

import sys

import bpy

out = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "prop.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name: str, rgb: tuple[float, float, float], rough: float = 0.8) -> bpy.types.Material:
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    return mat


def box(name: str, size: tuple[float, float, float], loc: tuple[float, float, float],
        mat: bpy.types.Material | None) -> bpy.types.Object:
    # Blender is Z-up; the glTF exporter converts to Godot's Y-up.
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = obj.data.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat:
        obj.data.materials.append(mat)
    return obj


def build() -> None:
    wood = material("wood", (0.55, 0.33, 0.16))
    dark = material("wood_dark", (0.30, 0.17, 0.08))
    s = 0.8  # crate edge, metres
    box("crate_body", (s, s, s), (0, 0, s / 2), wood)
    for z in (0.06, s - 0.06):  # bands
        box(f"crate_band_{z:.2f}", (s + 0.02, s + 0.02, 0.1), (0, 0, z), dark)
    # Collision helper: "-convcolonly" becomes an invisible StaticBody3D with a convex shape.
    box("crate-convcolonly", (s, s, s), (0, 0, s / 2), None)


build()

# Join visual parts into one mesh (fewer draw calls), keep the collider separate.
visual = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.endswith("colonly")]
bpy.ops.object.select_all(action="DESELECT")
for o in visual:
    o.select_set(True)
bpy.context.view_layer.objects.active = visual[0]
bpy.ops.object.join()
visual[0].name = visual[0].data.name = "crate_mesh"

bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_apply=True, export_yup=True)
print(f"exported {out}")
