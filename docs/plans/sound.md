# Plan: first sound pass (calm city, every current action)

Status: built 2026-12-10 (first pass, placeholder sounds). Bible: `09_ui_audio.md` (Audio), `05_npc_ai.md` (Hearing).

## The ask, restated

Every action the player can take today, and every place they can stand, makes a sound. The mix is calm:
soft, low, and lo-fi like 2003 hardware, with rain as the backbone. It must cost almost nothing to run.

## What makes sound today

| Source | How it reaches audio |
| --- | --- |
| Footsteps (crouch, walk, jog, sprint), landing, mantling, ladders, swimming | `NoiseEvent` "footstep" from the player, plus the floor surface |
| Doors: careful, push, rattle, kick, tap | `NoiseEvent` "door" with a `sound` key |
| Windows: open, break, tap; drawers; light switches; dropped and thrown items | `NoiseEvent` "glass" / "impact" with a `sound` key |
| Bag open and close, taking an item out | `Events.sound_cue` (sounds the AI does not hear) |
| Weather: drizzle, rain, downpour, gutters, rain on a roof overhead | `Rain` wetness and rain amount |
| City bed by district and time of day: traffic hum, the harbour, the rail cut | `Events.district_entered`, `GameClock` |
| Distant one-shots: sirens, a ship's horn, a train, a far car horn | seeded timer in `AudioDirector` |

## How it works

- **One listener.** `AudioDirector` (autoload, until now a stub) listens to `Events.noise_emitted` and
  `Events.sound_cue`. No gameplay system calls it, which keeps the event-bus rule. Each sound is a key in
  a `SoundBank` resource (`data/audio/sound_bank.tres`): its variants, volume, pitch spread and bus.
  Tuning is data.
- **The loudness follows the noise radius.** The same number the AI hears sets the volume, so the player
  learns to trust their ears (`09`, Spatial rules).
- **Wet steps.** When the ground is wet and the player is outdoors, a soft splash layer plays under each
  footstep.
- **Indoors.** A ray straight up every half second decides if a roof is overhead. Under one, the rain
  bed is low-passed and a quiet drum on the roof plays instead.
- **Buses.** Master, then Ambience, Weather, World and Player. Ambience and Weather sit low. Player and
  World sit above them, as the mixing priorities ask.
- **Pools, not nodes per sound.** 12 reusable `AudioStreamPlayer3D` for world sounds and 4 flat players
  for the player's own. No per-frame work beyond the beds' volume fades.

## The sounds

All of them are synthesised by `tools/audio_synth/synth.py` (numpy, seeded). Nothing is downloaded. They
are 22 kHz mono 16-bit WAVs in `assets/audio/`, gently band-limited for the 2003 texture. The loops
crossfade into themselves so they repeat without a click. These are placeholders until a sound pass with
recorded material. Recorded sounds can replace any file under the same name.

## Out of scope (later phases)

Radio stations, voice blips, music stingers, occlusion through walls, per-room reverb zones, NPC and
vehicle sounds. They come with the systems that need them.

## Done when

Walking every surface, opening every interactable, and standing in each district by day, night, rain
and clear all sound right in a playthrough. A headless test checks that every key the game emits has a
bank entry. Frame time doesn't move.
