# Style lineup audit (queue item 6, 2026-12-20)

Every current model side by side in Godot, judged against the Clean PS2 lock (`10_art_direction.md`
"Style lock" and "Rendering rules") and lessons R4, R6, R7 and R8. Nothing has been changed yet: this
is the plan, waiting for the developer's go.

- Lineup: `game/tools/style_lineup.gd` (`godot -s res://tools/style_lineup.gd -- --out=<dir>`): 9 street
  props, 2 items, 6 doors, 15 front dressing pieces, 18 furniture scenes, one house of each type a to e
  (and the mansard top) through `HouseAssembler`, and the code-built Carver Mill, Carver Trust, St.
  Brendan's, gantry crane and pole billboard. Day and night, arm's-length close-ups, per-model LOD0
  triangles and material settings (`stats.txt`).
- Texture audit: every source texture measured for flat paint (share of neighbouring texels that are
  identical), soft ramps (tiny non-zero steps), single-pixel speckle, colour count and saturation.
- Contact sheet: `docs/team/models/style_audit/1.jpg`.

## Findings

Measured (confirmed in the files and renders):

| Model | Problem | Rule |
| --- | --- | --- |
| hydrant, bench, dumpster, AC unit, mailbox, newsbox, pallet stack | Textures painted with sine ramps and noise: 480 to 3,000 colours and 0 to 2% flat texels, where the furniture has 6 to 35 colours and 63 to 99% flat. Read as soft and smeary beside everything made after 2026-12-09 | R4 |
| dumpster (96 tris), bench (168 tris) | Ribs and slats painted as gradient stripes instead of modelled; well under the class budget | R7, first-pass line 1 |
| pistol, baggie | The only models on Burley diffuse with specular 0.5 and metallic up to 0.7 (lock: Lambert, no specular); pistol textures are noise (3 to 5% flat) | Rendering rules, R4 |
| St. Brendan's parish plaques | Two plain materials on Burley, specular 0.5, nearest without mipmaps | Rendering rules |
| chain-link fence | Wire texture on nearest without mipmaps: a moire of noise from 5 m | Rendering rules (nearest with mipmaps) |
| plywood_boarded, corrugated_metal, brick_sooty, cast_stone | Tiling wall textures with soft clouds (wood blotches, rust, soot, shaded blocks) | R4, "bold, readable patterns" |
| siding_weathered | Scattered single white pixels | R4 |
| Carver Mill 30.4k, Carver Trust 33.3k tris near | Hero landmark budget is 6k to 12k near (set 2026-12-13, after both were built) | Asset budgets |

Pass: all 18 furniture scenes, the 6 doors, the front dressing kit, the row house kit, the trash can,
St. Brendan's (apart from the plaques), the gantry crane, the pole billboard. Every street prop and
item came from 2026-12-09, the day after the lock and before R4 existed, which is why they are the
outliers.

Not in the lineup (covered only by the texture audit, since they share its atlases): Seaborne site,
roof billboards, Rail Cut bridges, churchyard, lamp posts, curbs, fire escapes, pipes.

## Plan (one piece per thread, in this order)

1. **Material fixes, no new geometry:** pistol and baggie onto the props' material settings (Lambert,
   specular 0, metallic 0); St. Brendan's plaques the same plus mipmaps; fence on nearest with
   mipmaps and the wire thickened so it survives the mips, checked at 2, 5, 10 and 20 m. One round.
   *Round 1 done 2026-12-20, waiting on the developer:* item scenes `scenes/items/prop_pistol_a.tscn` and
   `prop_baggie_a.tscn` override every surface; the parish board face and the three dated stones share
   `StBrendansParts._flat()`; the fence wire is two texels wide with flat galvanised RGB under the
   cut-out, nearest with mipmaps, and the wire plane no longer casts a shadow (once the wire was thick
   enough to survive the mips, the shadow map drew it as a solid wall). The fence keeps its alpha-blend
   depth pre-pass: tried against alpha scissor at 2 to 20 m, scissor either drops the wire or turns it
   into a solid sheet past 10 m, while the blend fades it to a grey veil. Proof: `tools/material_fix_study.gd`,
   sheet `/mnt/project-files/style-audit/6a_material_fixes_r1.jpg`.
