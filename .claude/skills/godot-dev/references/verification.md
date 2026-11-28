# Verifying Godot changes

Sources: [command line tutorial](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html), [Godot headless exit-0 traps (forum, 4.4–4.7.2)](https://forum.godotengine.org/t/things-that-exit-0-in-godot-4-headless-even-though-they-failed-measured-reproducible/145990), [GUT CLI](https://gut.readthedocs.io/en/latest/Command-Line.html), [gdUnit4 CLI](https://godot-gdunit-labs.github.io/gdUnit4/latest/advanced_testing/cmd/). Behaviour below was checked against Godot 4.7.2 on this machine.

## What `scripts/verify.sh` does and why

| Step | Command | Why it's needed |
|---|---|---|
| Import | `--headless --path . --import` | Registers `class_name` types and UIDs. Skipping it on a fresh checkout gives false "Could not find type" errors. It does **not** report script syntax errors. |
| Compile | `-s check_scripts.gd` (loads every `.gd` outside `addons/`) | `--check-only -s file.gd` reports false "Identifier not found" for autoload names, so the script loads files after autoloads exist. Prints `CHECKED n scripts`. |
| Run | `--headless --path . [--scene res://x.tscn] --quit-after N` | Catches runtime errors in `_ready`/`_process`. Exit code is 0 even when errors print, so the script greps for `SCRIPT ERROR`, `ERROR:`, `Parse Error`, `Failed to load`. A scene whose script failed to parse still "runs" as a bare node. |
| Tests | GUT if `addons/gut/` exists, else each `tests/**/test_*.gd` as a SceneTree script | Logic checks; exit code must be 0. |

Options: `--path DIR`, `--scene res://…`, `--frames N` (default 120 ≈ 2 s at 60 Hz; raise it for things that happen later), `--no-run`, `--no-tests`. Set `GODOT=` to use a different binary.

Other traps:
- Unknown CLI flags are silently ignored; a typo means the check you wanted didn't run.
- `--headless` disables rendering; screenshots from it are blank. Use `scripts/capture.sh`, which renders with a window.
- A run that only lasts a few frames won't reach code behind timers or input. To exercise gameplay, write a test that drives it (below) or a temporary debug scene, and delete it afterward.
- Warnings (`WARNING:`) don't fail verification but often point at real bugs (unused signals, integer division, shadowed variables). Read them.

## Tests

Without a framework — a SceneTree script in `tests/`, named `test_*.gd`:

```gdscript
extends SceneTree

var _failures := 0


func _initialize() -> void:
	_test_damage_clamps_at_zero()
	_test_level_up_threshold()
	print("tests done, failures: ", _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: ", msg)


func _test_damage_clamps_at_zero() -> void:
	var health := Health.new()   # a class_name script extending RefCounted or Resource
	health.max_hp = 3
	health.reset()
	health.take_damage(10)
	_check(health.hp == 0, "hp should clamp at 0, got %d" % health.hp)
```

Nodes you create with `.new()` in a test must be `free()`d (or added to `root`, which frees them on quit); RefCounted/Resource objects free themselves.

Testing a scene (verified on 4.7.2; call it as `await _test_player_moves()` from `_initialize`):

```gdscript
func _test_player_moves() -> void:
	var player := (load("res://scenes/player.tscn") as PackedScene).instantiate() as Player
	root.add_child(player)
	await process_frame          # _ready has NOT run yet right after add_child here
	Input.action_press("move_right")
	for i in 10:
		await physics_frame
	Input.action_release("move_right")
	_check(player.velocity.x > 0.0, "player should move right, vx=%f" % player.velocity.x)
```

Input actions must exist (in `project.godot` or registered in `_ready`) or `action_press` errors. Key and action input work headless; simulated mouse clicks may not.

Keep gameplay rules in plain functions or Resources so they are testable without a running scene.

With a framework (ask the user before adding an addon):
- **GUT 9.x** (`addons/gut/`): tests `extends GutTest`, `func test_x(): assert_eq(a, b)`. CLI: `godot_console --headless -d --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit` (exit 1 on failure). `verify.sh` runs this automatically when GUT is installed. GUT can print "All tests passed" while a test script failed to load — `verify.sh` greps for that.
- **gdUnit4** (`addons/gdUnit4/`): suites `extends GdUnitTestSuite`. Run `addons/gdUnit4/runtest.cmd -a res://tests` with `GODOT_BIN` set; exit 0 pass, 100 failures. Some versions refuse headless mode without `--ignoreHeadlessMode`.

Use one framework, not both.

## Looking at the game

`scripts/capture.sh OUT_DIR [--scene res://x.tscn] [--frames N] [--every K]` runs with `--write-movie` at a fixed 60 fps and keeps the last frame (or every K-th). Read the PNGs. Frame size follows the project's viewport size. Useful for: UI layout, things off-screen, camera framing, z-order, wrong textures. To see collision shapes, run Godot with `--debug-collisions` (add it to the args in the script temporarily) or draw debug rects in `_draw()`.

Useful flags for one-off runs: `--debug-collisions`, `--debug-navigation`, `--print-fps`, `--verbose`, `--log-file path`, `--fixed-fps 60`, `--time-scale 2`.
