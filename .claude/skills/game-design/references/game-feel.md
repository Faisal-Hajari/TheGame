# Game feel pass

Starting values below are typical defaults for 60 Hz action games. Treat them as a first guess for a playtest, not truth. Change one knob per iteration, keep effects cosmetic (they never change the simulation's outcome), and make each one an `@export` so it can be tuned.

## Responsiveness (do these first)

| Technique | What it fixes | Start value |
|---|---|---|
| Coyote time | "I pressed jump and didn't jump" just after leaving a ledge | 0.08–0.12 s |
| Jump buffer | Jump pressed slightly before landing is lost | 0.10–0.15 s |
| Variable jump height | No control over jump arc | On release while rising: `velocity.y *= 0.5` |
| Higher fall gravity | Floaty jumps | 1.5–2.5× gravity when falling or after release |
| Max fall speed | Falls too fast to react | Clamp at ~1.5–2× jump speed |
| Acceleration / friction | Ice-skating or robotic movement | Reach top speed in 0.05–0.15 s; stop in 0.05–0.1 s on the ground; less control in the air (≈50–80%) |
| Input buffering for attacks / dashes | Inputs eaten during animations | Queue 1 input for ~0.15 s |
| Corner correction | Bonking the head on a ledge corner by 2 px | Nudge the player up to ~4 px sideways |

Implementation tip: coyote time and jump buffer are just timers decremented in `_physics_process`:

```gdscript
if is_on_floor(): _coyote = coyote_time
else: _coyote -= delta
if Input.is_action_just_pressed("jump"): _buffer = jump_buffer_time
else: _buffer -= delta
if _buffer > 0.0 and _coyote > 0.0:
	velocity.y = jump_velocity
	_buffer = 0.0
	_coyote = 0.0
```

## Impact and feedback ("juice")

| Technique | Start value | Notes |
|---|---|---|
| Hit-stop (freeze frames) | 0.03–0.08 s light, up to 0.15 s heavy | Pause the attacker and the victim, or set `Engine.time_scale` to ~0.05 briefly; restore with a real-time timer (`create_timer(t, true, false, true)` ignores time scale) |
| Screen shake | Trauma 0–1, offset = max_offset × trauma², max 4–8 px (2D), decays ~1.5/s | Use noise, not pure random; **add a setting to turn it off** (accessibility) |
| Flash on hit | White flash 0.05–0.1 s | `modulate` or a shader parameter |
| Knockback | 100–300 px/s, decays over 0.1–0.2 s | Gives hits weight and spacing |
| Squash & stretch | Scale 1.2/0.8 on jump/land, ease back over 0.1–0.15 s | Tween the sprite, not the physics body |
| Particles | Small burst on land, hit, pickup, death | One-shot `GPUParticles2D`/`CPUParticles2D` |
| Sound | Every player action and every hit has a sound; vary pitch ±5–10% | Silence reads as "broken" |
| Easing | UI and camera moves use ease-out (`Tween.EASE_OUT`, `TRANS_QUAD`/`CUBIC`/`BACK`) | Linear motion looks mechanical |
| Camera | Smoothing on, slight look-ahead in the move direction; dead zone for platformers | `Camera2D.position_smoothing_enabled` |
| Telegraphs | Enemies wind up 0.3–0.6 s before attacks, with a visual and audio cue | Fairness before difficulty |

## Readability

- Player, enemies, hazards and pickups should each be distinguishable by silhouette and color at a glance (check a capture frame in grayscale if unsure).
- Damage the player can't see coming feels unfair; every hazard needs a tell.
- Important feedback uses at least two channels (visual + sound).

## How to run the pass

1. Ask the user (or a playtest note) what feels wrong, in their words.
2. Map it to a row above; pick the single most likely knob.
3. Implement it as an exported, tunable value with the start value, verify with `godot-dev`, and ask the user to play.
4. Record what changed and the verdict in `docs/playtests.md`.
