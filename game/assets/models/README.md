# Models

Kits of modeled assets, by category, exported as glTF 2.0 `.glb` (geometry + UVs, textures
applied in Godot via a material override, not embedded: export with `export_image_format='NONE'`,
each object at the origin, so the glb carries no images and no offset). Blender sources live at
`assets/blender/<category>/` at the repo root.

## props/ — Phase 3B pass 4 street kit

Modeled in Blender through the Blender MCP, textured procedurally
(`tools/texture_bake/author_props.py` -> `tools/texture_bake/print_bake.py`), scene files at
`game/scenes/props/<name>.tscn` (glb instance + `StandardMaterial3D` override, nearest-with-
mipmaps filtering, Lambert diffuse, specular disabled, roughness 1, `StaticBody3D` collision).
Blender source: `assets/blender/props/street_kit_pass4.blend` (all seven props, one file for
this pass; the bible's "one prop per file" convention can split it later if a piece needs its
own revision history).

All seven props are built: 1) hydrant, 2) dumpster, 3) trashcan, 4) newsbox (The Carver
Ledger), 5) mailbox, 6) bench, 7) chain-link fence. Two back-yard climbing step aids were added
in a later round: 8) pallet stack, 9) AC unit. Each model's front (the hydrant's pumper
nozzle, the bench seat, the newsbox window, the mailbox chute, the AC unit's grille) faces local +Z, matching the
`BuildWorld`/`StreetKit` placer convention that turns +Z to face the road or walk; every
model's lowest point sits at local y = 0 and is centred on x/z, so the placer's origin is the
ground contact point.

