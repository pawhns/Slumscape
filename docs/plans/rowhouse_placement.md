# Placing the row house kit in the city (plan, waiting for a decision)

Status: **approved 2026-12-11 ("Go, shallow lots stay boxes"). Steps 1 to 6 built 2026-12-12; step 7 partly (kit fronts skip the box's AC, graffiti, paper and back-route offers: the kit brings its own dressing, fire escapes and pipes); step 8 in progress.** Built in one pass, measured in the cloud: 102 s world build, kit-house meshes about 250 MB on disk (chunks are not in git). Kit fronts are split by `RowhousePicker.split_run` in all three places that split fronts (occupancy, route pre-pass, chunk build).

## What changes

Today, Mercer Flats and Old Harbor (`rowhouse_districts`) build every unnamed building lot as plain boxes. Each lot is split into fronts about 7 m wide, and every box gets a colour, AC units, graffiti, posters and back fire escapes. The kit houses (`HouseAssembler`: facade, door, coverings, body, see-through glass, walk-up interiors) only appear in the study scenes.

This plan swaps those boxes for kit houses. Nothing else moves: lots, roads, the street field, hero buildings and the other districts stay as they are.

## Scope (confirmed from the map files)

| District | Building lots | Fronts at about 7 m | Lots under 9 m deep | Lots over 16 m deep |
| --- | --- | --- | --- | --- |
| Mercer Flats | 300 | about 920 | 79 | 59 |
| Old Harbor | 139 | about 430 | 40 | 26 |

## Steps

1. **Split and pick.** For each lot, `RowhousePicker.split_run` sets the front widths (7, 8.5 or 10 m, stretched to fill the lot), and `pick_row` chooses the type, floors, paint and cornice from the district's wall recipe. Both are seeded by lot id, so a rebuild gives the same street. Floors follow `default_floor_ranges`, with the picker's one-up-or-down variation.
2. **Depth and sides.** Each house's `depth_m` is the lot depth. A side that touches the next front or a neighbouring footprint is `party`; anything else is `exposed`, using the same `_in_other_footprint` probe the boxes use now.
3. **Bake, don't build at runtime.** The world builder runs `HouseAssembler.build` and saves each house's merged mesh into the chunk scene, with its collision, door and blind anchors. A house takes far too long to assemble during play. Each house gets meta `building_id` (the lot id plus the front index), so the interior streamer picks it up when its chunk loads (already built in PR 4).
4. **Draw calls.** A kit house costs about 9 draw calls. With about 30 fronts per chunk and several chunks in view, that's thousands, against a 1,500 budget. So:
   - Within about 60 m, houses draw as kit houses.
   - Beyond that, they draw as their old box, merged into the chunk mesh as now. This uses Godot visibility ranges with a short fade.
   - Then measure with `tools/frame_time.gd` and `city_shots.gd`. If it's still over budget, merge each chunk's houses by material (they share one atlas per slot) before cutting the near range.
5. **What stays a box:**
   - Lots under 9.5 m deep. The walk-up plan needs about 9.7 m inside, so these 119 lots keep today's box until a shallow house type exists. This is the main question for you.
   - Named places and hero lots, as now.
6. **Street furniture claims.**
   - Stoops reach about 2 m onto the sidewalk, so each house claims its stoop footprint in `Occupancy` before the lamp, street kit and route placers run.
   - No areaways in this first pass: their 2 m pits would need the sidewalk mesh cut. Areaways come later as their own step.
7. **Re-key the extras:**
   - AC units, graffiti and wall paper move to the kit house's real window bays and piers.
   - Back fire escapes move to the `HouseMass` back wall and its real windows.
   - The route placer reads the kit's back windows, so climb routes still land on a window.
8. **Checks:**
   - Rebuild the launch districts.
   - Run `placement_check.gd`, `block_routes_check.gd`, `jog_times.gd`, `dark_spots_check.gd`, `frame_time.gd` and GUT.
   - Take day and night street shots of four blocks, before and after.

## Costs and risks

- **Build time:** about 1,350 houses to assemble. Expect the world build to go from minutes to possibly tens of minutes. A per-type mesh cache keeps it down.
- **Repo size:** each chunk's saved mesh grows. Houses that reuse the same type, width and floors share their base mesh, and only the paint differs.
- **Routes:** jog times and rooftop routes may shift where house heights change. The checks above catch it, and any route that breaks gets fixed or reported.
- **Mixed blocks:** shallow lots that stay boxes will sit beside kit houses until a shallow type exists.

## Not in this plan

Areaways in the sidewalk, storefront ground floors on corner lots, the shallow house type, and the other districts.
