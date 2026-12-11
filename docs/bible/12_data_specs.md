# 12. Data specs

Definitions are Godot Resources under `data/`. Each schema below is a `class_name` script in `scripts/util/defs/`. Runtime state lives in records (`scripts/sim/records/`), shown after the definitions.

Conventions:
- Every definition has `@export var id: StringName` and `@export var display_name: String`.
- Money is stored as `int` dollars. Weight in kg as `float`, volume in liters as `float`.
- Percentages are `float` from 0.0 to 1.0.
- References between definitions use ids (`StringName`), not resource paths, so saves stay stable.
- Each class shown below lives in its own script file, even when two are shown in one block.

## Item definitions

```gdscript
class_name ItemDef extends Resource
@export var id: StringName
@export var display_name: String
@export var category: StringName          # tool, loot, food, supply, product, key, cash, document, weapon, clothing
@export var weight_kg: float = 0.1
@export var volume_l: float = 0.1
@export var hands: int = 0                # 0 pocket, 1 one-handed, 2 two-handed
@export var street_value: int = 0
@export var conspicuousness: float = 0.0  # 0..1, used in police searches
@export var illegal: bool = false
@export var stack_max: int = 1
@export var model: PackedScene
@export var icon: Texture2D               # used only in the accessibility list view
@export var tags: Array[StringName] = []  # e.g. "electronics", "jewelry", "hot_trackable"
@export var graybox_size: Vector3 = Vector3(0.2, 0.2, 0.2)  # box stand-in until the model exists
@export var graybox_color: Color = Color(0.5, 0.5, 0.5)
```

Example: `data/items/loot_tv_crt_27.tres`

| Field | Value |
| --- | --- |
| id | `loot_tv_crt_27` |
| display_name | 27" CRT TV |
| category | loot |
| weight_kg | 30.0 |
| volume_l | 90.0 |
| hands | 2 |
| street_value | 300 |
| conspicuousness | 1.0 |
| tags | electronics |

## Product definitions

```gdscript
class_name ProductDef extends Resource
@export var id: StringName                # product_green, product_saltwater, product_pearls
@export var display_name: String
@export var unit_name: String             # "gram", "bag", "pill"
@export var base_street_price: int        # at Good quality
@export var unlock_rep: int
@export var unit_weight_kg: float
@export var unit_volume_l: float
@export var conspicuousness: float
```

```gdscript
class_name StrainDef extends Resource
@export var id: StringName                # strain_mercer_haze
@export var display_name: String
@export var seed_price: int
@export var veg_days: Vector2i            # min, max
@export var flower_days: Vector2i
@export var yield_g: Vector2i             # per plant
@export var quality_ceiling: int          # 0..100
@export var smell_strength: float         # 0..1
@export var temperature_band_c: Vector2   # ideal min, max
@export var difficulty: float             # 0..1, narrows care bands
@export var stage_meshes: Array[PackedScene]   # 5 growth stage meshes
```

```gdscript
class_name RecipeDef extends Resource      # fictional cooking recipes only
@export var id: StringName
@export var output_product: StringName
@export var steps: Array[RecipeStepDef]
@export var base_quality: int
@export var output_units_per_vessel_tier: Array[int]   # [10, 25, 60, 150]

class_name RecipeStepDef extends Resource
@export var input_supply: StringName      # supply_base, supply_reagent, supply_binder (fictional)
@export var amount: int
@export var heat_band: Vector2            # 0..1 gauge range to hold
@export var hold_seconds: float
@export var drift_speed: float
```

```gdscript
class_name AdditiveDef extends Resource
@export var id: StringName                # additive_mr_sleezy
@export var display_name: String
@export var effect_tag: StringName        # chatty, fizzy, wired, jittery, mellow, spicy, cut
@export var price: int
@export var quality_delta: int = 0
@export var yield_multiplier: float = 1.0
```

```gdscript
class_name ComboDef extends Resource
@export var id: StringName                # combo_party_line
@export var display_name: String          # "Party Line"
@export var required_tags: Array[StringName]   # [chatty, wired]
@export var price_multiplier: float = 1.15
```

## NPC definitions

```gdscript
class_name ArchetypeDef extends Resource
@export var id: StringName                # arch_citizen, arch_clerk, arch_cop, arch_dealer
@export var body_variants: Array[PackedScene]
@export var outfit_pool: Array[StringName]
@export var bark_set: StringName
@export var temperament_weights: Dictionary   # {freezer: 0.4, fleer: 0.3, talker: 0.15, hero: 0.1, opportunist: 0.05}
@export var base_hearing_mult: float = 1.0
@export var base_sight_range_m: float = 25.0
```

