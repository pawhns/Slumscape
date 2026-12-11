# Modelling lessons

What the developer's reviews have taught us about building models for Slumscape. The `modeller` agent (`.claude/agents/modeller.md`) reads this whole file before every job and adds to it after every review round. Progress is tracked in `scorecard.csv` next to this file (`python tools/modelling/scorecard.py report`).

How it works:
- **Rules** are binding. A lesson moves up here once it has been seen on three assets, or when the developer says so.
- **Log** holds every lesson, numbered, never deleted. Add the asset to "Seen on" instead of writing a duplicate. Mark a lesson `Retired` (with date and reason) when the developer overrides it.
- Each lesson says what went wrong, why, and the check that catches it.

The log was seeded on 2026-12-10 from the street kit reviews in `docs/PROGRESS.md` and from the pistol and baggie build (`assets/blender/items/`: the build script and the three review sheets), all from 2026-12-08 and 2026-12-09.

## Rules

R1. **Judge in Godot, not Blender.** Blender's viewport draws both sides of every face and hides gaps that the game shows. Every review shot and every "fixed" claim comes from the Godot render (`game/tools/prop_study.gd`). From L-001.

R2. **Front is +Z in the mesh itself.** Never fix orientation with a rotation on the model node in the `.tscn`. Pivot at the lowest point, y = 0, centred on x and z. From L-002.

R3. **Collider matches the mesh within 2 cm, y up.** Compare the mesh AABB with the collider AABB before export; no visible part sticks out and no collider is bigger than what you can see. Check the collider's axes (y is up in Godot). From L-003.

R4. **Flat paint, not gradients.** One flat base colour, wear as clustered 2 to 4 px blotches at edges, rims and the bottom, grime as flat streaks. No sine or noise gradients, no scattered single white pixels. From L-005.

R5. **Paint decals at the density cap from the start.** Text and labels are bold shapes at 128 px/m or coarser; fine print gets pixelated by `texel.py` and reads as mush. Re-measure `texel.json` whenever geometry or UVs change. From L-006, L-007.

R6. **Round 1 shows the material.** No asset goes to its first review as flat untextured colour: give it a first-pass texture at the density cap (weave, grain, paint) so the review judges what it is made of. The final bake, LODs and export still wait for approval (10_art_direction.md, Modeling workflow). From L-031.

## Log

**L-001** (2026-12-09, mailbox, dumpster) Blender's double-sided viewport hid two backward decal faces on the mailbox (invisible from the front in game) and a 4 cm green border around the dumpster lid. Check: review in Godot from six angles; run Recalculate Outside on solid meshes. Seen on: prop_mailbox_a, prop_dumpster_a. Promoted to R1.

**L-002** (2026-12-09, mailbox, bench, hydrant) A stray 180 degree yaw on the model node in three `.tscn` files turned the fronts away from the road. Check: model node transform is identity; front faces +Z in Blender. Seen on: prop_mailbox_a, prop_bench_a, prop_hydrant_a. Promoted to R2.

**L-003** (2026-12-09, hydrant, bench, fence, pallet stack) Colliders did not match meshes: hydrant nozzles stuck 10.5 cm out, bench and fence 3 cm, pallet mesh sat 0.47 m off its collider. Four props also had Z-up colliders. Players bumped into invisible boxes. Check: AABB compare, 2 cm tolerance, y up. Seen on: prop_hydrant_a, prop_bench_a, prop_fence_chainlink_a, prop_pallet_stack_a. Promoted to R3.

**L-004** (2026-12-09, dumpster) A lid sized 1.72 x 1.26 inside a 1.8 x 1.3 rim left a visible strip of body colour, so the lid read as green. Check: parts that should sit flush share the outer footprint exactly. Seen on: prop_dumpster_a.

**L-005** (2026-12-09, dumpster, hydrant, newsbox, bench) Textures read wrong: a multi-hue sine gradient read as plaid, and paint wear as scattered white single pixels read as noise. Check: look at the texture at 1:1 before baking; one base hue per part. Seen on: prop_dumpster_a, prop_hydrant_a, prop_newsbox_a, prop_bench_a. Promoted to R4.

**L-006** (2026-12-09, dumpster) After a rebuild, `texel.json` still held the old density (122 px/m, real 177), so the cap never applied. Check: re-measure px/m from UVs after any geometry or UV change. Seen on: prop_dumpster_a. Part of R5.

