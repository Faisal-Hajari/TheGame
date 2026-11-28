extends Node
## Global game state: coin count and win state. Registered as the "Game" autoload.

signal coins_changed(collected: int, total: int)
signal level_won

var collected := 0
var total := 0
var won := false


func start_level(total_coins: int) -> void:
	collected = 0
	total = total_coins
	won = false
	coins_changed.emit(collected, total)


func add_coin() -> void:
	collected += 1
	coins_changed.emit(collected, total)


func win() -> void:
	if won:
		return
	won = true
	level_won.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		get_tree().reload_current_scene()
