# 09. UI, UX and audio

## UI philosophy

Almost all UI lives in the world as objects the player holds or looks at. The default HUD shows only:

- A center dot (crosshair), white, 3 px at 1080p.
- An interaction label under the dot when looking at something usable.
- Captions: stamped letter tiles with voice blips (see Audio, Voice).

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
- Settings, laid out as a printed form with pencil checkmarks: video (display resolution up to 4K, resolution scale, MSAA, frame cap, ink line strength, grade strength, grain, misregistration, paper tint, clean image (all style effects off), FOV, view bob), audio (five sliders), controls (remap, sensitivity, invert), gameplay (minigame assist, flat HUD), captions (size, style, typing, sound captions).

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

**Dynamic news:** each morning, the sim's three most notable events from the previous day fill templated news segments printed on the label-maker strip with Buck's radio blip. Example template: "[Police] say a [store type] on [street] was robbed [time phrase]. [Reaction line from Buck]."

**Ads** rotate by city state (see `01_world.md`).

### Voice: there is none (captions carry every line)

Slumscape has no voice acting. Every spoken line is printed on screen as it is spoken, one letter at a time, and each speaker has a **voice blip**: a short sound per letter that gives them a pitch, a speed and a temperament without words. It follows the games that made this work: Animal Crossing's babble, Undertale's per-character text sounds, Banjo-Kazooie's gibberish, Celeste's voice blips. Reference mockup: `reference/captions_mockup.png` (built from `reference/captions_mockup.html`).

This cuts the largest outsourced cost in the budget, lets every line be rewritten until launch, and lets the A-Life sim generate dialogue (gossip, news, customer texts) that a recorded game could never voice.

#### The look: stamped tiles

Every letter sits in its own sharp-cornered box, like a label stamped one character at a time, inked to match Print Run. The tiles sit inside one larger black box, which keeps them readable on any frame.

| Element | Spec |
| --- | --- |
| Container | One black box (#0E0E0E) per line, square corners, a hard 5 px shadow, a faint paper-colored inner rule 6 px in. Lines are left-aligned inside it. Main dialogue boxes are 1180 px wide at 1080p and sit low and centered |
| Tile | Paper color (#ECE2C8), 2 px ink border (#151515), square corners, a 3 px hard ink drop shadow down and right, a faint red misregistration edge on the left (1 px). Width from the glyph's advance plus padding; narrow glyphs (I, punctuation) get narrow tiles |
| Letters | Archivo Black (OFL), uppercase, ink color. Size: 25 px tiles at 1080p on Medium |
| Jitter | Each tile gets a small seeded rotation (±1.6°) and vertical offset (±1.2 px). The seed is the line id, so a line always looks the same when replayed |
| Words | 3 px between tiles in a word, 16 px between words; lines wrap on whole words, left-aligned, at most 3 rows |
| Speaker tag | A paper tab overlapping the box's top-left edge: name in Anton, ink letters, with an 8 px stripe in the speaker's faction color (Ferrante red, police blue, Quintero green, Vosko orange, neutral gray). The color is never the only cue: the name is always there |
| Emphasis | Words marked `*` in the script print as ink tiles with amber borders and letters |
| Shouting | Red tiles (#B3261E) with paper letters, double jitter, faster blips |
| Whispering | Small gray tiles, no drop shadow, no blips, a soft breath sound per word |
| Barks | Small, dimmer tiles in a small black box placed toward the speaker. If the speaker is off screen, the line sits at the nearest screen edge with a direction tab (◀ ▶ ▲ ▼) pointing at them |
| Radio, TV, phone | A blue label-maker strip (embossed light letters, slight tilt) in a black box at the top left, so speech from a device never reads as someone in the room |
| Player choices | The silent protagonist's replies print as small full lines in a black box at the lower right, numbered with amber keys, with no blips. The selected one is paper; the others are dimmed |

#### How a line plays

1. The speaker tag appears.
2. Letters stamp in left to right. Each new tile lands at 125% size and -6° and settles in 80 ms, with the speaker's blip.
3. Punctuation pauses the stamping: comma 120 ms, period, question and exclamation 300 ms, ellipsis 500 ms.
4. A finished line holds for `max(2.0 s, 0.06 s per character)`, then lifts away in one frame (no fade; fades look modern).
5. Interact finishes the current line instantly; interact again skips to the next.

#### Voice blips

Each speaker has a `VoiceProfile`:

| Field | What it does |
| --- | --- |
| Sample set | 4 to 8 tiny recorded syllables (40 to 90 ms each). Recorded once in-house, by the developer or friends, saying nonsense syllables. No lines are ever recorded |
| Pitch | Base pitch and random variance per blip |
| Rate | Letters per second (default 28; Wendell 38, Sal Ferrante 16) |
| Blip every | 1 = every letter, 2 = every other letter (default, keeps it from buzzing) |
| Timbre | A filter preset: gravel (Lou), radio (Buck, a band-pass), thin (Wendell), warm (Mrs. Okafor) |
| Mood shifts | Angry raises rate and pitch, scared adds pitch wobble, drunk slurs (random gaps and pitch drift) |

- Vowels blip a little higher than consonants, so a line has a melody instead of a buzz.
- Emphasized words blip louder and higher. Questions rise in pitch over the last word.
- Blips are **spatialized** at the speaker's head and occluded like any sound, so a conversation through a wall is muffled tiles with muffled blips.
- Named contacts get a unique profile. Civilians draw from 6 profiles per gender at v1, varied by pitch per citizen so no two neighbors sound alike.
- Barks use one or two longer syllables (a grunt, a "huh?") instead of per-letter blips.

#### Sound captions

Threat sounds that matter to stealth are captioned for players who can't hear them: `[FOOTSTEPS]`, `[DOOR]`, `[SIREN]`, `[DOG BARKING]`, `[GLASS BREAKS]`. They use the small dim tiles with a direction tab, on by default, and can be turned off.

#### Readability and settings

- **Caption size:** Small, Medium, Large, Extra Large.
- **Caption style:** Stamped (default), or **Plain**: standard text on a dark box, for anyone who finds the tiles hard to read.
- **Typing:** Stamp (default) or Instant.
- **Blip volume:** its own slider, under Dialogue.
- **The log:** every line the player has heard is saved in the notebook's Conversations page, searchable by speaker. With no voice, players need a way to reread what they missed.

#### Implementation notes

- Captions draw on a `CanvasLayer` above the post-process quad, so the ink lines, grain and grade never touch them. Readability first.
- One `CaptionLine` Control draws tiles with `draw_rect` and `draw_char` in `_draw()`, which is cheaper and more controllable than one Label per letter. A `CaptionDirector` autoload queues lines, places barks, and resolves overlaps (at most one main line and three barks on screen).
- Script lines live in `DialogueLine` resources with the text, emphasis marks, mood and speaker id. Blips are triggered from the same tick that stamps a tile, so sound and letter never drift apart.
- Localization: tile width comes from the glyph advance, so accented Latin works as is. CJK uses wider square tiles and every-other-character blips.

### Music outside the radio

- No score during free play; the radio and ambience carry the mood.
- Short, low stingers mark state changes: alarm tripped, police countdown, escape complete, a big sale, harvest done.
- Inside owned properties, a radio or stereo the player can switch on.
