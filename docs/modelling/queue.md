# Modelling queue

The single modelling queue (developer, 2026-12-12). One piece in progress at a time. From
2026-12-13 each piece runs in its own fresh thread, to keep token use down.

## Rules for every piece

- The Modeller (`.claude/agents/modeller.md`) reads `docs/modelling/first_pass.md` and
  `docs/modelling/lessons.md` before round 1, and logs every round with `tools/modelling/scorecard.py add`.
- **Contact-sheet rule (developer, 2026-12-13):** each review round sends ONE compact contact sheet
  (a single image, about 1600 px wide, tiles labelled), not many full-size shots. The same sheet goes
  to the crew desk photo desk as `docs/team/models/<asset>/<round>.jpg`.
- Detail marks importance (bible 11): NPC places and player homes get top-of-budget detail; pieces
  for ordinary units stay lean.
- Hero landmark budget (bible 10 "Asset budgets", developer 2026-12-13): 6,000 to 12,000 tris near,
  about 3,000 mid LOD, about 600 silhouette past 300 m.

## Order

1. ~~St. Brendan's steeple~~: done. Church, age pass and churchyard approved 2026-12-13 ("church and
   yard look good, I approve"), with the eight Rail Cut bridges (study bridge approved, the other seven
   varied from it so players learn which bridge is which). Branch `claude/project-thread-nssntm`.
