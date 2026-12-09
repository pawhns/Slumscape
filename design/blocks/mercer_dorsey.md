# Dorsey Street strip: the Carver Arms to Dorsey Street Garage

Mercer Flats, map blocks **3312** (The Carver Arms, lot L12395) and **3807** (Dorsey Street Garage,
lot L14200), plus the block-0 rowhouse row of Dorsey Street between them. Dorsey runs
roughly northwest to southeast; the Carver Arms sits at its northwest end, the Dorsey Street
Garage at its southeast end, about 216 m apart by the map. The garage apartment at 1418
Dorsey (lot L12672) sits mid-block on the inland side, set back behind its own rowhouse,
reached off a service alley. A player arrives from Mercer Park at the Carver
Arms end, or from the bus depot / vacant lots at the garage end; the strip is a through
route, not a cul-de-sac.

**Lots included** (from `design/map/lots_v2.json`, 1.5 m/px, joined to `places_v2.csv` by `lot`):

- `L12395`, block 3312, building, 384 m², 4 floors. The Carver Arms.
- `L14200`, block 3807, building, 285 m², 1 floor. Dorsey Street Garage.
- `L12672`, block 0, building, 180 m², 3 floors (rowhouse size class). Garage apartment, 1418 Dorsey.
- 23 further block-0 **building** lots whose centers fall within ~60 map px (90 m) of the
  straight line between L12395 and L14200, and between the two along it: `L13149`, `L12625`,
  `L14443`, `L13175`, `L11967`, `L12425`, `L12966`, `L13298`, `L12542`, `L12124`, `L12426`,
  `L13208`, `L13299`, `L14899`, `L12522`, `L13518`, `L13810`, `L12872`, `L13179`, `L12641`,
  `L12944`, `L14061`. None of these 23 carry a `place` row in `places_v2.csv`; they are the
  anonymous rowhouses the bible calls for.