| Prop | Dimensions (W x D x H, m) | Tris | Texture | Collision | Placement |
| --- | --- | --- | --- | --- | --- |
| `prop_hydrant_a` | 0.52 x 0.47 x 0.78 | 640 | `prop_hydrant_a.png` + `_decal.png` (caps), 128 px | `CylinderShape3D`, r 0.27 h 0.78 | Street furniture pass (set dressing); curb line, clear of the sidewalk path |
| `prop_dumpster_a` | 1.8 x 1.37 x 1.3 | 408 (LOD1 102) | `prop_dumpster_a.png` (green steel) + `_decal.png` (hauler stencil, 256 x 128, alpha scissor) + `_decal2.png` (black plastic lids), 128 px/m | `BoxShape3D`, 1.8 x 1.3 x 1.3 | Alleys and back lots; front-load bin with modelled side and back stiffeners, top rail, corner posts, fork pockets, skids, ribbed lids with skirt, handle and hinges (style fix 6b, `assets/blender/props/props_6b.py`); the lid ribs top out at the 1.3 m mantle height (route kit: 0.5-1.6 m) |
| `prop_trashcan_a` | 0.6 x 0.6 x 0.9 | 774 | `prop_trashcan_a.png`, 128 px | `CylinderShape3D`, r 0.3 h 0.9 | Curb line and stoops, street furniture pass |
| `prop_newsbox_a` | 0.47 x 0.44 x 1.0 | 202 (LOD 60 / 32) | `prop_newsbox_a.png` + `_decal.png` (masthead, side name plates, coin plate) + `_decal2.png` (front page behind the window), 128 px at 128 px/m | `BoxShape3D`, 0.47 x 1.0 x 0.44, z +0.018 | Sidewalk. Pass 5 remake of a K-Jack style rack: sloped lid, framed pull-down door with hinge and U handle, recessed window, coin box and return, The Carver Ledger above the door and on both sides, square post, base plate with four anchor bolts |
| `prop_mailbox_a` | 0.47 x 0.61 x 1.25 | 268 (LOD 170 / 30) | `prop_mailbox_a.png` + `_decal.png` (U.S. MAIL sides, MAIL chute) + `_decal2.png` (pickup plate), 128 px at 128 px/m | `BoxShape3D`, 0.47 x 1.25 x 0.61, z +0.018 | Sidewalk. Pass 5 remake of the 2003 USPS standard box: arched body between flanged front and back panels (the lip shows down both sides and over the arch), angle-iron legs with foot plates, pull-down chute and handle lip, access door with lock |
| `prop_bench_a` | 1.42 x 0.57 x 0.98 | 262 (LOD1 146) | `prop_bench_a.png` (iron) + `_slat.png` (painted wood, slot 2) + `_decal.png` (ad on the backboard's street side, 256 x 128) | `BoxShape3D`, 1.42 x 0.58 x 0.98 | Bus stops and street furniture pass; cast-iron end frames, four modelled slats, backboard carrying "CASH HUSTLE / PAYDAY ADVANCE / SHORT-TERM LOANS. LONG-TERM RELATIONSHIPS." (style fix 6b) |
| `prop_fence_chainlink_a` | 2.57 x 0.08 x 1.92 | 86 | `prop_fence_chainlink_a.png`, RGBA alpha-cut weave | `BoxShape3D`, 2.5 x 0.08 x 1.9 | Lot edges and cut-throughs, alpha-scissor mesh + opaque posts/rail |
| `prop_pallet_stack_a` | 1.04 x 1.2 x 0.8 | 540 | `prop_pallet_stack_a.png`, 128 px, weathered grey-brown wood | `BoxShape3D`, 1.0 x 0.8 x 1.2 (matches `route_kit_tuning.pallet_stack_size`) | Back yards, climbing step aid: 5 stacked pallet layers (stringers + deck boards), top layer offset for visual interest, flat standable deck at 0.8 m |
| `prop_ac_unit_a` | 0.7 x 0.5 x 0.6 | 224 (LOD 34 / 14) | `prop_ac_unit_a.png` (beige steel) + `_decal.png` (condenser coil, rating sticker), 128 px at 128 px/m | `BoxShape3D`, 0.7 x 0.6 x 0.5 (matches `route_kit_tuning.ac_unit_size`) | Upper-floor window sills. Pass 5 remake as the outdoor half of a window unit, which is what the street sees: condenser coil recessed behind six guard bars, two columns of stamped louvres on each side, support rails and a drip spout underneath; top stays flat to stand on |

**Texture size note:** `10_art_direction.md`'s small-prop budget calls for a 64 px texture, but
`tools/texture_bake/style_check.py`'s `SIZE_PX` floor is 128 px (shared with every other baked
texture and enforced by `print_bake.py`), so these use 128 px sources (256 x 128 for the dumpster stencil and the bench ad)
instead of 64 px. Still well inside the PS2 small-texture range; flagging the mismatch here
rather than editing the shared style check.

**Texel density:** UVs use `bpy.ops.uv.cube_project` at a fixed world-space cube size per prop
(128 px/m), not Smart UV Project, so texel density is consistent across faces of different size
and orientation; a one-off graphic (placard, masthead, window, ad, MAIL label, lid colour)
always gets its own small `_decal` image on its own material slot, applied to a manually-UV'd
face that `cube_project` never touches, so it can't bleed onto another face sized the same as
its tile.

**Paint wear:** worn edges (`paint_wear()` in `author_props.py`) are clustered 2-4 px blobs
placed along edges, corners, rims and the bottom, in a darker primer/rust tone, not scattered
single bright pixels.

Proof shot: `game/tools/prop_study.gd` lines up every `scenes/props/*.tscn` on a sidewalk-grey
strip under the day and night `LightPreset`s (same rig pattern as `style_corner.gd`) and saves
`docs/screens/props/props_day.png` / `props_night.png`, then a per-prop close study at a 1.6 m
eye height, ~2.5 m away, slight three-quarter angle, with every other prop hidden so the shot
isolates the one being photographed: `docs/screens/props/<name>_day.png` / `_night.png`.

## Pass 5: grime and LODs (2026-12-11)

