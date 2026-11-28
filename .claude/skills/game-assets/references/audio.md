# Audio assets

Source: [importing audio samples](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_audio_samples.html).

- **Formats**:
  - WAV for short sound effects that repeat often; they're cheap to decode.
  - Ogg Vorbis for music and ambience.
  - MP3 only when you need it on web or mobile.
  - Store sources as 44.1 or 48 kHz. Force Mono on effects that don't need stereo, which halves the size.
- **Loops**:
  - WAV: Loop Mode (Forward, Ping-Pong) with begin and end points in samples.
  - OGG and MP3: the Loop toggle plus Loop Offset in seconds.
  - A looping stream never emits `finished`.
- **Making sound effects**:
  - [jsfxr](https://sfxr.me) or the `jsfxr` npm package: presets for pickupCoin, laserShoot, explosion, powerUp, hitHurt, jump and blipSelect.
  - [ChipTone](https://sfbgames.itch.io/chiptone) and Bfxr.
  - Kenney's audio packs (CC0).
  - Agents can also synthesize simple tones and noise bursts with Python (`wave` module plus `math`, or `numpy`) into a WAV. The script goes in `assets/audio/src/`.
- **Feel**:
  - Every player action and every hit gets a sound.
  - Repeated sounds get ±5–10% pitch variation (`AudioStreamRandomizer`).
  - Keep loudness consistent across effects (normalize peaks to about -1 dBFS, then balance by ear).
  - Leave a few dB of headroom for music.
- **Buses**: Master → Music, SFX and UI buses (`default_bus_layout.tres`), so players get volume sliders per category.