- Each anonymous building's nearest same-side **yard** lot (paired by position along the
  street), used as its raised back yard: `L13010`, `L12469`, `L14148`, `L13573`, `L12098`,
  `L12759`, `L12900`, `L13682`, `L11812`, `L12848`, `L12967`, `L14598`, `L13013`, `L13365`,
  `L14175`, `L12343`, `L13488`, `L13703`, `L14351`. (`L13208`, `L13299`, `L13179` back onto
  the alley with no yard lot of their own; `L12672`'s yard is `L12314`.)
- Everything else within that 60 px band (about 50 more small yard lots, mostly under 100 m²)
  is left as unitemized set dressing: narrow gaps, side-street spillover and a few oversized
  lots (`L11436` 964 m², `L12874` 536 m²) that read as vacant ground, not rowhouse yards. Pass
  4's Dresser can promote any of these if a story needs one; see Open questions.

## Places

| Place | Lot | Kind, floors | Who is there (sim) | Three things unique to it | Pass |
| --- | --- | --- | --- | --- | --- |
| The Carver Arms | L12395 | Apartment, 4 fl / 8 units | Mrs. Okafor (2A, retired, home most days); landlord in the ground-floor office; 4B empty, held for the player | A buzzer panel by the street door with eight handwritten name strips, one blank (4B); a landlord's reference ledger open on the office desk with a column for "months behind"; a brass mail slot bank in the lobby, one slot taped over with a forwarding note | 3, 5, 6 |
| Dorsey Street Garage | L14200 | Garage, 1 fl | Two mechanics on day shift; the Mercer Boys use a back bay off the books | A chalk tally of car makes on the office wall, one column much taller than the rest; a hand-lettered "NO CREDIT, NOT EVEN YOU, TOMMY" sign over the register; a cracked skylight propped with a paint-stirrer | 3, 6, 9 |
| Garage apartment, 1418 Dorsey | L12672 | Rowhouse garage apt, 3 fl (apt over a 1-car bay) | Old Mr. Dombrowski, the landlord, lives in the house, naps 13:00 to 15:00 | A rent receipt book on a nail by the apartment's own alley door; a chalk outline on the garage floor where a car used to sit, now empty; a closet with a bare bulb and a hook, waiting for the grow tent | 3, 5, 6 |
| 1418 Dorsey's service alley | drawn in `annotate_v2.py` `ALLEYS`, (1573,551)-(1559,555) | Alley, 4 m paved, 22 m long | Nobody lives here; it is the garage apartment's own entrance | A single working streetlamp halfway down, the only light on the alley; a stack of bald tires against Dombrowski's fence; a drain grate loose enough to pull by hand | 2, 4 |
| L13149 rowhouse | L13149 / yard L13010 | Rowhouse, 2 fl | A retired longshoreman, home days, out at the VFW evenings | A faded union local sticker in the front window; a porch step repainted a slightly wrong shade of gray; a coffee can of cigarette butts by the door | 5, 6 |
| L12625 rowhouse (double lot) | L12625 / yard L12469 | Rowhouse, 3 fl, wide | A landlady who rents out three rooms, strict about the stairs after 10 PM | A "QUIET AFTER 10" sign taped inside the front glass; three different curtain styles in three windows, one floor each; a shared bike rack chained to the railing | 5, 6 |
| L14443 rowhouse | L14443 / yard L14148 | Rowhouse, 2 fl, narrow | A young couple, both work the day shift at the fish market | A diaper service sticker in the window, a year out of date; a stroller folded on the stoop; a hand-drawn "BABY SLEEPING" sign on the door | 5, 6 |
| L13175 rowhouse | L13175 / yard L13573 | Rowhouse, 3 fl | A widow who takes in piecework sewing | A tailor's dummy visible through the front curtain; a hand-lettered "ALTERATIONS" card taped to the glass; a row of thread spools on the sill | 5, 6 |
| L11967 rowhouse | L11967 / yard L12098 | Rowhouse, 2 fl | A Mercer Boys runner, out most nights | A dirt bike chained in the yard with no plate; a boarded side window with fresh plywood; a single bare bulb left on all night over the door | 5, 6, 9 |
| L12425 rowhouse | L12425 / yard L12759 | Rowhouse, 3 fl | A city bus driver, odd shift hours | A transit union calendar in the window; a parking spot out front always empty by 6 AM; a thermos left on the sill to cool | 5 |
| L12966 rowhouse | L12966 / yard L12900 | Rowhouse, 2 fl | A barber who cuts hair out of his kitchen, cash only | A barber pole decal peeling off the front door; a hand-written appointment list taped inside the window; a folding chair always left on the stoop | 5, 6 |
| L13298 rowhouse | L13298 / yard L13682 | Rowhouse, 2 fl | Empty since a fire two years back, never rebuilt | Soot staining above the second-floor windows; a condemned notice bleached nearly unreadable; plywood over the door with a padlock, the padlock newer than the plywood | 6, 9 |
| L12542 rowhouse (double lot) | L12542 / yard L11812 | Rowhouse, 3 fl, wide | A Teamster family, three generations under one roof | A string of Christmas lights left up year round; a basketball hoop bolted over the garage door, net long gone; three mailboxes on one porch rail | 5 |
| L12124 rowhouse | L12124 / yard L12848 | Rowhouse, 3 fl | A dog walker who keeps four dogs for the block | A row of leashes hung by the door; a chalk "BEWARE OF DOGS (NICE ONES)" on the step; a water bowl out front, always full | 5, 6 |
| L12426 rowhouse | L12426 / yard L12967 | Rowhouse, 2 fl | A numbers runner for the Ferrantes, keeps odd hours | Curtains drawn at all hours; a car that changes every few weeks, never the same plate twice; a chalk mark on the mailbox the mailman never questions | 5, 9 |
| L13208 rowhouse | L13208 | Rowhouse, 2 fl, backs the alley | A fence for small stolen goods, works out of the back room | A hand-lettered "WE BUY GOLD" note taped inside, no shop license visible; a back door onto the alley with three locks; a dusty bell over the front door that still works | 6, 9 |
| L13299 rowhouse | L13299 | Rowhouse, 2 fl, backs the alley | Vacant, for rent since spring | A faded "FOR RENT" sign with a disconnected phone number; a yellowed newspaper still on the stoop, months old; a single pane replaced with cardboard | 6, 9 |
| L14899 rowhouse | L14899 / yard L14598 | Rowhouse, 2 fl | A churchgoing grandmother, St. Brendan's regular even since it closed | A St. Brendan's bulletin from before the closing, taped in the window; a statue of a saint on the sill facing out; a porch swing that still works | 5 |
| L12522 rowhouse | L12522 / yard L13013 | Rowhouse, 3 fl | A super for three buildings on the block, keeps all the spare keys | A ring of labeled keys visible through the window on a hook; a toolbox left on the stoop overnight; a hand-painted house number, re-done crooked | 5, 6 |
| L13518 rowhouse (double lot) | L13518 / yard L13365 | Rowhouse, 3 fl, wide | A family running a small daycare out of the ground floor | A laminated "TOTS AND TEENS DAY CARE, ASK INSIDE" sign; a chalk hopscotch grid on the sidewalk out front; a fence around the yard, kid-height, freshly painted | 5, 6 |
| L13810 rowhouse | L13810 / yard L14175 | Rowhouse, 2 fl | An off-duty cop, lives alone | A "PROTECTED BY NOBODY, TRY ME" bumper sticker in the window; a porch light on a timer, always on by dusk; a newspaper taken in promptly every morning | 5, 9 |
| L12872 rowhouse (double lot) | L12872 / yard L12343 | Rowhouse, 3 fl, wide | A landlord who owns three units on the block besides this one | A "RENT DUE THE 1ST, NO EXCEPTIONS" sign in the window; a ledger visible on a hall table through the glass; a spare set of house numbers leaning by the door, never hung | 5, 6 |
| L13179 rowhouse | L13179 | Rowhouse, 2 fl, backs the alley | A retired boxer who still spars in his yard | A heavy bag hanging from a yard beam; hand-wraps drying on the fence; a faded fight poster with his name third from the bottom | 5, 6 |
| L12641 rowhouse | L12641 / yard L13488 | Rowhouse, 2 fl | A seamstress and her teenage son, who is often out past curfew | A "SEWING AND HEMS" card in the window; a bike with a bent wheel left in the yard; a porch light that flickers, never fixed | 5, 6 |
| L12944 rowhouse (double lot) | L12944 / yard L13703 | Rowhouse, 3 fl, wide | A landlady renting rooms to dockworkers, strict curfew | A laundry line strung across the yard, always full; a chalkboard by the door for who's in and who's out; a padlocked shed in back, reason unknown | 5, 6, 9 |
| L14061 rowhouse | L14061 / yard L14351 | Rowhouse, 2 fl | A night-shift nurse, sleeps days | Blackout curtains visible from outside, all hours; a "NIGHT SHIFT, PLEASE KNOCK SOFT" note taped by the bell; a single potted plant on the sill, always watered | 5 |
| Mercer Boys loitering corner | near L13208/L13299 | Corner, street-level | 2 to 4 Mercer Boys runners, day and evening shifts | A milk crate seat worn shiny; a tagged mailbox, re-tagged weekly; a payphone with the handset cord cut short so it can't be carried off | 2, 6, 7 |

## Pass 2: layout and flow

Movement assumptions: jog ≈ 4.5 m/s; mantle steps 0.5 to 1.6 m; doors 0.9 m. Dorsey itself is a
side street (under 13 m wide, no centre line per `10_art_direction.md`'s street rules), with a
2.5 m sidewalk and buildings pulled up to the 4.75 m building line in Mercer Flats fashion.

**Routes.** The street itself is the fast route end to end: 216 m at a jog is about 48
seconds, Carver Arms to Dorsey Street Garage. The service alley is drawn in
`design/map/annotate_v2.py`'s `ALLEYS` as the line from (1573,551) to (1559,555), about 22 m
long and 4 m wide, paved, at road level; its near end sits about 15 m from the garage
apartment (L12672, cx 1558.6, cy 564.3), so the apartment's own alley door opens almost
straight onto it. It runs past the Mercer Boys' corner (L13208 / L13299) and is the quiet way
in: a 22 m detour off Dorsey, 5 to 8 seconds slower at a jog, for not being seen from the
street.

**Chase loop.** Start at the Mercer Boys corner: cop sees the player, player cuts through the
alley behind L13208, vaults the low yard fence between L13179 and L12522's yards (mantle
0.9 m, chain-link), crosses L12522's super's yard (toolbox and ladder on the stoop double as a
climb aid, 1.2 m up to the yard wall), drops back onto Dorsey mid-block near L13518's daycare
fence, and either loses the tail in the Carver Arms lobby (through the front door, out the
back past the landlord's office window, 0.9 m door both ends) or keeps running for the garage.
Total loop length about 140 m, two fence vaults, one building cut-through.

**Roof route.** The Carver Arms' fire escape (street side, per `18_building_entry_points.md`'s
fire escape entry: "iron stairs with a raised drop ladder") is the strip's one real climb:
dumpster lid behind the building (0.9 m) to the fire escape's first landing (0.5 m step), up
three flights to the tar roof. From the roof, the Carver Arms overlooks the whole strip; a
plank or a confident jump (about 2 m, per the Neighbor roof entry) crosses to the lower
rowhouse roofline next door (L12625, single-story relative height) and from there the rooftops
run, roof to roof at matching single-story heights, most of the way to the garage end before a
gap too wide to jump forces a drop back to a yard.

**Hiding spots.** (1) The vacant L13298, boarded but the padlock is newer than the plywood: a
board pries at one corner, enough to duck inside and watch the street through a gap. (2) The
Dorsey Street Garage's back bay, where the Mercer Boys stash off the books: dark, oil-smell,
one way in and out, so it is a last resort, not a loiter spot.

**Police sightlines.** Patrol cars run Dorsey straight through; the alley and the yards behind
L13208/L13299/L13179 are the dead ground a beat cop can't see from the street. The corner
loitering spot is chosen precisely because the alley mouth gives runners a bolt-hole the moment
a patrol turns onto Dorsey.

**Timed jogs to the district's core places**, from the Carver Arms' front door, at 4.5 m/s,
estimated from the map (`01_world.md` already times Suds 'n' Duds to the Carver Arms at 40
seconds; the rest extend that baseline along mapped distances):
- Suds 'n' Duds: about 40 seconds (per `01_world.md`).
- Mercer Park corner: about 35 seconds (per `01_world.md`).
- Lucky's Mart: about 75 seconds, estimated (further west along Mercer Flats' core cluster;
  no map distance confirmed, see Open questions).
