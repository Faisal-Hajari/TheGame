---
name: game-design
description: Turns a game idea into something buildable and keeps it fun and in scope - a one-page design doc in docs/, a core loop, a vertical-slice plan cut into small playable steps, tuning tables with defaults and ranges, game-feel passes (coyote time, input buffering, hit-stop, screen shake, easing), balance checks and playtest notes. Use whenever the user pitches or changes a game idea, mechanic, level, enemy, progression or economy; asks "what should I build next", "is this fun", "make it feel better", "it's too hard/easy"; or before implementing a feature nobody has specified yet. Complements godot-dev, which writes and verifies the Godot code, and game-assets, which makes the art and audio; this skill decides what to build and with which numbers.
---

# Game design

Design docs live in `docs/` as Markdown and are the source of truth: code that disagrees with them is a bug in one or the other, so fix whichever is wrong and keep them in sync. The user owns the vision. Propose and ask on taste questions (theme, tone, genre twists), and decide on craft questions yourself (numbers, order of work, juice).

Designs must be original. Genres and familiar mechanics are fine; recreating a specific existing game's name, characters, levels, art or look is not.

## New game or big change

1. **Pitch.** Ask only for what's missing: genre, player fantasy ("you are a ___ who ___"), platform and input, session length, and a rough size (game jam weekend, month, longer). Don't ask more than three questions at once.
2. **Write `docs/gdd.md`** from [gdd-template.md](references/gdd-template.md). One page. The core loop and the three pillars matter most; everything else can be one line.
3. **Plan the vertical slice** in `docs/roadmap.md`: the smallest version where the core loop is playable start to finish (one level, one enemy type, win and lose states, restart). Cut it into steps that each take one implement-and-verify loop and leave the game runnable. Put the "fun test" early: the step after which a human can judge whether the core verb feels good.
4. Hand each step to the `godot-dev` skill with its spec and tuning table.

## A single feature or mechanic

Write a short spec in `docs/features/<name>.md` (or a section of `gdd.md` if it's small):

- **What the player does and why** — which pillar it serves. If it serves none, push back.
- **Rules** — exact, testable statements ("Dash covers 96 px in 0.15 s; 0.6 s cooldown; invulnerable for the first 0.1 s").
- **Tuning table**:

  | Knob | Default | Range | Category | Notes |
  |---|---|---|---|---|
  | `dash_distance` | 96 px | 64–160 | feel | longer feels floaty |
  | `dash_cooldown` | 0.6 s | 0.3–1.2 | gate | below 0.3 trivialises spacing |

  Categories: **feel** (moment-to-moment response), **curve** (how values grow over time), **gate** (limits that stop exploits or pace progress). Every knob becomes an `@export` var or a Resource field so it can be tuned without touching code.
- **Done when** — observable checks for `godot-dev` (testable rules) and what the human should judge in a playtest.
- **Out of scope** — what this feature deliberately doesn't do yet.

## Scope control

- One new mechanic at a time; finish (playable, verified) before starting another.
- When the user adds ideas mid-build, put them in an "Ideas / later" list in `docs/roadmap.md` instead of building them, unless they replace something.
- Prefer depth over breadth: a second use of an existing mechanic beats a new mechanic.
- Placeholder art (colored rectangles, `ColorRect`, `Polygon2D`, primitive meshes, built-in fonts) until the loop is fun. Don't block on assets; when real art is due, use the `game-assets` skill.
- If the slice isn't fun with placeholders, fix the design, not the polish.

## Making it feel good

When the user says it feels stiff, floaty, unresponsive or flat, or once a mechanic works, do a game-feel pass using [game-feel.md](references/game-feel.md). Change one variable at a time and say which, so the playtest can tell what helped.

## Difficulty and balance

Use [balance.md](references/balance.md) for progression curves, economies, enemy stats and difficulty complaints. Keep all numbers in data (`.tres` Resources or one tuning Resource), not scattered literals, so a balance pass is a data edit.

## Playtests

Claude can verify that rules work, but not that the game is fun. After each slice, ask the user to play and record their notes in `docs/playtests.md` as date, build/step, what they tried, what felt good or bad, and the changes decided. Before writing questions, read the previous notes, and ask about specific moments ("Did the second jump feel late?") rather than "Did you like it?".
