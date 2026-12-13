# Handoff: St. Brendan's churchyard pass and Rail Cut bridges

Date: 2026-12-13. Branch: `claude/project-thread-nssntm` (pushed). Repo: `pawhns/Slumscape`, Godot 4.7, GDScript.
Read `CLAUDE.md` first. The developer's rules for writing: no em dashes, no AI-slop phrasing, no litotes or irony, and push back on bad ideas.

## Where things stand

### Done and pushed (commits 112e7e9, b56b2e1, 9835568, plus an IDEAS commit)
- **St. Brendan's church, round 1:** `game/scripts/util/st_brendans.gd`, `st_brendans_parts.gd` and `church_kit.gd`, placed through `world_build_tuning.gd` `landmarks` (kind `st_brendans`, spec `{"yard": true}`). The developer's round 1 verdict on the church model is still pending. Log it with `python tools/modelling/scorecard.py add` when it comes.
- **Churchyard v1:** `game/scripts/util/churchyard.gd` and `tools/texture_bake/author_churchyard.py` (churchyard_atlas.png).
- **Launch-area fixes, approved by the developer:**
  - `game/tools/footprint_fixer.gd`, run inside `tools/build_world.gd`.
  - Passages are kept clear in Occupancy.
  - Rail Cut stairs and a nav bake that works across chunk seams (`tools/rail_cut.gd`).
  - Seaborne hoarding tilt.
  - Route-kit pieces hung above 2.2 m no longer carve the navmesh.
  - `block_routes_check.gd` now writes to the repo docs.
- **Results:**
  - Audit (`docs/screens/flow/area_audit.md`): 0 overlaps, 0 buildings over the curb or walk, 0 landmark clipping. 8 nav islands remain: 6 Harborview rooms behind doors and 2 small Rail Cut corners. 5 hairline seams of 5 to 16 cm remain.
  - `block_routes_check`, `placement_check` and GUT 189/189 pass.
- **`docs/IDEAS.md`:** trains through the Rail Cut tied to the economy, and bridge deck surfaces. Both are later phases.

### Uncommitted at handoff time (this commit carries them, unfinished)
1. `tools/texture_bake/author_churchyard.py`:
   - Retro grass: `_chunky()`, 4 muted olive tones, 2 px clumps, a 2x2 ordered dither.
   - `tufts()` writes `churchyard_tuft_decal.png`: 128x128 RGBA, 4 tufts in quadrants (two short mown clumps, long seeding grass, dock leaves).
   - `plaques()` writes `church_plaques_sign.png`: date stone, foundation stone, bronze war memorial.
   - All three are baked into `game/assets/textures/` and `baked.json` (style checks pass).
2. `game/shaders/house_mass.gdshaderinc`:
   - New `stone_weather` bool and `weather_cells` bit mask.
   - Varyings `w_pos` and `w_nrm`.
   - Effects: rain streaks on vertical faces, a green damp tint below 0.95 m, moss patches on up-facing faces.
   - Default is off, so houses are unchanged.
3. `game/scripts/util/st_brendans.gd`:
   - The material turns on `stone_weather` with `WEATHER_CELLS`.
   - `LandmarkKit.weather(..., 12.0, 70.0)`, so soot darkens the tower as it rises.
   - Worn darker hollows on the five front steps.
   - Calls `StBrendansParts.plaques(root)`.
   - The file is now 417 lines (the limit is about 400): move `_front` into `StBrendansParts` when next touched.
4. `game/scripts/util/st_brendans_parts.gd`:
   - `plaques()` places three nearest-filtered quads: the date stone over the portal (y 6.35), the foundation stone on the nave west wall at x 4.0, and the war memorial on the tower's -x side.
   - Not yet seen in a render. Check placement in `tools/church_block_study.gd --yard` (street shot) and adjust.

Checked at handoff:
- `godot --headless --import` showed no script errors, and `test_landmarks` passed 7/7.
- A `church_block_study --yard` render ran with no shader errors (`/mnt/project-files/landmarks/st_brendans/handoff_wip_render.jpg`). In it, the date stone shows over the portal, the damp foot tint shows on the walls, and the new olive grass shows.
- Needs tuning: the moss patches come out as large pale-green squares on light stone, most visibly on the calvary steps. Use smaller cells (about 4 per m), a darker moss colour, and a lower mix on light cells.

## The developer's approved list ("all of it")

### A. Churchyard rework (`churchyard.gd`, split into `churchyard.gd` plus a new `churchyard_parts.gd` to stay under about 400 lines)
Church local space: front +z, origin at the lot centre. World entry: pos (2252.59, 0.15, 736.23), yaw -0.473 (`data/world/landmarks.json`). Tower TZ0 2.5 to TZ1 8.5, ±3. Nave ±5, z -6.9..2.5. Chancel ±3.4, z -9.75..-6.9.

