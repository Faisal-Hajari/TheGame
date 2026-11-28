# Approaching enemies and choice beats

**What the player does and why:** enemies come toward you instead of waiting, and during fights some beats offer two targets far apart, so in that instant you must choose: attack (progress the fight, take the hit) or defend (stay safe, no progress). Serves pillar 2 (read at a glance) and adds a decision on top of pillar 1 (the beat is law).

## Rules
1. Each enemy starts on its road step (`enemy_steps`). While no fight is active and the hero is within `aggro_range` steps of an enemy, that enemy walks 1 step toward the hero every `enemy_walk_beats` beats. It never walks into another enemy's step or the hero's step.
2. A fight starts as soon as an alive enemy is exactly one step ahead of the hero (whether the hero walked up or the enemy did). Only one fight at a time; other enemies freeze while a fight is active.
3. During a fight, note kinds follow the enemy pattern. Entries: `attack` (one attack target), `block` (one block target), `choice` (an attack target AND a block target with the same hit time).
4. Choice targets appear on opposite sides of the stage, at least `choice_min_distance` px apart, sides random per beat.
5. Each target is judged on its own with the existing rules: hit attack = enemy -1 HP; missed block = hero -1 HP; missed attack = nothing; hit block = nothing. So on a choice beat: pick attack -> enemy -1 and hero -1; pick block -> no change; hit both (fast flick) -> enemy -1 only; hit neither -> hero -1.
6. When a fight ends, pending fight targets turn back into one travel target per hit time.

## Tuning
| Knob | Default | Range | Category | Notes |
|---|---|---|---|---|
| `aggro_range` | 6 steps | 3-10 | feel | how far ahead enemies notice you |
| `enemy_walk_beats` | 2 beats | 1-4 | curve | 1 = enemies rush you |
| `choice_min_distance` | 640 px | 450-850 | gate | below ~450 a flick hits both too easily |
| `enemy_pattern` | attack, block, choice, attack, choice, block | - | curve | per-enemy patterns later |

## Done when
- Tests: enemy walks toward hero within range on beat ticks, not outside it, not during a fight, never through another enemy; engage on adjacency from either side; `next_kinds()` returns two kinds for `choice`; choice outcomes match rule 5.
- Autoplay still clears the road; an idle run still runs out of time... or, now that enemies approach, an idle run may lose to an enemy (both are valid losses).
- Playtest (human): is the choice readable in time? Does attacking while taking a hit feel like a fair trade?

## Out of scope
Different patterns per enemy type, enemies attacking from behind, more than two targets per beat.