```gdscript
class_name BarkSetDef extends Resource
@export var id: StringName
@export var lines_unaware: Array[String]
@export var lines_suspicious: Array[String]
@export var lines_alerted: Array[String]
@export var lines_spotted: Array[String]

class_name VoiceProfile extends Resource
@export var id: StringName                 # vp_lou, vp_civ_m_03
@export var syllables: Array[AudioStream]  # 4 to 8 nonsense syllables, 40 to 90 ms
@export var pitch: float = 1.0
@export var pitch_variance: float = 0.06
@export var letters_per_second: float = 28.0
@export var blip_every: int = 2
@export var timbre: StringName             # bus effect preset: gravel, radio, thin, warm
@export var tag_color: Color

class_name DialogueLine extends Resource
@export var id: StringName
@export var speaker: StringName
@export var text: String                   # *word* marks emphasis
@export var mood: StringName               # calm, angry, scared, drunk, shout, whisper
```

## World definitions

```gdscript
class_name DistrictDef extends Resource
@export var id: StringName                 # district_mercer_flats
@export var display_name: String
@export var population_capacity: int       # 180 for Mercer Flats in v1
@export var police_response_s: int         # 120
@export var fog_colors: Dictionary         # time_of_day -> Color
@export var chunk_scenes: Array[PackedScene]
@export var blocks: Array[BlockDef]        # held directly so a district loads as one resource
@export var buildings: Array[BuildingDef]
@export var businesses: Array[BusinessDef]
```

```gdscript
class_name BlockDef extends Resource
@export var id: StringName                 # block_0
@export var display_name: String
@export var rect: Rect2                    # meters on the 2D city plan
@export var corners: Array[StringName]     # corner_kessler_8th: where dealers stand and turf is counted
@export var corner_positions: Array[Vector2]
@export var base_rent: int                 # $ per unit per month before crime and value drift
@export var base_property_value: int
```

```gdscript
class_name BuildingDef extends Resource
@export var id: StringName                 # bld_carver_arms
@export var display_name: String
@export var district: StringName
@export var block: StringName
@export var kind: StringName               # residential, business, mixed, industrial, civic
@export var units: Array[UnitDef]
@export var plan_position: Vector2         # meters on the 2D city plan (x east, y south)
@export var hero_interior: PackedScene     # null for procedural interiors
@export var room_templates: Array[StringName]   # for procedural units
@export var entry_points: Array[EntryPointDef]
@export var base_price: int
@export var base_security_tier: int

class_name UnitDef extends Resource
@export var id: StringName                 # bld_harborview_motel_12
@export var floor: int
@export var rooms: Array[StringName]       # room template ids or hero room names
@export var max_occupants: int

class_name EntryPointDef extends Resource
@export var id: StringName
@export var kind: StringName               # door, window, fire_escape, basement, pet_door, garage, roof
@export var lock_tier: int                 # 0 none .. 5 safe-grade
@export var discoverable: bool             # true for the "+1" explored route
```

```gdscript
class_name RoomTemplateDef extends Resource
@export var id: StringName                 # room_kitchen_small
@export var scene: PackedScene             # shell with marker nodes for furniture slots
@export var furniture_pools: Dictionary    # slot name -> Array[StringName] of prop ids, weighted by wealth
@export var loot_pools: Dictionary         # container slot -> loot table id
```

## Factions

```gdscript
class_name FactionDef extends Resource
@export var id: StringName                 # faction_ferrante
@export var display_name: String
@export var color: Color                   # turf tint on the debug and paper map
@export var starting_treasury: int
@export var starting_turf: Array[StringName]   # corner ids
@export var starting_members: int          # soldiers and dealers drawn from local citizens at new game
@export var street_crimes: Array[StringName]   # offline crimes its soldiers commit: mugging, robbery
@export var goals: Dictionary              # goal -> weight
@export var products_sold: Array[StringName]
@export var wholesale_rate: float          # what they pay the player for product, e.g. 0.40
@export var consignment_rate: float        # e.g. 0.60
@export var contact_npc: StringName
```

```gdscript
# Added for chapter 16
@export var dock_tax_rate: float = 0.0     # only the faction holding the waterfront sets this
@export var supply_route: StringName       # route_container, route_boat, route_air, route_local
@export var ship_slot: StringName          # which weekly ship carries their supply
```

## Smuggling (chapter 16)

