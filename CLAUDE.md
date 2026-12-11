# CLAUDE.md: Slumscape

This file tells Claude Code how to work on this project. Read it fully at the start of every session.

## What this project is

**Slumscape** (codename **Low Tide**) is a single-player, first-person crime sandbox set in Port Carver, a fictional East Coast port city, in 2003. There is no plot. Home is a four-step ladder: a motel room, a garage apartment, the Carver Arms, and a harbor penthouse (`07_economy.md`). The player is a nameless, broke nobody who climbs two ladders at once: street crime (Reputation) and legal life (Standing). Eight ways to live are supported end to end (`02_core_loops.md`). The city runs on its own through an A-Life simulation, and everything the player does leaves a lasting mark. The look is **Clean PS2** (locked 2026-12-08): small point-sampled PS2 textures with lots of material variety, no baked ink, a near-neutral grade with a faint silhouette line, readable nights, and each district lit its own way. Halftone prints are only for special screens, at native resolution up to 4K (see `10_art_direction.md`).

Engine: **Godot 4 (latest stable 4.x), GDScript with static typing.** Platform: Windows PC on Steam.

## The design bible

The full design lives in `docs/bible/`. It is the source of truth. When code and bible disagree, the bible wins unless the developer says otherwise, in which case update the bible in the same change.

| File | Read it when you work on |
| --- | --- |
| `00_vision.md` | Anything, at least once per session |
| `01_world.md` | Writing, names, places, brands, factions, radio, signage |
| `02_core_loops.md` | Progression, reputation, the day cycle, income tuning |
| `03_player_and_controls.md` | Player controller, input, camera, interaction, inventory, minigames |
| `04_alife.md` | The simulation, citizens, factions, world events, persistence |
| `05_npc_ai.md` | Perception, awareness, schedules, witnesses, behaviors |
| `06_activities.md` | Any crime or job activity |
| `07_economy.md` | Money, prices, properties, rent, staff, laundering |
| `08_heat_and_police.md` | Heat meters, police, arrests, raids |
| `09_ui_audio.md` | Diegetic UI, menus, sound, music, radio |
| `10_art_direction.md` | Rendering, shaders, assets, budgets |
| `11_technical_architecture.md` | Project structure, autoloads, saving, performance, tests |
| `12_data_specs.md` | Resource schemas and sample data |
| `13_production_plan.md` | What to build next, in what order, and when it is done |
| `14_glossary.md` | Any term you are unsure of |
| `15_body_food_training.md` | Player and NPC bodies (Fat and Fit levels), food, workouts and their minigames, gyms |
| `16_smuggling_and_rackets.md` | The port, factions and their rackets, smuggling, the overseas catalog, port heat |
| `17_legal_life.md` | Legal jobs and their career ranks, Standing, owning and running businesses, shakedowns, the straight run |
| `18_building_entry_points.md` | Ways into buildings: structural, underground, rooftop, port, timed, social, key and loud entries, security scaling, neighbors |

## Repository map

| Path | Contents |
| --- | --- |
| `docs/bible/` | Design bible (source of truth) |
| `docs/bible/reference/` | `print_run_post.gdshader` and `skin.gdshader` (the main look), `print_run_v5.glsl` (halftone prints for special screens) |
| `prototype/` | three.js look prototype. Reference only: never copy its code into the game, port the ideas |
| `tools/npc_pipeline/` | Python reference pipeline for MakeHuman-based citizens and the wardrobe |
| `tools/texture_bake/` | Bakes the look (ink edges, grime, grain) into albedo textures; run on every imported texture |
| `reference/godot_look_test/` | Tested Godot 4.5 project with the post shader, skin shader and day and night light presets. Start Phase 2 from here |
| `design/map/` | City map v2 (official): annotated blueprint, every lot and footprint (`lots_v2.json`), each place's lot and size (`places_v2.csv`). The world builder imports this. `v1/` is the old map, archived |
| `game/` | The Godot project (created in Phase 0) |

## How to work

