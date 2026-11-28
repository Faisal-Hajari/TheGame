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