```gdscript
class_name CatalogItem extends Resource
@export var id: StringName                 # cat_lamp_euro_600
@export var section: StringName            # genetics, grow, lab, press, goods, tools, paper, luxury
@export var display_name: String
@export var base_price: int
@export var volume_l: float                # decides which routes can carry it
@export var hollis_tier: int = 1           # 1 to 3
@export var inspect_mod: float = 1.0       # category risk on the inspection roll
@export var fed_attention: int = 1         # added per order
@export var gives_item: StringName         # the ItemDef delivered

class_name RouteDef extends Resource
@export var id: StringName                 # route_container
@export var lead_days: Vector2i            # min, max
@export var max_volume_l: float
@export var cost_rate: float               # on top of item price
@export var pays_dock_tax: bool
@export var inspect_mod: float
@export var pickup_location: StringName

class_name PortTuning extends Resource
@export var base_inspect: Array[float] = [0.02, 0.04, 0.07]   # by port security level
@export var paperwork_mod: Array[float] = [1.0, 0.8, 0.6]     # Hollis tier
@export var inside_man_mod: float = 0.5
@export var fed_mod_max: float = 2.0
@export var dock_tax_base: float = 0.15
@export var shortage_price_spike: Vector2 = Vector2(0.2, 0.6)
```

Runtime record `Shipment`: id, owner (faction or player), contents, route, ship id, departure day, arrival day, state (in transit, arrived, inspected, seized, collected, controlled), deposit paid.

## Contracts

```gdscript
class_name ContractDef extends Resource
@export var id: StringName
@export var tier: int                      # 1 message, 2 street, 3 faction, 4 high profile
@export var client: StringName             # faction id or citizen id
@export var target: StringName             # citizen id (generated contracts pick from A-Life)
@export var fee: int
@export var deadline_days: int
@export var accident_set_pieces: Array[StringName]
@export var envelope_errors: Array[StringName]   # deliberately wrong details
```

Runtime: player `name_score` (0 to 100), `mo_log` (method, weapon id, hour, district per contract), counter-contract state.

## Jobs

```gdscript
class_name GigJobDef extends Resource
@export var id: StringName                 # job_pizza
@export var display_name: String
@export var employer_building: StringName
@export var shift_hours: Vector2i          # 11, 23
@export var base_pay: int
@export var tip_range: Vector2i
@export var vehicle: StringName            # veh_scooter_nero
@export var reveals: StringName            # interiors, leads, schedules, keys
@export var unlock_rep: int
@export var unlock_standing: int = 0
@export var minigame: StringName           # mg_delivery_route, mg_meter_talk, mg_crane
@export var ranks: Array[JobRankDef]       # five ranks (chapter 17)

class_name JobRankDef extends Resource
@export var title: String
@export var pay_per_shift: int
@export var tip_range: Vector2i
@export var standing_required: int
@export var shifts_required: int           # good shifts at the previous rank
@export var unlocks: Array[StringName]     # tasks, vehicles, keys, the drawer
@export var reveals: Array[StringName]

class_name BusinessDef extends Resource
@export var id: StringName                 # biz_suds_n_duds
@export var display_name: String
@export var kind: StringName               # bodega, diner, bar, laundromat, pawn_shop, ...
@export var building: StringName
@export var daily_costs: int               # sim businesses: health moves with revenue vs costs
@export var shift_start_hour: int          # staff schedules start here
@export var price: int
@export var legal_income_range: Vector2i   # per day at quality 70
@export var staff_roles: Array[StringName]
@export var hands_on_minigames: Array[StringName]
@export var laundering_cap: int            # 0 if it can't launder
```

Standing is a player stat beside Reputation; its sources and tier thresholds live in `data/tuning/standing.tres`.

## Tuning resources

