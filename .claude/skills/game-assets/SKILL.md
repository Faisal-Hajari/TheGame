---
name: game-assets
description: Designs, makes, checks and imports 2D and 3D game assets for this Godot 4.7 project - an art-direction sheet (resolution, palette, scale, texel density), pixel art and vector sprites, sprite sheets and animation timing, tilesets, UI and fonts, low-poly models built by headless Blender scripts and exported as glTF, import-hint suffixes for collision, materials, CC0 sources and license credits, plus scripts that lint sprites and inspect and render models so they can be looked at. Use whenever a task needs a sprite, texture, tileset, icon, font, UI skin, 3D model, material, sound effect or placeholder art; when importing or fixing assets (blurry pixels, wrong scale, model facing the wrong way, missing collision); or when choosing an art style or asset source. Complements game-design, which decides what the game needs, and godot-dev, which writes the code that uses the assets.
---

# Game assets (2D and 3D)

Assets serve readability first and style second: the player must tell at a glance what is the player, a threat, a pickup or a wall. Consistency beats detail — one palette, one pixel scale or texel density, one light direction, one outline rule.

## Before making anything

Read `docs/art-direction.md`. If it doesn't exist, write it from [art-direction.md](references/art-direction.md) and get the user's agreement on style; it fixes the numbers every asset must follow (resolution, grid/tile size, palette, units, poly and texture budgets).

## Choosing a source

| Source | When | Notes |
|---|---|---|
| **Code** — Blender Python, SVG, Pillow, Godot `_draw`/primitives/CSG/shaders | Placeholders, geometric and low-poly styles, UI, effects, anything you must re-generate | Default for Claude. The script is the asset's source; keep it in `assets/<kind>/src/` and re-run it on changes. |
| **CC0 packs** (Kenney, Quaternius, Poly Haven, ambientCG) | Fast, consistent, free for commercial use | Check each pack's license file; see [sources-and-licenses.md](references/sources-and-licenses.md). |
| **User / artist made** | Final art, characters, anything with personality | Give them the art-direction numbers and an export checklist. |
| **AI image or 3D generators** | Only when the user asks | Needs cleanup (style drift, non-grid pixels, messy topology) and has license/disclosure rules; see [sources-and-licenses.md](references/sources-and-licenses.md#ai-generated-assets). Ask before calling paid services. |

Never copy assets, characters or logos from existing games, and never download from a source whose license you haven't checked.

## Workflow

1. **Spec** the asset in one line from the art direction: size (px or m), palette, frames/animations, pivot, collision.
2. **Make it** — 2D: [2d-pipeline.md](references/2d-pipeline.md). 3D: [3d-pipeline.md](references/3d-pipeline.md). Audio: [audio.md](references/audio.md).
3. **Check it before importing:**
   ```bash
   # 2D: palette, alpha, grid; then look at a nearest-neighbour enlargement
   uv run --with pillow .claude/skills/game-assets/scripts/sprite_tool.py check assets/sprites/player.png --palette assets/palette.hex --grid 16
   uv run --with pillow .claude/skills/game-assets/scripts/sprite_tool.py preview assets/sprites/player.png <scratch>/player_x8.png
   # 3D: triangles, size in metres, origin, UVs, materials, and a rendered preview PNG
   "$BLENDER" -b --factory-startup -P .claude/skills/game-assets/scripts/inspect_model.py -- assets/models/crate.glb --png <scratch>/crate.png
   ```
   Read the preview PNG. `BLENDER` is the Blender executable (here `C:/Program Files/Blender Foundation/Blender 4.1/blender.exe`; it is not on PATH).
4. **Import** into Godot with the settings in the pipeline reference, then use the asset in a scene.
5. **Verify in the game** with the `godot-dev` skill (verify script for errors, capture script to see it at real scale next to other assets). Most asset bugs only show in context: wrong scale, blur, z-order, facing direction, lighting.
6. **Credit** every non-original asset in `CREDITS.md` (asset, author, license, URL), including CC0 ones.

## Repo conventions

- `assets/sprites/`, `assets/tiles/`, `assets/ui/`, `assets/fonts/`, `assets/audio/`, `assets/models/`, `assets/textures/`, with generator scripts in a `src/` folder next to their output. Godot resources made from them (`.tres` SpriteFrames, TileSet, Theme, materials) go beside the asset.
- File names `snake_case`, with a variant suffix: `slime_idle.png`, `wall_corner_inner.glb`.
- PNG, GLB, WAV, OGG, TTF and other binaries are tracked by Git LFS (see `.gitattributes`); run `git lfs install` once before committing them.
- Commit the `.import` files Godot creates next to assets; they hold the import settings.
