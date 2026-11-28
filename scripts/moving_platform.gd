extends AnimatableBody3D
## Glides back and forth between its start position and start + offset.
## AnimatableBody3D carries a standing CharacterBody3D along automatically.

@export var offset := Vector3(-10, 0, 0)
## Seconds for one trip in a single direction.
@export var travel_time := 3.0

var _start: Vector3
var _time := 0.0


func _ready() -> void:
	_start = position


func _physics_process(delta: float) -> void:
	_time += delta
	var weight := 0.5 - 0.5 * cos(_time * PI / travel_time)
	position = _start + offset * weight