`assets/blender/props/props_pass5.py` rebuilds the newsbox, mailbox and AC unit, bakes grime and
LODs onto the whole kit and exports it (run headless: `blender -b street_kit_pass4.blend --python
props_pass5.py`, or `python props_pass5.py` with the `bpy` 5.1 wheel).

- **Grime** is a per-corner colour attribute (`grime`, exported as COLOR_0): darker toward the
  ground and into corners, from ray-cast occlusion against the prop itself and the ground plane.
  Every prop material sets `vertex_color_use_as_albedo`. Strengths are constants at the top of the
  script, written perceptually and converted to the linear multiplier Godot applies.
- **LODs** are sibling meshes `<name>_lod1` / `_lod2` in the same glb, switched by
  `visibility_range` in each scene: small props at 12 m and 30 m, the bench, dumpster and fence at
  20 m. The remade three have hand-built LODs; the rest are decimated and were checked by eye in
  `docs/screens/props/lods/` (`game/tools/prop_lod_sheet.gd`). The pallet stack has none (collapse
  broke its boards apart), and the bench and dumpster stop at LOD1.
- **Decals** for the remade three are laid out in `tools/texture_bake/prop_decal_layout.py` at
  exactly 128 px/m and drawn texel by texel with `tools/texture_bake/pixel_font.py`, so their text
  is never resampled.

## furniture/ (interiors)

Built by re-runnable scripts in `assets/blender/furniture/` (`python <script>.py -- --export` with the
`bpy` 5.1 wheel writes the glb, the `.blend` and `<name>_report.json` with tris, loose parts and
intersections per LOD). Exported like the props: no images in the glb (`export_image_format='NONE'`),
each LOD at the origin, front +Z, lowest point y = 0, centred on x/z. Scenes at
`game/scenes/furniture/<name>.tscn`: the glb instance with `StandardMaterial3D` overrides (nearest with
mipmaps, Lambert, roughness 1, specular off, `vertex_color_use_as_albedo` on: the piping is vertex
colour, lessons L-032), a `StaticBody3D` with one `BoxShape3D` and a root script
`FurniturePiece` (`game/scripts/props/furniture_piece.gd`). `set_tint(c)` gives every surface named
`fabric` a cached copy of its material with `albedo_color` times `c` (shared across pieces per colour);
`wood` is left alone. Cloth textures go through the props pipeline: source in
`assets/textures/props_src/`, baked copy in `assets/textures/props/` (listed in `baked.json`), native
px/m in `props_src/texel.json`.

LODs switch on `visibility_range` at 10 m and 20 m with no margin: a margin is a hysteresis band, and a
camera that arrives inside it (a cut, a spawn, a study shot) sees no LOD at all (lessons L-034).

| Piece | Dimensions (W x D x H, m) | Tris (LOD0 / 1 / 2) | Texture | Collision | Placement |
| --- | --- | --- | --- | --- | --- |
| `furn_sofa_a` | 2.00 x 0.82 x 0.80 | 760 / 296 / 84 | `furn_sofa_a_cloth.png`, 128 x 256 px tweed at 128 px/m (worn patches on the middle seat and arm tops), near white so the tint carries the colour; wood legs flat colour | `BoxShape3D` 2.0 x 0.8 x 0.816, centre (0, 0.4, 0.008), equal to the mesh AABB | Walk-up and Carver Arms living rooms (the 2.0 x 0.8 x 0.8 sofa slot in `living_room.tres`), tinted per household. Late-1990s apartment Lawson sofa: rolled arms with set-on panels, three seat and three back cushions, tapered legs. LOD1 drops the piping and arm panels; LOD2 is seat block, back slab, frame and arms |

Proof: `godot -s res://tools/sofa_study.gd -- --scene=res://scenes/furniture/furn_sofa_a.tscn --out=<dir>`
(shots in `docs/screens/furniture/furn_sofa_a_final/`, day and night, with a forced-LOD sheet).

