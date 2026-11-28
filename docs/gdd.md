# Beat Road

**One-liner:** Rhythm game where you click pop-up targets on the beat to march a hero left to right, fighting enemies that change what the notes mean.
**Mode:** endless. The road, enemies and notes are generated forever; the run ends when your HP hits 0.
**Player fantasy:** You are the drummer driving a tiny hero forward; your rhythm is their footsteps, sword and shield.
**Platform / input:** PC, **mouse only** (left or right click)  **Session:** ~1 min song, instant retry
**Scope:** vertical slice first, then more songs/enemies  **Engine:** Godot 4.7, 2D, 1280x720, shapes-only placeholder art

## Pillars
1. **The beat is law** - every action lands on the beat; visuals and audio share one clock; timing windows are fair and tunable.
2. **Read at a glance** - a note's color and icon tell you what it does before you think: green arrow = walk, red X = attack, gold shield = block.
3. **Momentum** - every good hit visibly moves the hero; a failed run restarts with one click.

## Core loop
Read the target -> aim and click on the beat -> hero walks/strikes/blocks -> next target.
Moment-to-moment (0.5-1 s): a ring closes on a target; click it as the ring meets the edge.
Session (~1 min): travel the road, beat 3 enemies on the way, reach the flag before the song ends.

## Mechanics
| Mechanic | What it does | Pillar |
|---|---|---|
| Pop-up target | Appears 2 beats early with a shrinking approach ring; judged Perfect / Good / Miss by click time and position | 1, 2 |
| Travel note (green arrow) | Hit: hero steps forward 1 step. Miss: combo breaks, no step | 3 |
| Approaching enemies | Enemies within `aggro_range` steps walk toward the hero on the beat; a fight starts when one is adjacent | 3 |
| Encounter | Notes switch to that enemy's pattern until it dies; other enemies freeze | 2 |
| Choice beat | Attack and block targets on the same beat, far apart; the first one you hit is your pick and the other drops. Pick attack: enemy -1 and you take the hit, unless that attack kills the enemy. Pick block: safe, no progress. Pick neither: you take the hit | 1, 2 |
| Missed target | Falls off the screen (gravity + spin) so a miss is unmistakable | 2 |
| Attack note (red X) | Hit: enemy loses 1 HP. Miss: nothing happens to you | 2 |
| Block note (gold shield) | Hit: you block. **Miss: the enemy hits you (-1 HP)** | 1, 2 |
| Enemy pattern | Each enemy cycles a fixed, learnable attack/block/choice sequence | 1 |

Details: [features/choice-fights.md](features/choice-fights.md).

## Win / lose / restart
- No win: go as far as you can. Score, distance (steps) and enemies defeated; best distance and score are saved.
- Lose: hero HP reaches 0. Defeating an enemy heals 1 HP (up to max).
- Restart: click on the result screen; back in the song immediately (< 1 s).

## Content (vertical slice)
1 generated song (120 BPM): a 2-bar intro, then a 28-bar loop (verse, chorus, break, chorus) repeated forever. Each loop is a different variation (key, chord progression, drum and bass patterns, arpeggio style, a new lead melody); 8 variations (~7.5 min) are rendered, then they cycle. Section layout stays fixed, so the note chart is unaffected. Endless road; enemies spawn procedurally 7-12 steps apart ahead of the hero, gaining +1 HP every 4 enemies.

## Art & audio direction
Hand-drawn storybook cartoon drawn in code: thick ink outlines, chunky cute original characters (drummer critter hero, grumpy horned beasts), dusky plum world with candle glow. See [art-direction.md](art-direction.md). Music is synthesized in code (drums, bass, arpeggio) so the beat grid is exact; real songs come later.

## Open questions
- Is clicking every beat in the chorus too dense for aiming? (fun test)
- Do players notice block notes need priority over attack notes?
- Audio latency differs per machine: needs an offset calibration screen.

## Ideas / later
- Latency calibration screen; more songs loaded from files with BPM + offset.
- Enemy types: armored (only Perfect damages), fast (half-beat notes), healer.
- Hold / drag notes; shop between songs.
