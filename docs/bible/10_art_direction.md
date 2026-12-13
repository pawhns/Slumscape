# 10. Art direction

## The look in one line

**Built like a PS2 game, clean enough to live in for hours, every district lit like its own place.**

Port Carver is rendered as a PS2-era game: low polygon counts, small photographic and painted textures, real-time sun and streetlight shadows. The style lives in the assets: every texture has ink lines painted on its real edges (mortar, cracks, seams, folds), baked grime and grain. A light post-process finishes the frame with silhouette ink lines, a gritty grade (crushed blacks, teal shadows, sodium highlights, film grain), faint plate misregistration and a paper tint. Faces and hands never get ink inside them.

The decided look and its tested Godot values are in the next two sections. The halftone "print" from earlier prototypes is kept only for special screens (wanted posters, the Carver Ledger, flashbacks, photo mode); its spec is further down under **Special-screen print**.

## What it is not

| Avoid | Why |
| --- | --- |
| Rendering at 240p or 480p and upscaling (chunky pixels) | The PS1 and HOOD look. The game renders at native resolution; only the textures are small |
| Full cel shading with thick outlines | Jet Set Radio and Borderlands own it. Our lines are thin, broken and mostly painted into textures |
| Ink lines across faces | Reads as drawn-on features and goes uncanny (decided) |
| CRT scanlines and VHS filters as the identity | Generic retro; every indie horror game uses them |
| Vertex wobble, affine warping | PS1 artifacts; wrong era |
| Halftone dots over the whole game view | Tested and rejected: grey, washed out, swims on small details. Dots are for special screens only |

## Style lock: Clean PS2 (decided 2026-12-08)

The developer locked the look after playing it: the inked, gritty Print Run frame tired the eyes within a couple of hours, so the main view is now **Clean PS2**, with the indie game HOOD as the direct reference for simplicity and variety. Simple shapes, small point-sampled textures (128 to 256 px, nearest filtering) with bold, readable patterns, and a lot of material variety side by side: one street's sidewalk, curb and gutter differ from the next, every lot's ground is its own. Character comes from variety and props (litter, signs, clutter), never from filters.

