# Ideas parking lot

Ideas that came up during development but belong to no current phase. Add, don't build. Review at each phase gate.

| Date | Idea | Source | Fits which update |
| --- | --- | --- | --- |
| | Homies: two or three friends who live with the player, eat their food and help on jobs as AI partners | Design discussion | Update 1 candidate |
| | Defending owned businesses from rival raids using the same security tiers the player robs | Design discussion | Update 2 candidate |
| | Passive income machines (bootleg burners, fixed poker machines) with wiring and power limits | Design discussion | Update 1 or 3 |
| | Co-op with the host owning world state | Design discussion | Post-launch |
| 2026-12-07 | Faction reactive turns (lieutenant killed, corner lost, raid) as in 04 Factions; Phase 1 only has the weekly turn | Phase 1 | Phase 14 |
| 2026-12-07 | Faction Buy and Negotiate actions need the player and the port; not in the Phase 1 utility set | Phase 1 | Phases 10 and 14 |
| 2026-12-07 | Long-run sim balance: over 365 days businesses and crime drift slowly down; tune against a year-long soak once real districts exist | Phase 1 | Phase 3 or 14 |
| 2026-12-07 | First-person arms for carry, throw, lean and interactions | Phase 2 | Later phase |
| 2026-12-07 | Glass cutter tool use on windows (the `cut` path is a stub) | Phase 2 | Later phase |
| 2026-12-07 | Held objects pass through walls while carried; push them out of geometry | Phase 2 | Later phase |
| 2026-12-07 | Transparent materials (glass, particles) skip the Print Run grade because the post pass draws first among transparents; grade them in their own shader if it reads wrong | Phase 2 | Later phase |
| 2026-12-07 | More parkour for vertical routes: ledge hang and shimmy, drop to hang, vault over low fences without stopping. Phase 2 has jump and mantle only; decide after the Phase 3B layout pass shows where routes want them | Developer, district brief | Phase 3A review |
| 2026-12-07 | Tag where citizens prefer to walk: navigation layers or travel costs on sidewalks, crossings and alleys (roads cost more, yards and lots off limits) so crowds keep to sidewalks and cross at corners, not through yards or down the middle of the road | Developer | Phase 4 (NPC AI) |
| 2026-12-07 | Straight streets: trace the map's streets into centrelines (skeleton, then simplify to straight runs), and build each road at a set width with square corners, instead of curbs following the raster's distance field. Today's curbs wobble and blocks look blobby; textures and models won't hide it | Developer | Done 2026-12-07 (`street_lines.py`) |
| 2026-12-07 | Branded litter: wrappers, cups, bags and receipts from the city's own restaurants and brands (`01_world.md`), weighted by what is nearby (a burger joint's bags pile up around it), so trash tells you about the block. Trash bins and dumpsters are already in the Phase 3B Dresser pass; this adds the branded litter atlas and the "nearby brand" weighting | Developer | Phase 3B, Dresser pass |
| 2026-12-07 | Paper on poles and walls: missing person and lost pet posters, show flyers, pizza menus, and rarely a bounty notice. Bounties could be real: a wanted bill for a citizen the sim tracks, and for the player once they skip a court date (`08_heat_and_police.md`), weathering and getting torn down over days. Inspectable posters as leads: reading one marks a place or a contact, the way the Ledger classifieds already do in `18_building_entry_points.md`. Example: "Looking for a driver" on a phone pole leads to taxi work (`17_legal_life.md`), and the same contact offers smuggling runs once Reputation is high enough (`16_smuggling_and_rackets.md`), so one flyer opens both ladders. Posters are Phase 3B dressing; leads and live bounties need the activity and heat phases | Developer | Phase 3B (posters), later phase (live bounties) |
| 2026-12-07 | Graffiti letterforms: fix the few letters that draw wrong in marker messages (S, K, W), and add a rounder wildstyle alphabet for big pieces on blank side walls and rooftops | Graffiti pass | Phase 3B |
| 2026-12-07 | Split `game/tools/build_world.gd` (about 700 lines): move materials, surface lookups and the front builder into their own scripts | Graffiti pass | Before Phase 3B |
| 2026-12-07 | Wayfinding graffiti: arrows and marks placed on purpose that lead to real things (entry points from chapter 18, stashes, rooftop routes, a contact's door), so players learn to read the walls | Developer | With the activity phases |
| 2026-12-08 | Curb ramps at crosswalks: a sloped cut through the curb and gutter where each crosswalk meets the walk, as a 2003 American city would have at most corners (some older corners still without), plus maybe a few broken or missing ones in the rougher districts | Corner check | Phase 3B |
| 2026-12-08 | Ground decals that follow height: crack and grime decals currently drape over the curb top, curb face and gutter as one flat sheet; clip or split them at the curb | Corner check | Phase 3B, Dresser pass |
| 2026-12-08 | A hiding system (duck/crouch behind cover, break line of sight) to make the three starter blocks' data-only hiding spots (`game/scenes/world/blocks/*.tres`) actually usable, not just marked | Phase 3B pass 2d | Phase 5 (NPC AI) or later |
| 2026-12-08 | Give mercer_lucky a rowhouse fire-escape climb on L16318/L17164: both backs are genuinely too tightly packed (a neighbour's mass/overhang within a wide search of the real wall, confirmed by the clearance-pass fix below) for a route-kit ladder today; revisit once Architect-pass massing (Pass 3) opens these yards up. (mercer_dorsey's L12485/L12149 got a roof route after all: the "too tight" read there was the clearance check's own self/neighbour bug, fixed 2026-12-08, clearance pass.) | Phase 3B pass 2d grounding fix | Pass 3 (Architect) |
- District cards use Windows system fonts (Impact, Georgia, Bahnschrift, Segoe Script). License or commission one display face per district for the UI art pass. (2026-12-08)
- Street kit pieces carve no navmesh holes (2026-12-09): the small holes along the curb gave the per-chunk bake edge-merge errors. Their own colliders still block walkers, who slide round them. If NPCs visibly grind on hydrants, carve one merged hole per corner cluster instead, as the route kit does for yard clutter.

- Full-auto pistol as a later progression unlock: same Glock-style model plus a small "switch" block on the back of the slide.

- Ground AC condensers on a small concrete/paver pad in rear yards (docs/research/prop_placement_rules.md section 3): realistic for a renovated minority of 2003 rowhouses, but window units cover the common case and are what the route kit places today (2026-12-09, prop-placement pass). Add as a rare rear-yard alternative to the window unit once a yard-pad anchor slot exists.

- Weather gameplay hooks (from docs/plans/weather.md): umbrellas and people sheltering under awnings, rain masking footsteps and shortening witness sight lines, slippery wet roofs on rooftop routes, grows reacting to humidity, fewer foot cops in a downpour.

- **Deterministic prop textures** (2026-12-11, modeller): `author_props.py` seeds each texture with `abs(hash(name))`, and Python randomises string hashes per run, so every re-run repaints every prop's wear in new places. Seed from `zlib.crc32(name)` instead (changes every prop texture once). Until then, run it with `PYTHONHASHSEED=0`.
- **Proposed gate: triangle floor** (2026-12-11, modeller, from L-018): have `scorecard.py add` warn when a model sits under its class's minimum or under half its budget, since all three round 1 rejections on 2026-12-11 were thin models.
- **More house variety per window** (2026-12-11, modeller): five kit types repeat about every five fronts across a district. Cheapest next steps: per-window blinds and curtains drawn in `facade_window.gdshader` from the window's vertex colour (the lived-in pass, 10_art_direction.md pass 5), a second window layout per type (three bays or two), and the storefront ground floor from the kit order so corners and main streets break the rhythm.
