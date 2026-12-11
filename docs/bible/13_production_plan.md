# 13. Production plan

This is the build order. Each phase has a goal, the chapters to read, tasks, and a **done when** list. Do not start a phase until the previous one is done. Do not build anything a later phase owns.

The order follows one principle: **build the foundation that everything stands on first, prove it is fun early, and only then make content.** The A-Life simulation and the product loop are the foundation.

## Timeline at a glance

| Phase | Name | Est. weeks (solo, full time) |
| --- | --- | --- |
| 0 | Project setup | 1 |
| 1 | A-Life core, headless, with a debug map | 5 |
| 2 | Player controller, interaction and the Print Run style test | 3 |
| 3 | Graybox block, streaming and materialization, whole-city whitebox | 5 |
| 3A | Look lock: textures, bake, grime and grade on the whitebox city | 2 |
| 3B | City art I: the build passes on the starter blocks, flow across the city | 5 |
| 4 | Embodied NPCs: perception, awareness, schedules, homes | 5 |
| 5 | Money, inventory, apartment, rent, saving | 3 |
| 6 | Product I: growing weed and selling it yourself | 5 |
| 7 | Heat I: witnesses, police, stop and search, arrest | 4 |
| 8 | Burglary and fencing | 4 |
| 9 | **Vertical slice gate** | 3 |
| 10 | Product II: cooking, additives, the Ferrante arrangement | 5 |
| 11 | Legal jobs and Standing: pizza, taxi, dock work with career ranks | 4 |
| 12 | Store robbery and mugging | 3 |
| 13 | Staff, cork board, dealers, Pearls, fronts and laundering | 6 |
| 14 | Factions, world events and port smuggling live | 5 |
| 15 | v1 content: Mercer Flats and the Docks, full | 10 |
| 16 | Hardening, accessibility, Steam, demo | 6 |
| 17 | Early Access launch | 2 |
| | **Total** | **about 86 weeks** |

Part-time development roughly doubles this. Each phase ends with a tagged build (`phase-N-done`) and a line in `docs/PROGRESS.md`.

---

## Phase 0: Project setup

**Read:** `CLAUDE.md`, `00_vision.md`, `11_technical_architecture.md`.

**Tasks**
- [ ] Create the Godot project with the folder structure in chapter 11.
- [ ] Pin the Godot version (4.5 or newer; the look test runs on 4.5.1). Set Jolt physics, Forward+ renderer (the post needs the normal-roughness buffer), nearest texture filtering with mipmaps for the PS2 texel look.
- [ ] Add GUT. Create one passing test.
- [ ] Create autoload stubs: `Events`, `GameClock`, `World`, `Economy`, `Heat`, `SaveManager`, `Settings`, `AudioDirector`, `Debug`.
- [ ] Implement `GameClock` fully (minutes, hours, days, weeks, time scale, signals) with tests.
- [ ] Create `docs/PROGRESS.md` and `docs/IDEAS.md`.
- [ ] Set up Git with LFS for `assets/`.
- [ ] Create a `main.tscn` that boots, shows a test cube and a clock label.

**Done when**
- The project boots with no errors.
- `GameClock` tests pass: 1 real second equals 1 in-game minute at time scale 1, weeks roll over Monday 00:00, signals fire in order.

---

## Phase 1: A-Life core (headless) and the debug map

**Read:** `04_alife.md`, `05_npc_ai.md` (Schedules), `12_data_specs.md` (records).

**Goal:** a city that lives with no player and no 3D. If a week of it is interesting to watch, the game's foundation works.

**Tasks**
- [ ] Records and stores: `CitizenRecord`, `BuildingRecord`, `BlockRecord`, `BusinessRecord`, `FactionRecord`, `EventLog`, with `to_dict` and `from_dict`.
- [ ] A data-only test district: 6 blocks, 30 buildings (as `BuildingDef` stubs with units and positions on a 2D plan), 2 businesses per block.
- [ ] Citizen generator: seeded, assigns homes, jobs, traits, wealth, relationships, schedules.
- [ ] `ScheduleSystem`: citizens move between locations by schedule each in-game minute (abstract travel time by distance).
- [ ] `LifeEventSystem`: daily life events from `04_alife.md`.
- [ ] `CrimeSystem` (offline): rival burglars and dealers acting on the same building and customer pools.
- [ ] `PoliceSystem` (offline): pressure per block, interruption chances, simple cases.
- [ ] `FactionSystem`: two factions (Ferrante, Mercer Boys) with treasury, turf, weekly strategic turn using utility scoring.
- [ ] `EconomySim`: business health, closings, vacancies, block values.
- [ ] `RumorSystem`: gossip spreads one hop per day along relationships.
- [ ] Sim debug map scene: dots, turf tints, inspector, time controls up to 100x, event log viewer.
- [ ] Soak runner with the invariants from `04_alife.md`.