- Harborview Motor Inn: just over a minute and a half from Mercer Park, per `01_world.md`;
  call it under two minutes from the Carver Arms end of Dorsey. All four are inside the
  district's two-minute rule.

## Pass 3: architecture

Kit pieces per frontage: standard Mercer Flats rowhouse kit (brick facade, 7 m module, 2 to 4
floors, individual parapet height and shade per `10_art_direction.md`'s street rules), stoop
piece, double-hung window piece, fire escape kit (street-facing units only), chain-link yard
fence kit, wood privacy fence kit for the few yards that want privacy (L12542's Teamster yard,
L12124's dog yard).

**Hero exteriors.**
- **The Carver Arms**: four floors, two 6 m units per floor plus a 2 m stair core (matches
  `game/scripts/world/carver_arms.gd`'s `FLOOR_H`/`UNIT_W`/`CORE_W` constants), street-facing
  fire escape, a street-level buzzer panel recess by the front door, ground-floor landlord
  office window. Brick a shade better kept than its rowhouse neighbors; it is "the best
  building in Mercer Flats" and should read that way at a glance.
- **The garage apartment, 1418 Dorsey**: a rowhouse with its ground floor replaced by a single
  garage bay door facing the alley, not the street; the apartment stacks above and behind it,
  reached by an exterior stair off the alley, not through Dombrowski's house. The service alley
  itself: 4 m paved, no sidewalk, road-level, a curb cut where it meets Dorsey, running the
  22 m drawn line from `annotate_v2.py`'s `ALLEYS` entry, its near end about 15 m from the
  apartment.

## Pass 4 to 9

**Set dressing (4).** Parked cars thin out toward the garage end (more street parking near the
Carver Arms, more driveway-less rowhouses near the garage); cracked sidewalk slabs cluster at
the alley mouth from delivery trucks cutting the corner; a cluster of yard fences show chalk
numbers from a long-ago census the city never repeated.

**Lived in (5).** See the Places table: every anonymous rowhouse gets one resident sketch and
one laundry-line, curtain, or doorstep tell that makes it unlike its twin next door, even
though they share a kit piece.

**Stories**, at least three:
1. **The fire at L13298.** Burned out, boarded, never rebuilt. Static unless the sim's fire or
   arson systems (not yet specified; see Open questions) rewrite it; otherwise a permanent
   scene the Storyteller can swap for a different cause of vacancy if the bible adds one.
2. **The numbers runner at L12426.** Tied to the Ferrante faction's bookmaking
   (`01_world.md` Factions). The sim swaps this scene if the runner gets arrested (the building
   goes quiet, curtains open) or if the Ferrantes lose the block to a rival (tags change, a new
   face appears).
3. **The super's spare keys at L12522.** A burglary and social-entry hook: if the player cases
   the super, the sim can swap this scene from "keys visible, nobody home" to "keys gone,
   player used them" to "new locks, super wised up," per `18_building_entry_points.md`'s world
   memory rule ("every entry used and noticed has a consequence that persists").
4. (Minor, tied to systems) **The Mercer Boys' corner.** Swaps with turf: who loiters there,
   what's tagged, whether the alley stash at the Dorsey Street Garage is active, all follow
   `04_alife.md`'s faction turf and business health simulation, not a fixed script.

**Signs and brands (7).** Dorsey Street Garage's chalk tally and "NO CREDIT" sign; the vacant
L13299's dead "FOR RENT" sign; the Carver Arms' buzzer name strips; graffiti on the alley
dumpster reads Mercer Boys turf, consistent with `01_world.md`'s faction list. No parody brand
owns this block specifically; a Krispy Kop or Lucky's Mart sign would be out of place here,
those belong to their own blocks.

**Light and mood (8).** The alley's one working streetlamp is the strip's one deliberate dark
stretch; everywhere else, lit windows follow who's home per the Places table (the night nurse
at L14061 dark by day, lit by night; Mrs. Okafor's window lit early evening, dark by 9). The
Carver Arms' buzzer recess gets its own small fixture, since it is the one thing on the strip
meant to be found at night.

**Exploration (9).** The Carver Arms roof, reached by its fire escape, is the strip's view and
a plausible stash spot once rooftop stashes are built out (`18_building_entry_points.md`, pass
9 in the main passes table). The vacant L13298 and L13299 are both loose-board entries worth a
look for a burglary target or a hideout, tying into the burglary target pool
(`04_alife.md`, "Burglars... pick targets from the same building pool").

**Pass 2 built (2026-12-08, regrounded after review):** `game/scenes/world/blocks/mercer_dorsey.tres`
(`BlockRoutes`), loaded by `game/tools/block_routes_loader.gd`. One chase loop
(`mercer_dorsey_chase_loop`, 10 waypoints, closes back at the Mercer Boys corner);
`docs/screens/flow/block_routes.md` has its measured length and jog time, and
`game/tools/block_routes_check.gd` verifies every waypoint against the built world with physics
(real ground under it, no waypoint inside a building, no overhead building mass at mantle height).

The first pass's roof route (the Carver Arms fire escape, a jump across to a second roof, a ladder
back down) is dropped: the first pass placed its fire escape at a hand-picked point that turned out
to be 1.8 m from the Carver Arms' own footprint centre (inside the building), and the second had no
real wall within 12 m at all. The real nearest rowhouse back to the Carver Arms (L12485) was
flagged as unusable at the time (every candidate near it, within a wide search, read as sitting under
a neighbouring building's overhang or mass) -- that turned out to be the clearance check's own bug
(it told a tightly-packed neighbour apart from "self" by whether its bounding box, not its real
rotated footprint, touched the wall; two rotated rowhouse fronts in a row commonly fail that test
either way). Fixed in `tools/build_world.gd`'s `_fire_escape_clear`/`_rect_contains` (2026-12-08,
clearance pass; see `docs/PROGRESS.md`), which also now rejects seeded fire escapes that really do
clip a neighbour (401 offered city-wide, 224 placed). L12485 and its neighbour L12149 both come out
clear with real seeded fire escapes, close together and a near-matching height (6.85 m and 7.07 m, 2
floors each). `mercer_dorsey_roof_route` (`mercer_dorsey.tres`) climbs L12149's escape (bin, drop
ladder, one landing, last ladder), runs `roof` across to L12485's roof (about 10 m, no mantle needed
at that height difference), and climbs down L12485's escape. 26 m total, 7 s at a jog
(`docs/screens/flow/block_routes.md`); a shot from the roof is
`docs/screens/look/mercer_dorsey_roof_route.png` (`tools/look_compare.gd`). The chase loop's
trash-can and dumpster vaults are kept, each snapped to the nearest
real clear yard ground near its authored spot (same per-front jitter issue as the fire escapes: a
map-sketch point rarely lands exactly on the built wall). Hiding spots at the vacant L13298 board and
the Dorsey Street Garage back bay stay data only (no hiding system yet).

