# 11. Technical architecture

## Engine and language

- **Godot 4, latest stable 4.x release.** Pin the exact version in `project.godot` and `docs/PROGRESS.md`; upgrade only between phases.
- **GDScript with static typing everywhere.** If profiling shows the simulation core is too slow, move only the hot loops in `scripts/sim/` to C# or a GDExtension module, behind the same API.
- **Physics:** Jolt (built into Godot 4.4+) for stable stacking and carried objects.
- **Renderer:** Forward+ on desktop, rendering at native resolution up to 4K. The Print Run look comes from vertex-lit materials, fog to paper and one full-screen post shader (`print_post`) plus a half-resolution fluoro mask pass (see `10_art_direction.md`).
- **Testing:** GUT for unit tests; custom headless soak runner.

## Folder structure

```
res://
  addons/                    # GUT and any third-party plugins
  assets/
    models/<category>/       # glTF imports
    textures/                # quantized textures
    audio/{sfx,voice,music,radio}/
    fonts/
  data/
    tuning/                  # tuning resources (.tres): movement, prices, heat, sim rates
    items/                   # ItemDef resources
    products/                # ProductDef, StrainDef, RecipeDef, AdditiveDef
    npcs/                    # Archetype, BarkSet, NameList resources
    buildings/               # BuildingDef, RoomTemplate resources
    factions/                # FactionDef resources
    jobs/                    # GigJobDef, ContractDef resources
    districts/               # DistrictDef resources
  scenes/
    main/                    # boot, title, main game scene
    world/<district>/        # district chunks, street pieces
    interiors/hero/          # hand-built interiors
    interiors/templates/     # room templates for procedural furnishing
    player/
    npc/
    props/
    vehicles/
    ui/
    debug/
  scripts/
    autoload/                # singletons (see below)
    sim/                     # headless A-Life: pure data and logic, no scene nodes
    ai/                      # embodied NPC behavior
    player/
    systems/                 # production, economy, heat, laundering, staff, etc.
    world/                   # streaming, doors, time of day
    ui/
    util/
  shaders/
  tests/
    unit/
    soak/
  tools/                     # Python and GDScript editor tools
docs/
  bible/
  PROGRESS.md
  IDEAS.md
```

## Autoloads

Keep autoloads few and focused.

| Autoload | Responsibility |
| --- | --- |
| `Events` | Global signal bus. Only signals, no state |
| `GameClock` | In-game time, day and week; emits `minute_passed`, `hour_passed`, `day_started`, `week_started`; time scale control |
| `World` | Owns the A-Life simulation (`SimWorld` instance), the record stores and the materialize/dematerialize bridge |
| `Economy` | Player money (dirty and clean), transactions, prices; listens to events |
| `Heat` | The three heat meters, cases, witnesses-to-evidence |
| `SaveManager` | Collects and restores state from every system through a save interface |
| `Settings` | Player settings, input remaps, accessibility |
| `AudioDirector` | Mixing buses, ducking, radio stations |
| `Debug` | Debug console, overlays, cheat commands (stripped from release builds) |

## The simulation core (`scripts/sim/`)

The core rule: **sim code never touches scene nodes.** It is plain classes (`RefCounted`) and dictionaries, testable headless.

```
SimWorld
  ├─ CitizenStore        # Array of CitizenRecord, indexed by id
  ├─ BuildingStore       # BuildingRecord: owner, units, security, occupants
  ├─ BlockStore          # BlockRecord: rent, value, crime, vacancy, foot traffic
  ├─ FactionStore        # FactionRecord: treasury, turf, members, goals
  ├─ BusinessStore       # BusinessRecord: revenue, health, security tier
  ├─ CaseStore           # Police cases and evidence
  ├─ EventLog            # Every notable event with time, place, actors, type
  ├─ ScheduleSystem      # Advances citizen schedule blocks each in-game minute
  ├─ LifeEventSystem     # Daily citizen life events
  ├─ CrimeSystem         # Offline crimes by rival criminals
  ├─ FactionSystem       # Weekly strategic turns, reactive turns
  ├─ PoliceSystem        # Pressure allocation, offline interruptions, case progress
  ├─ EconomySim          # Business health, block values, development spread
  ├─ RumorSystem         # Gossip propagation along relationship links
  └─ WorldEventSystem    # Threshold checks for crackdowns, wars, casino, blackouts
```

- Each system has a `tick(delta_minutes: int)` or `on_hour(hour: int)` / `on_day(day: int)` entry point called by `World` in response to `GameClock`.
- Each system owns its own `RandomNumberGenerator` seeded from the world seed plus a fixed system offset.
- Systems communicate inside the sim through the `EventLog` and direct store queries, never through scene signals. `World` forwards relevant sim events to the global `Events` bus for the game layer.