1. **Fix the back wall, a real bug.** `Z_BACK` -30.5 puts the back wall about 1.2 m onto the back street's sidewalk (street distance 3.5 against a building line of 4.75). Use `Z_BACK = -29.2`. Move the back yews to z -27.6 (radius at most 1.1) and the vault to z -26.6.
2. **Old section on the bare strip to the right.** It runs from x 10.9 to `XE = 17.5`, z Z_BACK..Z_FRONT. Street distance at x 17.5 is at least 4.85, so it is clear of the side street's building line.
   - Remove the yard's right side wall. Leave only a flush 0.06 m stone line of the old boundary, with no collider.
   - New 1.1 to 1.2 m rubble wall along x 17.5. Extend the low front wall and railing to 17.5, with a corner pier. Extend the 1.7 m back wall to 17.5.
   - **Carriage gate for the hearse** in the x 17.5 wall at CROSS_Z ±1.6. Piers both sides, iron leaves standing open against the inside of the wall. Widen the cross path to ±1.5 from x 10.9 to 17.5 in gravel. There is no curb cut; say so in the report.
   - A worn grass track at x 13.7..14.9 down the strip.
   - Slate and mossy stone rows: x 11.7 facing +x and x 16.9 facing -x, skipping |z - CROSS_Z| < 2.2 and the tree corner. Mix the stones' state: about 55% upright, 20% leaning hard (up to ±0.15 rad), 10% sunk 0.3 m, 10% fallen flat, 5% broken (a stub plus the top lying in front).
   - One family plot with a low iron railing (x 11.3..13.6, z -8.6..-3.4).
   - **Old sycamore** at about (15.6, 4.6): a leaning trunk 0.45 m in radius, 3 to 4 branches, a canopy of foliage blobs (tube ellipsoids, `MassMesh.tint` lighter green), roots, one segment of the side wall's coping tilted near it, and a box collider on the trunk.
3. **Raised ground (old churchyards sit above the street).** Replace the flat grass quad with a grid heightfield:
   - The grid is every 1 m, plus every path rectangle's edges.
   - Height: H = 0.06 inside path, apron and forecourt rectangles. Elsewhere, 0.06 + 0.32 × smoothstep(0, 1.0, distance to the nearest low rectangle) + about 0.03 noise.
   - Low rectangles: the forecourt [-7,7]×[8.5,10.15]; side paths ±[6,7.4]×[-12.3,8.5]; back path [-7.4,7.4]×[-12.3,-10.9]; central path split around the cross path; cross path [X0+0.4,10.9]×[CROSS±0.7] and the hearse widening [10.9,XE]×[CROSS±1.5]; church apron [-6,6]×[-7.7,8.5] and [-4.2,4.2]×[-10.9,-7.7]; the old-section track.
   - Draw path quads slightly above 0.06 (0.09 to 0.1), with different y for overlapping pieces to avoid z-fighting.
   - Collision: one `ConcavePolygonShape3D` from the grid. `build_world._landmark_setup` only turns BoxShape3D into nav obstructions, so the ground stays walkable for nav. Do not use steps: the player has no step-up.
   - Per-vertex shade (write MassMesh arrays directly): darker within 1.2 m of walls, round stones, and under the yews and tree; yellowed within 0.4 m of path edges.
   - UV rotated by 90° multiples per 2 m block, to break tiling.
   - Put headstones, yews, the vault and the calvary at H(x, z).
4. **Graves layered by age** in the main yard: back beds in slate or mossy stone with more lean, middle beds marble with obelisks, front side strips granite. 12% skipped plots, jittered spacing. Side-strip graves start at z TZ1 - 3.6 (4.9) to clear the moved yews.
5. **Gates.** Leave the forecourt open: the sign board at x -5.6, the lanterns at ±3.45 and the tower buttresses leave no room for gates there. Instead, add an inner railing at z 8.3 from x ±3.85 (clear of the side buttresses) to ±10.9, with piers at x ±5.6 and ±7.8 and iron gates across the side paths, standing open into the yard. On the right, the railing continues to x 17.1. Move the front yews to (±9.2, 6.9).
6. **Collision:** a box on each yew (about 1.5 × 3 × 1.5).
7. **Left alley** (1.4 m between the yard wall and building L10580, local x -12.3..-10.9, front at z 10.4): a rusty chain-link gate standing half open. Visual only; it must not block nav.
8. **Tufts:** crossed alpha cards from `churchyard_tuft_decal.png` (StandardMaterial3D, alpha scissor, nearest filter, cull off, vertex colour). Place them along the inner wall bases, round each stone, sparsely at path edges, and densely as long grass in the old section. None under yews. Visibility to 70 m. About 900 tufts.
9. **Yard material:** use the CITY shader (`res://shaders/house_mass.gdshader`) with `churchyard_atlas`, `brick_cells` false, `stone_weather` true and weather_cells = granite, marble, slate, mossy, iron, coping and rubble: `(1<<3)|(1<<4)|(1<<5)|(1<<7)|(1<<12)|(1<<14)|(1<<15)`. The landmark haze washed the yard white from above.
10. **Patched wall:** one segment of the back wall in the coping cell, as newer dressed-stone repair work. All walls in 1.8 m segments with ±3 cm coping jitter.
11. **Tuning:** `world_build_tuning.gd` st_brendans `yard_rect` → `[-11.2, -29.5, 29.0, 39.7]`.

