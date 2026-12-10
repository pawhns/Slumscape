# Plan: texture variety on buildings (phase 3B)

Status: **built 2026-12-10** (go given). Walls in parts, 16 wall materials in one texture array, district recipes as data, 3 roofs, bricked-up and boarded windows. Shots: `docs/screens/look/texture_variety_*.png`.

## Where things stand (confirmed in the code)

- Walls have **5 textures**: brick red, brick brown, painted clapboard, concrete block, motel block (`world_surface.gdshader` `wall_tex()`).
- Each building front is **one box with one texture**, top to bottom and all four sides. A district picks from a short list (`district_walls` in `WorldBuildTuning`), and Mercer Flats is mostly red brick.
- There is **one window texture, one door texture and one roof texture** (tar).
- Variety today comes from a small colour jitter per front, plus rowhouse fronts about 7 m wide with stepped heights.

That is why a block reads as one stamped facade, not a row of buildings put up at different times.

## What changes

1. **More materials** (`tools/texture_bake/author_base.py`, 64 px/m, same Clean PS2 rules). About 12 new textures:
   - **Brick:** dark clinker, buff/yellow (Old Harbor warehouses), sooty common brick, white-painted brick, and one patched variant of red.
   - **Wood:** clapboard in two more paint colours, weathered grey siding, plywood boarding (vacant units).
   - **Stone and metal:** cast stone (bases, lintels, cornices), rough stucco, painted block, corrugated metal (port sheds).
   - **Roofs:** gravel, and patched tar.
2. **Buildings made of pieces.** No new geometry: the wall shader splits each front into parts, each with its own material.
   - **Base:** the ground-floor band, as a storefront or base course in stone, painted block or a different brick.
   - **Body:** the floors above.
   - **Top band:** a cornice or parapet band in cast stone or dark sheet metal.
   - **Sides and back:** cheap common brick or block, the way real rowhouses only dress the street face.
   - **Rare touches:** a bricked-up window or a patch of repair brick in a different tone.
3. **Recipes per district, as data.** `district_walls` becomes a weighted list of recipes, each naming a base, body, top band and side material, in `WorldBuildTuning`. Every front picks a recipe from a stable hash, so the build stays the same each time. Examples:
   - Mercer Flats: red body, stone base, metal cornice.
   - Old Harbor: buff brick, cast-stone top.
   - Port: corrugated metal above a block base.
4. **Two or three variants per material**, so next-door fronts with the same brick still differ.
5. **Shader housekeeping.** Walls move to one texture array, so adding materials doesn't add a sampler each time. The recipe index rides in a spare vertex channel, since the surface id already uses the colour alpha.

## What stays the same

- **Layout:** lots, footprints, heights, streets and props don't move.
- **Windows and doors:** same layout. Window and door variety is a separate step, if you want it.
- **Pass 3 modules:** the Blender facade modules of pass 3 still replace these boxes later. This makes the whitebox city look right in the meantime, and the same material set carries into those modules.

## How it gets checked

- The build passes, the placement check, the route check, and GUT.
- Before and after sheets from `look_compare.gd` and `city_shots.gd`, day and night.
- A `qa-playtest` agent run, reported on the crew desk.
- Bible 10 and PROGRESS updated in the same commit.

## Bible

No conflict. Bible 10 (Clean PS2) already asks for "lots of material variety side by side". This follows it.
