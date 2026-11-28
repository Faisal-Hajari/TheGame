class_name RunState
extends RefCounted
## Rules of one endless run: hero HP, road progress, procedurally spawned
## enemies that approach, fights and choice beats. No nodes, so it is testable.
## See docs/features/choice-fights.md.

signal stepped(step: int)
signal enemy_spawned(enemy: int)
signal enemy_moved(enemy: int, pos: int)
signal engaged(enemy: int)
signal enemy_damaged(enemy: int, hp: int)
signal enemy_defeated(enemy: int)
signal hero_damaged(hp: int)
signal hero_healed(hp: int)
signal blocked
signal lost(reason: String)

enum Kind { TRAVEL, ATTACK, BLOCK }

var hero_hp: int
var step: int = 0
## Per-enemy data, indexed by spawn order. Arrays only grow.
var enemy_hp: Array[int] = []
var enemy_max_hp: Array[int] = []
## Step the enemy spawned on.
var enemy_start: Array[int] = []
## Current road step; decreases as the enemy approaches.
var enemy_pos: Array[int] = []
## Index of the enemy being fought, or -1 while travelling.
var active_enemy: int = -1
var enemies_defeated: int = 0
var finished: bool = false

var _tuning: BeatTuning
var _rng := RandomNumberGenerator.new()
var _pattern_index: int = 0
var _beats: int = 0


func _init(tuning: BeatTuning, rng_seed: int = 1) -> void:
	_tuning = tuning
	_rng.seed = rng_seed
	hero_hp = tuning.hero_max_hp
	_spawn_enemies()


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


## True if one more attack hit would defeat the active enemy.
func attack_would_kill() -> bool:
	return active_enemy >= 0 and enemy_hp[active_enemy] <= 1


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


## Applies a judged single target. hit = Perfect or Good.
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
					_defeat(enemy)
		Kind.BLOCK:
			if active_enemy < 0:
				return
			if hit:
				blocked.emit()
			else:
				_hurt_hero()


## Applies a choice beat where the player hit `picked` and left the other target.
## Picking attack still costs the missed block, unless the attack defeated the enemy.
func resolve_choice(picked: Kind) -> void:
	if finished:
		return
	if picked == Kind.ATTACK:
		resolve(Kind.ATTACK, true)
		resolve(Kind.BLOCK, false)   # no-op if the attack ended the fight
	else:
		resolve(Kind.BLOCK, true)


func _defeat(enemy: int) -> void:
	active_enemy = -1
	enemies_defeated += 1
	enemy_defeated.emit(enemy)
	if _tuning.heal_on_kill > 0 and hero_hp < _tuning.hero_max_hp:
		hero_hp = mini(_tuning.hero_max_hp, hero_hp + _tuning.heal_on_kill)
		hero_healed.emit(hero_hp)
	_check_engage()


func _hurt_hero() -> void:
	hero_hp -= 1
	hero_damaged.emit(hero_hp)
	if hero_hp <= 0:
		finished = true
		lost.emit("Defeated")


func _advance() -> void:
	if active_enemy >= 0 or _is_enemy_at(step + 1):
		return
	step += 1
	stepped.emit(step)
	_spawn_enemies()
	_check_engage()


## Keeps the road ahead populated: spawns enemies until the last one is spawn_ahead steps out.
func _spawn_enemies() -> void:
	while enemy_start.is_empty() or enemy_start[enemy_start.size() - 1] < step + _tuning.spawn_ahead:
		var at: int = _tuning.first_enemy_step
		if not enemy_start.is_empty():
			at = enemy_start[enemy_start.size() - 1] + _rng.randi_range(
					_tuning.enemy_gap_min, maxi(_tuning.enemy_gap_min, _tuning.enemy_gap_max))
		var index: int = enemy_start.size()
		var hp: int = _tuning.enemy_hp + index / maxi(1, _tuning.enemy_hp_growth_every)
		enemy_start.append(at)
		enemy_pos.append(at)
		enemy_hp.append(hp)
		enemy_max_hp.append(hp)
		enemy_spawned.emit(index)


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