| File | Holds |
| --- | --- |
| `data/tuning/player_movement.tres` | Speeds, acceleration, stamina, jump, mantle, fall damage, footstep noise per state and surface, camera, interaction and throw (`PlayerMovementTuning`) |
| `data/tuning/light_day.tres`, `light_night.tres` | Sun, sky, ambient, fog, streetlight and grade values per time of day (`LightPreset`) |
| `data/audio/sound_bank.tres` | `SoundBank`: each sound key's volume, pitch spread, reference noise radius and bus; bed levels; distant one-shot weights by day and night; wet-step and indoor settings (`09_ui_audio.md`) |
| `data/tuning/weather.tres` | Weather spells (tomorrow's odds from today), rain intensity per state, haze build-up and burn-off, change hours, fade and drying times (`WeatherTuning`) |
| `data/tuning/weather/<name>.tres` | How each weather dresses the time of day's light: rain, downpour, drizzle, clear_hazy, clear_golden (`WeatherLook`) |
| `data/tuning/perception.tres` | Sight cones, ranges, hearing radii, wall multipliers, awareness rates |
| `data/tuning/product_prices.tres` | Base prices, quality multipliers, demand ranges and recovery |
| `data/tuning/grow.tres` | Care bands, factor weights, stage lengths, yield formula constants |
| `data/tuning/heat.tres` | Heat sources, thresholds, decay rates, response times |
| `data/tuning/economy.tres` | Rent, interest, fees, laundering caps, staff wages |
| `data/tuning/reputation.tres` | Rep sources, tier ranges, saturation |
| `data/tuning/sim.tres` | Online radius, tick rates, population caps, event probabilities |

## Runtime records (sim)

Records are plain classes (`RefCounted`) with `to_dict()` and `from_dict()` for saving. They extend `SimRecord`, which serializes every script var generically, so a new field needs no serializer code. Phase 1 added runtime fields beyond the schema below: `nickname`, `home_building`, `haunts`, travel state and `next_wake` on citizens, and the `BuildingRecord`, `BlockRecord`, `BusinessRecord`, `FactionRecord` and `CaseRecord` classes in `scripts/sim/records/`.

```gdscript
class_name CitizenRecord extends RefCounted
var id: StringName
var name: String
var age: int
var archetype: StringName
var home_unit: StringName
var job_building: StringName
var schedule: Array[ScheduleBlock]
var wealth: int
var traits: Array[StringName]
var needs: Dictionary                      # money, social, product
var relationships: Dictionary              # other citizen id -> {type, strength}
var memory: Array[MemoryEntry]             # recent events involving them
var possessions: Dictionary                # car, valuables, cash, keys
var status: StringName                     # normal, injured, arrested, dead, moved_away
var faction: StringName                    # empty for civilians
var customer: CustomerProfile              # null unless a customer
var location: StringName                   # current place id
var activity: StringName                   # current schedule activity
```

```gdscript
class_name CustomerProfile extends RefCounted
var preferred_product: StringName
var preferred_effects: Array[StringName]
var budget_per_week: int
var quality_floor: int
var attention: float                       # notices short weight
var loyalty: float
var referral_chance: float
var orders_per_week: int
var supplier: StringName                   # "player", a faction id, or a dealer id
var risk_flag: StringName                  # none, informant, undercover
```

```gdscript
class_name PlantRecord extends RefCounted
var id: StringName
var strain: StringName
var property: StringName
var slot: int
var stage: int                             # 0 seed .. 4 flowering, 5 harvested
var stage_minutes: int
var moisture: float
var nutrients: float
var temperature_c: float
var pests: float
var in_band_minutes: Dictionary            # factor -> minutes in band
var total_minutes: int
var trained: bool
```

```gdscript
class_name BatchRecord extends RefCounted
var id: StringName
var product: StringName
var units: int
var quality: int
var effects: Array[StringName]
var stamp: StringName                      # Pearls only
var created_day: int
var location: StringName                   # container or inventory id
```

## Sample data set for v1

v1 ships with at minimum:

- 2 districts, 24 blocks, about 90 buildings (12 hero interiors).
- 250 citizens generated from seed, 30 named NPCs.
- 3 products, 4 strains, 2 cooking recipes, 7 additives, 6 combos.
- 120 item definitions (loot, tools, supplies, food, clothing).
- 3 factions active (Ferrante, Mercer Boys, police), Union present as contact only.
- 3 legal jobs with five ranks each (pizza, taxi, dock work); the laundromat as a BusinessDef.
- 8 stores across security tiers 1 to 4.
- 6 properties to rent or buy.

## Body, food and workouts (chapter 15)

```gdscript
class_name FoodDef extends Resource
@export var id: StringName
@export var display_name: String
@export_enum("junk","takeout","home","lean","protein","booze") var type: String
@export_range(0, 5) var fuel: int          # shown as pips, never as a number
@export_range(0, 100) var hunger_fill: int
@export var price: int
@export var stamina_kick: float = 0.0      # junk and energy drinks
@export var spoils_days: float = 0.0       # 0 = shelf stable

class_name WorkoutDef extends Resource
@export var id: StringName                 # curls, pushups, situps, bench, heavy_bag, pullups, run
@export var minigame: PackedScene
@export var reps_per_set: int = 20
@export var sets: int = 3
@export var session_gain: float = 1.0      # Fit points before quality and diminishing returns
@export var fuel_burn: int = 3
@export var muscle_group: StringName       # arms, chest, core, legs, cardio (for soreness)
@export var fit_cap_level: int = 5         # home floor work caps at 3, home equipment at 4
@export var place_tags: Array[StringName]  # home, park, gym, boxing

# Runtime record, on the player and on every citizen (JSON in saves)
# { "fat_pts": 22.0, "fit_pts": 8.5, "fat_lv": 2, "fit_lv": 1, "last_trained": {"arms": 41}, "fuel_today": 7 }
```

Tuning (`data/tuning/body.tres`): level thresholds, hysteresis 5, fat gain clamp (+2.0 / -2.5 per day), fuel to points factor 0.12, base burn 10, detrain delay 3 days and rate 0.4, diminishing-returns constant 115, Fit 5 gates.
