# 3D assets: making them and importing them into Godot 4.7

Sources: [available formats](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html), [node type customization (suffixes)](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/node_type_customization.html), [import configuration](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html), [model export considerations](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/model_export_considerations.html), [StandardMaterial3D](https://docs.godotengine.org/en/stable/tutorials/3d/standard_material_3d.html), [mesh LOD](https://docs.godotengine.org/en/stable/tutorials/3d/mesh_lod.html), [optimizing 3D](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html), [Blender MCP](https://github.com/ahujasid/blender-mcp). The Blender-to-Godot round trip below was tested with Blender 4.1.1 and Godot 4.7.2.

## Format and conventions

- Export **glTF 2.0** (`.glb`). Godot can import `.blend` directly, but only if Blender is installed on every machine that opens the project, so prefer `.glb`. FBX imports via ufbx; OBJ has no animation or PBR materials.
- 1 unit = 1 m. Godot is +Y up, and oriented assets face +Z, which is -Y in Blender. The glTF exporter's `export_yup=True` converts the axes.
- Before export:
  - apply transforms (scale 1, rotation 0);
  - put the origin at the bottom-centre for props and characters (at a grid corner or the bottom-centre for kit pieces);
  - triangulate or keep clean quads;
  - put rigs in their rest pose;
  - don't export lights or cameras.
- Name every mesh, material and animation. Don't give a mesh the same name as the file: Godot names the root node after the file and renames the clashing node (`crate2`).

## Import-hint suffixes (in the object or animation name)

| Suffix | Result in Godot |
|---|---|
| `-col` | Keeps the visible mesh **and** adds a StaticBody3D with a trimesh (concave) shape |
| `-convcol` | Visible mesh plus a convex shape |
| `-colonly` | Replaces the mesh with an invisible StaticBody3D, trimesh shape |
| `-convcolonly` | Replaces the mesh with an invisible StaticBody3D, convex shape (tested: a box gives a `ConvexPolygonShape3D`) |
| `-occ` / `-occonly` | Occluder for occlusion culling (with / without the mesh) |
| `-navmesh` | Navigation mesh, mesh removed |
| `-rigid` | RigidBody3D |
| `-noimp` | Skipped |
| `-loop` / `-cycle` (animations) | Loops the animation |
| `-alpha`, `-vcol` (materials) | Alpha transparency; vertex colours as albedo |

The usual pattern is a simple invisible collider (box or a few convex hulls named `*-convcolonly`) next to the detailed visible mesh. Trimesh (`-col`, `-colonly`) shapes are meant for static level geometry; give anything that moves a convex or primitive shape.

## Making models with code (headless Blender)

`scripts/blender_prop_example.py` is a working template that builds a crate from primitives, gives it flat palette materials, joins the visual parts into one mesh, adds a `-convcolonly` collider and exports a `.glb`:

```bash
"$BLENDER" -b --factory-startup -P .claude/skills/game-assets/scripts/blender_prop_example.py -- assets/models/crate.glb
```

Copy it to `assets/models/src/<name>.py` and edit `build()`. Tips:
- Build from primitives (`primitive_cube_add`, `primitive_cylinder_add(vertices=8)`), then use modifiers (Bevel with 1–2 segments, Mirror, Array, Solidify) and apply them, or pass `export_apply=True`.
- Low-poly look: few segments (6–12 on cylinders), flat shading, solid-colour materials from the palette. This needs no UVs, which is the easiest route for an agent.
- For textures, unwrap (`bpy.ops.uv.smart_project()`) and use image textures. Procedural Blender shader nodes don't survive export; bake them to images first.
- Join the parts that share a material into one mesh: fewer objects mean fewer draw calls.
- Purge leftover data between models in one session (`bpy.ops.outliner.orphans_purge()`), or start each script with `read_factory_settings(use_empty=True)` as the template does.
- Scripted geometry suits props, architecture and kits. Organic shapes (faces, animals) come out poorly, so use a CC0 model, an artist, or (if the user agrees) an AI generator followed by scripted cleanup.
- Exporter parameters change between Blender versions. If a keyword errors, list them with `bpy.ops.export_scene.gltf.get_rna_type().properties.keys()`.

Blender MCP (`ahujasid/blender-mcp`) lets Claude drive a running Blender GUI: it runs Python, inspects the scene and takes viewport screenshots. It executes arbitrary code over an unauthenticated local socket, so ask the user before installing it; the headless scripts above need nothing extra.

## Making shapes inside Godot

- **Blockout**: CSG nodes (`CSGBox3D`, `CSGCylinder3D`, `CSGPolygon3D`, `CSGCombiner3D`) for levels. Once the layout is final, bake them with CSG > Bake Mesh Instance / Bake Collision Shape, or replace them with kit pieces. CSG is meant for prototypes and is slow at runtime.
- **Primitives**: `BoxMesh`, `CylinderMesh`, `CapsuleMesh`, `SphereMesh`, `PrismMesh`, `TorusMesh` with a `StandardMaterial3D` (the current game is built this way).
- **Procedural**: `SurfaceTool` (with `generate_normals()`) or `ArrayMesh` for terrain, ropes and generated meshes.

## Materials

- `StandardMaterial3D`: albedo, roughness, metallic, normal, emission. Godot expects OpenGL-style normal maps (green channel up), so flip the green channel of DirectX normal maps. `ORMMaterial3D` takes one packed texture (R = occlusion, G = roughness, B = metallic).
- Vertex colours only show if the material has `vertex_color_use_as_albedo` on.
- Transparency: prefer Alpha Scissor or Alpha Hash over Alpha blending, which sorts badly and casts no shadows.
- Stylized: `diffuse_mode = DIFFUSE_TOON`, `specular_mode = SPECULAR_TOON`. Outlines: a `next_pass` material that is unshaded, with front-face culling and Grow. Grow outlines need smooth (connected) normals and break on flat-shaded meshes.
- Share a few materials across many props, ideally one palette texture or a few flat colours. Each unique material breaks instancing.
- Reuse materials as `.tres` files in `assets/materials/` instead of embedding a copy in every scene.

## Import settings worth knowing

- **Advanced Import Settings** (double-click the `.glb`) has per-mesh, per-material and per-animation options. You can extract materials to `.tres` files there, so edits survive re-imports.
- **Mesh LODs** are generated automatically; set the per-node `lod_bias` if they pop.
- **Light Baking: Static Lightmaps** generates UV2 for `LightmapGI`.
- **Ensure Tangents** is needed for normal maps.
- **Import scripts**: a class extending `EditorScenePostImport` with `_post_import(scene)` that returns the scene. Use them for repeatable fixes such as assigning shared materials or setting collision layers.
- **Animations**:
  - Name the looping actions `*-loop`.
  - For shared humanoid animations, map bones to `SkeletonProfileHumanoid` in the import dialog (retargeting).
  - Bake constraints before export.
  - Leftover actions in the .blend leak into the export.
- **Modular kits**: pieces share a grid (e.g. 2 m) with pivots on grid corners. Build a MeshLibrary (Node3D root with MeshInstance3D children, materials on the mesh resource, optional collision) and paint levels with `GridMap`.

## Lighting and performance (enough to judge assets)

- **Lighting setup**: a `WorldEnvironment` with a sky or ambient light, the Filmic or AgX tonemapper, and one `DirectionalLight3D` with shadows. Judge assets under this setup, not in an unlit preview.
- **GI choice**:
  - SDFGI: easiest on desktop.
  - LightmapGI: best for static scenes, needs UV2.
  - VoxelGI: medium-sized dynamic scenes.
- **Performance**:
  - Many copies of one mesh and material are instanced automatically on Forward+. Use `MultiMeshInstance3D` for thousands (grass, debris).
  - Occluders with `-occ` or `OccluderInstance3D`.
  - Visibility ranges for distant detail.
  - Keep transparent surfaces few.