### Materialization bridge

- `World` tracks an **online radius** around the player (default 120 m) and the building the player is in.
- Each frame budgeted pass: find records that should be online and are not; spawn their NPC scene at a position consistent with their schedule block, out of the player's view if possible. Find embodied NPCs that should go offline; write their state back to the record and free them.
- Embodied NPCs write state changes (position, activity, awareness memory, inventory changes) back to their record when dematerialized and on save.

## Event bus

Signals on `Events` are the contract between systems. Examples:

```gdscript
signal crime_committed(crime: CrimeEvent)          # type, place, actor_id, witnesses
signal witness_reported(report: WitnessReport)
signal sale_completed(sale: SaleEvent)             # product, qty, quality, price, buyer_id, district_id
signal batch_finished(batch: BatchResult)          # product, qty, quality, effects
signal plant_stage_changed(plant_id: StringName, stage: int)
signal money_changed(kind: StringName, delta: int, reason: StringName)
signal heat_changed(meter: StringName, scope_id: StringName, value: float)
signal property_acquired(building_id: StringName)
signal staff_status_changed(staff_id: StringName, status: StringName)
signal world_event_started(event_id: StringName)
signal player_arrested(charges: Array[StringName])
```

Event payloads are small typed classes in `scripts/util/events/`, not loose dictionaries.

## Data-driven content

All content definitions are Godot Resources (`.tres`) authored in the inspector under `data/`. Schemas are in `12_data_specs.md`. Rules:

- Definitions are read-only at runtime. Runtime state lives in records (sim) or component state (scenes).
- Every definition has a unique `id: StringName`, used in saves instead of resource paths.
- A `Registry` (part of `World`) loads all definitions at boot and indexes them by id.

## Saving and loading

- **Format:** one JSON file per save slot, plus a small header file (thumbnail, date, play time, in-game date).
- **Never** save with `ResourceSaver` or load `.tres` from the user's save folder. Resources can contain scripts, so loading a tampered save could run code.
- Every system implements:

```gdscript
func save_state() -> Dictionary
func load_state(data: Dictionary) -> void
```

- `SaveManager` gathers dictionaries by system id, adds a `version` integer, and writes atomically (write to `slot.tmp`, then rename).
- **Migrations:** when the save version increases, a migration function per version step upgrades old dictionaries. Never break old saves after Early Access starts.
- Expected save size at full city: under 5 MB uncompressed. Compress with `FileAccess.open_compressed` if larger.

## World streaming

