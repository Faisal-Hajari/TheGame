extends Node3D
## Level root: starts the level, drives the HUD and the run timer.

var _elapsed := 0.0

@onready var _coins_label: Label = $HUD/CoinsLabel
@onready var _time_label: Label = $HUD/TimeLabel
@onready var _message_label: Label = $HUD/MessageLabel


func _ready() -> void:
	Game.coins_changed.connect(_on_coins_changed)
	Game.level_won.connect(_on_level_won)
	Game.start_level(get_tree().get_nodes_in_group("coins").size())
	_message_label.hide()


func _process(delta: float) -> void:
	if not Game.won:
		_elapsed += delta
		_time_label.text = "Time: %.1f" % _elapsed


func _on_coins_changed(collected: int, total: int) -> void:
	_coins_label.text = "Coins: %d / %d" % [collected, total]


func _on_level_won() -> void:
	_message_label.text = "You win!\nCoins %d / %d  -  %.1f s\nPress R to play again" % [
		Game.collected, Game.total, _elapsed]
	_message_label.show()
