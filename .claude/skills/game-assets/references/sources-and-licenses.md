# Asset sources, licenses and credits

## Free sources

| Source | What | License |
|---|---|---|
| [Kenney](https://kenney.nl/assets) | 2D, 3D, UI, audio, fonts; very consistent style | CC0, no attribution required ([support](https://www.kenney.nl/support)) |
| [Quaternius](https://quaternius.com) | Low-poly 3D characters (rigged), props, nature | CC0 or QAL per kit: commercial use OK, no reselling the assets themselves; read the kit's license .txt ([FAQ](https://quaternius.com/faq.html)) |
| [Poly Haven](https://polyhaven.com) | HDRIs, PBR textures, realistic models | CC0 ([license](https://polyhaven.com/license)) |
| [ambientCG](https://ambientcg.com) | PBR textures and materials | CC0; download the OpenGL (GL) normal-map variant for Godot |
| [OpenGameArt](https://opengameart.org) | Everything, mixed quality | Mixed: CC0, CC-BY, CC-BY-SA, OGA-BY, GPL. Check each item's license |
| [itch.io asset packs](https://itch.io/game-assets/free) | Pixel art, UI, audio | Each pack has its own terms; read the page |
| [Google Fonts](https://fonts.google.com) | Fonts | Mostly OFL (free to bundle; keep the license file) |

## License rules

- **CC0**: free to use, change and sell, with no attribution required. Credit it anyway in `CREDITS.md`.
- **CC-BY / OGA-BY**: allowed, but the credit must name the title, author, license and URL.
- **CC-BY-SA / GPL**: share-alike may affect the whole game's license. Avoid these unless the user decides otherwise.
- **"Free for personal use"**, "no commercial use", or no license at all: don't use it.
- Licenses on aggregator sites are sometimes wrong. For anything important, check the original author's page.
- Don't hotlink or scrape: download the assets once and commit them (via LFS).

`CREDITS.md` format, one row per asset or pack:

```markdown
| Asset | Author | License | Source | Files |
|---|---|---|---|---|
| Platformer Pack Redux | Kenney | CC0 | https://kenney.nl/assets/platformer-pack-redux | assets/sprites/kenney_platformer/ |
```

Show non-CC0 credits in the game's credits screen too.

## AI-generated assets

Use these only when the user asks, and ask before using a paid API.
- **Style drift**: proportions, palette, line weight and light direction change between generations. Generate one approved reference, derive the variations from it, and post-process everything to the art direction.
- **Pixel art from generators isn't real pixel art.** Downscale to the target grid with nearest-neighbour, quantize to the palette, then run `sprite_tool.py check` and fix the remaining stray pixels by hand.
- **Background removal**: chroma keys fail on busy or gradient backgrounds. Ask for a transparent background, or a flat colour far from the sprite's colours.
- **Animation frames** from generators rarely line up. Expect to redraw them, or use the generated frames only as a reference.
- **3D generators** (Meshy, Tripo, Rodin, Hunyuan3D, ...) give dense, badly UV'd, arbitrarily scaled meshes with lighting baked into the textures. Decimate them, fix scale and orientation, apply transforms, and run `inspect_model.py`.
- **Legal**:
  - In the US, purely prompt-generated output isn't copyrightable ([US Copyright Office, Jan 2025](https://copyright.gov/newsnet/2025/1060.html)).
  - Steam requires you to disclose AI-generated content that players see.
  - The generator's own terms decide commercial use; free tiers often require attribution or forbid commercial use.
  - Record the tool and the terms in `CREDITS.md`.