**L-007** (2026-12-09, newsbox, mailbox, dumpster, bench) Decals were painted far over the cap (newsbox masthead 581 px/m, mailbox label 323) and had to be pixelated after the fact. Check: work out the decal's px/m from its size in metres before painting. Seen on: prop_newsbox_a, prop_mailbox_a, prop_dumpster_a, prop_bench_a. Part of R5.

**L-008** (2026-12-09, dumpster, newsbox, mailbox) Shapes that the real object does not have got flagged: splayed corner legs and a projecting fork arm on the dumpster, a slanted block newsbox, a mailbox without its domed top. Check: block out from a real reference photo and list its main parts before modelling; add nothing that the reference lacks. Seen on: prop_dumpster_a, prop_newsbox_a, prop_mailbox_a.

**L-009** (2026-12-09, trashcan) Wear bands had to line up with geometry ribs, and which texture row maps to the top was not obvious. Check: paint a test stripe and render it before placing bands on a UV. Seen on: prop_trashcan_a.

**L-010** (2026-12-09, pistol) Round 1 was a generic boxy pistol: straight grip, no finger grooves, rounded slide, a reference to no gun in particular. Round 2 rebuilt it to one real gun, a Glock 17 at its published size (202 x 139 x 30 mm): slab slide with a flat top and square nose, raked grip with finger grooves, squared guard front, accessory rail, mag floor plate, no branding. That version was kept. Check: before round 1, name the one real object you are copying and write its measured size in the plan. Seen on: prop_pistol_a. (The developer's round 1 notes are not in the repo; this is read from `assets/blender/items/items_review_1.png` and `_2.png` and the comments in `items_test.py`.)

**L-011** (2026-12-09, pistol) In round 2 the trigger guard stopped short of the grip, a gap you could see from the side. Fixed in round 3. Check: `floating()` in `assets/blender/items/items_test.py` counts parts that touch nothing (BVH overlap with a 0.6 mm gap); run it, or a copy, on every multi-part model and report the count with the shots. Seen on: prop_pistol_a.

**L-012** (2026-12-09, baggie) In round 2 the buds poked through the bag and were cut flat by its sheets, and the two bag sheets crossed each other. Round 3 squashed each bud vertex to sit inside the bag's depth with a little air, piled the buds, and joined the sheets only at the sealed seam. Check: count bud faces that cross the plastic with a BVH test (`items_test.py`, "no bud face may cross the plastic"); it must be 0 before review. Seen on: prop_baggie_a.

**L-013** (2026-12-09, baggie) Glare streaks painted on clear plastic were too bright and wide and read as a high-res effect. Softened in round 3. Check: on transparent materials keep painted highlights faint and few; judge them over a mid-grey background. Seen on: prop_baggie_a.

**L-014** (2026-12-09, pistol, baggie) Rounds 1 and 2 showed only three views. Round 3 added back, end-on and top views, which is where the bag's thickness and the muzzle get judged. Check: for small items the player holds or brings close, render six views (side, both three-quarters, back, end-on, top). Seen on: prop_pistol_a, prop_baggie_a.

**L-015** (2026-12-09, pistol, baggie) What worked: the whole build is one script (`items_test.py`) that runs in its own temporary scene, leaves the open `.blend` alone, renders the review sheet and prints tris and QC counts as JSON. Each revision was a re-run, and three rounds fit in one day. Keep doing this. What to fix next time: the script hard-codes Windows paths, including a temp scratchpad for renders; take paths relative to the script and write sheets next to the source. Seen on: prop_pistol_a, prop_baggie_a.

**L-016** (2026-12-09, pistol, baggie) Open gap: the items were approved from Blender renders only, with 64 px textures embedded in the glb (per-pixel grain plus blotches, closest filtering). They never went through `style_check.py` (its floor is 128 px), `texel.py` or a Godot render. When an item gets a mechanic and is placed, check it in Godot under R1 before calling it done. Seen on: prop_pistol_a, prop_baggie_a.

**L-017** (2026-12-08, all street props) Known conflict, not a mistake: the bible's small prop texture is 64 px but `style_check.py` needs at least 128 px. Small props use 128 px painted at the density cap. Waiting on the developer to settle it in the bible.

**L-018** (2026-12-11, newsbox, mailbox, AC unit) Round 1 of the pass 5 newsbox (108 tris) and mailbox (106 tris) and the pass 4 AC unit (12 tris) all used well under half their triangle budget, and the developer sent all three back for more detail; the mailbox also sat under the 200 tri floor of its class. The AC unit's grille, knobs and louvres were only painted on a flat face. Check: before blocking out, list every part the reference object has (seams, rims, hinges, handles, vents, feet, fixings) and aim the count at 60 to 90% of the class budget; a feature the player can climb on or walk past at 1 m is geometry, not paint. Seen on: prop_newsbox_a, prop_mailbox_a, prop_ac_unit_a. Confirmed 2026-12-11: round 2 at 202, 268 and 224 tris (67-90% of budget, geometry for every climbable part) was approved on the first look.

**L-019** (2026-12-11, rowhouse facade kit) Round 1 showed four copies of one rowhouse, varied only by wall texture and floor count, and the developer asked for more variety drawn from real New York row houses. A row reads as copy-paste when the silhouette repeats: same cornice line, same stoop, same window rhythm. Check: before a kit's first review, name the real types it draws from (brick Italianate, brownstone Neo-Grec, bay-front, altered 2003 front, frame with siding) and make sure neighbours differ in silhouette (stoop or none, bay or flat, cornice or parapet, window shape and count), not only in paint. Seen on: bld_mercer_rowhouse_a.


**L-020** (2026-12-11, rowhouse facade kit) A self-run quality pass on round 2 found two bugs no render showed: the areaway gate opened onto the middle of the flight (a 0.56 m drop sideways, 16 cm of tread to climb back out), and the 2.1 m basement door sat in a 1.5 m pit with no hole cut above grade, so its opening was 1.5 m. Pretty from the street, unusable on foot. Check: for anything the player walks into, trace the path in the collision (entry, every riser, the door's clear height) and shoot it from the player's own eye on that path, not only from the sidewalk. Pin it with a test (risers from the colliders). Seen on: bld_mercer_rowhouse_a.

**L-021** (2026-12-11, rowhouse facade kit) Kit modules are not what the city draws. Loose modules cost 17 to 21 draw calls a house, negative-scale mirroring flips tangent-space relief and isn't valid for physics, and a kit with its own glass loses the city's lit windows. Check: before a kit goes to review, assemble it the way the world builder will (`HouseAssembler`: merged per material, LODs, geometry mirror) and look at it by night. Seen on: bld_mercer_rowhouse_a.

**L-022** (2026-12-11, rowhouse facade kit) I built a 5.5 m two-bay front for street variety and had to drop it: the house has to hold an interior, and the interior generator needs about 6.7 m between the party walls. Variety on the outside is bounded by what goes inside. Check: before adding a size variant of a building, read the interior generator's minimum room sizes and floor height and keep every variant above them; put the minimum in tuning and pin it with a test. Seen on: bld_mercer_rowhouse_a.

**L-023** (2026-12-11, rowhouse facade kit) Four review rounds looked at the kit from the street and nobody caught that the front door leaf was 1.87 m (a 1.8 m player would duck) or that a high stoop left the parlor 2.6 m to the floor above (no interior fits). Screenshots without a person in them hide scale. Check: put a 1.8 m stand-in in every review shot (sidewalk, stoop landing, areaway), and measure every walkable opening and every floor against the player and the interior generator in a test (`test_rowhouse_scale.gd`). Seen on: bld_mercer_rowhouse_a.

**L-024** (2026-12-11, front dressing) Data carried in vertex colour comes through glTF as 8 bits, and a UV that is exactly 0 in Blender can come back as -0.00001. Coverings keyed on a float id matched only some windows, and a pane corner that failed a `>= 0` test blended a covering id across its triangle into another (foil glow on plain basements). Check: quantise ids to 1/255 when you write them, compare sentinels with a margin (`> -0.5`, never `>= 0`), and test that every planned window carries its id in the built mesh. Seen on: front_dressing_kit.

**L-025** (2026-12-11, front dressing quality pass) A per-face UV fit repeats the whole picture on every face, so a flag in three folds showed three small flags, and a bare pane drawn as flat dark glass reads as a hole in the wall. Check: when faces form one surface (folds, scallops), give each face its share of the region (`sub=`); judge glass close up with no covering at all, by day and night, and give it something behind it (an interior-mapped room). Seen on: front_dressing_kit.

**L-026** (2026-12-11, see-through windows) The facade kit is a one-sided shell: from inside a room you look straight through the back of the brick to the sky, and a blind hung in the opening floats in space. Anything that makes glass see-through needs the interior to bring its own front wall with holes at the facade's anchors, and the shot from inside proves it. Check: shoot every window change from the street and from inside the room. Seen on: blind_venetian.

**L-027** (2026-12-11, door kit) Detail that only stands 12 mm proud disappears at PS2 resolution under flat light, and glass set inside a solid box is never seen. Check: build raised panels as bevelled frustums with the lower and lock-side bevels baked darker in vertex colour, cut real holes where lights go, and judge a leaf from 3.6 m, not up close. Seen on: door_kit.

**L-028** (2026-12-11, building sides) A review tool that fakes what the game will need (a plain box behind each front) hides the gap until the developer looks from the side. A 64 px cell tiled every metre also repeats visibly across a 12 m wall. Check: build what the game places, with the asset, and shoot every new asset from the side, the back and above as well as the front; break per-metre tiling with per-brick tone from world position in the shader. Seen on: house_sides.


**L-029** (2026-12-11, pipes) A tube frame carried round a bend by projecting the old side vector onto the new run's plane collapses to zero when the bend is 90 degrees and the side vector lay along the new run: the whole tube went to NaN and only its straps showed. Check: rotate the frame with the bend (Quaternion(t_in, t_out)) and shoot every pipe kind alone, not only in the row shot, where a missing pipe is easy to miss. Also: a 1 m-tiled atlas cell with rust spots turns a 10 m flue into a striped pole; long thin runs want a plain cell (sheet metal), not the one with the most character.
**L-030** (2026-12-11, sofa) Round 1 of the sofa was one flat neutral colour on chamfered boxes with crisp, even edges; the developer's note was "Make it look more like fabric". A soft furnishing reads as fabric from three cues, and round 1 had none: a visible weave or fleck in the texture, piping (welts) as dark lines along cushion edges and arm fronts, and soft silhouettes (crowned seats, bellied backs that dent where they meet, corners pulled in). A hard chamfer with a flat face reads as plastic or painted wood however it is tinted. Check: before review, name the material cue for each surface (weave, welt, crown, wear) and take one close-up at 1 m in Godot where the weave must show. Seen on: furn_sofa_a. Confirmed 2026-12-11: round 2 with all three cues (128 px/m tweed, vertex-colour welts, swept soft cushions) at 764 of 800 tris was approved ("Sofa looks good").

**L-031** (2026-12-11, pistol, baggie, sofa) Every asset that went to its first review untextured came back with revise: the pistol and the baggie (scorecard notes "untextured", their exact round 1 notes are not in the repo) and the sofa ("Make it look more like fabric"). A flat colour leaves the developer judging what the object is made of, not its shape. Check: round 1 carries a first-pass texture at the density cap (not the final bake), so the material is part of the first look. Seen on: prop_pistol_a, prop_baggie_a, furn_sofa_a. Promoted to R6. The sofa went from revise to approved once round 2 carried the cloth.

**L-032** (2026-12-11, sofa, found in my own round 2 render, not a developer note) The piping, written as vertex colour, did not show in Godot. Three traps: Blender's glTF exporter wrote a plain white COLOR_0 and the real layer as COLOR_1 until the mesh's render colour was set (`color_attributes.render_color_index`); a bmesh byte colour layer takes the value as sRGB (0.42 became 0.147 linear, near black); and Godot's GLTFDocument leaves `vertex_color_use_as_albedo` off, so the game's material has to turn it on. Check: read COLOR_0's min and max back from the glb before rendering, and print the imported material's vertex-colour flag in the study. Seen on: furn_sofa_a.

**L-033** (2026-12-11, mesh quality) A kit assembled from boxes looks closed in a beauty shot and is full of faults a player sees: a piece's corner resting on another's open edge (7,000 T-junctions across the facade kit, hairline sky at a distance), two pieces sharing an end face in different materials (flicker), window frames drawn as flat cards a centimetre off the glass (a slit at an angle), collars and straps as open rings (hollow from above), open pipe ends (see-through). Check: run tools/modelling/mesh_audit.py on every export and on game/tools/mesh_dump.gd output, and build trim as closed slabs (MassMesh.slab), rings with caps (PipeKit.collar), open ends with a dark bore. Two traps found fixing it: welding a two-sided card merges its back into its front (keep backs on their own corners), and the exporter's fan over an n-gon with a split corner makes zero-area triangles (triangulate with beauty first).

**L-034** (2026-12-11, sofa, found in my own render, not a developer note) The scene's LODs used `visibility_range` margins of 1 m like the props, and the 20 m proof shot showed no sofa at all: with fade off a margin is hysteresis, so a camera that arrives inside the band (20.3 m, coming from 10 m) leaves LOD1 already hidden and LOD2 not yet shown. Walking out never shows it; a cut or a spawn does. Check: no margin on LOD ranges (or a fade mode), and shoot every LOD distance in a fresh run, plus a sheet with each LOD forced on. Seen on: furn_sofa_a.
