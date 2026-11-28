# Art direction

**Style:** hand-drawn storybook cartoon, drawn in code (`_draw` polygons). Flat colour + one shadow tone, thick dark ink outlines.
**Mood words:** cozy, spooky-cute, dusky.
**References (for mood only, never copy characters, icons or layouts):** user-supplied screenshots in `docs/references/` (kept local, gitignored). What we take: thick slightly wobbly ink outlines, chunky cute proportions (big head, tiny limbs), huge expressive eyes (black ovals with a white highlight, or sleepy closed arcs), flat colour with a single shade, dusky plum world with saturated red accents and warm candle glow, dense little hand-drawn props. What we do NOT take: any existing character (no lamb, no crowned/eye iconography, no cult imagery), creature designs, or UI.

## 2D
- Base resolution 1280x720, `canvas_items` stretch, `keep` aspect. Non-pixel art; antialiased lines and polygons.
- Screen split: stage (targets) y 0-520, road strip y 520-720. Both share the `verge` ground colour and there is no divider: the road strip is the front of the same clearing. Mood overlays (fight tint, hit flash, beat glow) fade in from the left/right screen edges across both layers, never along the y 520 seam.
- Character height on the road: hero ~85 px, enemies ~100 px (drawn at 1.2x). Characters are 60% head. An adjacent enemy is drawn at least 124 px from the hero (road steps are only 64 px), and its lunge touches but never covers the hero; the hero always draws in front.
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
| verge | `#453049` | grass/earth beside the road, in both the stage and the road strip |
| moss | `#4f7a5a` | foliage, grass tufts |
| cream | `#f3e6cf` | eyes, highlights, hero fur, target rims |
| candle | `#ffcf6b` | candle flames, warm glow, Perfect |
| red | `#e0393e` | enemies, attack targets, damage |
| gold | `#f2b134` | block/shield |
| leaf | `#6fcf7a` | travel targets |
| sky_blue | `#7fb6e6` | hero accents, Good |

Shading ramps hue-shift: shadows toward purple/blue, highlights toward warm cream.

## Characters (original designs)
Both are built the same way: a head that is most of the character, stubby limbs, a scalloped or lumpy ink silhouette, one cel shade on the bottom-right, and eyes that carry the expression. The hero faces right, beasts face left (face features sit toward the facing side). Static outlines are cached once in `path_view.gd` (`_build_art`); only small face parts are rebuilt per frame.
- **Hero: drummer critter.** Fluffy cream pom of a head (scalloped fur edge) on a tiny fluffy body, two small round ears with sky-blue insides, a sky-blue forelock, pom tail, feet, and a scarf (collar, knot and a swallow-tail end that streams behind). A small red barrel drum with a gold rim and cream lacing hangs in front; a round paw each side holds a drumstick. Eyes are huge glossy ink ovals with two highlights, plus rosy cheeks and a tiny smile. Expressions: blink; determined little brows while an enemy is engaged; `>_<` and a gasp when hit; an open "o" on a strike; `^_^` at the banner. Motion: the back stick taps the drum on every beat, the front stick is the weapon (swing arc on a strike), the head lags the body, ears flop on the beat and droop when hit, the tail wags.
- **Enemies: grumpy horned beasts.** Lumpy pear-shaped red or plum blob (colour alternates by index) with two cream horns with a growth ring, a cowlick, a scruffy mane and pointy tail on the back, a pale belly patch, flank freckles, one stubby arm, and feet with pale toes. Underbite: fangs poke up over a frown. Three builds by index: two tall horns; snapped far horn + unibrow + single fang; short bull horns. States: asleep = slumped, sleepy arc eyes, still frowning, snot bubble breathing in and out, "z"; noticed = wide startled eyes and an "o" under the "!"; approaching/fighting = cream eyes sliced flat by heavy angled brows with small pupils glaring at the hero (brows clench on the beat in a fight), jaw drops into a dark maw and the arm jabs on a lunge; hurt = `>_<` with the maw open during the flash; defeated = X eyes, wavy mouth, tongue out, then the puff.

## Targets & UI
- Targets are "stickers": cream rim, coloured face, white icon, all with ink outline. Each kind has its own silhouette as well as colour: walk = round, attack = spiky burst, block = rounded square. Approach ring is a solid coloured ring with an ink outline.
- Live targets draw above hit bursts; the run HUD (score left, combo centre, hearts right) stays in the top 64 px, above where targets can appear.
- Text: Godot fallback font with a thick ink outline; numbers bounce on change. Title and result text sit on a plum_dark storybook panel so the ink outline shows.
- Glows are many faint stacked circles (no visible rings).
- HP shown as small outlined hearts.

## Asset list
| Asset | Source | Status |
|---|---|---|
| Hero (idle, step hop, strike, hurt, block) | `scripts/path_view.gd` `_draw` | in progress |
| Horned beast (asleep, walking, angry, hurt, defeated) | `scripts/path_view.gd` `_draw` | in progress |
| Stage scenery: sky, hills, trees, candles, ground patterns | `scripts/stage_background.gd` | in progress |
| Targets, approach ring, hit bursts | `scripts/note_target.gd`, `scripts/hit_burst.gd` | in progress |
| HUD, title, result | `scripts/hud.gd` | in progress |
