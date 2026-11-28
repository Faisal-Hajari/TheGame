# Art direction

**Style:** hand-drawn storybook cartoon, drawn in code (`_draw` polygons). Flat colour + one shadow tone, thick dark ink outlines.
**Mood words:** cozy, spooky-cute, dusky.
**References (for mood only, never copy characters, icons or layouts):** user-supplied screenshots in `docs/references/` (kept local, gitignored). What we take: thick slightly wobbly ink outlines, chunky cute proportions (big head, tiny limbs), huge expressive eyes (black ovals with a white highlight, or sleepy closed arcs), flat colour with a single shade, dusky plum world with saturated red accents and warm candle glow, dense little hand-drawn props. What we do NOT take: any existing character (no lamb, no crowned/eye iconography, no cult imagery), creature designs, or UI.

## 2D
- Base resolution 1280x720, `canvas_items` stretch, `keep` aspect. Non-pixel art; antialiased lines and polygons.
- Screen split: stage (targets) y 0-520, road strip y 520-720.
- Character height on the road: hero ~70 px, enemies ~75-90 px. Characters are 60% head.
- Outline: ink `#1c1220`, 4 px on characters and targets, 3 px on props, 2 px on far background. Slight wobble (1-2 px) on large shapes so they look hand-drawn; outlines never animate-jitter.
- Light from the top-left: shade tone on the bottom-right of each shape.
- Shadows on the ground: flat ellipse, ink at 30% alpha.
- Animation: code-driven squash/stretch and bob, synced to the beat where possible (characters bob every beat).

## Palette (`scripts/toon.gd` holds these as constants)
| Name | Hex | Use |
|---|---|---|
| ink | `#1c1220` | outlines, pupils |
| night | `#231a33` | far sky |
| plum_dark | `#3a2747` | far hills, stage background |
| plum | `#5b3c66` | mid scenery |
| plum_light | `#80608a` | near props, ground highlights |
| ground | `#4a3550` | road |
| moss | `#4f7a5a` | foliage, grass tufts |
| cream | `#f3e6cf` | eyes, highlights, hero fur, target rims |
| candle | `#ffcf6b` | candle flames, warm glow, Perfect |
| red | `#e0393e` | enemies, attack targets, damage |
| gold | `#f2b134` | block/shield |
| leaf | `#6fcf7a` | travel targets |
| sky_blue | `#7fb6e6` | hero accents, Good |

Shading ramps hue-shift: shadows toward purple/blue, highlights toward warm cream.

## Characters (original designs)
- **Hero: drummer critter.** Round fluffy cream-and-sky-blue body, little ears, huge eyes, a small red drum strapped to its belly. Drums on hits; squashes when hit.
- **Enemies: grumpy horned beasts.** Lumpy red/plum blobs with two stubby horns and little feet. Sleepy closed eyes while far away; eyes snap open and angry when they start walking toward the hero; big X eyes and a puff when defeated.

## Targets & UI
- Targets are "stickers": cream rim, coloured disc, white icon, all with ink outline. Approach ring is a dashed ink ring with a coloured inner ring.
- Text: Godot fallback font with a thick ink outline; numbers bounce on change.
- HP shown as small outlined hearts.

## Asset list
| Asset | Source | Status |
|---|---|---|
| Hero (idle, step hop, strike, hurt, block) | `scripts/path_view.gd` `_draw` | in progress |
| Horned beast (asleep, walking, angry, hurt, defeated) | `scripts/path_view.gd` `_draw` | in progress |
| Stage scenery: sky, hills, trees, candles, ground patterns | `scripts/stage_background.gd` | in progress |
| Targets, approach ring, hit bursts | `scripts/note_target.gd`, `scripts/hit_burst.gd` | in progress |
| HUD, title, result | `scripts/hud.gd` | in progress |
