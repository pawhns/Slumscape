# 09. UI, UX and audio

## UI philosophy

Almost all UI lives in the world as objects the player holds or looks at. The default HUD shows only:

- A center dot (crosshair), white, 3 px at 1080p.
- An interaction label under the dot when looking at something usable.
- Subtitles.

Everything else is diegetic. A **flat HUD** accessibility option mirrors time, money, heat and the current order on screen.

## Diegetic devices

| Device | When | Shows | Input |
| --- | --- | --- | --- |
| Wristwatch | Always | Time, day, a light-level bar, the police countdown during a robbery | Hold V / Y to raise it |
| Pager | Start to Rep 2 | Numeric customer orders and contact codes | P / D-pad up |
| Code sheet | Start | Wallet card translating pager codes (`4 2 MERCER 21` means 4 grams, meet Mercer Park, 21:00) | Opens with the pager |
| Nokio Brick phone | Rep 2+ | Texts, calls, contacts, heat bars, money, the order list | P / D-pad up replaces the pager |
| Notebook | Always | Casing notes, schedules, codes, customer preferences, discovered additive combos, recipes | N / D-pad right |
| Paper map | Always | Districts, pinned locations, turf tints, owned properties | M / D-pad left |
| Cork board | Each property | Staff, stations, status tags, the week's ledger | Walk up to it, interact |
| Ledger book | Each property | Dirty and clean money, front capacities, debts, staff wages | Interact |
| Police scanner | Rep 2+ (bought) | Dispatch audio; notable calls are transcribed into the notebook | Carried item, toggled in quick slots |
| Bag view | Always | Inventory laid out as objects in the open bag | Tab / View |

### Device rules

- Raising a device takes 0.4 s and lowers the player's view. The world does not pause. Using the phone mid-burglary is a real risk.
- Devices have low-resolution screens drawn with era-correct fonts: the pager uses a 7-segment font; the phone uses a monochrome LCD font.
- The notebook fills automatically when the player learns something (watching a schedule, overhearing a lead, discovering a recipe) with a handwritten font and a small pencil-scratch sound. The player can add pins and short notes.

## Menus

The pause menu is the only conventional menu, styled as printed matter: a folded street map of Port Carver in the current district's inks, a condensed newspaper serif, a paper-rustle cursor sound.

- Resume, Save, Load, Settings, Accessibility, Controls, Quit.
- Settings, laid out as a printed form with pencil checkmarks: video (display resolution up to 4K, resolution scale, MSAA, frame cap, ink line strength, grade strength, grain, misregistration, paper tint, clean image (all style effects off), FOV, view bob), audio (five sliders), controls (remap, sensitivity, invert), gameplay (minigame assist, flat HUD, subtitles).

The title screen is the Carver Ledger front page with the game's title as the headline over a halftone photo of the docks at night. The menu options are printed as the paper's section index (News, Classifieds, Sports, Obituaries).

## Feedback rules

Every important change in the world must be felt by the player through at least one of: a sound, a physical object, a device message, or the radio.

| Event | Feedback |
| --- | --- |
| New customer order | Pager buzz in the pocket (controller rumble), a short beep |
| Money received | Bills counted in hand (skippable), a pocket thud |
| Plant problem | Visible leaves; notebook note after the player looks at it |
| Rent due tomorrow | A note under the apartment door, a text from the landlord |
| Raid warning | Pager code `911` from the bribed cop's number |
| Faction relationship change | A phone call or text from the faction contact |
| Overnight sim events | Carver Ledger headline, WCRV segment, physical traces in the world |

## Audio

### Pillars

1. **Sound is gameplay.** Every noise the player makes has a radius NPCs hear (see `05_npc_ai.md`). The player must be able to hear the world well enough to sneak through it.
2. **2003 texture.** Compressed, slightly lo-fi music, era-correct device sounds (pager beeps, dial-up handshakes, Nokio ringtones), CRT hum in rooms with TVs.
3. **The city never goes quiet.** Distant sirens, dogs, traffic, a train on the rail cut, ships' horns at the docks.

### Mixing priorities

1. Threat sounds (footsteps approaching, a door opening, a bark, a siren nearby).
2. Player action sounds (own footsteps, lock clicks, the heat needle's hum).
3. Dialogue.
4. Radio and TV.
5. Ambience.

Ducking: threat sounds duck the radio by 6 dB. Dialogue ducks music by 8 dB.

### Spatial rules

- Occlusion: sounds through one wall are low-passed and lowered 6 dB; through two walls, 12 dB.
- Interiors have small, cheap reverb zones per room type (tile bathroom, carpeted bedroom, warehouse).
- The player's own footsteps change by surface and speed and must match the noise radius the AI uses, so the player learns to trust their ears.

### Radio

Three stations play in cars, homes and businesses with radios. All music is original or licensed from independent artists; no major-label tracks.

| Station | Music | Talk content |
| --- | --- | --- |
| WCRV 1180 AM | None | "The Morning Grind with Buck Danvers" (06:00 to 10:00) reacts to yesterday's sim events; afternoon sports talk; overnight paranormal call-in |
| WPLS 98.3 The Pulse | Hip-hop, R&B | News breaks every in-game hour, parody ads |
| WRCK 103.9 The Wreck | Rock, nu-metal | A DJ who has been fired four times |

**Dynamic news:** each morning, the sim's three most notable events from the previous day fill templated news segments with recorded name and place snippets. Example template: "[Police] say a [store type] on [street] was robbed [time phrase]. [Reaction line from Buck]."

**Ads** rotate by city state (see `01_world.md`).

### Voice

- Contacts and key characters get full voice. About 2,000 lines for v1.
- Civilians use bark sets: 6 voice types per gender at v1, 6 to 12 lines per awareness state per voice.
- Barks never repeat within 90 s per NPC.
- The protagonist is silent except for effort sounds (grunts, breathing, a hiss when hurt). Their choices in conversation are written lines.

### Music outside the radio

- No score during free play; the radio and ambience carry the mood.
- Short, low stingers mark state changes: alarm tripped, police countdown, escape complete, a big sale, harvest done.
- Inside owned properties, a radio or stereo the player can switch on.
