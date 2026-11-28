# Balance, difficulty and progression

## Put the numbers somewhere you can see them

All stats live in Resources (`EnemyStats`, `WeaponStats`, one `Tuning` resource for globals) or `@export` defaults. A balance pass then means reading and editing a handful of `.tres` files. When asked to balance, first gather every number into one table in the reply or in `docs/balance.md`.

## Quick math before playtesting

- **Time to kill (TTK)** = enemy HP ÷ player DPS. **Time to die (TTD)** = player HP ÷ incoming DPS. Most action games want TTK well below TTD for normal enemies; bosses close the gap.
- **Hits to kill** is easier to reason about than raw HP: design "basic enemy dies in 3 hits", then derive HP.
- **Economy**: income per minute vs. cost of the next meaningful purchase. Aim for a new choice every 1–3 minutes early on, stretching later.
- Write these as a small table and sanity-check extremes (best build, worst build, max level).

## Curves

| Curve | Formula | Use for |
|---|---|---|
| Linear | `base + k * level` | Small numbers the player reads (damage +1) |
| Polynomial | `base * level^p`, p≈1.5–2 | XP per level, costs |
| Exponential | `base * r^level`, r≈1.07–1.15 | Idle/incremental games; grows out of control fast elsewhere |
| Diminishing | `max * level / (level + k)` | Stats with a cap (crit chance, move speed) |

Implement curves as functions in a Resource or as a `Curve` resource exported in the inspector, not as hand-typed per-level tables, unless the designer wants to hand-tune each level.

## Spotting problems

- **Dominant strategy**: one option is best in every situation. Fix by giving it a cost, a counter, or a situation where it's bad.
- **Dead option**: never worth picking. Buff it into a niche or cut it.
- **Outliers**: compute value per cost for each item, weapon or upgrade; anything ±30% off the median needs a reason.
- **Progression walls / skips**: plot required vs. available power per level; flat spots are boring, cliffs cause quitting.
- **Difficulty spikes**: compare a level's demands with the previous one. Introduce one new threat at a time, in a safe place first, then combine.

## Difficulty complaints

- "Too hard": first check for unfair causes (no telegraph, input loss, unclear hitbox, long restart) and fix those before lowering numbers.
- Then adjust one lever at a time: enemy damage, enemy count, player HP, or checkpoint spacing. Note which in the playtest log.
- Consider assist options (more HP, slower game speed) instead of making the default easier, if the challenge is a pillar.
