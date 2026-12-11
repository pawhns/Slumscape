# Phase 3B plan: City art I, the build passes

Source: `docs/bible/13_production_plan.md` Phase 3B and `10_art_direction.md` "Building the city".
Status: approved by the developer 2026-12-08. Steps 1 and 2 done (2026-12-11); 3 and 4 need Blender and are paused by the developer; passes 5 to 9 go ahead without new models.

## The starter blocks

Phase 3 grayboxed two Mercer Flats blocks plus the motel, and the starter places sit on separate map blocks, so there are three briefs (see `design/blocks/README.md`):

| Block id | What is on it (places_v2.csv) |
| --- | --- |
| `mercer_lucky` | Lucky's Mart (L15728), Krispy Kop, Carver Cab Co. (L17916), map blocks 4304 and 4681 |
| `mercer_dorsey` | The Carver Arms (L12395), the garage apartment at 1418 Dorsey (L12672) and its service alley, Dorsey Street Garage (L14200) |
| `harbor_motor_inn` | Harborview Motor Inn (B02320) and what faces it across the street |

## Order

1. **Block briefs** (`design/blocks/mercer_lucky.md`, `mercer_dorsey.md`, `harbor_motor_inn.md`). Every place on the block, its three things (the three things rule), and what each pass will add there. Also `design/blocks/README.md` with the brief template.
2. **Pass 2, layout and flow, whole launch area.** Routes, shortcuts, fences, fire escape routes to roofs, hiding spots and chase loops, kept as data per block (`scenes/world/blocks/`) and built in whitebox from Phase 2 movement metrics. Proof: a timed jog between core places, and a chase broken in every block. Needs no Blender.
   Pass 2 breakdown (started 2026-12-08):
   - a. **Measure first:** `tools/jog_times.gd` walks the baked navmesh between Mercer Flats' core places at the real jog speed (3.6 m/s, `PlayerMovementTuning`; the briefs assumed 4.5) and writes a table, flagging anything over two minutes. This says where shortcuts are needed.
   - b. **Route kit (whitebox, code-built like the lamp posts):** fence (1.8 m, needs a step), dumpster (1.3 m), trash can (0.9 m), AC unit, pallets, and a rowhouse rear fire escape (a landing per floor, ladders between, a drop ladder over a dumpster, a last step onto the tar roof within 1.6 m). Colliders and nav obstructions with each.
   - c. **City-wide placement (generator, seeded):** fire escapes on rowhouse backs, fences with gaps on yard lines, dumpsters and cans in alleys and yards, and new back alleys through rowhouse blocks where jog times need them (added to `annotate_v2.py` `ALLEYS`).
   - d. **Starter blocks by hand:** the chase loops, roof routes and hiding spots from the three briefs, as data per block under `scenes/world/blocks/`, using the same kit.
   - e. **Prove:** jog table under two minutes between core places; each starter block's chase loop walked in game; every step within the Phase 2 metrics.
3. **Pass 3, architecture (Blender MCP).** Kit first: one rowhouse facade bay (brick, window, door, cornice, stoop) under budget, shown front, three-quarter and eye height, three review rounds at most. Then the storefront module, fire escape, roof caps. Then hero exteriors in this order: Lucky's Mart, the Carver Arms, the garage apartment and alley, the Harborview Motor Inn from `design/motel/`. The world builder swaps masses for kit pieces on the starter blocks; the rest of the city keeps the 3A whitebox for now. **Needs Blender running with the MCP add-on.**
4. **Pass 4, set dressing** on both blocks: hydrants, dumpsters, trash cans, newspaper boxes, mailboxes, fences, wires on the lamps, parked car shells (Blender, props budget). Curb ramps and height-aware decals from `docs/IDEAS.md` land here.
5. **Passes 5 to 9** (lived in, stories, signs, light, exploration), each per block, each reviewed by the critic at player height, day and night, before the next.
6. **Close:** 60 fps at native 4K at night on both blocks, `assets/models/README.md` documents the kit, the developer signs off.

## Open questions for the developer

- Blender: start Blender with the MCP add-on before pass 3 (port 9876 was not listening on 2026-12-08).
- Agents: the bible's Runner, Architect, Dresser and others run as subagents, one block per agent per pass. Run them in parallel, or one at a time so you can review each?