Walk-up bathroom set (round 2, 2026-12-19): one build script for all three,
`assets/blender/furniture/furn_bath_a.py` (layout `furn_bath_a_layout.py`, textures `furn_bath_a_tex.py`),
two shared sheets so the set shares two materials: `furn_bath_a_china.png` (256 px, glaze and the tub's
paint, sparse chips, drawn white and tinted per flat in game: white, cream or pale green from
`HouseInteriorTuning.china_colors`, through `FurniturePiece.tint_surface = &"china"`) and `furn_bath_a_metal.png` (128 px: chrome, seat plastic, water, iron,
rubber, hot and cold discs). Placed by `bathroom.tres` as one FixtureRun run of tub, toilet and sink
(toilet `front` 0.5 m knee room, sink `front` 0.4 m standing room, toilet `rank` -2 and sink -1, so a bath
too small for all three keeps toilet and basin before the tub; `tint` &"china").

| Piece | Dimensions (W x D x H, m) | Tris (LOD0 / 1 / 2) | Collision | Notes |
| --- | --- | --- | --- | --- |
| `furn_tub_a` | 1.53 x 0.76 x 0.60 | 776 / 492 / 324 | tub box to the rim, supply legs | 5 ft roll-rim clawfoot, four claw-and-ball feet, wall faucet inside the drain end, plug on a chain |
| `furn_toilet_a` | 0.52 x 0.71 x 0.91 (lid up) | 648 / 384 / 264 | bowl, tank, raised lid, supply | close-coupled round front, seat down, lid up on the tank lid's edge, side trip lever, stop valve |
| `furn_sink_a` | 0.56 x 0.42 x 0.94 | 652 / 368 / 184 | basin and splash, pedestal, plumbing | pedestal sink, separate hot and cold taps, trap arm and supplies to the wall |

Proof: `godot -s res://tools/bath_study.gd -- --what=pieces --out=<dir>` (the set, day and night, joints,
LODs) and `--what=rooms` (every bathroom in 18 row houses: backs on a wall, floor clear in front).

Armchair and kitchen dinette (round 1, 2026-12-19). `furn_armchair_a` is built by
`assets/blender/furniture/furn_armchair_a.py` from the sofa's own cushion, arm and frame code (it imports
`furn_sofa_a.py` with the chair's measurements) and shares the sofa's cloth and wood materials; its fabric
takes its own household colour (`tint_key` "armchair" in `living_room.tres`). The table and chairs come from
`furn_dinette_a.py` (layout `furn_dinette_a_layout.py`, texture `furn_dinette_a_tex.py`): slot `dinette`
(`furn_dinette_a.png`, 256 x 128: boomerang laminate and vinyl, drawn light, tinted per flat from
`HouseInteriorTuning.dinette_colors` through `tint_surface = &"dinette"`) and slot `chrome` (the bath set's
`furn_bath_a_metal.png`; on tubes its rows run along the length so they read as reflections). The armchair
and the chairs are `RigidBody3D` roots (movable, saved per flat when moved: bible 13); the table is a
`FurniturePiece` with a `StaticBody3D`. Placed by `DiningSet` (`game/scripts/world/dining_set.gd`) from the
`dining` entry in `kitchen.tres`: the most chairs round the table, out of the floor in front of the run
(`aisle` 0.85 m), out of a door leaf's swing, keeping a walk line between the kitchen's doorways.

| Piece | Dimensions (W x D x H, m) | Tris (LOD0 / 1 / 2) | Collision | Notes |
| --- | --- | --- | --- | --- |
| `furn_armchair_a` | 0.88 x 0.88 x 0.82 | 500 / 188 / 84 | one box, the mesh AABB | Lawson club chair to match the sofa: rolled arms with set-on panels, one seat and one back cushion, tapered legs |
| `furn_table_a` | 0.91 x 0.76 x 0.76 | 636 / 300 / 60 | top box, four leg boxes | 1950s chrome dinette table: laminate top, ribbed aluminium band lipping it, recessed apron, tube legs on rubber glides |
| `furn_chair_a` | 0.44 x 0.48 x 0.87 | 680 / 208 / 72 | box floor to seat, back box | chrome tube chair: back frame over the top, side rails welded to the posts, footrest stretcher, boxed vinyl seat, curved channel-stitched back pad |