Still open from the developer's list: a rust run under the stopped clock (small, optional).

### B. Rail Cut bridges (the developer chose "Keep the cut, NY/Boston bridges")
References: Bay Ridge Branch open cut in Brooklyn (crossings removed 1905 to 1915), Metro-North under single-span Bronx street bridges (E 183rd, E 188th), Boston and Albany lowered 1905 to 1907. Chicago raised its tracks instead (not used).

Problems now:
- Each deck is just the street mesh over the trench: a ragged 0.5 m cell edge, a loose grey slab underneath at -0.8 per 5 m piece.
- The sidewalks stop at the cut, because `rail_cut.is_deck` uses road_m + 0.5.
- No parapets over a 6 m drop.
- The lip railings are flat grey whitebox panels.

There are 10 crossings, each 9 to 23 m along the line; the cut is 14 m wide. Line distance s / start xz / length:
19 (1795,1141) 17; 123 (1892,1103) 19.5; 144 (1912,1095) 12.5; 209 (1970,1067) 14; 316 (2059,1007) 23; 443 (2164,936) 16.5; 476 (2190,917) 12; 540 (2243,880) 9; 573 (2269,861) 14; 594 (2286,848) 12.

Plan (one study bridge first, show the developer one compact sheet, then all 10):
- A new `tools/rail_bridge.gd` (RailBridge), built per deck from `rail_cut.gd`. The skew follows each street's crossing angle (street lines are in `street_field.json` "lines").
- **Deck:** cut cleanly along the two wall lines. It carries the road AND both sidewalks: widen the deck test to the building line. Asphalt on a concrete-encased steel deck.
- **Steel expansion-joint plates** at both ends, with a `bridge_deck` surface tag. The developer asked for "more metal" underfoot. I pushed back: an open steel grid fits movable river bridges, not a 15 m overpass. That is noted in IDEAS, and the developer may still ask for grating.
- **Structure:** riveted steel plate girders, dark green over rust, on brick abutments with granite bridge seats. Brick jack arches between the floor beams underneath.
- **Parapets:** riveted plate, 1.1 m, with end posts that meet the lip railings. The lip railings become iron bars on a low brick upstand.
- **Underneath:** soot, a caged lamp and graffiti on the abutments (bible: the cut is a hiding place).
- **Budget:** about 2k triangles at LOD0, 600 at mid distance, a single box far away.
- Re-run `area_audit.gd`. The decks must keep street and sidewalk nav joined.

### C. Later (IDEAS only, do not build): trains through the cut tied to the economy.

## How to run things (cloud)
- Godot 4.7: download `Godot_v4.7-stable_linux.x86_64` from GitHub releases, put it at /usr/local/bin/godot, and run `godot --headless --import` in `game/` once.
- Renders: `export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json; xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver vulkan -s res://tools/<tool>.gd -- ...`. `city.tscn` hangs on the software renderer, so use the chunk-loading study tools.
- World build (about 80 to 120 s): `godot --headless -s res://tools/build_world.gd -- --map=/home/user/Slumscape/design/map/`.
- Audit: `godot --headless -s res://tools/area_audit.gd -- --map=/tmp/area_audit.png`.
- Checks: `tools/block_routes_check.gd`, `tools/placement_check.gd`, and GUT `res://addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit` (189 tests).
- Church shots: `tools/church_block_study.gd -- --out=<dir> --yard`. Close-ups: `tools/area_audit_shots.gd -- --out=<dir> --at=x,z,label,h`.
- Textures: `python3 tools/texture_bake/author_churchyard.py <src>`, then `print_bake.py --preset default <src> <out>` into a TEMP dir. Copy the files and merge only their `baked.json` entries; a full print_bake rewrites every texture.
- Git LFS: cloud sessions cannot pull LFS, but can push it.

## Review workflow the developer expects
- One compact contact sheet per review round (put it in /mnt/project-files/landmarks/st_brendans/).
- Wait for approval before big scene changes.
- Keep `docs/PROGRESS.md` current.
- Label claims as confirmed, assumption or proposal.

## Files of interest
`docs/screens/flow/area_audit.md`, `/mnt/project-files/landmarks/st_brendans/chapel_and_bridges_review.jpg` (the review the developer approved), `launch_area_fixes_result.jpg`.
