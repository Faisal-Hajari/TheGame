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
## Steps from the start to the flag.
@export var path_length: int = 36
## Step index each enemy stands on; the hero stops one step before it.
@export var enemy_steps: PackedInt32Array = PackedInt32Array([10, 20, 30])
@export var enemy_hp: int = 3
## Repeating note sequence during an encounter: "attack" or "block".
@export var enemy_pattern: PackedStringArray = PackedStringArray(["attack", "attack", "block", "attack", "block", "block"])
## Pixels per road step in the path view.
@export var step_px: float = 64.0

@export_group("Score")
@export var perfect_score: int = 300
@export var good_score: int = 100
