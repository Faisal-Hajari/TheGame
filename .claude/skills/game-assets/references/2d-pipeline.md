# 2D assets: making them and importing them into Godot 4.7

Sources: [importing images](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html), [multiple resolutions](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html), [2D sprite animation](https://docs.godotengine.org/en/stable/tutorials/2d/2d_sprite_animation.html), [TileSets](https://docs.godotengine.org/en/stable/tutorials/2d/using_tilesets.html), [fonts](https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_fonts.html), [GDQuest pixel art setup](https://www.gdquest.com/library/pixel_art_setup_godot4/), [Slynyrd pixel blog](https://www.slynyrd.com/blog/2018/8/19/pixelblog-8-intro-to-animation). Setting keys and values below were checked on Godot 4.7.2.

## Project settings for pixel art

In `project.godot`:

```
[display]
window/size/viewport_width=640
window/size/viewport_height=360
window/stretch/mode="viewport"        ; or "canvas_items" for smooth camera/tweens at high res
window/stretch/scale_mode="integer"

[rendering]
textures/canvas_textures/default_texture_filter=0   ; 0 = Nearest in this setting
```

Watch out: in the project setting, 0 means Nearest. On a node's `texture_filter` property, `CanvasItem.TEXTURE_FILTER_NEAREST` is 1, because 0 there means "inherit from parent". Use the enum names in code, never raw numbers.

`viewport` stretch keeps everything on the pixel grid, but movement, tweens and particles look steppy. `canvas_items` renders at the window resolution, so motion is smooth but sprites can land between pixels. Pick one and write it down in the art direction. With `canvas_items`, consider `rendering/2d/snap/snap_2d_transforms_to_pixel=true`.

Texture import defaults are already right for 2D: Lossless compression (`compress/mode=0`), no mipmaps, Fix Alpha Border on. Don't use VRAM compression for 2D. If a texture gets used in 3D, Godot's Detect 3D switches it to VRAM compression. For pixel art used on 3D meshes, set the material's texture filter to Nearest.

## Making sprites with code

- **Pixel art with Pillow**: draw on a small RGBA canvas at 1x using only palette colours and alpha 0 or 255, with no anti-aliasing. `ImageDraw` shapes with integer coordinates work. Never resize pixel art with anything but `Image.NEAREST` at whole-number factors.
- **SVG** for flat vector art, icons and UI. Godot imports `.svg` directly, rasterizing it at import time; the `svg/scale` import option sets the resolution. For crisp UI at any scale, import as DPITexture (experimental since 4.5). Pixel-art SVGs are just one `<rect>` per pixel and are fine for small icons.
- **Inside Godot**: `Polygon2D`, `Line2D`, `_draw()` (`draw_rect`, `draw_circle`, `draw_polygon`), `ColorRect`, gradients (`GradientTexture2D`), `NoiseTexture2D`, shaders and `GPUParticles2D` make good placeholders and effects without image files.
- Generator scripts live in `assets/sprites/src/`; the output PNGs go beside them in `assets/sprites/`.

Tools to use only if installed: Aseprite CLI (`aseprite -b in.ase --sheet out.png --data out.json --format json-array --sheet-type rows`, `--tag Run`, `--scale 2`); ImageMagick (`magick in.png -scale 400% out.png` is pixel-exact); Inkscape (`inkscape --export-type=png --export-filename=out.png in.svg`).

## Sprite sheets and animation

- Make every frame of one character the same size, with the feet (or the pivot) at the same pixel in every frame. Pack the frames with `sprite_tool.py sheet` (left to right, then top to bottom).
- In Godot, either:
  - **AnimatedSprite2D + SpriteFrames**: in the editor, use "Add frames from sprite sheet". In code, add `AtlasTexture` frames with `region = Rect2(i * w, row * h, w, h)`. FPS is set per animation; `add_frame(anim, tex, duration)` sets a per-frame duration multiplier (verified). Save the SpriteFrames as `.tres` beside the sheet. Call `advance(0)` after `play()` to avoid a one-frame delay.
  - **Sprite2D with `hframes`/`vframes`**, plus an AnimationPlayer keying `frame`, for exact per-frame timing and to sync hitboxes and sounds.
- Typical frame counts at 8–12 fps (pixel art):

  | Animation | Frames | Notes |
  |---|---|---|
  | Idle | 2–6 | slow, 4–8 fps; breathing or blinking |
  | Run | 6–8 (min 4) | 8 frames at ~80 ms each, or 4 frames at ~160 ms |
  | Jump | 1–3 | rise, apex, fall frames, chosen by velocity |
  | Attack | 4–8 | anticipation (hold longest), strike (short), follow-through, recover; use varied per-frame durations such as 200/50/50/150 ms |
  | Hurt | 1–2 | combine with a flash and knockback |
  | Death | 4–10 | |

- Strong key poses beat extra in-between frames. Do squash and stretch as redrawn frames, not by scaling the node, because scaling pixel art creates mixels.

## Tilesets

- Decide the tile size before making the TileSet, and draw tiles on that grid. Use 1 px separation, or keep "Use Texture Padding" on, to stop bleeding at the tile edges.
- `TileMapLayer` nodes, one per layer (ground, decoration, foreground). The old `TileMap` node is deprecated.
- Add physics, navigation and occlusion layers to the TileSet before drawing shapes. Terrains (Match Corners and Sides) give auto-tiling; a full 47-tile blob set or a 16-tile minimal set covers all edge cases.
- A minimal ground set: fill, 4 edges, 4 outer corners, 4 inner corners, plus 1–2 fill variants to break repetition.

## UI

- Panels and buttons: `NinePatchRect` or a `StyleBoxTexture` with patch margins equal to the border width, collected in a `Theme` resource (`assets/ui/theme.tres`), set as the project theme in `gui/theme/custom`.
- Icons are drawn on the same pixel grid at the same scale as the sprites.
- **Fonts**:
  - Pixel fonts: Nearest filter, Subpixel Positioning Disabled, sizes at integer multiples of the font's design size.
  - Smooth TTF/OTF fonts: fine at any size.
  - MSDF: for large text that scales or rotates.
  - Use a CC0 or OFL font and credit it.
