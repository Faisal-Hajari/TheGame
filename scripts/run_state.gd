class_name RunState
extends RefCounted
## Rules of one run: hero HP, road progress, enemies. No nodes, so it is testable.

signal stepped(step: int)
signal engaged(enemy: int)
signal enemy_damaged(enemy: int, hp: int)
signal enemy_defeated(enemy: int)
signal hero_damaged(hp: int)
signal blocked
signal won
signal lost(reason: String)

enum Kind { TRAVEL, ATTACK, BLOCK }

var hero_hp: int
var step: int = 0
## Remaining HP per enemy, same order as tuning.enemy_steps.
var enemy_hp: Array[int] = []
## Index of the enemy being fought, or -1 while travelling.
var active_enemy: int = -1
var finished: bool = false

var _tuning: BeatTuning
var _pattern_index: int = 0


func _init(tuning: BeatTuning) -> void:
	_tuning = tuning
	hero_hp = tuning.hero_max_hp
	for i: int in tuning.enemy_steps.size():
		enemy_hp.append(tuning.enemy_hp)


func is_enemy_alive(enemy: int) -> bool:
	return enemy_hp[enemy] > 0


## Kind for the next note to spawn: travel, or the active enemy's pattern.
func next_kind() -> Kind:
	if active_enemy < 0:
		return Kind.TRAVEL
	var pattern: PackedStringArray = _tuning.enemy_pattern
	var entry: String = pattern[_pattern_index % pattern.size()]
	_pattern_index += 1
	return Kind.BLOCK if entry == "block" else Kind.ATTACK


## Applies a judged note. hit = Perfect or Good.
func resolve(kind: Kind, hit: bool) -> void:
	if finished:
		return
	match kind:
		Kind.TRAVEL:
			if hit:
				_advance()
		Kind.ATTACK:
			if hit and active_enemy >= 0:
				var enemy: int = active_enemy
				enemy_hp[enemy] -= 1
				enemy_damaged.emit(enemy, enemy_hp[enemy])
				if enemy_hp[enemy] <= 0:
					active_enemy = -1
					enemy_defeated.emit(enemy)
		Kind.BLOCK:
			if active_enemy < 0:
				return
			if hit:
				blocked.emit()
			else:
				hero_hp -= 1
				hero_damaged.emit(hero_hp)
				if hero_hp <= 0:
					finished = true
					lost.emit("Defeated")


## The song ended before the flag.
func time_up() -> void:
	if finished:
		return
	finished = true
	lost.emit("Out of time")


func _advance() -> void:
	if active_enemy >= 0:
		return
	step += 1
	stepped.emit(step)
	if step >= _tuning.path_length:
		finished = true
		won.emit()
		return
	for i: int in _tuning.enemy_steps.size():
		if is_enemy_alive(i) and _tuning.enemy_steps[i] == step + 1:
			active_enemy = i
			_pattern_index = 0
			engaged.emit(i)
			return
