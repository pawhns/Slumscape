# Progress log

Current phase: **Phase 0: Project setup**
Godot version: **4.7.2 stable** (official, ed1daf0bf). Upgrade only between phases.

Add one dated line per task: what changed, what is next, anything blocked.

| Date | Phase | Change | Next | Blocked |
| --- | --- | --- | --- | --- |
| 2026-12-06 | pre | Pre-production done in planning sessions: bible, Print Run v5 look (process color + grit), MakeHuman citizen pipeline, 20-outfit wardrobe, refined faces, three.js reference prototype | Phase 0: create the Godot project in `game/` | |
| 2026-12-06 | pre | Title is now Slumscape. Driving stays in. Home ladder (motel to penthouse), body and training system, city base map, and the look tested in Godot 4.5.1 with a texture bake tool | Phase 0 | |
| 2026-12-07 | pre | Chapter 16 added: smuggling as the spine of the city's crime, reworked factions (Ferrante family, Quintero Fresh Produce, Black Sea Trading, Duffy Bros., Gilman Pain & Wellness), the overseas catalog (the Book), port heat. Chapters 01, 02, 04, 06, 07, 08, 12, 13, 14 updated. | Phase 0 | |
| 2026-12-07 | pre | Every path fleshed out. New chapter 17 (legal life: Standing, five-rank careers, businesses, shakedowns, the straight run). Chapter 06 later activities rewritten to full designs; added pickpocketing, blackmail, insurance jobs. Ways to live table and new milestones in 02. Phase 11 now 4 weeks. | Phase 0 | |
| 2026-12-07 | pre | Hitman is a full path (06 Contract work): Sully the broker, five tiers from messages to running the book, MO linking with Det. Albano, Name and counter-contracts, disguises and alibis from legal jobs. Early tiers in Update 1. | Phase 0 | |
| 2026-12-07 | pre | No voice acting. Caption system with per-speaker voice blips (tile style later replaced by the LCD HUD) (09 Voice), mockup in docs/bible/reference/captions_mockup.png. Caption system starts in Phase 4. | Phase 0 | |
| 2026-12-07 | pre | Captions and HUD unified as one pager LCD module (VT323, unlit by day, green backlight at night). Replies as a pager menu. | Phase 0 | |
| 2026-12-07 | pre | HUD final: the clip (bottom-left pager stack) plus the thread (phone column for conversations), one LCD module, no voice acting. Plan finalized for Phase 0 | Phase 0: create the Godot project in `game/` | |
| 2026-12-07 | 0 | Godot project in `game/`: chapter 11 folders, Jolt, Forward+, nearest+mipmap filtering, MSAA off (as the look test). Nine autoloads (8 stubs, `GameClock` complete, timing in `data/tuning/clock_tuning.tres`, new game starts Mon 08:00). Look shaders copied to `game/shaders/`. LFS rules for `game/assets/`. `main.tscn` is a throwaway test area: ground, cube, clock label. Boots headless with no errors. GameClock tests written in `tests/unit/test_game_clock.gd` (logic verified by a scratch run). 3D textures need nearest-mipmap set per material: Godot has no global 3D filter default. | Install GUT, run tests, tag `phase-0-done` | |
| 2026-12-07 | 0 | GUT 9.7.1 in `game/addons/gut/`, plugin enabled, `.gutconfig.json` added. Run tests from `game/`: `godot --headless -s res://addons/gut/gut_cmdln.gd`. GameClock 9/9 pass. Boot clean. Phase 0 done-when met. | Commit, tag `phase-0-done`, start Phase 1 | |
| 2026-12-07 | 0 | Map v2 draft: annotated the developer's new layout (`design/map/port_carver_v2_annotated.png`, script `annotate_v2.py`). Launch area east of the river, west districts locked by update, 70 bible places placed. | Developer reviews v2; on approval update 01_world.md and rebuild lots.csv for v2 | Phase 0 commit/tag still pending |
| 2026-12-07 | 0 | Map v2 is official. Scale 1 px = 1.5 m (city ~2.1 x 1.4 km). `design/map/lots_v2.py` extracts 2,985 buildings, 36 open lots and 439 blocks from the base and fits all 70 places into lots of the right size (`places_v2.csv`: footprint, floors). Blueprint re-rendered with real footprints. v1 map archived to `design/map/v1/`. Bible 01, 07 and 16, CLAUDE.md and HANDOFF updated (expressway gone, Black Sea Trading now on the edge of the Container Port). | Commit Phase 0 and map v2, tag `phase-0-done`, then Phase 1 | |