- **Textures:** no ink baked in. `tools/texture_bake/print_bake.py` keeps light grime (10%) and faint grain (4%) at true colour (saturation 1.0). Grime, stains and litter are decals.
- **Post:** a faint silhouette line (0.18), no grit, misregistration, film grain or colour banding, an almost neutral grade (gamma 1.0, saturation 1.05, shadow and highlight tones within 2% of white), a light vignette (0.08). The pixel grid stays, at 360 lines (the developer's call after play, 2026-12-09).
- **Light:** neutral, readable day (near-white sun, cool grey ambient). Night is readable blue-grey, never black: you can see the street at a glance, lamps make pools. Each district has its own striking light (see District light).
- Everything below about baked ink, grime and the gritty grade describes the earlier Print Run look and is superseded where it disagrees with this section. The special-screen print is unchanged.

## The look (Print Run, superseded 2026-12-08): PS2 textures, inked lines, gritty color

Chosen after comparing PS2, the full-screen print and a halftone-baked hybrid. The winner keeps PS2 textures and lighting as they are, adds ink linework and grime, and grades the image gritty. No halftone dots in the main game view.

**Textures (baked at import, `printBake()` with `noTone`):**
- PS2-style photo and painted textures at 128 to 256 px with nearest or bilinear filtering and no mipmap sharpening.
- **Texel density:** the world is projected at 64 px per metre, and nothing on it is sharper than 128 px per metre (`tools/texture_bake/texel.py`). A small object keeps its 128 px texture but is painted in coarser blocks of flat colour (`texel.chunky`), so a flyer or a hydrant is no crisper than the wall beside it. Paper keeps a blocky headline; its small print becomes texture. `texel.py` measures the distinct texels per axis and checks every paper cell (metres from `paper_index.json`) and prop texture (native px/m from its UVs, `props_src/texel.json`).
- Saturation x1.1.
- **Ink lines** painted on real edges (mortar, cracks, seams, folds) in key ink `#18171c`, at 60% strength. On skin, only strong features at 40%.
- **Baked grime:** low-frequency darkening of up to 20%, slightly warm, plus 8 to 10% grain. Skin gets 6% and 4%.
- Don't bake over raw noise. Author clean shapes first.

**Line strength per material (bake settings):**

| Material | Line strength | Edge threshold | Grime | Grain |
| --- | --- | --- | --- | --- |
| Brick, trim, props | 0.60 | 0.32 | 0.20 | 0.10 |
| Sidewalk | 0.40 | 0.36 | 0.22 | 0.10 |
| Asphalt | 0.22 | 0.45 | 0.28 | 0.08 |
| Clothing | 0.60 | 0.30 | 0.14 | 0.08 |
| Skin, faces | 0.40 | 0.60 | 0.06 | 0.04 |

Ground surfaces get the lightest lines, because cracks and seams inked as hard as brick read as cel-shaded comic art.

**Grime decal kit (alpha decals, not baked):**
- **Wall-base soot:** 2 m tall with a ragged top, black at the bottom fading out.
- **Drips:** streaks under sills.
- **Stains:** oil in the traffic lanes and stains on the sidewalk.
- **Litter:** wrappers, flyers and loose paper sheets, folded newspapers, flattened cardboard, paper and foam cups (lying flat, read top-down), and small clusters of cigarette butts. Wrappers, cups and butts settle at the curb; flyers, newspaper and cardboard blow against the building line and catch in doorways; cups and butts cluster more near corners, where people stand (HOOD-style density, developer call 2026-12-08).
- **Density:** a sidewalk stain or litter piece every 1.5 to 4.5 m (60% litter), gutter litter every 2 to 6 m, a quarter of litter drops as a little pile of two or three, oil in the lanes every 3 to 9 m (raised for HOOD-style street clutter, 2026-12-08). Placement measures where the curb and the building line really are, since roads are capped and wide streets carry extra sidewalk.
- **Clean PS2 crack and joint colours:** cracks, seams, joints and gum are drawn darker than their surface (about 45 to 70% of it), never near-black ink strokes.
- **Rendering:** decals use polygon offset and don't write depth.
- **Graffiti (decided by the developer, 2026-12-07):** every piece in the city is unique and used once. `tools/texture_bake/author_graffiti.py` (letterforms in `graffiti_letters.py`, drawn in code, no fonts) generates handstyle tags, bubble throw-ups, stencils, marker messages, crossed-out rival tags and sticker slaps, with names and lines from this world's crews and people (`01_world.md`), into 4x4 atlases listed in `graffiti_index.json`. `game/scripts/util/graffiti.gd` puts each piece on one street-facing front, between window bays, mostly at hand height, with a chance per district in the build tuning; it is seeded by the build, so the same wall has the same piece in every playthrough. More atlases mean more walls get one. `shaders/graffiti.gdshader` lets the wall's own texture (mortar, board seams) show through the paint, lights the paint edges as a thin raised layer with a small shadow below, and ages pieces at random: a quarter fresh, the rest faded, sun-bleached and flaking to a varying degree.
- **Arrows lead somewhere (decided by the developer, 2026-12-07):** a painted arrow is a promise. Random graffiti never draws one; an arrow is only placed on purpose, pointing at something real (a way in from `18_building_entry_points.md`, a stash, a shortcut, a contact). The same holds for any mark that reads as directions.
- **Wall paper (phase 3B pass 7, sign painter):** posters, flyers and notices pasted, stapled and taped on street-facing walls, in `01_world.md`'s voice: lost cat and dog flyers with tear-off phone tabs, room-for-rent and band-gig flyers, a faded St. Brendan's parish supper notice from before the church closed, Seaborne Casino countdown posters, Cash Hustle, Own-It-Never and Big Nero's ads, Blockhead Video, Krispy Kop, WCRV's Buck Danvers, a 1998 strike poster, NO SOLICITING, condemned and eviction notices, WE BUY HOUSES CASH. `tools/texture_bake/author_posters.py` draws each as a real print layout (bold headline, picture block, small lines, bold two-colour shapes) with PIL and Windows system fonts (no downloads) into 4x4 atlases listed in `paper_index.json`, each cell sized in metres (flyers about 0.22x0.28 m, posters about 0.45x0.6 m, notices about 0.2x0.3 m), drawn sharp and then painted down to 128 px per metre (see Texel density): headlines stay solid and large, small print turns to texture. `game/scripts/util/wall_paper.gd` puts each piece once, at hand height (1.0 to 1.9 m), gathered into clusters of two or three that overlap a little and sit crooked, with a chance per district in the build tuning; seeded by the build. It shares `shaders/graffiti.gdshader` with graffiti, tuned flatter (low wall_show and relief: paper doesn't take the wall's colour the way wet paint does). Some pieces are sun-bleached (the shared age channel) and some are torn, baked straight into the source art's alpha as a ragged edge.
- **Street kit (phase 3B pass 4, set dressing):** hydrants, news boxes (The Carver Ledger), mailboxes, trash cans and bus benches are Blender models in `game/scenes/props/` (origin on the ground, front on +Z, own collider). `game/scripts/util/street_kit.gd` sets them at street corners and spaced mid-block at the measured curb, clear of lamp posts and each other, from `data/tuning/street_kit.tres`. They carve no navmesh holes; their colliders block walkers. The route kit's dumpsters and trash cans draw the same models. Dumpster lids are two solid black lids flush at 1.3 m, a closed surface to climb onto.
- **Front dressing (phase 3B pass 3 facade kit, the "lived in" pass 5 rule; 2026-12-11):** every rowhouse front is dressed by `FrontDresser` (`game/scripts/util/front_dresser.gd`) from `data/tuning/front_dressing.tres`. Each facade module exports its openings (window, basement window, door: position, size, head moulding, lamp) to `game/data/buildings/rowhouse_anchors.json`, so dressing fits any width, height or mirror. A house is one household per floor (most Mercer Flats and Old Harbor rowhouses were cut into floor-through apartments by 2003), picked by district: tidy, plain, poor, old-timer, vacant or a grow. A household covers its windows one way (roller shade, venetian blind, curtains, lace, a bedsheet, foil, newspaper, cardboard; drawn on the glass by `facade_window.gdshader`, so one covering fits any window, lit through at night, foil leaking grow-light at its edges), in its own colour, with one odd window now and then. Pieces from the front dressing kit (`assets/blender/dressing/front_dressing.py`: aluminium and canvas awnings, window boxes, scissor grilles, plywood board-ups, box fans, window AC units, satellite dishes, house flags, house numbers, stacked mailboxes, intercoms, card signs in windows) each list the opening sizes they fit, where they mount, the households they go with and their chance per district; wall pieces keep clear of every opening, trim, lamp, stoop and each other. Everything merges into the house's mesh (at most three more draw calls).
- **Front doors (2026-12-11):** a rowhouse's front door is never part of the facade mesh. The ground module keeps the frame, transom and lamp and exports the leaf opening; `FrontDresser` picks a leaf from the door kit (`assets/blender/dressing/doors.py`: four-panel wood, brownstone lights and panels, hollow flush, aluminium and glass, steel security, boarded) by the street-level household (`front_dressing.tres` `door_leaves`; altered fronts lean to aluminium), and `HouseDoor` hangs it on a hinge as a real `Door` whose kick rule follows the leaf (hollow, solid, steel). Wood, flush and steel leaves take the house's door paint.
- **Building sides (2026-12-11, developer: sides are detailed and flush with the rest of the shape):** every rowhouse brings its own body behind the front (`HouseMass`, `data/tuning/house_mass.tres`, atlas `house_mass.png` through `house_mass.gdshader`): side walls on the front's party lines from the front face back 11 to 14 m, a 0.5 m parapet with stone coping that steps up under the cornice's end, a tar-paper roof deck, and a rear wall with windows on every floor (lit at night by the fronts' rule) and a steel back door. Sides are common brick in common bond (red, sooty, buff or whitewashed), with cement parging patches; a side marked exposed (a row end) can also carry the plaster patches a demolished neighbour left (no tar lines for its floors or stair: on brick they read as this house's own floors poking through, developer 2026-12-11) and lot-line windows. The world builder sets `side_left`/`side_right` to `party` for sides a neighbour covers. Backs and exposed sides carry what a real rowhouse has there (`MassDetail`, developer 2026-12-11): stone lintels on rear windows, a corbelled brick cornice, a sheet-metal canopy over the back door, a scupper, leader head and strapped downspout, a cast-iron soil stack venting above the parapet, a gas meter at grade, and on exposed sides a corbel course, conduit and sometimes an old stove flue. Pipes (`PipeKit`, developer 2026-12-11) hang 2 to 5 cm off the brick on straps nailed into the joints, eight-sided with smooth normals, and carry their real joints: the leader's gooseneck, lapped joints and splash block; the soil stack's hubs every 5 ft, riser clamps, cleanout tee, an offset round the corbels, lead collar and increaser; the flue's thimble, crimped sections and rain cap. Downspouts, soil stacks and flues are climbable (03, Pipe climb). The body exports its rear and lot-line openings as house meta `mass_anchors` (the front anchors' shape) with their glass on its own `mass_glass` surface, so interiors can open them; a spec `roof_hatch` (Rect2 in house x and z) cuts a scuttle through the deck with a curb and a sheet-metal lid (`roof_hatch_lid`, pivoted on its back edge) for rooftop entries (18). Brick on these walls has recessed joints and bevelled arrises drawn as a normal map in `house_mass.gdshader`, rain streaks from the coping and splash dirt at grade. Row ends are never left blank (developer 2026-12-11: fill the big side walls naturally, never generic): each exposed side rolls its own mix in `SideDetail` (tuning in `house_mass.tres`), every feature kept clear of the others and the windows. A chimney breast standing out of the wall and up past the coping with a stone cap and clay pots; windows from when the end faced a street, bricked up in brick that doesn't match, with their sills and lintels left; cast-iron tie-rod plates along the floor lines; iron bars on lot-line windows; a demolished neighbour's rooms keeping their faded paint (one colour per room, cut around the openings); a hand-painted ad high on the wall, above that neighbour's outline, from `wall_sign_atlas.png` (`author_wall_signs.py`: Choke-a-Cola, Coughin' Nails, Mama Pearl's, Fleece Bank, Carver Fireproof Storage, and a newer Own-It-Never, at 46 to 64 px/m); and at street level, rollered buff paint over old graffiti with tags on and around it. Paint is one blended `mass_paint` mesh a house (`wall_paint.gdshader`) that cuts the wall's own mortar joints into the paint and fades and flakes it by age, brick by brick.
- **Fire escapes:** ladders alternate ends of the bay and rise through a hatch in each landing (ladder width plus a margin, `hatch_depth_m` deep), so no ladder meets the underside of a slab. Rowhouses built through `HouseAssembler` carry their own (`FireEscape`, spec `fire_escape`, else `fire_escape_chance` on walk-ups of 3+ floors) over one rear window bay, using the route kit's numbers: angle-iron landings with flat-bar grating at each upper floor with a window in the bay, rails with a mid rail and square balusters, struts into the brick, a raised drop ladder whose bottom rung is in reach from a bin's top, and a gooseneck ladder over the parapet. Pipes keep out of its bay. The world builder must not add a whitebox fire escape to a house that has one (house meta `fire_escape`).
- **In the whitebox:** soot and drips are drawn in the wall shader; stains, spots, oil and the litter kinds above share one atlas (`decal_grime_atlas.png`, a row per kind, four variants each, nine rows: stain, spots, oil, wrapper litter, flyer, newspaper, cardboard, cup, butts) and are scattered along the street centre lines (`game/scripts/util/grime_decals.gd`, densities, sizes and per-kind weights in the build tuning). Atlas cells are 128 px (the style gate holds the PS2 size rule per cell and counts ink only over a decal's visible texels); the grid itself grows by rows as kinds are added, not just 4x4.

**Low Tide grade (decided 2026-12-07, after a study of HOOD's frames):** the frame is unified by a few global passes instead of stacked effects.
- **Half resolution:** the 3D view renders at 50% and scales up bilinear, so every surface carries the same level of detail and the baked ink sits inside the paint instead of on top of it.
- **Sky and fog are one colour:** close depth fog that also covers the sky, so the horizon dissolves and distant blocks turn into tinted silhouettes.
- **Saturated light, muted surfaces:** fog and a tinted ambient keep surfaces restrained, while practicals (sodium lamps, neon, lit windows, screens) burn fully saturated with additive glow and soft volumetric halos.
- **Dark nights:** night is near-black navy. Colour at night comes only from practicals, so the city must be built with them (lit windows, signs, lamp posts). In the whitebox: lamp posts every 26 m on each side of every two-way street, staggered (`game/scripts/util/lamp_posts.gd`), their spotlights handed to the LightRig by each streamed chunk (`StreetLamps`) and faded past 90 m; up to 35% of windows lit at night (mostly warm bulbs, some dim, one in ten TV blue), all driven by one global shader value, `practical_glow` (0 day, 0.7 dusk, 1 night). How many are lit follows the hour (`lit_by_hour` in `WorldBuildTuning`, global `clock_hour`): they come on after work, peak 20:00 to 22:00, and go out one by one after midnight; the last ones up are TVs. Until the sim knows who lives in each real building (Phase 4), this curve stands in for who is home. Night fog ends at 120 m so lit windows down the street still read as a city.

**Palettes:** day is a warm low sun `#ffc488` in blue-grey haze `#9fb0c4`, so distant buildings go cool. Dusk (also dawn) is a plum sky and fog `#4e3656`, an orange-red sun `#ff6a3a` and the lamps coming on. Night is navy fog `#0d1428` with a dim blue fill `#34477e`; sodium lamps are `#ff8a24`, neon is magenta, cyan, amber and green.

**Environment:** grime gradients at wall bases and under ledges (vertex color on modeled assets; the whitebox does it in its wall shader), stain and tag decals, real light pools at night (shop windows, sodium lamps, porch lights). Composition and lighting carry the mood: dark sky, warm practical lights, cool shadows.

**Post (light):**
- **Silhouette lines** at 50%, softened by the half-resolution render.
- **Grade:** gamma 1.18 to crush blacks, teal shadows (0.90, 0.98, 1.04) and sodium highlights (1.06, 1.0, 0.88), saturation x1.18.
- **Grain:** film grain at 3%, grit 0.6 (mottling and smudges).
- **Print touches:** faint misregistration (0.6 px at 1080p), no paper tint.
- **Corners:** edge burn at 28%.

**Kept as special effects:** the full four-color process print and the two-ink print, for wanted posters, the Carver Ledger, flashbacks and photo mode.

![Final look](img/final_look.jpg)

![PS2, inked post-only and hybrid compared](img/style_comparison_3way.jpg)

## Godot implementation (tested)

The locked look runs in Godot 4.5.1 (Forward+). The test project is `reference/godot_look_test/`: it loads the prototype street (exported from the three.js prototype as glTF with baked textures) and renders day and night frames headlessly. These are the values to start from.

**Post (`print_run_post.gdshader`):** a 2 by 2 quad parented to the camera, with an unshaded spatial shader that reads the screen, depth and normal-roughness buffers.
- **Ink lines:** where depth jumps more than 6% or normals turn more than about 55 degrees, sampled 1.6 px apart at 1080p. Lines fade to 30% by 70 m and are broken slightly with noise so they look hand-inked.
- **Skin mask:** skin materials write `ROUGHNESS = 0.13` (`skin.gdshader`). The post erodes that mask by one sample and drops lines inside it to 5%, so faces and hands get only their outer silhouette.
- **Line strength** 0.5.
- **Pixel grid:** the post samples the frame on a grid 360 pixels tall (`retro_lines`, 0 is off) with hard pixels, each the average of its area (a point sample aliases brick mortar into moire rings), and textures sample 1.5 mip levels coarser (`rendering/textures/default_filters/texture_mipmap_bias`) so no texture is finer than the grid can show, the way retro-look games render low and upscale. UI draws over it at native resolution. The developer first chose 448 lines (the PS2's count) over 360, then after playing with the modeled props asked for chunkier pixels and picked 360 (2026-12-09). District cards use the same grid.
- **Grade:** gamma 1.18, teal shadows (0.90, 0.98, 1.04), sodium highlights (1.06, 1.00, 0.88), saturation 1.18, 64-step banding with a 2 px dither, no paper tint, paper fibre, 3% film grain in 2 px cells, grit 0.6, rare smudges, 28% corner burn, 0.6 px red and blue misregistration.

**Materials:** standard materials with nearest filtering and mipmaps, Lambert diffuse and no specular. Roughness is 1.0 everywhere except skin.

**Presets (`data/tuning/light_day/dusk/night.tres`):** all three share linear tonemap, sky covered by fog (`fog_sky_affect` 1), glow on (threshold 0.85, intensity 1.1, bloom 0.08, additive), SSAO radius 0.8 and intensity 1.2. The day-night cycle blends day to dusk to night (and back through dusk at dawn). Project render scale 0.5, bilinear.

| Preset | Fog (and sky) | Fog m | Ambient | Sun | Fill | Volumetric | Lamps |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Day | `#9fb0c4` | 14 to 105, curve 1.2 | `#8a95a8` at 0.8 | `#ffc488` at 1.6, shadows to 90 m | `#7f9cc0` at 0.45 | off | off |
| Dusk | `#4e3656` | 8 to 90 | `#6a5a96` at 0.6 | `#ff6a3a` at 0.9 | `#4a5fa0` at 0.35 | 0.008 | 16 |
| Night | `#0d1428` | 5 to 70 | `#34477e` at 0.5 | off | off | 0.012 | 22 |

**Practicals:** streetlights are downward spotlights (`#ff8a24`, range 14 m, 58 degree cone, volumetric energy 0.25 so they make halos rather than hard cones), every 16 m on both sides, with shadows within 40 m of the player. Shop windows get an omni light (`#f6eccc`, energy 4, range 10 m). Lit apartment windows are amber (`#f2c672`), not white.

**Texture bake (`tools/texture_bake/print_bake.py`):** bakes ink on real edges, grime and grain into every albedo at 2x, with presets by material (the line-strength table above). Sources live in `game/assets/textures/src/`; run with no arguments it bakes them all into `game/assets/textures/`. Every texture then has to pass `tools/texture_bake/style_check.py` (128 to 256 px source, 1% to 60% of texels solidly inked so edges are real and clear, values inside 0.03 to 0.95, mean saturation under 0.55, seamless tiling except one-off pieces), and `test_textures.gd` fails the build on any texture that skipped the bake or the check. Run it as a batch before import or wrap it in an editor import script. Skin is baked without ink.

**Whitebox mapping (Phase 3A stand-in):** the generated city uses one shader, `game/shaders/world_surface.gdshader`. Each vertex carries its surface type in colour alpha (`WorldMeshBuilder.SURF_*`) and textures are projected in world space at 64 px per metre, so masses need no UVs. The sidewalk is the exception: it is laid along its street, the way slabs are poured (`WalkFrames` gives each sidewalk triangle its street's direction and curb offset, plus the next street piece's near corners and bends). Slabs run the full width of the walk with a joint across every 2 m and no lengthwise joint, broom-finished across the walk, plus one diagonal joint where two walks meet at a corner or bend, drawn as a tooled groove: dark at the bottom, with rounded slab edges that bend the normal so one lip catches the sun and the other sits in shade. Its 256 by 128 px texture is 8 m along by 4 m out from the curb (32 px per metre, chunkier underfoot). It is decades-old city concrete, one grey throughout, with aggregate, pores and broom streaks in the surface: a lighter worn path down the middle, grime at the curb, dirt against the buildings, gum where people wait, cracks across slabs, a tar-sealed crack, a replaced slab, spalls. Never new-pour white, never a patchwork. The curb face has its own strip texture (`curb_side_concrete`, 256 px along 4 m by the face's full height, painted in 8 bands so its texels are near square), laid along the street with the walk's frame so its joints meet the slab joints: a worn light top edge with notches knocked out, tyre scuffs, a spall, and gutter grime climbing the foot. It sits darker than the walk (`curb_side_shade`) because it takes road spray, and so it never reads as a painted curb in low sun. Below the curb runs a concrete gutter pan (curb and gutter, `SURF_GUTTER`): 45 cm wide, its outer lip 2.5 cm proud of the asphalt's edge, falling to the curb's foot, laid along the street with joints in line with the curb's and the slabs', darkest along the flow line against the curb. It follows the street only, so it runs on across driveway mouths. Sizes in `world_build.tres` (`gutter_*`). The curb is its own piece: a 15 cm top strip of smoother, lighter concrete with a joint to the slabs and a rounded road-side arris (a bent normal), and the road's asphalt laps raggedly onto the gutter's outer edge, as when a street is repaved after the gutter. Storm drain inlets sit along every street piece (one per 45 m, the first 9 m from its start, so most land just past a corner): a 1.5 m black throat in the curb face under a steel lip, and a framed cast-iron grate in the gutter in front, silt washed toward it. All drawn in `world_surface.gdshader` from the walk's frame (`drain_*`, `curb_top_*`, `asphalt_lap_m` uniforms). Walls take a texture per district and a window per bay per floor. Real buildings (Phase 3B) use their own UVs and materials; nothing from this shader carries over.

**Ground surface variety (Clean PS2, Phase 3B pass 2):** sidewalk, curb, gutter and yard ground each pick one of several real PS2 textures per street piece or lot, from a stable hash so one street or lot keeps one look and its neighbours can differ (`pick_variant` in `world_surface.gdshader`, seeded from the sidewalk/gutter frame offset `UV2`, or from the lot's own tag colour `COLOR.rgb` for yards). Sidewalk: 2 m poured slabs (default), 1 m square slabs (lighter, newer), older patched slabs (darker, heavier cracking, one visibly newer patch). Never brick pavers (the developer's call). Curb top: worn concrete (default) or granite (darker, bluish, crystalline, no chips). Curb face: worn concrete (default) or a painted no-parking run (yellow or red, chipped back to bare concrete in patches). Gutter pan: the curb's own concrete (default, as before), an older dark oil-stained pan, or a cobble/brick channel. Yards and empty lots (`SURF_DETAIL`, `id == 4`) no longer read as a flat painted colour: they sample one of packed dirt with gravel and weed tufts, patchy dead grass over bare dirt, or an old cracked concrete pad (moss in some cracks), still tinted by the lot's `yard_color`/`gravel_color` for per-lot distinctness. All new source textures are authored in `tools/texture_bake/author_base.py` (`sidewalk` variants 1-3, `_curb_granite`, `_curb_face_painted`, `gutter_dark`, `gutter_cobble`, `yard_dirt`, `dead_grass`, `concrete_pad_cracked`) and baked with the `sidewalk` preset.

**Performance note:** the quad post is simple and costs one full-screen pass. If profiling at 4K shows it is too slow, move the same math into a `CompositorEffect` compute pass; the numbers stay the same.

![three.js prototype and Godot 4.5 side by side](img/godot_look_test.jpg)

## Special-screen print (halftone)

Everything from here to **Tuning parameters** describes the halftone print used only for wanted posters, the Carver Ledger, flashbacks and photo mode. It is not the main game view. Reference shader: `docs/bible/reference/print_run_v5.glsl`.

### How a frame is made

The print is built in **two full-screen passes** after the scene renders, like a real print shop: first make the plates, then print them.

#### Step 0: the scene

Geometry and lighting render normally at the player's native resolution (up to 4K): low-poly models, vertex-baked lighting, at most one dynamic light per object, distance fog toward the paper color. Three cheap extra buffers come out of this step:

| Buffer | Holds | Used for |
| --- | --- | --- |
| Color | The lit scene | Ink separation |
| Depth | Scene depth | Linework, fog |
| Normals | View-space normals | Linework at creases where depth doesn't change |
| Fluoro mask | 1 where a material is flagged fluoro | The fluoro plate |

#### Pass 1: plates (separation and linework)

For every pixel, the plates pass finds **how much key ink and spot ink, overprinted on this district's paper, best reproduces the rendered color**, and writes those coverages to a plates buffer (key, spot, fluoro, line).

- **Ink fitting, not channel splitting.** Print shaders usually convert RGB to CMYK. With custom two-ink palettes that fails, so the pass solves for the two coverages directly: it models the overprint (`paper x spot x key`, multiplied as real ink films do) and searches for the coverage pair with the smallest error, weighted toward luminance so values stay right. A brick wall becomes mostly spot ink; asphalt becomes key ink; a red car on the Docks print becomes rust.
- **In the game, this search becomes a lookup table.** For each district print, a 32 x 32 x 32 color LUT mapping RGB to (key, spot) is baked once at load (or offline) and sampled per pixel. This is free at runtime and lets artists hand-tweak the LUT.
- **Black stock** uses the light-ink model instead (`1 - (1 - paper)(1 - key)(1 - spot)`), so night separation is fitted the same way.
- **Linework** comes from depth discontinuities (relative to distance) plus normal discontinuities (creases), with a thickness that stays constant on a 1080p scale, fading out by 45 m so distant clutter never turns into noise.

#### Pass 2: print (dots, misregistration, paper)

- **Rotated screens.** Each plate prints on its own angle, as in real printing, to avoid moiré: key 45 degrees, spot 15 degrees, fluoro 75 degrees.
- **Dots colored from their cell centers.** Each dot reads its plate value once, at the center of its cell, so a dot is one solid ink drop that is never cut in half by an edge in the image.
- **Neighbor dots merge like wet ink.** Each pixel checks its 3 x 3 neighboring cells and combines their dots with a smooth minimum, so dark areas fuse into solid ink instead of a grid of touching circles.
- **Dot gain curve.** Mid-tones are pushed up slightly per plate, as printers compensate for ink spreading; fluoro gets more gain so it reads bold.
- **Stochastic highlights.** Below 10% coverage, dots don't shrink to dust; a random share of them drop out entirely, like real highlight dots that fail to print. This removes the shimmering grid of tiny dots in bright areas.
- **Ragged edges and press jitter.** Low-frequency noise roughens each dot's edge, and each dot is nudged a few percent off its grid position.
- **Anti-aliasing.** Dot edges are smoothed over exactly one screen pixel using screen-space derivatives (`fwidth`), so dots stay crisp at 4K and don't alias at 1080p.
- **Stabilized against camera turns.** Screen-space halftone "swims" over the world when the camera rotates. The grid is shifted by the camera's yaw and pitch, so dots stay pinned to the world while turning. This is the same goal Return of the Obra Dinn solved by mapping its dither to a sphere around the camera; the flat shifted grid avoids the curved dot rows a full sphere mapping produces at wide field of view. Translation still slides the pattern slightly, which reads as natural for print.
- **Misregistration.** The spot and fluoro plates are offset from the key plate by a fraction of a dot, growing with adrenaline.
- **Riso texture.** Ink density varies slightly over large areas (uneven drum laydown), and faint horizontal "starved" bands appear in the key ink, as on a Risograph or photocopier.
- **Paper.** Paper color with a directional fiber texture and large, faint blotches. Fog fades to paper.
- **Linework** is printed with the key ink, broken up by noise and wobbled slightly, like a photocopy losing detail.

### Calm by default

Playtesters must be able to look at this for hours. The default print is a **screenprint poster, not a newspaper photo**:

- **Flat tints, not wall-to-wall dots.** Each plate is quantized into three flat tone steps (light tint, mid tint, solid). Halftone dots appear only in the narrow band (30% of a step) where one tone turns into the next, so gradients keep the print character while flat surfaces stay calm and readable.
- **Darker, moodier stock.** Aged newsprint paper (`#d6cbb2`) instead of bright cream, near-black navy key ink, oxblood spot ink. Overcast days, fog toward the paper tone.
- **Small dots, quiet effects.** Cell size 4.5 px at 900p. Misregistration defaults to 0.35 of a dot, rising only with adrenaline. No photocopy banding; paper grain and ink unevenness are subtle.
- **Steadier linework.** Thicker, cleaner outlines with only slight breakup, which helps readability more than any other single change.
- **Surface detail from textures, not dots.** Low-resolution brick, asphalt and sidewalk textures give surfaces their character; the print just inks them.

### Process color (v5)

The two-ink version read as grey and washed out. The default print is now **four-color process with grit**: the frame is separated into cyan, magenta, yellow and black plates, like a cheap 2003 color flyer or a bootleg DVD sleeve. The district spot-ink look (two inks over paper) stays as a stylized option and as the treatment for flashbacks, wanted posters and the Carver Ledger.

**Separation (plates pass):** saturation x1.7, contrast x1.12 with the mids lifted 0.04, then CMY = 1 - color with grey balance (M x0.80, Y x0.84) so neutral greys don't drift warm. Black comes from grey-component replacement, but only in deep shadows: K = 0.9 x smoothstep(0.45, 1.0, min(C,M,Y)) x min(C,M,Y). CMY are then reduced under the K.

**Screens (print pass):** C 15 degrees, M 75 degrees, Y 0 degrees, K 45 degrees. Each plate has 5 flat tone steps, with dots only in a 60% band between steps. C, M and Y are each slightly out of register (about 1.6 px at 1080p).

**Inks:** cyan `#22a8dc`, magenta `#e63a84`, yellow `#f8d820`, key `#18171c`, on paper `#f2ece0`. The fluoro plate still prints on top for neon.

**Grit (one `grit` slider, default 1.0):** uneven ink density at two scales, pinholes in solids, paper tooth and fibre, rare toner specks, dust clumps, faint vertical hairline scratches, and edge burn toward the corners. All of these are screen-anchored noise except the dot grid, which stays pinned to the world. In the game's post (`print_run_post.gdshader`) the paper fibre, mottling and blotches are shifted by the camera's yaw and pitch the same way, so looking around and head bob don't drag the world under them, and the film grain is re-rolled 24 times a second, as film is.

**Scene lighting for process color:** a blue-haze sky (`#6f9fd8`, fog `#8fb4dc` from 30 to 150 m), a cool hemisphere light and a warm key light from the side. The colors in the 3D scene now matter, because the print keeps them.

![Print Run v5 process color](img/print_run_v5_process.jpg)

### Tuning parameters

All of these live in `data/tuning/print_style.tres`, plus one `PrintInkSet` resource per district and time of day.

| Parameter | Prototype value | Effect |
| --- | --- | --- |
| Cell size | 4.5 px at 900p, scales with resolution | Dot size on screen; the Halftone size setting multiplies it |
| Screen angles | 45, 15, 75 degrees | Key, spot, fluoro |
| Dot radius at full coverage | 0.60 cell | How early dots touch |
| Merge softness | 0.12 cell | How much neighboring dots fuse |
| Dot gain | 0.10 key, 0.12 spot, 0.35 fluoro | Mid-tone boost per plate |
| Highlight dropout below | 10% coverage | Where dots start dropping out |
| Edge roughness | 0.16 cell | Ragged ink edges |
| Press jitter | 0.10 cell | Dot position wobble |
| Misregistration | 0.35 calm, up to 4.5 in a chase | Plate offset in dots |
| Tone steps | 3 per plate | Flat tints per plate |
| Transition band | 30% of a step | Where dots appear |
| Ink density variation | 6% | Uneven laydown |
| Line fade | 18 to 45 m | Linework distance range |

## NPC faces: PS2 photo-scan heads

PS2-era games built faces by photographing real people from the front (and sometimes the side), projecting the photo onto a low-poly head, and shrinking the texture down. The result is the uncanny, slightly smeared realism the era is remembered for. This game uses the same method.

**The head**
- Part of the single body mesh (see Bodies below), with 3 to 4 shape variants made by moving vertices (round, long, wide jaw, thin).
- **UVs projected flat from the front**, exactly like a photo projection, so the sides of the head smear the edge of the photo. This smear is part of the look; don't fix it.
- Face texture 128 x 160 px (256 x 320 for named contacts). Eyes and mouth stay readable under the print because they get solid key-ink shapes.
- Hair, caps and glasses are painted into the texture or added as simple caps on top, never as separate hair geometry.

**Where the faces come from**
1. **Photos of real people who agree to it.** Friends, family, local actors. Front and profile photo against a plain wall, flat lighting, neutral expression. Get a short written release that lets you use their likeness in a commercial game. Never use photos of people found online or of public figures.
2. **KeenTools FaceBuilder for Blender** builds a head from a handful of photos and outputs a UV-mapped texture you can downsize; [80 Level describes the workflow](https://80.lv/articles/bigmediumsmall-on-creating-3d-faces-from-photos-using-keentools-facebuilder-for-blender). Check its current license and price before relying on it.
3. **Free route in Blender:** model the low-poly head once, use Project From View in front orthographic view on the front photo, then bake and downscale.
4. **Generated faces** (like the prototype's code-painted faces) fill the crowd: about 40 faces mixed across skin tone, age, brows, stubble, glasses and caps cover 250 citizens when combined with outfit variety.

**Bodies: build on free MakeHuman assets, don't model people from scratch.** Every citizen is assembled from MakeHuman's free asset library: the base body, its morph targets, photo skin textures, and fitted clothes, shoes, hair, eyes and eyebrows. MakeHuman released its base mesh and system assets as CC0 in 2020, so they are free for commercial use with no credit required. Download them fresh from the official MakeHuman asset packs and keep the license note with them. Community assets made by other people can carry other licenses (often CC-BY); check each one.

- **Body shape:** morph targets set race mix, muscle, weight and height per citizen. One base mesh covers the whole city.
- **Standing pose (idle):** upper arm about 9 degrees off vertical, elbow soft and slightly forward (forearm about 12 degrees ahead of the upper arm), palms turned toward the thighs, feet under the hips. Arms held wider than this read as an unfinished T-pose. The prototype sets this by aiming the upper arm and forearm at target directions, not by fixed angles, so it holds for every body shape.
- **Pose:** in production, use **MPFB2** (MakeHuman's Blender add-on). It builds the character with a game rig and fitted clothes, then exports glTF to Godot, where the citizen gets animated. The prototype poses a static stand in a script instead (`tools/npc_pipeline/mhkit.py`).
- **Clothes:** the male casual suits (jacket over a striped shirt and jeans, denim shirt, striped shirt), the work overalls and the dress suit already look like 2003 street clothes. Some casual suits have the MakeHuman logo printed on the shirt; paint over it or swap in a parody brand from chapter 9. Clothes are fitted in the A-pose and then posed with the same weights as the body, so sleeves and cuffs follow the arms.
- **Hidden skin:** body triangles that sit behind a garment are deleted, which avoids z-fighting and saves triangles.
- **PS2 budget:** texture-aware decimation per piece. Body about 1,600 triangles, outfit 2,600, shoes 500, hair 700, eyes and brows about 350. That's about 5,800 for a hero citizen. Crowd LODs at 2,000 and 600.
- **PS2 textures:** skin 512 px (the face ends up about 128 px, which is the photo-scan look), clothes 256 px, shoes 128 px, hair 256 px with alpha test.
- **Variety:** mix about 20 skins (young, middle-aged and old in several ethnicities), around 8 outfits with color-shifted variants, 6 shoes, 8 hair styles and morph settings. That gives hundreds of distinct citizens from one asset set.

![Before and after: hand-built body versus free MakeHuman bases](img/npc_bodies_v7.jpg)

**Refinement (prototype, `tools/npc_pipeline/faces.py`):**
- **Shape:** each citizen gets 16 random face-shape morphs (nose, mouth, chin, cheeks, eyes, brow, ears, jaw) from a fixed seed, so the same person always has the same face.
- **Head texture:** the head has its own texture, the head area of the skin cropped and enlarged 2x to 256 x 512, so the face gets twice the pixels of the body.
- **Painted details:** a baked key light, eye-socket shadow, lip tint, cheek and nose color, pores and stubble or a beard. They are placed from the 3D face, so they fit every face shape. The baked light is what makes the head read as a photo scan instead of a flat skin.
- **Eyes and lashes:** eyelashes are added and the eye texture is doubled to 128 px.
- **Budget:** head 1,100 triangles, body 1,000.

![Faces before and after refinement](img/faces_refined.jpg)


**No ink inside faces (decided):** ink lines on faces and hands read as drawn-on features and push the photo-scan look into the uncanny. Rules:
- Skin, head, eye, brow and lash textures are baked with no ink lines, 3% grime and 2.5% grain.
- The post linework is masked by a skin mask: skin meshes render into a mask target (G channel of the fluoro target), the mask is eroded by about 1.6 px, and lines inside it drop to 5%. The outer silhouette of the head keeps its line, so heads still sit in the inked world.
- Eye socket shading in the painted head texture is 14%. Heavier reads as bruising.
- Eyes get brighter sclera and a small catchlight painted into the eye texture. Flat, dull eyes are the main source of the dead stare.
- Eyelashes are tinted brown-grey with a higher alpha cutoff. Full black lashes at PS2 resolution read as eyeliner.

**Gameplay tie-in:** a citizen's face texture is also their police sketch and their Carver Ledger photo, printed through the same ink system.

## Wardrobe

Clothing is a gameplay system, not just decoration. The player sees their own sleeves and hands in first person, sees their full outfit in mirrors and shop windows, and witnesses describe what the player was wearing.

**Slots:** head (team cap, trucker, beanie, bucket hat, hood up), top (tee, polo, sleeveless jersey, long sleeve, flannel, hoodie, track jacket, windbreaker, velour track top, bomber, leather jacket, puffer, field jacket, button-up, overalls), legs (baggy jeans, black jeans, carpenter jeans, cargos, cargo shorts, jorts, track pants, velour pants, sweatpants, khakis), shoes (sneakers, boots, dress shoes, beaters). The prototype has 38 items and 20 outfits. One item per slot in v1. Layering (a jacket over a tee) comes in an update.

**Two sources for garments:**
1. **MakeHuman garments** (CC0): button-ups, the field jacket, overalls, the suit, all the shoes. Full outfits are split at the waist so the top and the pants can be mixed freely.
2. **Generated garments:** a region of the body pushed outward and smoothed, so they fit any body shape and pose the same way the body does. Each has its own fabric texture with seams, ribbing, pockets and folds, plus the print (`tools/npc_pipeline/garments.py`). Parameters per item: thickness, drape toward the hem, sleeve length, cuff grip, quilting (puffers), hood, flare (baggy jeans), length (shorts), brim (caps).

**Budgets:** top 1,300 to 1,900 triangles, legs 900 to 1,300, hat about 450, 256 px texture per item. Prints are painted into the texture at 512 px and shrunk with it, so the logos soften like a cheap screen print.

**First person:**
- The first-person view uses a body with more triangles (about 3,400) so the hands hold up close to the camera. Sleeves come from the equipped top, so a hoodie, a puffer and bare forearms in a polo all read differently in the hands.
- Hidden from the player's own camera: head, hair, eyebrows, eyes and hat (only the hat's shadow shows).
- **No gaps at open ends:** every sleeve closes onto the arm over its last 12% (long sleeves by 85% of their thickness, short sleeves by 50%). Body skin within 6 cm of any cuff, hem or collar is never hidden, so the arm always continues into the sleeve with no daylight between them. The exception is the ankles, where shoes cover the opening and feet are always hidden.


**Garment construction rules (v2):**
- **Folds where cloth really creases:** long drape folds in the lower torso, tension folds fanning from the armpits, bunching at elbows and cuffs; whiskers at the hips, creases behind the knees and stacking at the ankles on trousers. Each fold is a dark crease with a lit lip next to it. Random folds read as dirt.
- **Hems have thickness:** every open edge gets a 1 to 1.2 cm inward band, so cuffs and hems read as folded cloth, not paper.
- **Construction details are painted:** turned hems with double stitching, side seams, plackets and buttons, zips, pocket welts, collars, ribbing.
- **Prints fit the front panel:** text shrinks to fit 118 px of a 512 px texture, so it never wraps round the sides.
- **Layering:** tops always sit at least 1 cm outside the waistband, even over a belly.
- **Leather is black, not brown:** brown leather at PS2 resolution reads as skin. Use black or oxblood with painted sheen and visible zips and seams.

**Gameplay hooks:**
- **Witnesses** record top color, any print and the hat (chapter 5). Changing tops or taking off the hat breaks the description match. A loud print like Mr. Sleezy is remembered twice as long.
- **Uniforms** (Big Nero's polo and cap) unlock the gig job and make patrols ignore the scooter during a shift. Wearing the uniform off shift is a cheap disguise with the same effect at night.
- **Puffers** hide carried product from pat-downs (one extra pocket slot) but slow sprinting by 5%.
- **Shops:** clothes come from the swap meet, the Abercrummy store at the mall, and other people's closets (burglary loot).

![Outfit lineup](img/wardrobe_lineup.jpg)

![First-person sleeves and hands](img/wardrobe_first_person.jpg)

![Fabric textures](img/wardrobe_textures.jpg)



## District palettes

In the main game, a district's palette tints its textures when they are authored and shifts the grade a little (paper tint and the shadow and highlight tones blend over 30 m at district borders). In the special-screen print, the same palette becomes the actual inks.


Each district has its own print: a paper stock, a key ink, a spot ink, and a fluoro accent. Crossing into a new district changes the inks over a 30-meter blend, so the map reads by color even with fog.

| District | Paper | Key ink | Spot ink | Fluoro accent |
| --- | --- | --- | --- | --- |
| Mercer Flats | Aged newsprint (`#d6cbb2`) | Near-black navy (`#161a2c`) | Oxblood (`#8f3424`) | Fluoro pink |
| The Docks | Cool gray-white | Deep teal | Rust orange | Safety yellow |
| Ironside | Brown kraft | Black | Olive green | Fluoro orange |
| Gilman Heights | Bright white | Slate blue | Lawn green | Fluoro cyan |
| Downtown | Ivory | Black | Metallic gold (warm ochre) | Fluoro red |
| Bayview | Pale blue-white | Midnight blue | Sea glass | Fluoro violet |

### District light (decided 2026-12-08)

Every district has its own light for day, dusk and night: `game/data/tuning/districts/<slug>.tres` (a DayNightCycle of three LightPresets). The outlines come from `design/map/districts_v2.py` (`game/data/world/districts.json`); `game/scripts/world/day_night.gd` looks up the district under the camera twice a second and crossfades the light over 4 s at a border. A district without a file uses the city-wide `day_night.tres`. Render all of them side by side with `godot -s res://tools/district_study.gd`.

| District | Day | Dusk | Night |
| --- | --- | --- | --- |
| Mercer Flats | Warm afternoon sun, grey haze | Amber rose | Blue night, sodium-orange lamp pools |
| Old Harbor | Green-grey sea haze, close fog | Slate | Teal fog, cool green-white lamps, heavy halos |
| Container Port | Hard bright light, far views | Blue-violet | Cold cyan, white high-mast floodlight |
| Downtown (Update 3) | Clean neutral | Magenta | The most lit: violet and magenta haze, strong glow, pink shop light; neon signs to come with the district |

### Time of day

In the main game, time of day is the day, dusk and night light presets (see Godot implementation); dusk and dawn pass through the plum dusk preset. In the special-screen print the stock changes with the clock:

| Time | Print |
| --- | --- |
| Day | Light paper, sparse dots, high contrast, crisp |
| Dusk | Paper warms toward orange, spot ink heavier |
| Night | **Black stock**: the paper goes dark and the inks print light on top of it, like silver and fluoro ink on black card. Streetlights become sodium-orange spot ink pools; signs glow in fluoro |
| Dawn | Paper cools toward pale blue, key ink lightens |

Night on black stock is the game's second signature image.

### Weather (decided 2026-12-10)

Port Carver is a rain city. About seven days in ten are wet (rain 45%, downpour 10%, drizzle 15%) and three in ten are clear. The weather comes in spells: wet spells run about five days and clear spells about two. Each rain day leaves haze in the air. The first clear day after rain is hot and smoggy: warm grey-yellow fog close in, a pale sun and washed-out distance. Each further clear day burns the haze off, and by the third clear day in a row the city is golden: low warm sun, long shadows, far views. Rain should look as good as the clear days.

- **Light:** the weather dresses the time of day's light, it does not replace it (`WeatherLook`, `data/tuning/weather/<name>.tres`). Fog, sky and ambient are tinted rather than replaced, so a rainy night stays as dark as a dry one. Under rain clouds the sun gives no glint, the fog closes in grey-green and lamp halos grow. A downpour cuts sight lines to about a third.
- **Wet surfaces:** global shader values `wetness` and `rain_amount`. Ground and roofs darken and go glossy, with screen-space reflections, so lamps, windows and neon smear across the asphalt. Puddles sit in hollows and gutters, and rain rings them. Bare dirt yards stay matte. Walls get run-off streaks. Streets dry over about two and a half game hours after rain stops.
- **Roads:** wet asphalt goes darker than the sidewalk, its sheen comes in patches (worn lanes, low spots), it holds more puddles, and single texels catch the light where drops hit.
- **Gutters and storm drains:** water runs in a sheet along the curb toward the nearest drain, wider the harder it rains, thinning to a trickle as the streets dry. It's drawn like the road's puddles (the surface darkened, near-mirror gloss) with ripples flowing along it and a wandering edge, so all standing and running water matches. Water pours between the grate bars and spills over the sill into the curb inlet. All of it is in the world shader, with no extra meshes or particles.
- **Curbs:** a grey concrete face, a little darker than the top. Red no-parking paint comes in short runs (8 m, about 7 in 100), never a whole street.
- **Rain:** thin slanted streaks in a box around the camera (`scripts/world/rain.gd`), lit by the lamps and fading out right at the lens. Where drops land, small faint splash crowns: a 4-frame, 8x8 px flipbook, point-sampled, in a box around the camera. Farther hits are glints in the road shader. Rain fades in and out over ten game minutes when it starts or stops mid-day.
- **Debug:** F7 steps through rain, downpour, drizzle, smoggy clear and golden clear. `tools/weather_shots.gd` shoots one street in every weather at day, dusk and night.
- HOOD's rain is the reference the developer named. Matching it more closely waits on a reference clip.

### Interiors

Interiors use the district print with an override by room type: grow rooms flood in fluoro magenta, police stations go blue and gray, the casino prints in gold on black, homes keep the district print with warmer paper.

## Gameplay links

The style carries information. Every rule here must stay readable.

- **Darkness is safety.** Crushed blacks make shadow areas read as solid dark, and sodium light pools read as bright warm islands. The player reads hiding spots from the image itself, with no stealth meter needed to see them.
- **Adrenaline is misregistration.** During an alarm, a chase or an armed confrontation, the post's misregistration grows from 0.6 px up to 4 px and the grain thickens. It settles back as heat falls.
- **Neon means it matters.** Only high-value interactables, product, grow lamps, shop neon and police lights glow. Players learn that glow is worth a look.
- **Your work in print.** The Carver Ledger front page, flyers for your dealers' corners, wanted posters, pill stamps and packaging use the special-screen print, so the player's own story shows up as printed matter in the world.

## Assets in this style

### Textures

- Photographic or painted at low resolution (128 to 256 px; skin 512 px with the face at about 128 px), then baked by `tools/texture_bake/print_bake.py` with the preset for the material (line strength table above).
- Text and signage stay as clean shapes so they stay legible; the bake runs on them with line strength 0.
- Posters, packaging, newspapers and flyers are designed as real print layouts and use the special-screen print look.
- **Building walls are made of parts (decided 2026-12-10).** A street front wears a base band (ground floor), a body (the floors above), a top band (cornice or parapet) and a belt course where base meets body. The front's materials wrap the whole building; only a wall that meets another building (the next house in a row, or a neighbour on the block) wears the cheap side material. Plywood boarding stays on the street side. About 5% of upper windows are bricked up in a darker infill, and some vacant fronts have their ground floor boarded over in plywood. There are 16 wall materials (several bricks, painted and patched brick, weathered siding, plywood, cast stone, stucco, painted block, corrugated metal). Each district has weighted recipes of them (`WorldBuildTuning.district_wall_recipes`), and roofs vary between tar, tar and gravel, and patched tar. These are whitebox stand-ins: Phase 3B facade modules reuse the same materials.

### Rendering rules

| Feature | Rule | Godot implementation |
| --- | --- | --- |
| Resolution | Native window, any aspect ratio, up to 3840 x 2160; the 3D view renders at 50% and upscales bilinear (part of the look) | `scaling_3d` in project settings |
| Anti-aliasing | MSAA 2x or FXAA; no TAA (smears the ink lines and grain) | Project settings |
| Texture filtering | Nearest with mipmaps: crisp PS2 texels up close, no shimmer far away | Project default and per material |
| Geometry | Characters about 6,000 triangles (hero), 2,000 and 600 LODs; props 50 to 800; facade chunks 500 to 3,000 | Budgets below |
| Lighting | Real-time sun with shadows to 90 m; streetlights as downward spots with shadows near the player; Lambert diffuse, no specular | Day and night presets (Godot implementation) |
| Ambient occlusion | SSAO, radius 0.8, intensity 1.2 | `Environment` |
| Fog | Close depth fog in the preset colour, sky included; light volumetric fog at dusk and night for halos | `Environment` depth and volumetric fog |
| Landmark haze (decided 2026-12-12) | Tall landmarks (port cranes, the Carver Woolen Mill stack, the Carver Trust Building, the Seaborne crane) follow the city fog up to its end, then hold at a ceiling (0.8 by default) so they stay pale silhouettes on the sky from anywhere in the city; their red obstruction lamps keep a minimum screen size at night. Everything else fogs out as normal | `landmark_mass.gdshader` writes `FOG` from `LightPreset.landmark_haze`; `CityLandmarks` builds them unstreamed |
| Ink lines, grade, misregistration, paper, grain | As in "Godot implementation" | `print_run_post.gdshader` on a camera quad |
| Skin | No ink inside faces and hands | `skin.gdshader` (roughness tag 0.13) |
| Frame rate | 60 fps target; animations at 30 fps | |
| Reflections | Fake sphere maps on cars and glass | Matcap in shader |

### Asset budgets

| Asset class | Triangles | Texture | Notes |
| --- | --- | --- | --- |
| Hero NPC (contacts) | 4,000 to 5,000 | 256 px body, 128 px halftone face | 6 to 8 viseme blend shapes |
| Generic citizen | 2,500 to 3,500 | 128 px | Modular: 4 bodies, 12 heads, 20 outfits, 8 skin tones at v1 |
| First-person arms | 3,000 | 256 px | Largest texture of any asset; ink linework always on |
| Small prop | 50 to 300 | 64 px | |
| Medium prop | 200 to 800 | 128 px | |
| Plant (by stage) | 300 to 1,200 | 128 px with alpha | Fluoro edge on leaves under grow lamps |
| Vehicle | 2,000 to 4,000 | 256 px | Damage states: 2 |
| Building facade chunk | 500 to 3,000 | 128 to 256 px tiling | Modular kit per district |
| Hero landmark | 6,000 to 12,000 | 256 px atlas, 64 px/m tiling | Seen from across the city (St. Brendan's, mill, Trust Building). Two LODs: about 3,000 mid, about 600 silhouette past 300 m. Decided by the developer 2026-12-13 |

### Text in the world

- Important text (codes, addresses, schedules) is solid ink, never halftoned, at twice the normal texel density.
- Any readable object can be picked up and brought close.
- Brand signs are bold two-color shapes that read through fog.

## UI in the same language

- Diegetic devices (pager, phone, watch) keep their era-correct screens; the notebook, receipts, rent notices, the Ledger and the cork board's index cards are printed in the district inks.
- Menus look like printed matter: the pause menu is a folded street map, settings are a printed form with pencil checkmarks, the title screen is the Carver Ledger front page with the game's title as the headline.
- Fonts: a condensed newspaper serif for headlines, a typewriter face for documents, a bitmap face only on device screens.

## Settings

| Setting | Options |
| --- | --- |
| Halftone size | Fine, Standard, Coarse |
| Ink intensity | Slider |
| Misregistration | Off, Subtle, Full (default Full, follows adrenaline) |
| Linework | On, Off |
| Paper grain | On, Off |
| Clean print | Removes halftone and misregistration, keeps inks and paper; for players sensitive to patterns |
| Pixel grid | 360 lines (default), Off |

## Animation

- Authored at 30 fps.
- NPC locomotion: walk, jog, run, crouch, stairs, with simple root motion.
- Short, generic interaction animations reused widely (reach high, reach low, open, sit, lie, phone call, smoke, argue).
- First-person hands carry the minigames and must feel weighty.

## Pipeline

1. **Model in Blender** within budgets, at a fixed texel density (128 px per meter for props, 64 px per meter for buildings).
2. **Lighting** is real-time (sun and streetlights). Bake lightmaps for interiors later only if profiling asks for it.
3. **Export glTF 2.0** into `assets/models/<category>/`.
4. **Textures:** paint or photograph at 128 to 256 px, then run `tools/texture_bake/print_bake.py` (ink edges, grime, grain) before import.
5. **Naming:** `category_name_variant` in snake case: `prop_tv_crt_27`, `veh_bulldozr_h2`, `bld_mercer_rowhouse_a`.

## Modeling workflow with Claude (decided)

Claude builds most 3D assets directly in Blender on the developer's PC, through the open-source Blender MCP add-on (`blender-mcp`) connected to Claude Code. The developer art-directs and makes the final call.

**Who does what**

| Asset type | Built by | How |
| --- | --- | --- |
| Modular architecture: rowhouse facades, storefronts, stoops, fire escapes, windows, doors, roof pieces, interior wall kits | Claude | Modeled from measurements on a 0.5 m grid so pieces snap; the world builder assembles blocks from `design/map/` |
| Props: street furniture, dumpsters, payphones, grow and cook gear, furniture for the four homes | Claude | Built to the budgets below, one prop per file |
| Vehicles | Claude, with extra review rounds | Blocked from reference photos of the real car each parody is based on, at PS2 triangle counts |
| Citizens, clothing, body levels | Claude, through MPFB2 | The MakeHuman pipeline (`tools/npc_pipeline/`) rebuilt in Blender with MPFB2's game rig |
| Hero pieces with a lot of personality (signature NPC faces, the Bulldozr, key interiors) | Claude drafts, developer decides | Extra review rounds; commission an artist if a piece still isn't working after three |
| Textures | Claude | CC0 photo textures (Poly Haven, ambientCG) or MakeHuman skins, downsized and run through `tools/texture_bake/print_bake.py` |

**Steps for every asset**
1. The developer names the asset and points at a reference (a photo, a sketch, a frame from a game).
2. Claude checks the budget and texel density for its class (tables above) and names the file `category_name_variant`.
3. Claude models it in Blender through the MCP, takes screenshots from the front, three-quarter and player-eye height, and shows them.
4. The developer gives notes. Claude revises until approved, three rounds at most before the piece is flagged as a hero piece.
5. Claude unwraps the UVs, bakes the texture, makes the LODs, and exports glTF 2.0 to `assets/models/<category>/`.
   Before export the mesh goes through `assets/blender/topology.py` (`clean`: weld, drop hidden duplicate faces, split T-junctions, triangulate), and after it `tools/modelling/mesh_audit.py` must report no slivers, cracks (`tjunc`), slits (`gap`) or flickering faces (`zfight`) a player could see (developer, 2026-12-11: no strange gaps or topology). Procedural meshes are checked the same way through `game/tools/mesh_dump.gd`.
6. Claude places it in the Godot test scene under day and night presets and screenshots it in the final look before calling it done.

**Setup (once, on the desktop):** install Blender 4.x, install the `blender-mcp` add-on and its MCP server, add the server to Claude Code, open Blender and start the add-on's connection, then check that Claude Code can list the scene. MPFB2 goes into the same Blender install.

## Building the city (decided)

Port Carver is built the way open-world studios build cities: blockout for scale first, then passes that each add one layer. No street gets detail until the whole city stands in white boxes and feels right to move through. Each pass has an owner (a Claude agent with one goal), a brief, and a review before the next pass starts.

**Shared placement registry (decided, 2026-12-09):** pass 2's route kit (`tools/route_placer.gd`) and pass 4's street kit (`scripts/util/street_kit.gd`), lamp posts (`scripts/util/lamp_posts.gd`), graffiti and wall paper (`scripts/util/graffiti.gd`, `wall_paper.gd`) all place through one `Occupancy` registry (`scripts/util/occupancy.gd`), built once per world build and threaded through every placer, instead of each guessing independently. Rules and the priority order (infrastructure, then civic furniture, then service clutter, then window AC units, then wall decoration) are `docs/research/prop_placement_rules.md`. AC units mount in upper-floor window sills on rowhouse/residential walls (front- and alley-facing), never as free-standing ground clutter; a ground condenser is noted in `docs/IDEAS.md` if a later pass wants one. `tools/placement_check.gd` proves no two prop colliders overlap, no prop lands inside a building, and no collider is missing its visible mesh (the "invisible prop" bug).

### The passes

| # | Pass | What it adds | Proven when |
| --- | --- | --- | --- |
| 1 | **Whitebox** | Every building on the launch map as a plain mass at real size from `design/map/lots_v2.json`: footprints, floor counts, street and sidewalk widths, alleys, the rail cut, the waterfront. No textures | Walking the city at jog speed feels like the right size: a block takes about as long as the map says, landmarks are visible from where they should be |
| 2 | **Layout and flow** | Routes and reasons to move: shortcuts, back alleys that connect, fences to climb, rooftops reachable from fire escapes, dead ends that pay off, police sightlines, chase loops, hiding spots. Vertical routes built from props that belong there (trash cans, dumpsters, AC units, vents, pallets, fire escapes), each step sized to the Phase 2 movement metrics (mantle 0.5 to 1.6 m, door 0.9 m), in the district's own vertical language (`01_world.md`, Every district is a small world) | A chase can be broken in every block; no alley is empty for no reason; every core place of the district is at most about two minutes at a jog from every other by the best route, timed in game |
| 3 | **Architecture** | The modular kit and hero buildings replace the masses: facades, storefronts, stoops, fire escapes, roofs | The skyline and each street read as Port Carver without signs |
| 4 | **Set dressing** | Street furniture, clutter, decals, cracks, stains, trash, parked cars, fences | No 10 m stretch of street is bare |
| 5 | **Lived in** | What residents leave behind, by who lives there in the sim: laundry lines, window AC units, varied curtains, kids' bikes, satellite dishes, notes on doors, a chair on the stoop | Two buildings of the same model never look alike |
| 6 | **Stories** | Small scenes that tell what happened without words: an eviction pile, a burned-out store boarded up, a memorial on a pole, a car on blocks, a rival crew's tags crossed out. Sim history drives the ones that change (closures, arrests, turf) | Every block has at least three scenes a player would stop to look at |
| 7 | **Signs and brands** | Store signs, parody brands, posters for in-world events, graffiti by faction turf, street names, house numbers (chapter 01) | Every storefront has a name and every block has a tag |
| 8 | **Light and mood** | Per-place light: lit windows that follow who is home, shop hours, neon, flicker, dark spots that are safe to hide in | Day and night both pass the style test; a tester can find the darkest spot on the block |
| 9 | **Exploration** | Rewards for poking around: rooftop stashes, a loose fence plank, a hidden way into a yard, overheard spots, views worth the climb. Ties into systems (stash spots, fence contacts, burglary targets) rather than collectibles for their own sake | A playtester who leaves the main street finds something worth it within two minutes in every block |

### The three things rule (decided)

**The developer can point at any single place in the city and ask for three things unique to it, and there must be three good answers.** A place is any building, shop, home, alley, yard, corner or lot. "Unique" means it belongs to that place and no other: a handwritten sign in Lucky's Mart's window about the broken freezer, a stack of free weeklies by the laundromat door with one week missing, a lost-cat flyer on the motel's ice machine. Loose papers, adverts, notices, flyers, menus, receipts and other paper are the cheapest way there and should be everywhere, written in chapter 01's voice.

- The whitebox (pass 1) is exempt: it is about scale, and the masses are allowed to be blank.
- From pass 4 on, every block brief in `design/blocks/` lists each place's three things before anything is built, and the critic checks for them by asking the question at random places.
- Repetition across places is fine for clutter (trash, cans, pallets); it never counts toward the three.

### The streets (decided)

Streets come from the drawn street lines of the map, not from its pixels: `design/map/street_lines.py` traces each street's centre line between junctions, straightens it, and gives the whole street one width (the median of what was drawn); `design/map/streets_v2.py` then measures how far every point is from those lines and puts the curb a fixed distance out, so curbs run straight and blocks have square corners. The curb is traced from its own, smoother copy of the lines (3 px tolerance, one width for every chain of segments that carries straight on through a bend), and every corner gets a 2 m curb return (a morphological opening of the sidewalk, `round_corners()`), the low end of real 3 to 4.5 m returns because bigger ones ate the thin sidewalk slivers; the lot fit keeps the raw lines, so no building moved (corner audit, 2026-12-09) (plazas and aprons keep their drawn shape), so every street is a real two-lane road (side streets about 6 m curb to curb, main streets wider because they are drawn wider, but no road wider than 10 m: two lanes and parking, the rest of a wide drawn street becomes sidewalk, so the building line never moves) with smooth curbs at any angle and rounded corners. Roads are painted from the same centre lines (`game/scripts/util/road_marks.gd`, sizes and colours in the build tuning): a double yellow centre line on every two-way street, white 3 m dashes with 9 m gaps on roads over 11 m wide (none, since roads were capped at 10 m), and a stop bar and a ladder crosswalk where a street meets a junction. A crosswalk is painted only where both its ends land on a sidewalk and it crosses no other leg's crosswalk, so wide merges and Y junctions keep just their stop bars, as real ones often do (2026-12-09). Streets under 5 m are one lane and get no centre line. Buildings are pulled back behind a sidewalk of 3.5 m or more (thinned roads, 2026-12-08). The world builder raises the sidewalks 0.15 m with marching squares on that field (`game/tools/curb_mesher.gd`). Lots are squared to their block (or to the nearest streets when the block is oddly shaped). In Mercer Flats and the Old Harbor they are pushed up to the building line, 4.75 m from the street line, so rows front the sidewalk; anything left between the building line and the lot is a raised yard in a duller tone. Drawn buildings in those two districts are rows of houses, split into fronts about 7 m wide, each one floor up or down from its neighbour with its own parapet height and shade. A placeless building that can only fit as a stub, under 30% of its drawn area, is a map slip and is left out. The Rail Cut is a 14 m trench, 6 m deep, along the line drawn in `design/map/annotate_v2.py`, with a concrete coping band and a railing along both edges, streets crossing on decks, and 10% ramps up to street level at both ends (`game/tools/rail_cut.gd`). Service alleys are 4 m, paved, at road level with no sidewalks; they are hand drawn in the same file (`ALLEYS`), and hero places can ask for a driveway. Both are curb cuts where they meet a street. More alleys, driveways and crossings are pass 2 work. A real dead-end street can be shorter than the noise `street_lines.trace()` prunes off a thinned edge, so `street_lines.dead_end_caps()` walks each true tip back to the point the pruning cut it and, past `SPUR_PX` (about 9 m), adds a short cap reaching the drawn end: curb only, never the lot-placement field, so no building moves (2026-12-08, phase 3B pass 2 fix).

### The agents

Each pass after the whitebox is run by an agent with one goal, working street by street and alley by alley. An agent writes a brief per block in `design/blocks/<block_id>.md` (what it will add and why, with references), then builds it, then hands screenshots to the critic.

| Agent | Goal | Owns passes |
| --- | --- | --- |
| Surveyor | Scale and accuracy: real measurements, map fidelity, traversal metrics, budgets | 1, and checks every later pass for scale and budget |
| Runner | Flow and fun of movement: routes, shortcuts, chases, rooftops, hiding | 2, 9 |
| Architect | The kit and hero buildings, each district's palette | 3 |
| Dresser | Props, clutter and decals in the district's grime level | 4 |
| Resident | The people who live here: what their homes and stoops say about them, from sim data | 5 |
| Storyteller | Scenes, history, and the ones that change with the sim | 6 |
| Sign painter | Signs, brands, posters, graffiti, all in chapter 01's voice (no em dashes, sincere not winking) | 7 |
| Gaffer | Lighting and mood | 8 |
| Critic | Plays the block at player height, day and night, against `final_look.jpg` and the "proven when" column; sends work back with notes | Reviews every pass |

Agents run in parallel on different blocks, never two on the same block in the same pass. The developer reviews each block after pass 9 and can send any pass back. Placements live as data (scenes per block under `scenes/world/blocks/`, props and scenes listed per lot) so the sim can swap a story scene when the world changes.

## Reference board

Collect references from printed matter, not games: 1990s and 2000s photocopied punk and hip-hop show flyers, Risograph zines, newspaper halftone photos, two-color screenprinted gig posters, police composite sketches, pizza menus, pharmacy receipts, 2003 transit maps. For the 3D underneath: the geometry density and lighting of GTA San Andreas, The Getaway, Manhunt and Silent Hill 2.

## Implementing the special-screen print in Godot

1. **Extra buffers.** Use Godot's normal-roughness buffer (available to `CompositorEffect` in Forward+) for normals and the depth buffer for depth. Render fluoro objects on a dedicated visual layer to a half-resolution `SubViewport` mask with a second camera that copies the main camera's transform each frame.
2. **Pass 1 and pass 2 as compute shaders** inside one `CompositorEffect` (`scripts/world/print_compositor.gd`), writing the plates to an intermediate image. A full-screen `CanvasLayer` quad with two `ShaderMaterial` passes is the fallback.
3. **LUT bake.** `PrintInkSet.bake_lut()` runs the fitting search once per ink set into a 32 x 32 x 32 `Texture3D`. Blend between two LUTs when crossing districts or as the time of day changes.
4. **Camera uniforms.** Pass the camera's yaw, pitch and pixels-per-radian each frame for stabilization.
5. **Budget.** 2.5 ms at 4K on the 4K target GPU for both passes. The 3 x 3 neighbor loop is the main cost; if it runs over, compute the dot field at half resolution and upsample the coverage, keeping the anti-aliased edge at full resolution.

The working WebGL version of both passes is `docs/bible/reference/print_run_v5.glsl`.

## Prototype frames

From the v4 WebGL prototype: a detailed graybox street (framed windows, fire escapes, storefronts, street furniture), procedural textures and PS2-style face-scan NPCs. They show the direction, not final art.

![Contact sheet](img/print_run_contact_sheet.jpg)

| Frame | Shows |
| --- | --- |
| ![](img/06_raw.jpg) | The raw low-poly 3D before printing |
| ![](img/01_day.jpg) | Overcast day: flat tints, dots only in transitions, readable signage |
| ![](img/03_night.jpg) | Night on black stock with street and window light |
| ![](img/04_turn_back.jpg) | The same street, looking the other way |
| ![](img/05_closet.jpg) | An interior print: violet room, fluoro plants under the grow lamp |
| ![](img/07_portrait.jpg) | PS2-style projected faces on low-poly heads |
| ![](img/08_portrait_night.jpg) | The same faces at night |

A 360-degree turn video of the earlier two-ink version was delivered in the planning chat; re-render one for v5 with `npm run render` in `prototype/` after adding a turn preset.

## Sources consulted

- [Stefan Gustavson, WebGL shader tutorial](https://itn-web.it.liu.se/~stegu76/webglshadertutorial/shadertutorial.html): anti-aliased halftone dots with derivatives, noise for irregular edges, fading to flat tone when dots get too small.
- [Maxime Heckel, Shades of Halftone](https://blog.maximeheckel.com/posts/shades-of-halftone/): rotated screens per ink, radius from the square root of coverage, sampling at cell centers, 3 x 3 neighbor lookups and smooth-min merging.
- [Paper Design, retro print CMYK halftone shader](https://paper.design/blog/retro-print-cmyk-halftone-shader): grid jitter, ink bleed, gain and flood controls, warm custom inks instead of pure primaries.
- [Codrops, risograph grain light effect](https://tympanus.net/codrops/2022/03/07/creating-a-risograph-grain-light-effect-in-three-js/): grain driven by lighting.
- [Rune Skovbo Johansen, Surface-Stable Fractal Dithering](https://runevision.com/tech/dither3d): why screen-space patterns swim, and how Obra Dinn pins dither to camera rotation but not translation. A candidate upgrade path if translation swimming ever bothers testers.

## Style test (Phase 2)

Before any final art, rebuild the Godot look test (`reference/godot_look_test/`) inside the game project on a graybox street corner of Mercer Flats. The style passes when:

- It matches `docs/bible/img/godot_look_test.jpg` by eye: warm low sun with long shadows by day, hard sodium pools by night, thin ink silhouettes, no ink inside faces.
- A screenshot is recognizable as this game with the HUD removed and no context.
- Day and night both read clearly, and a tester can point to where it is darkest and safest.
- 1080p and 4K screenshots look the same apart from sharpness.
- It runs at 60 fps at 4K on the target GPU.
