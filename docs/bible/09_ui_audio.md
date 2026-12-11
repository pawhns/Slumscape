# 09. UI, UX and audio

## UI philosophy

Almost all UI lives in the world as objects the player holds or looks at. The default HUD shows only:

- A center dot (crosshair), white, 3 px at 1080p.
- An interaction chip under the dot when looking at something usable.
- Captions with voice blips (see Audio, Voice).

All of these, plus page alerts and the status strip, use one component: the pager LCD module (see Audio, Voice, The look).

**District cards (decided 2026-12-08, the developer's call).** The one flat-screen exception besides the default HUD: crossing into a district shows its name, and nothing else, at the top centre of the screen for about four seconds, styled like the district: Mercer Flats in white block caps on a brick slab, the Container Port stencilled on a safety-yellow container side, Downtown as an office lobby sign by day and a striking magenta neon tube at night, Old Harbor and Bayview in serif that rolls in like fog, Ironside stamped on steel, Gilman Heights in welcome-sign script. Every district has a day card and a night card (`game/data/ui/district_cards/<slug>.tres` and `<slug>_night.tres`, a DistrictCardDef: title, inks, fonts, one of four entrances: slide, stamp, fog, neon flicker). The same district does not show again within 90 s, so walking a border doesn't spam it. `game/scripts/ui/district_card.gd` plays them on `Events.district_entered`; `godot -s res://tools/district_card_study.gd` renders every card. Cards are drawn like late PS2 title cards: on the world's 448-line pixel grid with unsmoothed bold type, a thick dark outline, a hard drop shadow and a two-tone gradient fill, then cut to 15-bit colour with a 4x4 ordered dither (alpha dithered too, so neon glow and fades stipple) and scaled up with hard pixels (`game/shaders/ui/`). Fonts are Windows system faces for now.

Everything else is diegetic. A **flat HUD** accessibility option keeps the LCD status strip up at all times and shows full page and text messages on screen.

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
- Devices have low-resolution screens drawn with the same dot-matrix LCD look as the on-screen HUD (VT323, gray-green panel, green backlight at night), so the screen-space HUD and the physical devices are one visual language.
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

Slumscape has no voice acting. Every spoken line is printed on screen as it is spoken, one character at a time, and each speaker has a **voice blip**: short sounds per letter that give them a pitch, a speed and a temperament without words. It follows the games that made this work: Animal Crossing's babble, Undertale's per-character text sounds, Banjo-Kazooie's gibberish, Celeste's voice blips. Reference mockup: `reference/captions_mockup.png` (built from `reference/captions_mockup.html`).

This cuts the largest outsourced cost in the budget, lets every line be rewritten until launch, and lets the A-Life sim generate dialogue (gossip, news, customer texts) that a recorded game could never voice.

#### The look: the pager LCD

Every piece of on-screen text uses one component: a small pager LCD. Dialogue, replies, barks, radio, sound captions, page alerts, the interaction chip and the status strip are all the same module at different sizes, so the whole HUD reads as one 2003 device language and matches the pager and Nokio phone the player carries. Mockup: `reference/captions_mockup.png`.

| Element | Spec |
| --- | --- |
| LCD module | Unlit gray-green panel (#A3AD8C) with dark ink (#1B2416). A 3 px black frame, square corners, a hard 4 px shadow. A faint 4 px pixel-grid dot pattern over the panel, a slight top-to-bottom sheen, and text that casts a 2 px shadow onto the panel the way real LCD text does |
| Backlight | After dusk, or in dark interiors, the module lights up: green panel (#56997D), darker ink, a soft glow around the frame. Switches with the day cycle's light level, over 0.5 s, like pressing a pager's light button |
| Font | VT323 (OFL), a dot-matrix pixel font, uppercase. 30 px dialogue text at 1080p on Medium |
| Dialogue | Shown in the clip or the thread (see Layout below). Header row: the speaker's name in an inverted block on the left, their faction or role on the right (FERRANTE, MERCER BOYS, POLICE). Text below, at most 3 rows |
| Emphasis | Words marked `*` print inverted (ink block, panel-colored letters) |
| Typing | Characters appear one at a time like a page scrolling in, with the speaker's voice blips; a block cursor (`_`) leads the text |
| Shouting | The module flashes inverted once, then the text types faster with the cursor blinking |
| Whispering | Text at 55% contrast, no blips |
| Replies | Directly under the line, inside the same module, styled as a pager menu: one reply per row, the selected row inverted with a `>` cursor, a tag on the right of each row showing what it touches (PROMISE, $400, REP 2). Silent choices are bracketed: [SAY NOTHING.] |
| Barks | A one-row module placed toward the speaker. Off screen, it sits at the nearest edge with `<` `>` `^` `v` pointing at them |
| Radio, TV, phone | A one-row module at the top left with the source inverted (WCRV, TV, PHONE) |
| Page alert | When a page or text arrives, the clip's status row shows an envelope count (✉1) and the row flashes inverted once, with a pager chirp. The message itself is only on the physical pager or phone, so reading it still means raising the device (with flat HUD on, the full message shows) |
| Interaction chip | A one-row module under the crosshair: `[E] TALK`, `[E] PICK LOCK` |
| Status row | Time, money, heat (five segment bars) and unread messages, as the inverted top row of the clip. It shows for 4 s whenever one of them changes or a message arrives, and stays up with flat HUD on. In the thread it moves into the phone header, with heat drawn as signal bars |

Color is never the only cue: faction is written in the header, and inversion marks selection and emphasis in both lit and unlit modes.

#### Layout: the clip and the thread

Two layouts work together. Mockup: `reference/captions_mockup.png` (top: the clip by day; bottom: the thread at night).

**The clip (default).** One pager-shaped stack in the bottom-left corner, 560 px wide at 1080p, 28 px from the edges. Top to bottom: the status row, the current line, then the reply menu when there is one. Everything else on screen stays clean. The clip handles barks answered by the player, single lines, quick transactions (a customer buying, a clerk at a counter, a cop's question at a stop), and every line spoken while the player is moving or in danger.

**The thread (conversations).** A phone-shaped column on the right, 430 px wide, anchored 28 px from the bottom-right corner, growing upward to at most 70% of the screen height. The header holds heat as signal bars, the time and money; the conversation scrolls as a thread with older lines fading to 50%; the reply menu sits at the bottom with soft keys (SELECT, up and down, BACK) underneath. When the thread is open, the clip shrinks to its status row only.

| The thread opens when | Why |
| --- | --- |
| A conversation with a named contact starts (Rosa, Wendell, Teddy, Hollis, Sully...) | Deals, threats and thread jobs need context the player can reread |
| An exchange passes two back-and-forths with anyone | Long talks become a readable history instead of lines replacing each other |
| A phone call or text conversation is active (Rep 2+, the Nokio) | It is the phone; texts arrive as thread bubbles |
| The player presses Thread (T / R3) during any conversation | Player choice |

The thread closes when the conversation ends, the player walks more than 6 m away, or danger starts (a weapon drawn, a chase, a police countdown). The conversation then drops back into the clip, so the player is never reading a tall column during a fight.

**Always in place, in both layouts:** barks at the screen edge toward the speaker, the interaction chip under the crosshair, and radio or TV lines in a one-row module at the top left.

**Setting:** Conversation layout: Auto (default), Always clip, Always thread.

#### How a line plays

1. The module and header appear.
2. Characters type in left to right with the speaker's blips and a leading cursor.
3. Punctuation pauses: comma 120 ms, period, question and exclamation 300 ms, ellipsis 500 ms.
4. A finished line holds for `max(2.0 s, 0.06 s per character)`, then the module clears in one frame, like an LCD. If the player must answer, the line stays and the reply menu appears under it.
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
- Blips are **spatialized** at the speaker's head and occluded like any sound, so a conversation through a wall is dimmed text with muffled blips.
- Named contacts get a unique profile. Civilians draw from 6 profiles per gender at v1, varied by pitch per citizen so no two neighbors sound alike.
- Barks use one or two longer syllables (a grunt, a "huh?") instead of per-letter blips.

#### Sound captions

Threat sounds that matter to stealth are captioned for players who can't hear them: `[FOOTSTEPS]`, `[DOOR]`, `[SIREN]`, `[DOG BARKING]`, `[GLASS BREAKS]`. They use the one-row bark module with a direction marker, on by default, and can be turned off.

#### Readability and settings

- **Caption size:** Small, Medium, Large, Extra Large.
- **Typing:** Character by character (default) or Instant.
- **Backlight:** Auto (default), Always unlit, Always lit.
- **Conversation layout:** Auto (default), Always clip, Always thread.
- **High contrast:** black panel with white text and no grid, for anyone who finds the LCD hard to read.
- **Blip volume:** its own slider, under Dialogue.
- **The log:** every line the player has heard is saved in the notebook's Conversations page, searchable by speaker. With no voice, players need a way to reread what they missed.

#### Implementation notes

- Captions draw on a `CanvasLayer` above the post-process quad, so the ink lines, grain and grade never touch them. Readability first.
- One `LcdPanel` Control (a `PanelContainer` with a `StyleBoxFlat` frame and a small canvas shader for the panel color, grid, sheen and backlight glow) is reused by every HUD element. `CaptionLine` puts a `RichTextLabel` in it and raises `visible_characters` one character per tick; emphasis is `[bgcolor]` inversion. A `CaptionDirector` autoload queues lines, places barks, and resolves overlaps (at most one main line and three barks on screen).
- Script lines live in `DialogueLine` resources with the text, emphasis marks, mood and speaker id. Blips are triggered from the same tick that reveals a character, so sound and text never drift apart.
- Localization: VT323 covers basic Latin only. Ship a matching pixel fallback for accented Latin and Cyrillic, and a 12 px CJK bitmap font (for example Zpix or Unifont, check licenses) for CJK.

### The first sound pass (decided 2026-12-10)

Plan: `docs/plans/sound.md`. The mix is calm: soft, low and lo-fi, with the rain as its backbone.

- `AudioDirector` only listens: `Events.noise_emitted` (each `NoiseEvent` names its `sound`), `Events.sound_cue` (sounds the AI doesn't hear, such as the bag) and `Events.district_entered`. Volume follows the noise radius the AI uses.
- What plays and how loud is data: `data/audio/sound_bank.tres` (`SoundBank`). A key's files are `assets/audio/<key>.wav` or `<key>_0.wav`, `<key>_1.wav` and so on, picked at random with a small pitch spread.
- Buses: Ambience, Weather, World and Player, all into Master. Weather gets a low-pass under a roof.
- Beds: city day and night, the harbour (Old Harbor, Container Port), rain, downpour, drizzle, rain on the roof overhead, and gutter run-off when the streets are wet. A ray straight up from the camera decides whether a roof is overhead.
- Footsteps play per surface (concrete, wood, metal, gravel, carpet, glass, puddle) plus ladder and swim. Outdoors on wet ground, a soft splash plays under each step.
- Distant one-shots keep the city from going quiet: a siren (more at night), a car horn, a train and a ship's horn, from a random direction 70 to 140 m out.
- Every sound is a placeholder synthesised by `tools/audio_synth/synth.py`. A recorded file with the same name replaces it.

### Music outside the radio

- No score during free play; the radio and ambience carry the mood.
- Short, low stingers mark state changes: alarm tripped, police countdown, escape complete, a big sale, harvest done.
- Inside owned properties, a radio or stereo the player can switch on.