Proof: `godot -s res://tools/dining_study.gd -- --what=pieces --out=<dir>` (the set, day and night, joints,
LODs, tints) and `--what=rooms` (every kitchen and living room in 18 row houses: colliders against the house,
every door leaf swung open, a walk line between doorways, counts).

Radiator (round 1, 2026-12-19). `assets/blender/furniture/furn_radiator_a.py` builds a 1920s three-column
cast-iron steam radiator in three lengths from shared measurements (`furn_radiator_a_layout.py`); paint sheet
`furn_radiator_a.png` (`furn_radiator_a_tex.py`, tinted per flat through `tint_surface` &"paint"), metal from
the bath set's sheet. Placed by `RadiatorFit` (scripts/world/radiator_fit.gd) from the `radiator` entry in
the living room, kitchen and bedroom templates; the entry hall's radiator is `hall_radiator_scene`.

| Piece | Dimensions (W x D x H, m) | Tris (LOD0 / 1 / 2) | Collision | Notes |
| --- | --- | --- | --- | --- |
| `furn_radiator_a_s05` | 0.46 x 0.20 x 0.66 | 538 / 354 / 124 | body, valve, vent boxes | 5 sections: the tightest kitchen walls |
| `furn_radiator_a_s08` | 0.65 x 0.20 x 0.66 | 598 / 390 / 124 | body, valve, vent boxes | 8 sections: narrow bedroom windows and the fallback on a plain wall |
| `furn_radiator_a_s11` | 0.84 x 0.20 x 0.66 | 658 / 426 / 124 | body, valve, vent boxes | 11 sections: middle windows and the entry hall |
| `furn_radiator_a_s14` | 1.03 x 0.20 x 0.66 | 718 / 462 / 124 | body, valve, vent boxes | 14 sections: wide parlor windows |

Proof: `godot -s res://tools/radiator_study.gd -- --what=pieces --out=<dir>` and `--what=rooms` (every living
room, kitchen and bedroom in 18 row houses: clips, door leaves swung open, walk lines, where each went).

Nightstands (round 1, 2026-12-20). `assets/blender/furniture/furn_nightstand_a.py` builds two real types
from shared measurements (`furn_nightstand_a_layout.py`) on one sheet, `furn_nightstand_a.png`
(`furn_nightstand_a_tex.py`): slot 'wood' tinted per flat through `tint_surface` &"wood"
(`HouseInteriorTuning.nightstand_colors`), slot 'hardware' (brass) never tinted. Placed by `BedsideFit`
(scripts/world/bedside_fit.gd) from the `bedside` entry in the bedroom template and the Carver Arms hero
bedroom: beside the bed's head, one or a matching pair, type and finish per household.

| Piece | Dimensions (W x D x H, m) | Tris (LOD0 / 1 / 2) | Collision | Notes |
| --- | --- | --- | --- | --- |
| `furn_nightstand_a` | 0.48 x 0.37 x 0.65 | 542 / 210 / 132 | case box, a box per leg | 1950s maple: drawer over a cubby, splayed tapered legs in brass sabots, gallery lip |
| `furn_nightstand_b` | 0.51 x 0.43 x 0.64 | 628 / 292 / 72 | one body box | 1970s colonial pine: two lipped drawers, bracket-foot scalloped apron, ogee top |

Proof: `godot -s res://tools/nightstand_study.gd -- --what=pieces --out=<dir>` and `--what=rooms` (every
bedroom in 18 row houses: count per bed and flat, clips, door leaves swung open, walk lines, picks by floor).

## items/ — stored for later

