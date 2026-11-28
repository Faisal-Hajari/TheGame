extends Area3D
## End-of-level flag. Touching it wins the level.


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		Game.win()