- The city is split into **chunks** of about 60 x 60 m (a block or two). Each chunk is a scene with its own static geometry, navmesh and props.
- Chunks within 200 m load in the background with `ResourceLoader.load_threaded_request`; chunks beyond 260 m unload. The load point leads the player along their velocity (up to 3 s ahead), so driving at 20 m/s never outruns loading.
- Each chunk is two scenes: generated geometry (`chunk_<x>_<y>_base.tscn`, rewritten by the world builder from `design/map/`) and hand or agent work on top (`chunk_<x>_<y>_dress.tscn`, never touched by the builder), so a map change never wipes art.
- **Interiors:** hero interiors are scenes loaded when the player approaches their entrance. Minor interiors are assembled from room templates: each template has preset slots (counter, shelf, bedside, floor clutter) filled from random pools, seeded by building id only, never by the save, so every unit is identical on every visit and in every playthrough (decided by the developer, 2026-12-07: players learn the city and its cool spots, like a static map, while thousands of units still differ), and their state (moved objects, taken loot, broken windows) is stored in the building record.
- **Seeing in through windows (decided by the developer, 2026-12-11):** you can see into a home through its windows, and blinds are real objects that open and close. So a building's interior is loaded while its windows are in view at close range, not only when the player reaches the entrance; its front wall has openings exactly where the facade's windows are (the facade kit exports them to `data/buildings/rowhouse_anchors.json`); and when it loads, `HouseWindows.set_see_through` swaps that house's glass to clear glass (`facade_glass.gdshader`) and hangs a real `Blind` (`scripts/interaction/blind.gd`) behind every window whose household has blinds, in the state the street saw. Shades, curtains and the rest stay drawn on the glass for now. Beyond that range, or before the interior is in, the glass draws a stand-in room (`facade_window.gdshader`). Blind tilt and lift are building state, like broken windows.
- **Walk-up layouts (decided by the developer, 2026-12-11):** apartment buildings have hallways and stairways as well as rooms, modelled after real New York walk-ups. A row house is cut into one floor-through flat per storey: a stair hall along the party wall on the front door's side, a switchback stair (two flights a storey round a half landing, risers at most 0.19 m, 0.25 m treads, a solid divider between the flights) and each flat's locked door on its landing. The flat runs as a railroad flat from the street back: living room at the windows, kitchen with the bathroom beside the stair hall, bedroom across the back; upper storeys add a hall bedroom over the entry hall. The Carver Arms uses the same stair and flat plan round a central core with a lobby at the street door. Stoop houses (parlor floor raised over basement windows) have a cellar reached by a straight flight under the main stair, behind its own door. Storeys vary, fixed per building id: a stoop house's parlor floor may stay a double parlor (wide openings front to back), and an upper storey may be cut into two flats, a front studio entered through the hall bedroom and a rear flat down a private corridor beside the stair (tuning "Plan variants"). Halls are lived in: mailboxes and a buzzer panel by the street door, a radiator in the entry, a bulb over every landing that burns all night, a mat and a number plate at each flat door (`HallDressing`). Built by `ApartmentPlanner`, `WalkupKit`, `RowhouseInterior` and `HallDressing`; sizes in `data/tuning/house_interiors.tres`.
- **Detail marks importance (decided by the developer, 2026-12-13):** any place with an NPC inside it (a shop, a bar, a gym, a front, a fence's back room, a staffed office) and every player home (the motel room, the garage apartment, the Carver Arms flat, the harbor penthouse) gets a highly detailed interior: hand-placed dressing, unique props and clutter on every surface, so the level of detail alone tells the player the place matters. Unstaffed units behind ordinary windows stay on the assembled room templates. These interiors are hero interiors in the sense above (their own scenes), and their props go through the modelling queue one piece at a time.
- Doors to interiors are seamless: no loading screens. If an interior is not loaded in time, the door stays "stuck" for a moment with a rattle sound instead of showing a loading screen.

## Performance budgets

Targets, all at 60 fps:

| Hardware | Resolution |
| --- | --- |
| Minimum: GTX 1060 / RX 580, 16 GB RAM | 1080p |
| Recommended: RTX 3060 / RX 6600 | 1440p |
| 4K: RTX 3070 / RX 6800 | 2160p native |
| Steam Deck | 800p |

The low poly counts and vertex lighting make native 4K cheap compared with modern games; the simulation and draw calls, not pixels, are the main costs.

| Item | Budget |
| --- | --- |
| Frame time | 16.6 ms |
| Sim minute tick | 2 ms (spread across frames if needed) |
| Embodied NPCs | 40 max |
| Draw calls | Under 1,500 |
| Dynamic lights affecting a frame | 8 |
| Memory | Under 3 GB |
| Load from title to playable | Under 20 s from SSD |

## Debugging tools (built early)

- **Sim debug map** (`scenes/debug/sim_debug_map.tscn`): top-down view of districts, citizens as dots, faction turf tints, police pressure, inspector on click, time controls up to 100x. Runs without the 3D world.
- **In-game console** (backtick key in debug builds): `time set 23:00`, `money add dirty 5000`, `heat set street mercer 60`, `spawn npc archetype_clerk`, `sim run_days 7`, `teleport lucky_mart`, `plant grow_all 1`.
- **Overlays:** noise radius rings, NPC awareness numbers above heads, sight cones, light level at the player, navmesh.
- **Event log viewer** in game and in the sim map.

## Testing

- **Unit tests (GUT):** pure logic in `scripts/sim/` and `scripts/systems/`: price calculations, quality calculation, laundering caps, heat thresholds, schedule advancement, faction scoring, save round-trips.
- **Soak tests:** `tests/soak/run_soak.gd` runs the sim headless for N days with a seed and asserts the invariants in `04_alife.md`. Run before every merge to main.
- **Save round-trip test:** create a world, run 3 days, save, load, run 3 more days with the same seed, and compare the event log to an uninterrupted 6-day run. They must match.
- **Smoke test:** the game boots to the main scene, the player spawns, and 60 seconds pass with no errors.

## Version control

- Git with Git LFS for `assets/` binaries (models, textures, audio).
- `main` is always playable. Work on short branches per task.
- Commit messages: `phase-N: short description`.
- Tag each phase completion: `phase-N-done`.

## Build and release

- Export presets for Windows (and Linux for Steam Deck testing).
- Steamworks integration (achievements, cloud saves) through a maintained Godot Steamworks extension in Phase 13 only.
- Crash reporting: write a log file per session in `user://logs/`; offer to open the folder after a crash.
