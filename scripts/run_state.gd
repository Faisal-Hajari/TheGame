class_name RunState
extends RefCounted
## Rules of one run: hero HP, road progress, approaching enemies, fights.
## No nodes, so it is testable. See docs/features/choice-fights.md.

signal stepped(step: int)
signal enemy_moved(enemy: int, pos: int)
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
## Current road step of each enemy; starts at tuning.enemy_steps and decreases as it approaches.
var enemy_pos: Array[int] = []
## Index of the enemy being fought, or -1 while travelling.
var active_enemy: int = -1
var finished: bool = false

var _tuning: BeatTuning
var _pattern_index: int = 0
var _beats: int = 0


func _init(tuning: BeatTuning) -> void:
	_tuning = tuning
	hero_hp = tuning.hero_max_hp
	for i: int in tuning.enemy_steps.size():
		enemy_hp.append(tuning.enemy_hp)
		enemy_pos.append(tuning.enemy_steps[i])


func is_enemy_alive(enemy: int) -> bool:
	return enemy_hp[enemy] > 0


## True when the enemy is alive, not fighting, and close enough to be walking toward the hero.
func is_enemy_approaching(enemy: int) -> bool:
	return (active_enemy < 0 and is_enemy_alive(enemy)
			and enemy_pos[enemy] - step <= _tuning.aggro_range and enemy_pos[enemy] > step + 1)


## Kinds for the next beat's targets: [TRAVEL], [ATTACK], [BLOCK] or, for a choice beat, [ATTACK, BLOCK].
func next_kinds() -> Array[Kind]:
	if active_enemy < 0:
		return [Kind.TRAVEL]
	var pattern: PackedStringArray = _tuning.enemy_pattern
	var entry: String = pattern[_pattern_index % pattern.size()]
	_pattern_index += 1
	match entry:
		"block":
			return [Kind.BLOCK]
		"choice":
			return [Kind.ATTACK, Kind.BLOCK]
		_:
			return [Kind.ATTACK]


## Call once per song beat. Moves approaching enemies toward the hero.
func on_beat() -> void:
	if finished or active_enemy >= 0:
		return
	_beats += 1
	if _beats % maxi(1, _tuning.enemy_walk_beats) != 0:
		return
	for i: int in enemy_pos.size():
		if not is_enemy_approaching(i):
			continue
		var target: int = enemy_pos[i] - 1
		if _is_enemy_at(target):
			continue
		enemy_pos[i] = target
		enemy_moved.emit(i, target)
	_check_engage()


## Applies a judged target. hit = Perfect or Good.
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
					_check_engage()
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
	if active_enemy >= 0 or _is_enemy_at(step + 1):
		return
	step += 1
	stepped.emit(step)
	if step >= _tuning.path_length:
		finished = true
		won.emit()
		return
	_check_engage()


func _is_enemy_at(pos: int) -> bool:
	for i: int in enemy_pos.size():
		if is_enemy_alive(i) and enemy_pos[i] == pos:
			return true
	return false


func _check_engage() -> void:
	if active_enemy >= 0 or finished:
		return
	for i: int in enemy_pos.size():
		if is_enemy_alive(i) and enemy_pos[i] == step + 1:
			active_enemy = i
			_pattern_index = 0
			engaged.emit(i)
			return
