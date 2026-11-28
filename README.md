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

## The game

A short 3D platformer: hop across the platforms, ride the pink moving
platform, collect the 8 coins, and touch the green flag to win.

| Action  | Keyboard / mouse        | Gamepad      |
|---------|-------------------------|--------------|
| Move    | WASD or arrow keys      | Left stick   |
| Jump    | Space (hold for higher) | A / Cross    |
| Camera  | Mouse, or Q / E         | Right stick  |
| Restart | R                       | Start        |
| Free mouse | Esc (click to recapture) |           |

Falling off the level respawns you at the start.

## Godot MCP (Claude Code)

`.mcp.json` registers [Coding-Solo/godot-mcp](https://github.com/Coding-Solo/godot-mcp),
which lets Claude Code launch the editor, run the project, read debug output,
and create scenes/nodes. Requirements: Node.js (`winget install OpenJS.NodeJS.LTS`)
and Godot installed via winget (the path in `.mcp.json` points at the winget
install; change `GODOT_PATH` if yours lives elsewhere). Claude Code asks you to
approve the project server the first time it loads.
