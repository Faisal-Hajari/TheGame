# docs/art-direction.md: template and rules

The art-direction sheet turns "make it look nice" into numbers every asset can be checked against. Keep it to one page and update it when a decision changes.

## Template

```markdown
# Art direction

**Style:** <pixel art | flat vector | hand-painted 2D | low-poly flat-shaded | stylized PBR | ...>
**Mood words (3):** <e.g. cozy, damp, mysterious>
**References (for mood, not to copy):** <links or names>

## 2D (if used)
- Base resolution: <640x360>, stretch <viewport | canvas_items>, integer scaling <on/off>
- Grid / tile size: <16 px>; character height: <24 px>
- Palette: <name + assets/palette.hex>, max colours per sprite: <8–16>
- Outline: <none | 1 px dark selective | 1 px self-coloured>
- Light from: <top-left>
- Animation fps: <8–12>, per-animation frame counts in the asset list

## 3D (if used)
- Units: 1 unit = 1 m; player height <1.8 m>; door <1.0 x 2.2 m>; grid/kit size <2 m>
- Shading: <flat palette colours | textured PBR | toon>; texel density <e.g. 256 px/m> (textured only)
- Budgets: props <300–2,000 tris>, characters <3,000–15,000 tris>, textures max <1024²>
- Facing: oriented assets face +Z in Godot (-Y in Blender)

## UI
- Font: <name, size>, UI scale, panel style (9-slice), icon size <16/24 px>

## Asset list
| Asset | Size | Frames / parts | Source | Status |
|---|---|---|---|---|
```

## Style rules that apply to everything

- **Readability**: test the player, enemies, hazards and pickups as flat silhouettes and in grayscale. Each class needs a distinct shape and value. The player and threats get the highest contrast against the background; backgrounds are lower contrast and less saturated.
- **One light direction** across sprites, tiles and baked shading.
- **Consistent scale**: in 2D, one pixel size on screen (no "mixels": never scale pixel art by non-integer factors or mix sprites drawn at different resolutions). In 3D, one texel density and real-world metres.
- **Palette discipline**: a small palette (8–32 colours) unifies assets from different sources. Recolour CC0 packs to the palette instead of mixing styles.
- **Colour ramps**: shade with hue shifts, not just darker and lighter versions of the same hue. Shadows shift toward cool (blue or purple), highlights toward warm (yellow), in small steps of about 20° or less. Saturation peaks in the mid-tones. Don't start ramps at pure black or end them at pure white. A ramp with no hue shift ("straight ramp") looks flat.
- **Detail budget**: detail where the player looks (the character, interactables); simple, quiet surfaces elsewhere.

## Choosing numbers

- **Pixel art resolution**: 640x360 is Godot's recommended desktop baseline, and 320x180 or 426x240 give chunkier pixels. These sizes scale by whole numbers to 1280x720, 1920x1080 and 4K. Set the character height first (16–32 px), then check how many character-heights fit on screen.
- **Non-pixel 2D**: a 1920x1080 base, `canvas_items` stretch, `expand` aspect.
- **3D budgets**: there are no official numbers. For a small PC indie game, start with props at 300–2,000 tris, hero characters at 5,000–20,000, and whole levels mostly kept under ~1–2 M tris on screen. Measure with the inspect script and Godot's Debugger > Monitors, then adjust.
- **Texel density** (textured 3D): density = texture pixels ÷ metres covered. Pick one value (e.g. 256 px/m for chunky stylized, 512–1024 for third-person realism) and keep every asset at it. Tiling materials are the exception.