**Done when**
- A 30-day headless soak run with seed 1234 completes in under 60 seconds and passes all invariants.
- Over 30 days the event log shows at least: 20 rival crimes, 3 arrests, 1 business closing, 1 turf change, 5 citizens changing jobs or moving.
- The developer watches 7 in-game days on the debug map at 100x and can describe three things that "happened" in the city.
- Running the same seed twice produces an identical event log.

---

## Phase 2: Player controller, interaction and the Print Run style test

**Read:** `03_player_and_controls.md`, `10_art_direction.md`.

**Tasks**
- [ ] First-person controller with all movement states, stamina, lean, mantle, fall damage, values from `player_movement.tres`.
- [ ] Input map with every default binding for mouse and keyboard and gamepad; remapping UI stub.
- [ ] Interaction system: the dot and label, tap vs hold for every interactable, a base `Interactable` component.
- [ ] Doors (all states, careful open), drawers, windows, light switches.
- [ ] Holding and carrying: one-handed, two-handed with walk speed and view blocking, throwing with charge.
- [ ] Inventory: pockets and a volume-based bag, with the diegetic bag view and a list view.
- [ ] Rendering, from the tested look (`reference/godot_look_test/`, chapter 10 "Godot implementation"): `print_run_post.gdshader` on the player camera, `skin.gdshader` on all skin materials, the texture bake (`tools/texture_bake/print_bake.py`) run on every imported albedo, the day and night light and environment presets, native resolution up to 4K. The halftone process and two-ink prints (`print_run_v5.glsl`) are only needed later for wanted posters, the Ledger and photo mode.
- [ ] The style test: rebuild the look test's day and night frames in the game project and match `docs/bible/img/godot_look_test.jpg`.
- [ ] Noise events: the player emits typed sound events with radii (surface multipliers included) through `Events`.
- [ ] A test room ("the gym") with every interactable type, surfaces and lighting cases.

**Done when**
- Movement feels weighty and responsive in the gym on both input devices.
- Every door, drawer and window obeys the tap and hold rule.
- A TV can be picked up, carried two-handed through a door that is ajar, and thrown.
- The debug noise overlay shows correct radii by speed and surface.
- 60 fps at native 4K in the gym on the 4K target hardware, and 1080p on the minimum hardware.
- The style test in `10_art_direction.md` passes: recognizable with no HUD, readable day and night, the same print at 1080p and 4K.

---

## Phase 3: Graybox block, streaming and materialization

**Read:** `04_alife.md` (Two levels), `11_technical_architecture.md` (World streaming, Materialization).

