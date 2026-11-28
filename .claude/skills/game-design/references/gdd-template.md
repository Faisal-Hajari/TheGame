# docs/gdd.md template

Keep it to one screen. Short lines beat paragraphs. Update it when decisions change; a stale doc misleads every later session.

```markdown
# <Working title>

**One-liner:** <Genre> where you <core verb> to <goal>, <twist>.
**Player fantasy:** You are a <who> who <does what>.
**Platform / input:** <PC, keyboard+mouse / gamepad>  **Session:** <e.g. 5–15 min runs>
**Scope:** <jam / month / ...>  **Engine:** Godot 4.7, 2D|3D, <resolution, e.g. 640x360 pixel art>

## Pillars (max 3)
1. <Feeling or quality every feature must serve, e.g. "Every death is the player's fault">
2. ...
3. ...

## Core loop
<Verb> → <reward/feedback> → <choice/upgrade> → back to <verb>.
Moment-to-moment (seconds): ...
Session (minutes): ...
Long-term (across sessions), if any: ...

## Mechanics
| Mechanic | What it does | Pillar |
|---|---|---|

## Win / lose / restart
- Win: ...
- Lose: ...
- Restart: how fast the player is back in action (aim for under 2 s).

## Content (vertical slice)
Levels: 1. Enemies: 1–2 types. Items/upgrades: ...

## Art & audio direction
Style in one line and a placeholder plan; the numbers live in docs/art-direction.md (game-assets skill).

## Open questions
- ...

## Ideas / later
- ...
```

## Notes on filling it in

- **Pillars** are tie-breakers. "Fun" or "good graphics" are not pillars; "tense resource scarcity" or "readable at a glance" are.
- **Core loop**: if you can't write it in one line with a verb, the design isn't ready to build.
- **Restart time** matters more than almost anything else for action games; specify it.
- Note risky assumptions under Open questions and plan the roadmap so the riskiest one is tested first.
