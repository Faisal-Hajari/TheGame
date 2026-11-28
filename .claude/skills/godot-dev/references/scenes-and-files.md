# Scenes, resources and project files

Sources: [scene organization](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html), [scenes vs scripts](https://docs.godotengine.org/en/stable/tutorials/best_practices/scenes_versus_scripts.html), [autoloads vs regular nodes](https://docs.godotengine.org/en/stable/tutorials/best_practices/autoloads_versus_regular_nodes.html), [TSCN format](https://docs.godotengine.org/en/stable/engine_details/file_formats/tscn.html), [UID changes in 4.4](https://godotengine.org/article/uid-changes-coming-to-godot-4-4/).

## Scene architecture

- Each scene works on its own: it gets what it needs from its parent (exported node refs, a method call, a Callable) and reports out through signals. A scene that needs something from outside should say so with `_get_configuration_warnings()` in a `@tool` script.
- Suggested top level: `Main` (`main.gd`) → `World` (Node2D/Node3D; swap levels as children) + `HUD` (CanvasLayer/Control).
- Scenes for game things (player, enemy, level, menu). `class_name` scripts for reusable behaviour and data types.
- Composition over inheritance: small component nodes (`Hurtbox`, `Health`, `StateMachine`) attached to a scene beat deep `extends` chains.
- Autoload only a service that owns its own data and is needed everywhere: `SaveGame`, `Audio`, `SceneLoader`, maybe `Events` (a signal bus). Not "GameManager does everything".
- Spawning: `const BULLET := preload("res://scenes/bullet.tscn")`, `var b := BULLET.instantiate() as Bullet`, set its properties, then `add_child(b)`. When spawning inside a physics callback, `add_child.call_deferred(b)`.
- Groups (`add_to_group("enemies")`, `get_tree().get_nodes_in_group(...)`) for broadcast-style queries.

## Data as Resources

```gdscript
class_name EnemyStats
extends Resource

@export var max_hp: int = 3
@export var speed: float = 80.0
@export var contact_damage: int = 1
```

Save instances as `.tres` (e.g. `data/enemies/slime.tres`) and export them on the scene: `@export var stats: EnemyStats`. Resources loaded from disk are shared; call `stats.duplicate()` before mutating per-instance state.

A hand-written `.tres`:
```
[gd_resource type="Resource" script_class="EnemyStats" format=3]

[ext_resource type="Script" path="res://scripts/enemy_stats.gd" id="1"]

[resource]
script = ExtResource("1")
max_hp = 3
speed = 80.0
```

## Writing `.tscn` by hand

Prefer building complex trees in code (`_ready` creating nodes) or keeping `.tscn` small. When you write one:

```
[gd_scene format=3]

[ext_resource type="Script" path="res://scripts/player.gd" id="1_player"]
[ext_resource type="Texture2D" path="res://assets/sprites/player.png" id="2_tex"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_body"]
size = Vector2(14, 22)

[node name="Player" type="CharacterBody2D"]
script = ExtResource("1_player")

[node name="Sprite2D" type="Sprite2D" parent="."]
texture = ExtResource("2_tex")

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("RectangleShape2D_body")

[node name="Hurtbox" type="Area2D" parent="."]

[node name="Shape" type="CollisionShape2D" parent="Hurtbox"]
shape = SubResource("RectangleShape2D_body")

[connection signal="area_entered" from="Hurtbox" to="." method="_on_hurtbox_area_entered"]
```

- Section order: header, `ext_resource`, `sub_resource` (each after any it references), `node`, `connection`.
- Exactly one root node (no `parent`); direct children use `parent="."`, deeper ones a path (`parent="Hurtbox"`).
- `id`s must be unique within the file and match their `ExtResource("…")`/`SubResource("…")` uses.
- Omit `uid=` and `unique_id=` when writing new files; Godot fills them in on the next editor save or `--import`. A wrong `uid` is worse than none — if Godot warns about an invalid UID, delete that `uid="…"` attribute.
- `load_steps` is deprecated (pre-4.6); don't add it.
- Instance another scene: `[ext_resource type="PackedScene" path="res://scenes/enemy.tscn" id="3"]` then `[node name="Enemy" parent="." instance=ExtResource("3")]`.
- After writing, run `verify.sh --scene` on that scene; a broken `.tscn` fails to load there.

## `.uid` sidecar files (4.4+)

Every `.gd` and `.gdshader` has a `name.gd.uid` next to it. Commit them. When moving or renaming a script outside the editor, move its `.uid` with it (`git mv a.gd b.gd && git mv a.gd.uid b.gd.uid`); delete both together. Never invent `.uid` content — run `godot_console --headless --path . --import` to generate missing ones.

## `project.godot`

Edited by hand only for small, known keys. Input actions:

```
[input]

jump={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":32,"key_label":0,"unicode":32,"location":0,"echo":false,"script":null)
]
}
```

That format is verbose and easy to break. A simpler, safe alternative is registering actions at startup in an autoload or `main.gd`:

```gdscript
func _register_action(action: StringName, keys: Array[Key]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)
```

Autoloads: `[autoload]` then `Audio="*res://scripts/audio.gd"` (`*` = instantiate as a node). Window size: `[display]` `window/size/viewport_width=640`, `window/size/viewport_height=360`, plus `window/stretch/mode="canvas_items"` for pixel art.

Paths in exported builds are case-sensitive even on Windows; keep `res://` paths exactly matching file names.
