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
| `prop_dumpster_a` | 1.8 x 1.27 x 1.3 | 96 | `prop_dumpster_a.png` + `_decal.png` (placard) + `_decal2.png` (lids), 256/128 px | `BoxShape3D`, 1.8 x 1.3 x 1.3 | Alleys and back lots; two flush, solid black lids at 1.3 m are a flat mantle (route kit: 0.5-1.6 m), not a propped-open hinge |
| `prop_trashcan_a` | 0.6 x 0.6 x 0.9 | 774 | `prop_trashcan_a.png`, 128 px | `CylinderShape3D`, r 0.3 h 0.9 | Curb line and stoops, street furniture pass |
| `prop_newsbox_a` | 0.45 x 0.44 x 1.0 | 52 | `prop_newsbox_a.png` + `_decal.png` (masthead, flat on top) + `_decal2.png` (window) | `BoxShape3D`, 0.45 x 0.44 x 1.0 | Sidewalk, The Carver Ledger box on a short pedestal with a coin mechanism and pull handle |
| `prop_mailbox_a` | 0.47 x 0.54 x 1.25 | 186 | `prop_mailbox_a.png` + `_decal.png` (MAIL) + `_decal2.png` (collection-times placard) | `BoxShape3D`, 0.47 x 0.54 x 1.25 | Sidewalk, USPS-style collection box: domed top, pull-down chute, short legs |
| `prop_bench_a` | 1.42 x 0.58 x 0.98 | 168 | `prop_bench_a.png` + `_decal.png` (ad back) | `BoxShape3D`, 1.42 x 0.58 x 0.98 | Bus stops and street furniture pass; ad reads "CASH HUSTLE / PAYDAY ADVANCE" |
| `prop_fence_chainlink_a` | 2.57 x 0.08 x 1.92 | 86 | `prop_fence_chainlink_a.png`, RGBA alpha-cut weave | `BoxShape3D`, 2.5 x 0.08 x 1.9 | Lot edges and cut-throughs, alpha-scissor mesh + opaque posts/rail |
| `prop_pallet_stack_a` | 1.04 x 1.2 x 0.8 | 540 | `prop_pallet_stack_a.png`, 128 px, weathered grey-brown wood | `BoxShape3D`, 1.0 x 0.8 x 1.2 (matches `route_kit_tuning.pallet_stack_size`) | Back yards, climbing step aid: 5 stacked pallet layers (stringers + deck boards), top layer offset for visual interest, flat standable deck at 0.8 m |
| `prop_ac_unit_a` | 0.7 x 0.5 x 0.6 | 12 | `prop_ac_unit_a.png` + `_decal.png` (front grille/knob plate), 128 px, beige sheet metal with rust streaks | `BoxShape3D`, 0.7 x 0.6 x 0.5 (matches `route_kit_tuning.ac_unit_size`) | Back yards against a wall, climbing step aid: through-wall AC box, front grille at +Z, flat top |

**Texture size note:** `10_art_direction.md`'s small-prop budget calls for a 64 px texture, but
`tools/texture_bake/style_check.py`'s `SIZE_PX` floor is 128 px (shared with every other baked
texture and enforced by `print_bake.py`), so these use 128 (256 for the dumpster) px sources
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

## items/ — stored for later

`prop_pistol_a.glb` (Glock 17 style, 648 tris) and `prop_baggie_a.glb` (bag of Green, 284 tris),
textures embedded. No scene or mechanic uses them yet, so they never appear in game. Built by
`assets/blender/items/items_test.py`.