2. **Street props repaint:** the seven textures repainted in `author_props.py` with one flat base hue
   per part, wear as clustered 2 to 4 px blotches, no ramps; the dumpster's ribs, lid lips and
   corner posts and the bench's slats modelled (dumpster to about 400 tris, bench to about 300).
   Geometry of the newsbox, mailbox and AC unit stays as approved on 2026-12-11.
   *APPROVED in round 1 on 2026-12-20 ("Those look much better now").* 17 textures repainted with `tools/texture_bake/flat_paint.py`
   (flat fills, near-match repaint patches, grouped chips, two-step rust runs, hard grain runs): 3 to 11 colours
   and 80 to 99% flat each, baked with print_bake's new `prop` preset (no grime cloud or grain; ground grime stays
   vertex colour). Dumpster rebuilt in `assets/blender/props/props_6b.py` at 408 tris (LOD1 102): slant-bottom
   bin, top rail as one ring, side and back hat-channel stiffeners, corner posts (the front pair follows the
   slant), fork pockets with a dark bore, skids, two ribbed lids with skirt, handle and hinge knuckles; the
   hauler's stencil is a 128 px/m alpha-scissor decal so the green round the letters is the body's own. Bench
   rebuilt at 262 tris (LOD1 146): cast-iron end frames, four eased slats on their own painted-wood texture,
   the ad as the backboard's street face. Footprints, heights and colliders unchanged; `mesh_audit.py` clean
   apart from one same-material overlap (was 70 T-junctions before the attached parts were sunk 2 mm and the
   rim built as a ring). Gate: `style_check.flat_problems` (prop_ and furn_ sources, at least 50% flat
   neighbour pairs, at most 64 colours per 128 x 128). Proof: `tools/street_props_study.gd`, sheet
   `docs/team/models/style_audit/6b_r1.jpg`.
3. **Pistol repaint:** flat paint and clustered wear on its four 64 px textures.
   *APPROVED in round 1 on 2026-12-20 ("Looks good approved").* `tools/texture_bake/author_items.py` repaints the four
   textures with `flat_paint.py`: slide flat nitride black with small groups of bare-steel holster chips, frame
   flat polymer with a few hard scuffs, grip a regular two-texel stipple lattice in one lighter shade (the
   cue at arm's length), steel parts flat with dark pits and bright chips. 2 to 3 colours and 74 to 99% flat
   each (was 52 to 110 colours, 3 to 5%); `style_check.flat_problems` passes. UVs and geometry unchanged.
   The same PNGs are written back into the glb's embedded images, because Godot extracts those on a
   reimport and the old noise could otherwise return. Proof: `tools/pistol_study.gd` (crate at 1 and 2 m,
   arm's length 0.45 m, a 4x copy, day and night), sheet `docs/team/models/style_audit/6c_r1.jpg`.
4. **Wall textures:** plywood, corrugated metal, sooty brick, cast stone and weathered siding
   re-authored with flat fills and clustered blotches; before and after on the same street.
   *Round 1 done 2026-12-20, waiting on the developer:* `tools/texture_bake/author_walls.py` repaints all five
   with `flat_paint.py`, same seeds and the same layouts (brick bond, 0.8 x 0.4 m blocks, 15 cm boards, sheet
   seams), so `brick_normal` and `stone_normal` still line up. Sooty brick: soot set brick by brick in two flat
   steps, in runs down the wall and a few blotches. Cast stone: one flat tone per block, two replaced blocks in
   greyer cement, paler spalls in groups, a few dark pits. Siding: board lengths with butt joints, three silver
   greys, hard grain runs, rot along some board bottoms, no white specks. Plywood: each sheet its own tan,
   vertical grain runs, veneer patches, a stepped water stain at each sheet's foot. Corrugated: 64 ribs in four
   flat steps, 1 m sheets in three galvanized tones, rust weeping from the screw lines in two flat steps that
   keep the ribs. 7 to 18 colours and 61 to 94% flat each (were 213 to 3,596 colours and 7 to 17%). They bake
   with print_bake's new `wall` preset (no grime cloud or grain; the street shader adds base and eave grime and
   drips), and `style_check.flat_problems` now gates these five by name. Proof: `game/tools/wall_paint_study.gd`
   (world fronts through `world_surface.tres` with the wall array stacked from disk, kit houses through
   HouseAssembler; street by day and night, the row from 30 m, each wall at about 1.2 m), sheet
   `docs/team/models/style_audit/6d_r1.jpg` (before and after side by side).
   Found on the way: the other eleven wall layers are flat in their sources (19 to 70 colours) but the
   default and brick presets add the grime cloud and grain at bake, so as shipped they measure 141 to 1,105
   colours and 3 to 8% flat. Not changed here (`docs/IDEAS.md`).
5. **Landmark budgets (optional):** cut the Mill and the Trust to about 12k near by merging repeated
   window bays and dropping hidden faces, silhouettes unchanged. Or keep them as approved exceptions.

Gate so it can't come back: `style_check.py` gains a flat-paint check on prop and furniture sources
(at least 50% flat texels, no more than about 64 colours per 128 px), and the texture tests fail
anything under it.
