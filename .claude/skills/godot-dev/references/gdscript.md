# GDScript 4.7 reference for writing correct code

Sources: [style guide](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html), [GDScript basics](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_basics.html), [static typing](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html), [exports](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_exports.html), [upgrading to 4.x](https://docs.godotengine.org/en/4.7/tutorials/migrating/upgrading_to_godot_4.html).

## Godot 3 habits that break

| Godot 3 (wrong) | Godot 4.7 |
|---|---|
| `KinematicBody2D/3D`, `move_and_slide(vel, Vector2.UP)` | `CharacterBody2D/3D`; set `velocity`, call `move_and_slide()` (no args, returns bool) |
| `export var x = 1`, `onready var n = $N` | `@export var x: int = 1`, `@onready var n: Node2D = $N` |
| `yield(obj, "sig")` | `await obj.sig` |
| `connect("pressed", self, "_on_pressed")`, `emit_signal("hit", 1)` | `button.pressed.connect(_on_pressed)`, `hit.emit(1)`; extra args with `.bind(x)` |
| `setget set_x, get_x` | `var x: int:` with `get:` / `set(value):` blocks |
| `File.new()`, `Directory.new()` | `FileAccess.open(path, FileAccess.READ)`, `DirAccess.open(path)` |
| `TileMap` | `TileMapLayer` (one node per layer) |
| `deg2rad`, `rad2deg`, `rand_range`, `stepify` | `deg_to_rad`, `rad_to_deg`, `randf_range`/`randi_range`, `snapped` |
| `BUTTON_LEFT`, `KEY_*` scancodes in gameplay | `MOUSE_BUTTON_LEFT`; prefer Input Map actions |
| `set_shader_param` | `set_shader_parameter` |
| `instance()` | `instantiate()` |
| `Spatial`, `Position2D`, `Navigation2D`, `VisibilityNotifier2D` | `Node3D`, `Marker2D`, `NavigationAgent2D`/`NavigationRegion2D`, `VisibleOnScreenNotifier2D` |
| `get_tree().change_scene("...")` | `get_tree().change_scene_to_file("...")` / `change_scene_to_packed(ps)` |
| `PoolStringArray`, `rect_position`, `rect_size` | `PackedStringArray`, `position`, `size` |
| `OS.get_ticks_msec()` | `Time.get_ticks_msec()` |
| `tool` keyword | `@tool` annotation |

Mistakes that current models still make in 4.x code:
- Changing `monitoring`, `disabled` or adding/removing physics bodies inside a physics signal handler → use `set_deferred("monitoring", false)` / `call_deferred`.
- Untyped loop variables over literals that can't be inferred → `for d: Vector2i in [Vector2i.UP, Vector2i.DOWN]:`.
- Setters that touch child nodes run before `_ready` when the value is set from the scene → guard with `if not is_node_ready(): return` (and apply the value in `_ready`).
- `velocity * delta` passed into `move_and_slide` or stored in `velocity`; `velocity` is units per second.
- In 4.7, an override of a method with a typed return must end with an explicit `return`.

## File order

```gdscript
class_name Player          # only for types other scripts use by name
extends CharacterBody2D
## One-line doc comment.

signal health_changed(new_value: int)
signal died

enum State { IDLE, RUN, JUMP }

const MAX_FALL_SPEED := 900.0

@export var stats: PlayerStats
@export_range(0.0, 1000.0, 1.0, "suffix:px/s") var speed: float = 220.0

var state: State = State.IDLE
var _coyote_timer: float = 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	pass


func _physics_process(delta: float) -> void:
	pass


func take_damage(amount: int) -> void:
	pass


func _on_hurtbox_area_entered(area: Area2D) -> void:
	pass
```

Order: annotations like `@tool`, `class_name`, `extends`, doc comment, signals, enums, consts, static vars, `@export` vars, other vars, `@onready` vars, `_static_init`, static funcs, virtuals in order (`_init`, `_enter_tree`, `_ready`, `_process`, `_physics_process`, others), public methods, private methods, inner classes. Two blank lines between functions. Tabs for indentation. `and`/`or`/`not`. Floats as `1.0`, not `1.`.

Don't put `class_name` on an autoload script: the autoload name and the class name clash.

## Typing

- `:=` when the type is obvious on the same line; an explicit type otherwise (`@onready var bar: ProgressBar = $Bar`, since `$` can't be inferred).
- `Array[int]`, `Dictionary[String, int]` (both key and value types, `Variant` for untyped). No nested typed collections. Assign across element types with `.assign()`.
- Prefer `if node is Enemy:` over `node as Enemy` — `as` silently gives `null`.

## Syntax worth knowing

- Exports: `@export_range(min, max, step, "or_greater")`, `@export_enum("A", "B")`, `@export_flags_2d_physics`, `@export_file("*.json")`, `@export_multiline`, `@export_group("Movement")`, `@export_subgroup`, `@export_storage`, `@export_tool_button("Bake") var bake := _bake` (needs `@tool`). Export node references directly: `@export var target: Node2D`.
- Signals: `signal died(cause: String)`; `died.emit("fall")`; `enemy.died.connect(_on_enemy_died.bind(enemy))`; one-shot: `connect(f, CONNECT_ONE_SHOT)`. `await sig` returns null / the single arg / an Array of args. Don't connect the same signal both in the editor (`[connection]` in `.tscn`) and in code — the handler fires twice.
- Properties: `var hp: int = 3:` then indented `set(value): hp = clampi(value, 0, max_hp); health_changed.emit(hp)`.
- Lambdas: `var f := func(x: int) -> int: return x * 2`; `f.call(2)`. Captured locals are copied at creation.
- `match` with guards: `[var x, var y] when x == y:`. `1` does not match `1.0`.
- `super()` / `super.method()`.
- 4.5+: variadic `func log(msg: String, ...args)`; `@abstract class_name Weapon` with `@abstract func fire() -> void` (no body).
- Timers in code: `await get_tree().create_timer(0.2).timeout`. Tweens: `create_tween().tween_property(node, "modulate:a", 0.0, 0.3)`; 4.7 adds `tween_await(signal)`.
- Traits are **not** in 4.7; don't write trait syntax.

## Movement templates

```gdscript
# 2D platformer
func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	var dir := Input.get_axis("move_left", "move_right")
	velocity.x = move_toward(velocity.x, dir * speed, accel * delta)
	move_and_slide()

# Top-down
func _physics_process(_delta: float) -> void:
	velocity = Input.get_vector("move_left", "move_right", "move_up", "move_down") * speed
	move_and_slide()
```

`_process` runs once per rendered frame (visuals, UI); `_physics_process` runs at a fixed 60 Hz by default (movement, collisions). One-off presses can also be handled as events in `_unhandled_input(event)` with `event.is_action_pressed("pause")`.
