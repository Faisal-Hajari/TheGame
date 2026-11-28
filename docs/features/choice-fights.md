# Approaching enemies and choice beats

**What the player does and why:** enemies come toward you instead of waiting, and during fights some beats offer two targets far apart, so in that instant you must choose: attack (progress the fight, take the hit) or defend (stay safe, no progress). Serves pillar 2 (read at a glance) and adds a decision on top of pillar 1 (the beat is law).

## Rules
1. Enemies spawn procedurally: the first at `first_enemy_step`, then each `enemy_gap_min`-`enemy_gap_max` steps after the previous, keeping at least `spawn_ahead` steps of road populated ahead of the hero. Each has `enemy_hp + floor(index / enemy_hp_growth_every)` HP. Enemies do not move during the song intro.
   Each enemy starts on its spawn step. While no fight is active and the hero is within `aggro_range` steps of an enemy, that enemy walks 1 step toward the hero every `enemy_walk_beats` beats. It never walks into another enemy's step or the hero's step.
2. A fight starts as soon as an alive enemy is exactly one step ahead of the hero (whether the hero walked up or the enemy did). Only one fight at a time; other enemies freeze while a fight is active.
3. During a fight, note kinds follow the enemy pattern. Entries: `attack` (one attack target), `block` (one block target), `choice` (an attack target AND a block target with the same hit time).
4. Choice targets appear on opposite sides of the stage, at least `choice_min_distance` px apart, sides random per beat.
5. A choice is exclusive: the first target of the pair you hit is your pick; the other is removed at once and falls off the screen. Pick attack -> enemy -1, and the unpicked block counts as a missed block (hero -1) **unless that attack defeated the enemy**. Pick block -> no change. Pick neither -> the block expires as a miss (hero -1). The unpicked target does not count as a miss for combo or accuracy.
5b. Defeating an enemy heals the hero `heal_on_kill` HP (capped at max).
6. When a fight ends, pending fight targets turn back into one travel target per hit time.

## Tuning
| Knob | Default | Range | Category | Notes |
|---|---|---|---|---|
| `aggro_range` | 10 steps | 3-10 | feel | how far ahead enemies notice you |
| `enemy_walk_beats` | 2 beats | 1-4 | curve | 1 = enemies rush you |
| `choice_min_distance` | 640 px | 450-850 | gate | far enough that the choice feels like a commitment |
| `first_enemy_step` | 8 | 5-15 | curve | first fight comes quickly |
| `enemy_gap_min` / `enemy_gap_max` | 7 / 12 steps | 4-20 | curve | breathing room between fights |
| `enemy_hp_growth_every` | 4 enemies | 2-8 | curve | +1 enemy HP per this many enemies |
| `heal_on_kill` | 1 HP | 0-2 | curve | keeps long runs alive |
| `enemy_pattern` | attack, block, choice, attack, choice, block | - | curve | per-enemy patterns later |

## Done when
- Tests: enemy walks toward hero within range on beat ticks, not outside it, not during a fight, never through another enemy; engage on adjacency from either side; `next_kinds()` returns two kinds for `choice`; choice outcomes match rule 5.
- Autoplay (picks block unless its attack would kill) survives a long endless run; an idle run is defeated by the first enemy walking up to it.
- Playtest (human): is the choice readable in time? Does attacking while taking a hit feel like a fair trade?

## Out of scope
Different patterns per enemy type, enemies attacking from behind, more than two targets per beat.
