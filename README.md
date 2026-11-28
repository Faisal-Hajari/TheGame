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
