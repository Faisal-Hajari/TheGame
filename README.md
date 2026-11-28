# GameDesign

A game built with [Godot Engine](https://godotengine.org/) 4.7 (GDScript).

## Setup (Windows)

1. Install Godot: `winget install --id GodotEngine.GodotEngine -e`
2. Install Git LFS once: `git lfs install`
3. Clone this repo and open `project.godot` in Godot (or run `godot -e` from this folder).

## Layout

| Path       | Contents                         |
|------------|----------------------------------|
| `scenes/`  | `.tscn` scenes (`main.tscn` is the entry point) |
| `scripts/` | GDScript files                   |
| `assets/`  | Sprites, audio, fonts (tracked with Git LFS) |
| `addons/`  | Godot plugins                    |
| `docs/`    | Design docs and notes            |
| `.claude/skills/` | Claude Code skills for this project (see below) |

## Claude Code skills

Claude Code loads these automatically when working in this repo:

- **`game-design`**: turns ideas into a one-page GDD (`docs/gdd.md`), a vertical-slice roadmap, feature specs with tuning tables, game-feel passes, balance checks and playtest notes.
- **`godot-dev`**: writes Godot 4.7 GDScript without Godot 3 APIs and verifies every change headlessly. To run the same checks yourself (needs Git Bash and `godot_console` on PATH):

  ```
  bash .claude/skills/godot-dev/scripts/verify.sh
  bash .claude/skills/godot-dev/scripts/capture.sh <out-dir> --frames 90
  ```
- **`game-assets`**: makes, checks and imports 2D and 3D assets from an art-direction sheet (`docs/art-direction.md`). Its helper scripts:
  - `sprite_tool.py`: packs sprite sheets and lints pixel art. Run it with `uv run --with pillow`.
  - `blender_prop_example.py`: a template that builds a low-poly model in headless Blender and exports it as glTF.
  - `inspect_model.py`: reports a model's triangle count, size and origin, and renders a preview PNG. It needs Blender.

  Credit any third-party asset in `CREDITS.md`.
- **`communication`**: makes Claude ask short, specific questions when a request is ambiguous or a matter of taste, instead of guessing. When a visual request is vague, it asks you for samples (screenshots, sketches, reference images, or names of games). Put reference images in `docs/references/` or paste them into the chat.

## Run

```
godot --path .
```

## The game: Beat Road

A mouse-only rhythm game. A song plays; circular targets pop up and a ring
closes on each one. Click the target as the ring meets its edge, on the beat.
Your hits march a small hero left to right along a road (bottom of the screen).

| Target | Hit it | Miss it |
|---|---|---|
| Green arrow (walk) | Hero steps forward | Nothing, combo breaks |
| Red X (attack) | Enemy loses 1 HP | Nothing |
| Gold shield (block) | You block | **Enemy hits you (-1 HP)** |

Enemies block the road; while you face one, targets follow its attack/block
pattern. Reach the flag before the song ends to win; lose all 5 HP or run out
of song and you lose. Click on the result screen to retry instantly.

Design docs: [docs/gdd.md](docs/gdd.md), [docs/roadmap.md](docs/roadmap.md).
All tuning numbers live in [resources/beat_tuning.tres](resources/beat_tuning.tres)
(timing windows, HP, road length, enemy pattern, input offset). The music is
synthesized in code (`scripts/song_synth.gd`); the song layout is
`Chart.SECTIONS` in `scripts/chart.gd`.

Verify everything headlessly (import, compile, run, tests):

```
bash .claude/skills/godot-dev/scripts/verify.sh
```

## Godot MCP (Claude Code)

`.mcp.json` registers [Coding-Solo/godot-mcp](https://github.com/Coding-Solo/godot-mcp),
which lets Claude Code launch the editor, run the project, read debug output,
and create scenes/nodes. Requirements: Node.js (`winget install OpenJS.NodeJS.LTS`)
and Godot installed via winget (the path in `.mcp.json` points at the winget
install; change `GODOT_PATH` if yours lives elsewhere). Claude Code asks you to
approve the project server the first time it loads.
