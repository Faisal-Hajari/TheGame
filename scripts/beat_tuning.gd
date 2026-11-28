class_name BeatTuning
extends Resource
## Every tunable number for Beat Road. Saved as resources/beat_tuning.tres.

@export_group("Timing")
## Song tempo in beats per minute.
@export var bpm: float = 120.0
## How many beats before its hit time a target appears.
@export var approach_beats: float = 2.0
## |click - hit time| at or under this is Perfect (seconds).
@export var perfect_window: float = 0.045
## |click - hit time| at or under this is Good (seconds).
@export var good_window: float = 0.10
## Clicks within this but outside Good count as Miss; a note expires this long after its hit time.
@export var miss_window: float = 0.14
## Added to the click time to compensate for audio/input latency (seconds).
@export var input_offset: float = 0.0

@export_group("Targets")
@export var note_radius: float = 44.0
## Clicks count within note_radius * this.
@export var click_radius_scale: float = 1.2

@export_group("Run")
@export var hero_max_hp: int = 5
## Road step of the first enemy.
@export var first_enemy_step: int = 8
## Steps between consecutive enemies (random in this range).
@export var enemy_gap_min: int = 7
@export var enemy_gap_max: int = 12
## Keep enemies spawned at least this many steps ahead of the hero.
@export var spawn_ahead: int = 24
## HP of the first enemies.
@export var enemy_hp: int = 3
## Every this many enemies, new enemies get +1 HP.
@export var enemy_hp_growth_every: int = 4
## HP the hero regains for each defeated enemy (capped at hero_max_hp).
@export var heal_on_kill: int = 1
## Repeating note sequence during a fight: "attack", "block", or "choice"
## (an attack and a block target on the same beat, far apart).
@export var enemy_pattern: PackedStringArray = PackedStringArray(["attack", "block", "choice", "attack", "choice", "block"])
## Enemies within this many steps of the hero walk toward it.
@export var aggro_range: int = 10
## An approaching enemy moves one step every this many beats.
@export var enemy_walk_beats: int = 2
## Minimum distance between the two targets of a choice beat (px).
@export var choice_min_distance: float = 640.0
## Pixels per road step in the path view.
@export var step_px: float = 64.0

@export_group("Score")
@export var perfect_score: int = 300
@export var good_score: int = 100