2. ~~Bathroom: toilet, clawfoot tub, pedestal sink~~: done. Approved in round 2, 2026-12-19 ("Looking
   good, let's move on"): enamel tinted per flat, toilet and basin in 62 of 63 test bathrooms. PR 7,
   branch `claude/project-thread-jdwipp`, build script `assets/blender/furniture/furn_bath_a.py`.
3. ~~Armchair, kitchen table and chairs~~: done. Approved in round 1, 2026-12-19 ("good job it's done for
   round 1"): `furn_armchair_a` (Lawson, from the sofa's code), `furn_table_a` and `furn_chair_a` (1950s
   chrome dinette), placed by `DiningSet`; tables in 36 of 63 test kitchens, armchairs in 51 of 54 living
   rooms. PR 8, branch `claude/project-thread-0u8mf7`, build scripts `assets/blender/furniture/
   furn_armchair_a.py` and `furn_dinette_a.py`. Proposed follow-up (not queued): a smaller table,
   `furn_table_b`, for the 2.46 m railroad kitchens (docs/IDEAS.md).
4. ~~Radiator~~: done. Approved in round 3, 2026-12-19 ("approved"); the model was liked in round 1, rounds
   2 and 3 fixed placement. `furn_radiator_a_s05/_s08/_s11/_s14`, build script
   `assets/blender/furniture/furn_radiator_a.py`, placed by `RadiatorFit` through `FlatRadiators` (every
   flat heated; tight kitchens go without; second radiators in big parlors). PR 9, branch
   `claude/project-thread-hu0jmx`; sheets `docs/team/models/furn_radiator_a/1-3.jpg`.
5. ~~Nightstand~~: done. Approved in round 1, 2026-12-20 ("I like it and approve"): `furn_nightstand_a` (1950s
   maple) and `furn_nightstand_b` (1970s colonial pine), placed by `BedsideFit` (50 of 50 test beds, 16 pairs);
   build script `assets/blender/furniture/furn_nightstand_a.py`, sheet `docs/team/models/furn_nightstand_a/1.jpg`.
   PR 10, branch `claude/project-thread-c95y1v`.
6. **Style lineup audit** (developer, 2026-12-20): every current model in one big lineup, find any that don't
   match the Clean PS2 style and correct them; plan first and wait for the go. Lineup and plan done 2026-12-20
   (`docs/modelling/style_audit.md`, `game/tools/style_lineup.gd`); approved 2026-12-20 ("Approve all five steps"). Fixes run one per
   thread in the plan's order: 6a material fixes (pistol, baggie, church plaques, fence), 6b street props repaint
   (+ dumpster and bench geometry, flat-paint gate in style_check.py), 6c pistol repaint, 6d wall textures,
   6e Mill and Trust cut to about 12k near. Base branch `claude/project-thread-u9fk1d`.
   6a APPROVED in round 1 on 2026-12-20 (branch `claude/project-thread-7gna3s`, which later steps should build on).
   6b APPROVED in round 1 on 2026-12-20 (branch `claude/project-thread-pmpaly`, PR 11, stacked on 7gna3s). Next: 6c pistol repaint, off pmpaly.
   6c APPROVED in round 1 on 2026-12-20 (branch `claude/project-thread-9ewe5e`, PR 12, stacked on pmpaly). Next: 6d wall textures, off 9ewe5e.
   6d round 1 pushed 2026-12-20 (branch `claude/project-thread-j4zis9`, stacked on 9ewe5e), waiting on the developer.
7. Then the kit list: storefront, roof caps, hero exteriors, parked car shells

Open QA find (older code, not in the queue): the open front door's hinge edge sinks about 45 mm into
the jamb (`house_door.gd` pivots on the street face; pivot on the room face instead).

## St. Brendan's steeple: plan and state (done, kept for the record)

Bible: a closed church with a usable basement (01_world), funerals held there (04_alife). Lot
Mercer Flats, 21.8 x 20.3 m (`design/map/places_v2.csv` row 11). New landmark kind for
`CityLandmarks` / `world_build_tuning.landmarks` (`{"kind": "st_brendans", "place": "St. Brendan's",
"face_px": <its street>}`), then rebuild the world.

References (developer, 2026-12-13), in the project files at `landmarks/st_brendans_refs/`:
`ref1_rubble_tower.png` (small rubble-stone Gothic Revival church, square tower, crenellated top with
corner pinnacles, louvred belfry, blue clock, dressed quoins, leaded diamond-pane windows) and
`ref2_granite_front.png` (granite front: pointed portal with statue, big tracery window, rose window,
paired belfry lancets, stepped buttresses rising into spirelet pinnacles, steps with iron rails,
lantern posts).

Plan sent to the developer (no objection yet): pinnacled tower as in the photos (no spire unless
asked); closed for mass but kept for funerals (stopped clock, a few boarded lower windows, basement
door at grade on the side, main doors usable). Local space: front +z, origin lot centre, y up.

- Tower 6 m square, front face z 8.5, back z 2.5. Stages: portal 0 to 8.2 (pointed portal, two
  receding orders, oak doors, statue niche in the tympanum, threshold 0.85 m), big two-light stained
  tracery window 8.2 to 15, clock on all four faces 15 to 20.2 (blue enamel, gilt hands, stopped),
  belfry 20.2 to 27.4 (paired louvred lancets per face, hood mould), crenellated parapet to 29.0,
  corner pinnacles to 35. String courses at each stage. Front corners: stepped buttresses (depth 1.0,
  0.7, 0.45) continuing as corner pilasters to the pinnacles.
- Nave x +-5, z -6.9 to 2.5, eaves 8 m, slate roof at 55 degrees (ridge 15.1), three bays a side with
  two-light quarry-glass lancets (1 or 2 boarded), stepped buttresses between bays, barred basement
  windows at grade, basement door on the +x side near the back. Rose window high in the east gable
  (centre 11.2, r 1.0), stone cross on its apex.
- Chancel x +-3.4, z -10 to -6.9, eaves 5 m, east lancet in stained glass.
- Front: five 0.17 m steps (z 8.5 to 10.0) between the buttresses, iron handrails, two lantern posts
  (lit at night), parish board (`church_sign.png`: ST. BRENDAN'S / PARISH CHURCH / FUNERALS BY
  ARRANGEMENT, 14 px letters), two ground floods on the tower.
- LODs: near mesh (full), mid (no tracery, louvres, statue, rails), far silhouette boxes and roof
  prisms with pinnacle cones; visibility ranges about 120 m and 300 m.

Done so far (round 1 not yet built or shot):

- `tools/texture_bake/author_church.py` -> `game/assets/textures/{src/,}church_atlas.png` (16 cells:
  plywood, statue stone, rubble, sooty rubble, ashlar, slate, glass, quarry glass, oak, lead, step
  granite, stained glass, iron, louvre, clock blue, gilt) and `church_sign.png`; baked.json entries
  merged. `pixel_font.py` gained an apostrophe.
- `game/shaders/house_mass.gdshaderinc`: `uniform bool brick_cells` (set false on the church's
  material so cells 0, 1, 10, 11 are not cut as brick).
- `game/scripts/util/church_kit.gd` (ChurchKit): face frames, pointed arcs, spandrel fill, reveals,
  opening fill, voussoir bands, surrounds, tracery strips, circles, stepped buttresses, pinnacles.
  Parses; not yet exercised.

Next: `game/scripts/util/st_brendans.gd` (StBrendans.build(spec) -> Node3D, material =
`LandmarkKit.material()` duplicated with `atlas` = church_atlas.png and `brick_cells` = false),
a `--what=church` mode in `tools/landmark_study.gd`, tests in `test_landmarks`, placement, one
contact sheet for round 1.

Branch: `claude/project-thread-1omjss`, PR pawhns/Slumscape#6 (base `claude/project-thread-1x9224`).