`prop_pistol_a.glb` (Glock 17 style, 648 tris) and `prop_baggie_a.glb` (bag of Green, 284 tris),
64 px textures beside the glb. Place them through `scenes/items/prop_pistol_a.tscn` and
`scenes/items/prop_baggie_a.tscn`, which put every surface on the props' material settings (nearest with
mipmaps, Lambert, no specular, no metal; style fix 6a, 2026-12-20); the glb's own materials carry
Blender's specular and metal. No mechanic uses them yet. Built by `assets/blender/items/items_test.py`.

## buildings/ — Phase 3B pass 3 facade kit

Built by a re-runnable script, `assets/blender/buildings/rowhouse_kit.py` (Blender 5.1 or the `bpy`
wheel; it also writes the scenes and `rowhouse_kit_report.json` with tris and floating-part counts).
Each module's origin is the bottom centre of its front wall plane, on the lot's building line; the
front faces +Z and the stoop and trim project toward +Z. Material slots are named for the district
recipes: `body` (brick), `stone` (base, trim, stoop), `metal` (railings, bars, downspout), `door`,
`window`, `cornice`. Brick and stone UVs are a box projection at 64 px/m, the same as the whitebox
walls, so any wall texture can reskin a slot. The mass behind a front must sit 0.3 m back, or it
covers the window and door recesses. Scenes: `game/scenes/buildings/`. Study shots:
`godot -s res://tools/facade_study.gd` (`docs/screens/buildings/`).

Five types, named for real New York row houses (`v` in `bld_mercer_rowhouse_{v}_{module}`):
`a` brick Italianate (high stoop, key lintels, bracket cornice, piers), `b` brownstone (`sandstone_dark`,
hood heads, pediment door hood, quoins), `c` bay-front (three-sided bay up every floor, colonnettes),
`d` altered 2003 front (no stoop, stucco base, aluminium windows, grilles, awning, corbel-table
parapet), `e` frame house (siding, portico on two columns, wood cornice, shutters). Types `a`, `d`
and `e` also have `ground_areaway`: a walk-down pit 4.3 x 1.25 x 2.0 m deep; the gate opens onto a
landing at grade, then ten 0.2 m risers with steel nosings and a handrail down to a 1.95 m clear
basement door; barred window, fence. The world builder must leave the
sidewalk out over the pit (`facade_study.gd` shows how). Masonry slots use `normals/*_normal.png`
plus `normals/*_shade.png` in the detail slot (multiply), a painted bevel that makes the 1 px joints
read; both come from `tools/texture_bake/author_normals.py`. Normal maps need `compress/normal_map=1`
in their `.import`.

| Module | Tris |
| --- | --- |
| `bld_mercer_rowhouse_a_cornice` | 514 |
| `bld_mercer_rowhouse_a_ground` | 1,098 |
| `bld_mercer_rowhouse_a_ground_areaway` | 2,082 |
| `bld_mercer_rowhouse_a_upper` | 536 |
| `bld_mercer_rowhouse_b_cornice` | 514 |
| `bld_mercer_rowhouse_b_ground` | 1,352 |
| `bld_mercer_rowhouse_b_upper` | 730 |
| `bld_mercer_rowhouse_c_cornice` | 702 |
| `bld_mercer_rowhouse_c_ground` | 1,164 |
| `bld_mercer_rowhouse_c_upper` | 726 |
| `bld_mercer_rowhouse_d_cornice` | 614 |
| `bld_mercer_rowhouse_d_ground` | 752 |
| `bld_mercer_rowhouse_d_ground_areaway` | 1,740 |
| `bld_mercer_rowhouse_d_upper` | 504 |
| `bld_mercer_rowhouse_e_cornice` | 520 |
| `bld_mercer_rowhouse_e_ground` | 904 |
| `bld_mercer_rowhouse_e_ground_areaway` | 1,894 |
| `bld_mercer_rowhouse_e_upper` | 796 |