1. **Work one phase at a time.** `13_production_plan.md` lists phases in order. Find the current phase (the developer will tell you, or check `docs/PROGRESS.md`). Only build what that phase lists. If something from a later phase seems needed, stop and ask.
2. **Read before you write.** Before a task, read the bible chapter for that system and the relevant data spec. Quote the section you are implementing in your plan.
3. **Plan, then build, then prove.** For any task over about an hour of work: write a short plan, implement it, then show it working with a test, a debug view, or steps the developer can follow in the editor.
4. **Data over code.** Content (items, NPC templates, buildings, jobs, prices) lives in Godot Resources under `data/`, following `12_data_specs.md`. Never hard-code tuning numbers in scripts; put them in a resource or in `data/tuning/`.
5. **Systems talk through the event bus.** Systems never call each other directly except through the `Events` autoload or the `World` simulation API. See `11_technical_architecture.md`.
6. **The simulation must run headless.** Anything in `scripts/sim/` must run without scenes, rendering or the player present. It gets unit tests.
7. **Keep `docs/PROGRESS.md` current.** After each task, add a dated line: what changed, what is next, anything blocked.
8. **Never widen scope on your own.** If you notice a missing feature or have a new idea, add it to `docs/IDEAS.md` and keep going; it never goes into the current task.

## Working rules

- **Label claims.** Say whether something is *confirmed* (seen in files, check output or screenshots), an *assumption*, or a *proposal*.
- **Never claim a run that didn't happen.** Don't say a build, check, test, model export or playtest ran unless it did, and give its output.
- **Bible conflicts stop the work.** When a request or a fix conflicts with the bible, write `[BIBLE CONFLICT]`, the tradeoff and an option that fits the bible, then wait for the developer.
- **Preserve existing work.** Make targeted edits only. Don't regenerate districts, the street field (`streets_v2.py` output) or lots unless the developer asks.
- **One asset or archetype per request.** State its purpose, dimensions in metres, materials, collision, pivot and where it gets reused.
- **Big refactors need a plan and a "go".** Moving lots, roads or many assets gets a written plan first, and nothing changes until the developer says "go". Everything else follows the normal commit flow.
- **Review agents** in `.claude/agents/` (`qa-playtest`, `level-critic`, `asset-reviewer`) are read-only: they run existing checks and screenshot tools and report back. Act on their reports yourself, after checking anything load-bearing.
- **Crew desk.** After each task and each reviewer report, the lead updates the `BOARD DATA` block in `docs/team/team_board.html` (each member's now, next, ideas, reports) and republishes it as the "Slumscape crew desk" artifact. The link is kept in Claude's memory, not in the repo.

## Code conventions

- GDScript with static types everywhere: `var speed: float = 3.6`, typed function signatures, typed arrays.
- `snake_case` for files, functions and variables; `PascalCase` for `class_name` and node names; `SCREAMING_SNAKE_CASE` for constants.
- One `class_name` per script. Scripts stay under about 400 lines; split by responsibility when they grow.
- Signals are past tense: `crime_committed`, `door_opened`.
- No `get_node()` paths across scene boundaries. Use exported node references, groups or the event bus.
- Every random roll in the simulation uses a seeded `RandomNumberGenerator` owned by that system, so runs are reproducible.
- Player saves never use `ResourceSaver` or load `.tres` files from the save folder, because resources can carry scripts. Saves are dictionaries written as JSON (see `11_technical_architecture.md`).
- Comments explain why, not what.

## Testing

- Unit tests use **GUT** (Godot Unit Test) in `tests/unit/`.
- Simulation soak tests live in `tests/soak/` and run headless: `godot --headless -s res://tests/soak/run_soak.gd -- --days=30 --seed=1234`.
- A task is not done until its tests pass and the game still boots to the main scene with no errors in the output panel.

## Writing style for in-game text

- Never use em dashes. Use commas, colons or periods.
- Characters are funny because they are sincere. No winking at the player.
- Brand jokes live on signs, ads and packaging, not in dialogue.
- The protagonist has no name. NPCs use nicknames (see `01_world.md`).

## 3D modeling

You build models in Blender through the Blender MCP when the developer has it running. Follow "Modeling workflow with Claude" in `10_art_direction.md`: check the budget first, show screenshots before exporting, three review rounds at most, then bake, LOD and export glTF to `assets/models/`. If the Blender MCP isn't connected, say so and ask the developer to start it; don't fake models in code.

Model jobs go to the `modeller` agent (`.claude/agents/modeller.md`). It reads `docs/modelling/lessons.md` before every job, and after every review round it adds a row to `docs/modelling/scorecard.csv` (`python tools/modelling/scorecard.py add`) and writes down what the notes taught it. `python tools/modelling/scorecard.py report` shows whether rounds to approval are going down.

## When unsure

Ask the developer one specific question, offer your best guess, and say what you will do if they don't answer. Do not stall on small decisions: pick the option the bible's pillars favor and note it in `docs/PROGRESS.md`.