Two simplifications, flagged rather than guessed around:
- The brief's two low yard-fence vaults (0.9 m chain-link, a 1.2 m toolbox-and-ladder climb) are
  built as a bare trash-can and dumpster step aid instead of fence-plus-aid: the kit's fence is a
  fixed 1.8 m (no per-piece height), so a true low chain-link fence isn't buildable yet; both aids
  land in the mantle band (0.9 m, 1.3 m) close to the brief's numbers.
- The roof route uses a uniform 2-floor fire-escape height (6.7 m), not the Carver Arms' real 4
  floors from the table, so the loop stays within the ladder/mantle metrics without the Architect's
  parapet work; Pass 3 trues up the real heights.

## Proven when

- Pass 1: the strip's whitebox mass matches `lots_v2.json` footprints and floor counts for all
  26 building lots listed above, and a jog from the Carver Arms to Dorsey Street Garage takes
  about as long as the map's 216 m says it should.
- Pass 2: a chase can be broken on this block by the alley-and-fence loop described above; the
  alley is never empty for no reason (it's the garage apartment's own front door and the Mercer
  Boys' bolt-hole); every core Mercer Flats place is within the two-minute jog rule from the
  Carver Arms, confirmed in game.
- Pass 3: the strip reads as Port Carver rowhouses without any sign up, and the Carver Arms and
  garage apartment read as hero buildings next to their anonymous neighbors.
- Pass 4: no 10 m stretch of Dorsey is bare.
- Pass 5: no two of the 23 anonymous rowhouses look alike up close.
- Pass 6: a playtester can find at least three scenes on this block worth stopping for, and the
  numbers-runner and super-keys scenes visibly change after the tied sim event fires.
- Pass 7: every named place has a sign, and the block carries at least one faction tag.
- Pass 8: the block passes the day/night style test and a tester can name the alley as the
  darkest, safest-to-hide spot on the strip.
- Pass 9: a playtester who leaves the main street finds the Carver Arms roof or one of the two
  boarded-up entries worth exploring within two minutes.

## Open questions

- **Carver Arms address (decided 2026-12-08).** The map wins: the Carver Arms is on Dorsey Street (lot L12395). `07_economy.md` now says Dorsey Street.
- **No `BuildingDef` resources found** under `game/data/buildings/` for any lot on this strip
  (searched by lot id and place name); only the Carver Arms has a graybox scene
  (`game/scenes/interiors/carver_arms.tscn` / `carver_arms.gd`). The garage apartment and the
  23 anonymous rowhouses have no data resource yet; Pass 3 (Architect) will need to create
  them per `12_data_specs.md`.
- **Fire/arson as a persistent sim cause** for L13298's burned-out story isn't specified in
  `04_alife.md` beyond "burned buildings stay burned until bought and rebuilt." I've treated
  the cause as a fixed backstory rather than an ongoing fire system; flag before building a
  swap condition for it.
- **Jog time to Lucky's Mart** from this strip isn't given anywhere in the bible; my 75-second
  estimate is a straight-line guess from the map, not a confirmed in-game measurement. Needs
  verifying once the whitebox is walkable.
- **53 further block-0 yard lots** inside the 60 px band weren't individually described (see
  the lot list above); if a later pass needs one of them for a story or a stash, pull its id
  from the same query against `lots_v2.json` rather than re-running the whole search.
