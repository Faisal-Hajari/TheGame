extends Area3D
## Spinning collectible. Counts toward the level total via the "coins" group.

@export var spin_speed := 2.5
@export var bob_height := 0.15

var _base_y := 0.0
var _time := 0.0


func _ready() -> void:
	_base_y = position.y
	_time = randf() * TAU
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	rotate_y(spin_speed * delta)
	position.y = _base_y + sin(_time * 2.0) * bob_height


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		Game.add_coin()
		queue_free()
