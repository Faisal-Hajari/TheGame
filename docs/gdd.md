# Beat Road

**One-liner:** Rhythm game where you click pop-up targets on the beat to march a hero left to right, fighting enemies that change what the notes mean.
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
| Encounter | Hero stops one step before an enemy; notes switch to that enemy's pattern until it dies | 2 |
| Attack note (red X) | Hit: enemy loses 1 HP. Miss: nothing happens to you | 2 |
| Block note (gold shield) | Hit: you block. **Miss: the enemy hits you (-1 HP)** | 1, 2 |
| Enemy pattern | Each enemy cycles a fixed, learnable attack/block sequence | 1 |

## Win / lose / restart
- Win: reach the flag at the end of the road.
- Lose: hero HP reaches 0, or the song ends before you reach the flag.
- Restart: click on the result screen; back in the song immediately (< 1 s).

## Content (vertical slice)
1 generated song (120 BPM, 64 s), road of 36 steps, 3 basic enemies (3 HP) at steps 10, 20, 30.

## Art & audio direction
Dark night-purple stage, bright saturated note colors, flat shapes. Music is synthesized in code (drums, bass, arpeggio) so the beat grid is exact; real songs come later.

## Open questions
- Is clicking every beat in the chorus too dense for aiming? (fun test)
- Do players notice block notes need priority over attack notes?
- Audio latency differs per machine: needs an offset calibration screen.

## Ideas / later
- Latency calibration screen; more songs loaded from files with BPM + offset.
- Enemy types: armored (only Perfect damages), fast (half-beat notes), healer.
- Hold / drag notes; shop between songs.