**Tasks**
- [x] Graybox two blocks of Mercer Flats at real scale from the district plan: streets, rowhouses, Lucky's Mart, the Carver Arms, the garage apartment on its service alley, the rail cut, and the Harborview Motor Inn in the Old Harbor by the river.
- [x] Whitebox the whole launch area from `design/map/lots_v2.json` (pass 1 of "Building the city" in `10_art_direction.md`): every building as a mass at real footprint and floor count, streets, sidewalks, alleys, the rail cut and the waterfront, generated by the world builder and streamed. The Surveyor agent checks scale against the map and the Phase 2 movement metrics.
- [x] Whitebox the motel cut (`01_world.md`, Mercer Flats in detail): the fence gap behind the motel, the yards, and the climb over the wall into the park alley, with every step sized to the mantle range. Timed from the motel door to the park at a jog: a little over a minute and a half, about the same as the street route (decided: the cut is for cover, not speed).
- [x] Streets built for the vehicles to come (scooter and taxi in Phase 11, cars later): roads as their own drivable surface (surface `asphalt`, their own collision layer), real two-lane widths from the map, 0.15 m curbs with driveway and alley cuts, service alleys wide enough for the scooter. Nothing drives yet.
- [x] Chunk streaming with threaded loading. Load ahead along the player's velocity so a taxi at 20 m/s never reaches an unloaded chunk.
- [x] Map the Phase 1 test district data to these graybox buildings (replace the 2D plan with real positions).
- [x] Hero interiors: the Harborview Motor Inn (office and two floors of rooms), and the Carver Arms (all 8 units, the landlord's office, stairs).
- [x] Procedural interior assembly from 4 room templates (kitchen, bedroom, living room, bathroom), seeded by unit id.
- [x] Materialization bridge: citizens within 120 m spawn as capsule NPCs at schedule-consistent spots and walk navmesh paths; leaving the radius writes them back.
- [x] Day and night: time-of-day lighting blend (graybox colors only).

**Done when**
- The player can walk both blocks, the motel and every unit of the Carver Arms with no loading screen.
- Following a citizen on foot from home to work and back across the online radius boundary never shows a pop-in or a duplicate.
- A procedural unit looks identical on every visit and remembers a moved chair after leaving and returning.
- The whole launch area can be walked in whitebox with no loading screen, and the developer agrees it feels the right size.
- A debug fly-through at 20 m/s along the main streets never shows a missing chunk.
- The motel cut takes a little over a minute and a half at a jog from the motel door to the park, within 15 seconds of the street route.

---

## Phase 3A: Look lock

Goal: the game's frames match the concept frames (`docs/bible/img/final_look.jpg`) in kind, not just in grade, before any art is built on top. The whitebox city today reads grainy and lightly inked because it has no textures at all: every surface is a flat color, so the post's grain, paper fibre and banding dither are the only detail on screen, and ink only appears on silhouettes. In the concepts most of the ink and grit lives in the textures (mortar lines, cracked slabs, window frames, soot) and the post only finishes the frame (chapter 10, "The look in one line": "the style lives in the assets"). This phase builds that asset half of the look as a pipeline and lays a first coat of it over the whole whitebox city, so Phase 3B's kit drops into a look that is already proven.

**Read:** `10_art_direction.md` (The look, Godot implementation, Assets in this style, Rendering rules, Gameplay links, Style test), `tools/texture_bake/print_bake.py`, `docs/bible/img/final_look.jpg`, `docs/bible/img/style_comparison_3way.jpg`.

**Tasks**
- [x] Comparison rig (`game/tools/look_compare.gd`, sheet in `docs/screens/look/compare.png`): fixed in-game cameras that frame the same shots as the concept panels (day street, night street, day close, night close, first person on the curb) on a Mercer Flats street, rendered headless into a side-by-side sheet with the concept panel next to each. Every later task is judged on this sheet.
- [x] Texture import pipeline (`python tools/texture_bake/print_bake.py`, `tests/unit/test_textures.gd`): every albedo under `assets/textures/` goes through `tools/texture_bake/print_bake.py` with the preset from its name (line strength table in chapter 10), imported with nearest filtering and mipmaps. One command bakes the folder; a test fails if an imported texture skipped the bake.
- [x] The base texture set (`tools/texture_bake/author_base.py`), 128 to 256 px, authored as clean shapes before the bake: two brick variants and a painted clapboard for rowhouses, concrete block for the Docks, sidewalk slab with joints and cracks, asphalt with patches and a lane line, curb, roof tar, window (frame, sill, dark glass), door, and the motel's painted block. Each one baked with its preset.
- [x] World mapping for the whitebox: the world builder emits world-scale UVs (box projection, fixed texels per metre) and a material per surface type, so every mass, road, sidewalk and yard in the city wears its texture at the right scale with no per-building work. Window and door textures are laid on facades at floor heights from the lot's floor count, so a mass reads as a building from the street. Done as one shared shader (`game/shaders/world_surface.gdshader`): each vertex carries its surface type in its colour alpha, walls pick a texture per district (`district_walls` in the build tuning) and get a window per 3.2 m bay per floor, with a door on some ground-floor bays. Stand-in only: Phase 3B replaces every mass.
- [x] Grime gradients: darkening at wall bases and under roof edges, per chapter 10 "Environment". Done in `world_surface.gdshader` from each wall's height (a wall is one quad, so vertex colour has no vertices to grade across); strengths and heights are shader uniforms.
- [x] Grime decal kit: wall-base soot, drips under sills, sidewalk stains, lane oil and gutter litter, scattered at the densities in chapter 10, with polygon offset and no depth write. Done: soot and sill drips are drawn by `world_surface.gdshader` (the whitebox has no real sills); stains, spots, oil and litter come from one 16-cell atlas (`tools/texture_bake/author_decals.py`, four variants of each) as flat quads scattered along the street lines by `game/scripts/util/grime_decals.gd` with a seeded RNG, lifted 8 mm with no depth write.
- [x] Graffiti (added by the developer): 256 unique generated pieces, each placed once on a street-facing wall (chapter 10, Graffiti).
- [x] Post settle: tune grain, paper fibre and banding against textured frames, not flat ones. Settled by the Low Tide grade (decided by the developer, chapter 10): grain 3%, lines 0.5, no paper tint, half render scale. 1080p and 4K checked on the style test (2026-12-08): the same apart from sharpness. Ink line width and strength are checked at 1080p and 4K against the concept panels.
- [x] Lighting check on the textured city (street lamps and lit windows built; night fog end 120 m, kept by the developer; 4K frame time on the developer's PC, uncapped: about 530 fps day and night, worst frame 26 ms while streaming at taxi speed): shadow length and color, SSAO and fog against the concept panels by day and by night, with changes written back to the presets and chapter 10.

**Done when**
- Each comparison pair reads as the same game by eye, and the developer signs off the sheet.
- Flat untextured surfaces no longer appear anywhere a player can see in the whitebox city.
- Chapter 10 and `print_run_post.gdshader` agree on every number.
- The Phase 2 style test still passes, including 1080p against 4K and the darkest-spot test at night.
- 60 fps at native 4K on the target hardware walking Mercer Flats at night.

---

## Phase 3B: City art I: the build passes

Goal: the two Phase 3 blocks go through every pass of "Building the city" (`10_art_direction.md`) and come out looking like `docs/bible/img/final_look.jpg`, lived in and fun to explore, before any deep system is built on them. The rest of the launch area gets the layout and flow pass, so the whole city is good to move through early. The modular kit made here is the one every later block reuses. Done early so the look and the pass pipeline are proven on real streets, and Phase 4 builds NPC navigation on final geometry. People are not in this phase; their look arrives in Phase 4.

The bar for buildings is high, decided by the developer: every building the player walks past must look very good up close, as good as the concept panels, not a textured box. The Phase 3A wall shader is a stand-in and none of it carries into the kit.

**Read:** `10_art_direction.md` (Building the city, Modeling workflow with Claude, budgets), `01_world.md` (Mercer Flats, brands, signage), `04_alife.md` (what the sim knows about each lot), `design/motel/notes.md`.

**Tasks**
- [x] Pass 2, layout and flow, across the whole launch area (Runner agent): routes, shortcuts, climbable fences, fire escapes to roofs, hiding spots, chase loops. Briefs in `design/blocks/`. Closed 2026-12-11: every home loop under two minutes at a jog on streets alone (`docs/screens/flow/jog_times.md`; the motel to Lucky's Mart is 120 s, before the motel cut), starter block routes pass `block_routes_check`.
- [x] Weather, look and sim (added 2026-12-10, developer's call; docs/plans/weather.md): rain spells with rare clear days, smog haze after rain burning off to golden, wet surfaces with reflections and puddles, rain streaks and splashes, F7 debug, weather study shots. Gameplay effects of weather come in later phases.
- [ ] Pass 3, architecture (Architect agent, Blender MCP): rowhouse facade modules (brick variants, windows, doors, cornices, stoops, fire escapes), storefront module, roof caps, snapped to the lot grid. Hero exteriors: Lucky's Mart, the Carver Arms, the garage apartment and its service alley, and the Harborview Motor Inn from the developer's sketch.
- [ ] Pass 4, set dressing (Dresser agent): street kit (cracked asphalt and sidewalk, grime decals, curbs, streetlights with wires, hydrants, dumpsters, trash cans, newspaper boxes, mailboxes, fences, parked car shells), every texture through `tools/texture_bake`.
- [ ] Pass 5, lived in (Resident agent): per-unit details picked from who lives there in the sim.
- [ ] Pass 6, stories (Storyteller agent): at least three scenes per block; the sim-driven ones (closure, arrest, turf change) swap when the world changes.
- [ ] Pass 7, signs and brands (Sign painter agent): store signs, posters, graffiti by faction turf, street names, house numbers.
- [ ] Pass 8, light and mood (Gaffer agent): lit windows follow who is home through the `World` API, shop hours, neon on Lucky's Mart, safe dark spots. Started 2026-12-11: windows follow the hour (stand-in until the sim knows the real buildings); `tools/dark_spots_check.gd` proves every hiding spot is dark under the lamps and lists each block's darkest ground. Left: who is home (needs the Phase 4 sim bridge), shop hours and neon (need storefront and sign models), lamp flicker (with the lamp model).
- [ ] Pass 9, exploration (Runner agent): rewards off the main street tied to systems (stash spots, ways into yards, rooftop views).
- [ ] The Critic agent reviews every pass at player height, day and night, and sends work back; the developer reviews each block at the end.

**Done when**
- Each starter block meets every "proven when" line of the nine passes, and the developer signs off the look.
- Day and night screenshots of the real blocks pass the style test in chapter 10 and sit beside `final_look.jpg` without looking like a different game.
- A chase can be broken in every block of the launch area, in whitebox or better.
- 60 fps at native 4K on the target hardware walking the starter blocks at night.
- The kit is documented in `assets/models/README.md` well enough that Phase 15 builds the other blocks from it without new modules for common pieces.

---

## Phase 4: Embodied NPCs

> Also in this phase (chapter 15): NPCs spawn with Fat and Fit levels; the 8 body blend shapes on the citizen rig and garments.


**Read:** `05_npc_ai.md` in full.

**Tasks**
- [ ] Sight (cones, light level sampling, three-point raycasts) and hearing (typed sound events, wall occlusion).
- [ ] Awareness model with the telegraph rule and barks.
- [ ] The caption system's first version (`09_ui_audio.md`, Voice): `CaptionDirector`, the `LcdPanel` component with day and backlit modes, the clip layout, `CaptionLine` character reveal, edge placement with direction markers, a placeholder blip set. Barks are its first user.
- [ ] Behavior state machine: Routine, Suspicious, Alerted, Fleeing, Confronting, Searching, Calling Police.
- [ ] Home behavior: Empty, Asleep, Awake, wake rules, TV masking, dogs.
- [ ] Environmental suspicion (opened doors, lights, missing items in their own home).
- [ ] Temperaments.
- [ ] Debug overlays: sight cones, awareness numbers, light level.

**Done when**
- A sleeping resident wakes from a loud noise but not from careful movement, every time, predictably.
- A resident who comes home to an open window investigates it.
- A tester who has played 20 minutes can predict when an NPC will notice them.

---

## Phase 5: Money, inventory, apartment, rent, saving

> Also in this phase (chapter 15): food types and the fridge, daily Fuel balance and Fat points at sleep, the bathroom mirror.


**Read:** `07_economy.md` (Two kinds of money, Costs of living), `11_technical_architecture.md` (Saving).

**Tasks**
- [ ] `Economy` autoload: dirty and clean money, physical cash items, transactions log.
- [ ] Stashes as containers with search difficulty.
- [ ] The home ladder (`07_economy.md`): motel room 2 (no customization, housekeeping, Do Not Disturb), the garage apartment and Carver Arms 4B with furniture placement, moving and deposits. Chandlery Lofts can wait for Phase 13.
- [ ] Rent cycle with the missed-rent escalation, the landlord as an A-Life NPC.
- [ ] Hunger, eating, the 04:00 rule, sleep fast-forward with the offline sim running.
- [ ] The starting debt with Rosa's due date and weekly interest.
- [ ] `SaveManager` with JSON saves, versioning, atomic writes, and save/load for every system so far.
- [ ] Save round-trip test from chapter 11.

**Done when**
- The player can survive a week: eat, sleep, pay rent from a cash stash, and see the debt countdown.
- Missing rent runs the full escalation through eviction.
- Saving and loading mid-week restores everything, and the round-trip determinism test passes.

---

## Phase 6: Product I: growing weed and selling it yourself

**Read:** `06_activities.md` (Product: Weed, Channel 1), `07_economy.md` (Prices and demand), `03_player_and_controls.md` (Planting and tending, Bagging, Haggling, Counting cash).

**Tasks**
- [ ] Wendell as a supplier (seeds, closet tent kit, pots, soil, nutrients, watering can, timer).
- [ ] Plants as physical objects with `PlantRecord`, stages, the five care factors, visible problem telegraphs, and stage meshes (placeholders fine).
- [ ] Growth runs offline when the player is away (the plant record advances with the clock).
- [ ] Harvest, drying line, trimming minigame, curing jars, quality calculation.
- [ ] Bagging minigame with scale and weight.
- [ ] Customers: A-Life citizens with `CustomerProfile`, pager orders, meeting spots, the handoff, payment, counting cash, short weight checks.
- [ ] Free samples and referrals.
- [ ] Demand per district and quality-based pricing.
- [ ] Grow smell and the Nosy neighbor rumor.
- [ ] Reputation tracking (tiers 1 to 2).

**Done when**
- From a fresh save, the player can buy a kit, grow two plants to harvest in about 2 hours of play, and sell the crop to at least 5 customers.
- Neglecting water for a day shows drooping leaves before quality drops.
- Quality visibly changes price and customer reactions.
- A customer refers a friend after a Premium sale.

---

## Phase 7: Heat I

**Read:** `08_heat_and_police.md`, `05_npc_ai.md` (Witnesses, Police officer behavior).

**Tasks**
- [ ] Street heat per district with thresholds and decay.
- [ ] Witness descriptions (clothes, vehicle, face, flavor), naming witnesses, reports.
- [ ] Patrol officers (on foot first) that react to what they see.
- [ ] Stop and search with conspicuousness and hidden compartments.
- [ ] Pursuit and losing pursuit.
- [ ] Arrest flow: confiscation, holding cell, phone call, bail, release.
- [ ] Case file and Det. Szabo with a basic evidence model (no raids yet).
- [ ] Witness management: pay, intimidate, persuade.

**Done when**
- Selling in view of a Nosy neighbor leads, over a few days, to a visible change in patrols.
- The player can be stopped, searched, arrested, bailed out, and continue playing.
- Changing clothes after a witnessed crime prevents a description match.

---

## Phase 8: Burglary and fencing

**Read:** `06_activities.md` (Burglary, Fencing), `03_player_and_controls.md` (Lockpicking).

**Tasks**
- [ ] Lockpicking minigame for lock tiers 1 to 3.
- [ ] Entry points on buildings, keys as items, keys on hooks and under mats.
- [ ] Casing: watching a home fills its schedule in the notebook.
- [ ] Loot tables per room template and wealth; hot goods tagging.
- [ ] Home alarms (with fake stickers) and the 30-second entry delay.
- [ ] Marisol's Pawn & Loan with appraisal and hot-goods pricing.
- [ ] Burglary victims respond through A-Life (change locks, buy a dog, gossip).
- [ ] Three hand-built burglary targets that meet the 2 + 1 rule.

**Done when**
- Each hand-built target can be done at least two ways plus one discovered route.
- A burgled victim's home changes on the next visit (new lock or dog).
- Stolen loot can be fenced, and hot goods visibly pay less.

---

## Phase 9: Vertical slice gate

**Goal:** prove the game is fun before building more.

**Tasks**
- [ ] Polish pass on the two graybox blocks: placeholder art upgraded to first-pass Print Run assets for the motel, the Carver Arms, Lucky's Mart and three homes.
- [ ] Radio with one station of placeholder music and a dynamic news segment from the event log.
- [ ] A 60-minute guided playtest script with no hand-holding.
- [ ] Five outside playtesters.

**Done when (gate)**
- At least four of five testers keep playing past 45 minutes without being asked.
- At least three describe a moment the simulation created that they found memorable.
- The developer decides go, change, or cut, and records it in `docs/PROGRESS.md`.

If the gate fails, the next phase is a redesign of whatever testers found weakest, not Phase 10.

---

## Phase 10: Product II: cooking, additives, the Ferrante arrangement

**Read:** `06_activities.md` (Saltwater, Additives, Channel 2), `01_world.md` (The Ferrante family and the player's product).

**Tasks**
- [ ] Cook station (stove-top tier and a proper station), fictional recipes, the heat band minigame, scorching.
- [ ] Additives and effect tags; combos discovered and recorded in the notebook.
- [ ] Customer effect preferences.
- [ ] Rosa and the arrangement: wholesale, consignment, standing orders, quotas.
- [ ] Dependency tracking and Rosa's rising cut.
- [ ] The Mercer Boys as a second, worse buyer.
- [ ] Packaging types.

**Done when**
- The player can choose, for the same batch, between selling it themselves, wholesaling to Rosa, or consigning it, and each choice has a visible tradeoff.
- Relying on Rosa for most income triggers a cut increase within two in-game weeks.

---

## Phase 11: Legal jobs and Standing

> Also in this phase (chapter 15): home workouts (push-ups, sit-ups, curls) with their minigames, the Fit track, running routes.


**Read:** `06_activities.md` (Legal jobs), `17_legal_life.md`.

**Tasks**
- [ ] Scooter (first vehicle) with first-person driving.
- [ ] Pizza job: tickets, deliveries, doors, tips, the notebook interior log.
- [ ] Taxi: the cab, fares, the meter, leads from passengers.
- [ ] Dock work with the 6 AM shape-up, lashing and forklift minigames (crane at rank 3).
- [ ] Legal wages as clean money.
- [ ] Standing (chapter 17): tiers 1 to 4, sources, effects on leases, bank and stop-and-search.
- [ ] Five career ranks for pizza, taxi and dock work, with write-ups, firing and rank-up scenes.

**Done when**
- A pizza shift reveals at least three useful interiors and pays enough to cover a week's rent over three shifts.
- A taxi shift produces at least one actionable lead on average.
- A player who only works legal jobs reaches Worker Standing and rank 2 in one job within 5 in-game days.

---

## Phase 12: Store robbery and mugging

**Read:** `06_activities.md` (Store robbery, Mugging), `05_npc_ai.md` (Store clerk behavior).

**Tasks**
- [ ] Security tiers 1 to 4 with their rules, the VHS tape, the silent alarm, armed clerks.
- [ ] The police countdown on the watch.
- [ ] Register, safe and back room loot.
- [ ] Chain-wide tier bump after robberies.
- [ ] Mugging with wealth cues and temperaments.

**Done when**
- Each tier requires a different approach to succeed.
- A store robbed repeatedly can close through A-Life.

---

## Phase 13: Staff, cork board, dealers, Pearls, fronts and laundering

**Read:** `07_economy.md` (Laundering, Properties, Staff), `06_activities.md` (Channel 3, Pearls, Production staff).

**Tasks**
- [ ] Property purchases (rowhouse basement, laundromat, fish market cold room) and upgrades (wiring, power limit, carbon filter).
- [ ] Enrun power bills.
- [ ] Staff hiring through contacts, the cork board, status tags, wages, loyalty, ambition, grudge timers.
- [ ] Growers, cooks, runners, clerks.
- [ ] Dealers and corners: neutral and faction corners, restocking, collection, skimming.
- [ ] Pill press and stamps with stamp reputation.
- [ ] The laundromat front: running it (the legal minigame), believable revenue, laundering steps, audits.
- [ ] Fleece Bank and deposit reporting.

**Done when**
- The player can run a basement grow staffed by a grower, supply two dealers through a runner, and launder the proceeds through the laundromat, managed entirely from cork boards.
- Paying staff late visibly leads to a skimming event within a week.

---

## Phase 13 addendum

- [ ] The laundromat runs as a real business (`17_legal_life.md`, Owning a business): hands-on machine repair, coin boxes, prices against competitors.
- [ ] Shakedowns of player-owned businesses with all five responses.

---

## Phase 14: Factions and world events live

**Read:** `04_alife.md` (Factions, World events), `08_heat_and_police.md` (Raids).

**Tasks**
- [ ] Faction strategic turns react to the player: expansion into the player's corners, raids on the player's properties, phone calls with offers and threats.
- [ ] Power vacuums and new crews.
- [ ] World events for v1: crackdown, rolling blackout, gang war (Mercer Boys vs a new crew), new port security rules, big seizure.
- [ ] Port shipments in the sim (chapter 16): weekly ship schedule, inspection rolls, seizures causing shortages, tip-offs.
- [ ] Cigarette runs and swag (Rep 1), Teddy's dock side jobs (Rep 2), the dock tax.
- [ ] The overseas catalog: Hollis thread, the Book, fax ordering, container and air routes, bonded warehouse and ice truck pickups, controlled delivery tells.
- [ ] Raids with the warning window.
- [ ] The Carver Ledger front page and WCRV morning segment fully driven by the event log.
- [ ] Rep tiers 3 to 4 content in v1 districts.

**Done when**
- In a 30-day playthrough, the factions take at least one action against the player that the player did not provoke directly.
- A crackdown can be triggered and survived.

---

## Phase 15: v1 content, full

> Also in this phase (chapter 15): Iron Pier Gym, bench and heavy bag, Boxing skill, NPC body drift in the A-Life sim, gym regulars and comments.


**Read:** `01_world.md` (Mercer Flats and the Docks in detail), `10_art_direction.md`, `09_ui_audio.md`.

**Tasks**
- [ ] Passes 3 to 9 of "Building the city" for the rest of Mercer Flats (12 blocks) and the Docks, with the same agents, built from the Phase 3B kit.
- [ ] 12 hero interiors; room templates for every minor unit type.
- [ ] 250 citizens, 30 named NPCs, all v1 contacts with their threads (Wendell, Rosa, Marisol, Szabo, Big Nero, Lou, Deuce, Mrs. Okafor, Teddy, Merle, Hollis, Ines Quintero).
- [ ] All three radio stations with music, ads and news templates.
- [ ] Captions and voice blips (`09_ui_audio.md`): the clip and the thread layouts with their open and close rules, the reply menu, page alerts, the status row, a VoiceProfile for every named contact, 6 civilian profiles per gender, sound captions, the Conversations log. Record the nonsense syllable sets.
- [ ] Parody brand signage, packaging, billboards, the Seaborne countdown.
- [ ] Low tide and the Pier 9 outfall route.
- [ ] Long-term goals and the retire screen.

**Done when**
- Every element in the v1 column of `12_data_specs.md` (Sample data set for v1) exists.
- A full playthrough from a fresh save to Rep 4 is possible in v1 districts.

---

## Phase 16: Hardening, accessibility, Steam, demo

> Before the Steam page: confirm the name. Search the USPTO trademark database for "Slumscape" in class 9 and 41, check Steam and itch.io again, and register the domain and social handles the same week.


**Tasks**
- [ ] Performance pass to the budgets in chapter 11 on the target hardware.
- [ ] 90-day soak test passes.
- [ ] Save migrations framework tested.
- [ ] All accessibility features from chapter 3.
- [ ] Settings menu complete; the title screen and pause menu.
- [ ] Steamworks: achievements (one per long-term goal plus 20 more), cloud saves.
- [ ] A 60-minute demo build for a Steam Next Fest.
- [ ] Crash logging.

**Done when**
- No crash in 10 hours of mixed testing.
- 60 fps on the target hardware in the busiest area of Mercer Flats at night.

---

## Phase 17: Early Access launch

- [ ] Store page, trailer, screenshots (night under sodium light sells the look in short clips).
- [ ] Roadmap posted publicly: Updates 1 to 4.
- [ ] Day-one patch window and a bug report channel.

---

## After launch: updates

| Update | District | New activities |
| --- | --- | --- |
| 1 | Ironside | Car theft and chop shop, car export for Duffy Bros., pickpocketing, mob collection, bootlegs, contract work Rep 1 to 3 (Sully, Otis Pell, Det. Albano, the MO system); jobs: tow and repo, security company, locksmith, skip tracer, bartender, mechanic |
| 2 | Gilman Heights | The Vosko war arc, Gilman Pain & Wellness, blackmail, insurance jobs, protection and turf, lending, landlord buildings, security tier 5, high-value burglary |
| 3 | Downtown | Counterfeiting, gambling, construction and Rusty's, Standing tier 5, boat runs and the Paper section, the federal port task force, the casino opening, Rusty's front |
| 4 | Bayview | Heists, contract work Rep 4 to 5 (counter-contracts, the book), control of the waterfront, Rep 5 content |
| Later | | Co-op (if the architecture held), more strains and recipes, modding support |

## Scope levers

If time runs short, cut in this order: dock day labor, Pearls (move to Update 1), the jail sequence (replace with a time skip), the fish market cold room, dynamic radio news (replace with fixed segments), unique voice profiles for minor contacts.

**Never cut:** the A-Life simulation, growing and selling product, the Ferrante arrangement, the living citizens in their homes, rent and the apartment, heat. Those are the game.

## Risk register

| Risk | Likelihood | Impact | Mitigation |
| --- | --- | --- | --- |
| Scope overruns | High | High | Phase gates, scope levers, Early Access with two districts |
| A-Life is not fun to watch | Medium | High | It is Phase 1, tested before any 3D content exists |
| Sim performance at 600 citizens | Medium | High | Offline abstraction, budgets, move hot loops to C# if needed |
| Procedural interiors feel samey | Medium | Medium | More templates per district, one unique object per unit |
| Automation gets hard to debug for players | Medium | High | Cork board status tags from the first staff feature |
| Steam content review for a drug-dealing game | Low | High | Fictional products and recipes; comparable games already on Steam |
| Print Run style tires the eye or hurts readability | Medium | High | Style test in Phase 2 with outside testers; line strength, grain, misregistration and clean image settings |
| Solo burnout | High | High | Fixed weekly hours, monthly playtests, outsource music |

## How to start a phase with Claude Code

Paste this, replacing N:

> We are starting Phase N of `docs/bible/13_production_plan.md`. Read `CLAUDE.md`, then the chapters listed under Phase N. Write a short plan listing each task in order with the files you will create or change. Wait for my go-ahead, then implement task by task, running tests after each, and update `docs/PROGRESS.md` as you go.