Round 3 (quality fixes), in review. Place houses with `HouseAssembler.build()`
(`game/scripts/util/house_assembler.gd`): it stacks the modules, applies the lot's textures and
paint, merges them into one mesh with one surface per material slot (6 draw calls a house, against
17 to 21 loose), generates LODs and mirrors in the geometry (never a negative scale, which flips the
brick relief and breaks physics). The `window` slot is `shaders/facade_window.gdshader`: lit windows
by night on the same `lit_by_hour` curve as the whitebox walls.

**Variety.** Don't hand-pick houses: `RowhousePicker.pick_row(recipes, floors, seed, floor_range)`
(`game/scripts/util/rowhouse_picker.gd`) turns a row of district wall recipes into HouseAssembler
specs. The recipe decides what a front is built of and so which types fit (clapboard is a frame
house, stucco an altered front, any brick street can take a brownstone). A type never repeats
within two houses unless the recipe forces it, neighbours never share a silhouette (ground type,
upper type, cornice, floors, areaway) and rarely a ground floor, floors step one up or down, and
door, trim and cornice paint each differ from next door. Some houses have a replaced cornice or an
altered 2003 ground floor under their old upper floors, and each wall is a little lighter or darker.
All the weights and paint lists are in `data/tuning/rowhouse_variety.tres` (`RowhouseVariety`).
`godot -s res://tools/variety_study.gd -- --seed=N` builds a street of facing rows, prints its
stats and saves shots to `docs/screens/buildings/variety/`.

**Geometry, height and scale.** Every type is built at three front widths: 7 m (suffix none, three
bays), 8.5 m (`_w85`, three wider bays) and 10 m (`_w100`, four bays). `RowhousePicker.split_run(length, seed)`
splits a lot's frontage into these and stretches them at most 8% to fill it exactly. No front is
ever under `min_front_m` (7 m): every house gets an interior, and `InteriorAssembler`'s 2x2 room grid
needs about 6.7 m between the party walls, which is why there is no 5.5 m front. Each house picks its
own upper-floor height (3.1 to 3.5 m; interiors use 3.0 m floor-to-floor), sometimes a band of plain
wall under the cornice (attic), a cornice scale, a Second Empire mansard top (`m_cornice`, 6 m deep,
dormer per window, usable as an attic floor) and roof clutter (`roof_1` chimneys, `roof_2` stair
bulkhead, `roof_3` vents and antenna; these are small-prop budget, 94 to 180 tris).

**Scale (2026-12-11).** Sized against the player (1.8 m, eye 1.65 m) and the interiors (3.0 m floor
to floor): front door leaf 2.12 m, ground module 3.5 / 3.7 / 4.0 m for no stoop / low / high stoop
so the parlor floor always has 3.1 m or more to the floor above, parlor sills 0.75 m above that
floor, upper sills 0.85 m. `tests/unit/test_rowhouse_scale.gd` pins these; `tools/dressing_study.gd`
prints them and shoots the row with 1.8 m stand-ins.

## Front dressing (`dressing/`)

Small pieces that hang on any front, from `assets/blender/dressing/front_dressing.py` (one material,
`window_dress_kit.png`, paintable parts take a vertex colour): `dress_awning_alu` (140 tris),
`dress_awning_canvas` (52), `dress_planter` (100), `dress_grille` (220), `dress_board_up` (30),
`dress_box_fan` (28), `dress_sat_dish` (82), `dress_flag` (34), `dress_numbers_0-3` (10),
`dress_mailbox_1-3` (20 to 60, stacked), `dress_buzzer` (18), `dress_sign_0-3` (30). Window AC units are
the street kit's `prop_ac_unit_a`. Don't place them by hand: give `HouseAssembler.build()` a
`district` (and `dress_seed`) and `FrontDresser` picks households, coverings and pieces from
`data/tuning/front_dressing.tres` (sizes each piece fits, mount, households, chance per district),
using the openings every module exports to `data/buildings/rowhouse_anchors.json`. Coverings are not
models: they are drawn on the glass by `shaders/facade_window.gdshader` from
`textures/window_coverings.png`.
