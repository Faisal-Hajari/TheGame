---
name: godot-dev
description: Builds and changes this Godot 4.7 GDScript game the way that works for coding agents - small vertical slices, static typing, scenes that call down and signal up, no Godot 3 APIs, and a headless verify loop (import, compile every script with autoloads loaded, run the scene, grep for errors Godot exits 0 on, run tests, capture frames to look at). Use whenever writing, editing, reviewing or debugging any .gd, .tscn, .tres or project.godot file, adding a player, enemy, UI, level, input action, autoload or test, or when the game "runs" but something is wrong, even if the request never says Godot. Complements game-design, which decides what to build and the tuning numbers, and game-assets, which makes and imports sprites, models and sounds; this skill decides how to build and check the code.
---

# Godot development (Godot 4.7, GDScript)

The project root is the folder with `project.godot`. Godot is on PATH as `godot_console` (Windows console build; `godot` is the GUI build, whose output can't be captured).

## Loop for every change

1. **Know what to build.** If the feature isn't specified, use the `game-design` skill first to get a one-paragraph spec with tuning values.
2. **Slice it small.** One playable increment per loop (player moves → player jumps → enemy patrols), not a whole system.
3. **Write it** following the rules below and [gdscript.md](references/gdscript.md).
4. **Verify:**
   ```bash
   bash .claude/skills/godot-dev/scripts/verify.sh            # main scene
   bash .claude/skills/godot-dev/scripts/verify.sh --scene res://scenes/level_1.tscn --frames 300
   ```
   It imports, compiles every script, runs the scene headless, runs tests, and exits 1 on any `SCRIPT ERROR`/`ERROR:` line. Godot itself exits 0 for runtime errors and for scenes whose script failed to parse, so never treat a bare `godot` exit code as success. Fix everything it reports before moving on. Details and traps: [verification.md](references/verification.md).
5. **Look at it** when the change is visual (layout, camera, sprites, collision shapes):
   ```bash
   bash .claude/skills/godot-dev/scripts/capture.sh <scratch-dir> --scene res://scenes/x.tscn --frames 90 --every 30
   ```
   Then Read the printed PNGs. A window opens briefly; headless renders are blank. Add `--debug-collisions`-style visuals in code if you need to see hitboxes.
6. **Test logic** that has rules (damage, scoring, inventory, state machines) with a test in `tests/`; see [verification.md](references/verification.md#tests).
7. Report what you verified and what only a human playtest can judge (feel, difficulty, fun).

## Rules that prevent most breakage

- **Godot 4 only.** Training data is full of Godot 3. Check every API against the table in [gdscript.md](references/gdscript.md#godot-3-habits-that-break) — `CharacterBody2D` + `velocity` + `move_and_slide()` with no args, `@export`, `@onready`, `await`, `signal.connect(callable)`, `FileAccess`, `TileMapLayer`.
- **Type everything**: `var speed: float = 200.0`, `-> void`, `Array[Enemy]`, `Dictionary[String, int]`, `for e: Enemy in enemies`. Typed code makes the compile step catch real bugs.
- **Call down, signal up.** Parents call methods on children; children emit signals; siblings talk through their parent. No `get_parent().get_parent()` or absolute `/root/...` paths. Autoloads only for truly global services (save, audio, scene switching), never as a dumping ground.
- **Data in Resources.** Tuning numbers live in `@export` vars or a `class_name X extends Resource` saved as `.tres`, so design can change them without code edits.
- **Physics in `_physics_process`, scaled by `delta`.** Change Area/physics state from signal callbacks with `set_deferred` / `call_deferred`.
- **Input through actions** defined in `project.godot` `[input]`, read with `Input.get_vector` / `is_action_just_pressed`, never raw keycodes in gameplay code.
- **Scenes and files:** prefer building node trees in code or small, simple `.tscn` files. When editing `.tscn`, `.tres` or `project.godot` by hand, follow [scenes-and-files.md](references/scenes-and-files.md) — it covers ids, UIDs, `.uid` sidecars and moving files.
- Name files `snake_case`, nodes and classes `PascalCase`, signals past tense (`health_changed`).

## Project layout

`scenes/` (`.tscn`, entry `main.tscn`), `scripts/` (`.gd`), `assets/` (Git LFS), `addons/` (third-party, never edited), `docs/` (design docs from `game-design`), `tests/` (tests). Keep a feature's scene and script next to each other by name (`scenes/player.tscn` ↔ `scripts/player.gd`).

## Optional tooling

An MCP server can let Claude drive the editor, but the CLI loop above needs none. Options people use: `Coding-Solo/godot-mcp` (`claude mcp add godot -e GODOT_PATH=<path> -- npx @coding-solo/godot-mcp`; run project, read debug output, create scenes, manage UIDs) and editor-plugin servers (GDAI MCP, Agent Tools) that edit scenes through the editor API, which avoids hand-editing `.tscn`. Ask the user before installing any.
