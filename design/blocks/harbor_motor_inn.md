# 2320: Harborview Motor Inn

Old Harbor, map block `2320` (lot `B02320`, the whole motel property: building plus parking lot, 83.8 by 59.0 m, 3,870 m2, `design/map/lots_v2.json`). The block is one L-shaped footprint: a two-story room block along its northwest edge, a parking apron in front of it (the street side), and a fenced yard behind it (the start of "the motel cut" to Mercer Park, `01_world.md`). No other named place sits on this block (`places_v2.csv` has only `B02320` itself here).

**Lots across the street taken for this brief** (within about 40 map px / 60 m of the block's edge, the ones a player standing in the lot would actually see; none are named places in `places_v2.csv`, so they are dressed as generic Old Harbor frontage, not invented businesses):

| Lot | Kind | Block | Size (m) | Area m2 | Bearing from the motel lot |
| --- | --- | --- | --- | --- | --- |
| `L07693` | building | 0 | 21.8 x 20.6 | 370 | ~N/NE, across the front street |
| `L07900` | building | 0 | 21.0 x 19.3 | 328 | ~NE, across the front street |
| `L08803` | building | 0 | 9.1 x 5.8 | 46 | ~E, the near street corner |
| `L08778` | building | 2509 | 29.3 x 15.4 | 381 | ~E/SE, across the side street |
| `L08625` | yard | 2509 | 59.8 x 53.9 | 1,131 | ~SE, the yard behind `L08778` |

The player arrives on foot or by bus along the front street and turns into the parking apron; the pole sign is visible from a block away.

**Street names:** the map's street-name pass (`design/map/annotate_v2.py` `STREETS`) doesn't label anything at this block, and chapter 01's street-naming work is Pass 7 (Sign painter), after this brief. Below, "the front street" is the one the parking apron and room doors face; "the side street" is the one past `L08778`/`L08625`. Real names get assigned at Pass 7; see Open questions.

## Places

| Place | Lot | Kind, floors | Who is there (sim) | Three things unique to it | Pass |
| --- | --- | --- | --- | --- | --- |
| Office | `B02320` | motel, ground floor, west end | The manager, on duty days, behind the counter; he also lives in the back room | A acrylic letter board of room keys on hooks behind the counter, one hook empty with a masking-tape "12" stuck over it; a laminated weekly-rate card taped to the glass: "Weekly: $95. Paid Sunday, 6 PM. No refunds, no exceptions."; a hand-lettered sign below the counter, "Ring bell. I am right here."; a cash box bolted to the shelf under the till | 3 (hero), 4, 5 |
| Room 2 (ground, middle, the player's) | `B02320` | motel room | The player, from the first night | A bolted-down TV on a chain with a hand-written channel list taped to it; a painting of a sailboat screwed to the wall, crooked, that won't come off; a Do Not Disturb sign on a string loop over the doorknob | 3, 4, 5, 6 |
| Room 1 (ground, west) | `B02320` | motel room | A long-stay weekly guest, an older man, home most days | A hot plate on the dresser he isn't supposed to have, unplugged when housekeeping knocks; a stack of racing forms on the nightstand, oldest on top; a chair outside angled to watch the lot instead of the view | 4, 5, 6 |
| Room 3 (ground, east) | `B02320` | motel room | Vacant most weeks; turns over | A faded strip of blue painter's tape on the carpet where a crib once stood; a torn Choke-a-Cola bottle label stuck to the nightstand glue-side up; curtains pinned shut with a single clothespin where the rod is broken | 4, 5, 6 |
| Room 7 (upper, west) | `B02320` | motel room | A night-shift dock worker, sleeps days | Blackout cardboard taped over the inside of the window; a dock ID badge hung on the bathroom doorknob; a box fan wedged in the half-open door for air | 4, 5, 6 |
| Room 6 (upper) | `B02320` | motel room | Vacant, between guests | A housekeeping cart parked outside most mornings; a missing lightbulb over the bed, the switch plate hanging by one screw; a folded luggage rack left behind by the last guest | 4, 5, 6 |
| Room 5 (upper) | `B02320` | motel room | A woman with a toddler, staying on the weekly rate | A row of small shoes drying on the walkway rail outside; a paper fan of hotel stationery taped over a cracked window pane; a nightlight glowing under the door after dark | 4, 5, 6 |
| Linen room (upper, over the breezeway) | `B02320` | utility | Housekeeping's base; unlocked only during her 11:00 round | Shelves of folded towels with a tally chart ("wash by Thurs") taped to the door; a lost-and-found box of single flip-flops and a kid's sock; a spray bottle rack, half of them unlabeled | 4, 5 |
| Room 4 (upper, over the office, stair lands here) | `B02320` | motel room | A long-haul trucker, in for two or three nights at a time | A CB radio on the nightstand, cord taped down; a state map folded to the Port Carver exit, coffee-ringed; boots set outside the door to air out | 4, 5, 6 |
| Storeroom (upper, east end) | `B02320` | utility | Locked; the manager's overflow | A dead window-unit AC stacked against the wall, "for parts" written on it in marker; a shelf of replacement acrylic sign letters, several missing (see the pole sign); a roll of chain-link, leftover from the back fence repair | 4, 9 |
| Open walkway and rail | `B02320` | upper breezeway | Guests passing to and from rooms | A kid's bike, upside down, leaning against the rail outside room 5; a cigarette-burn pattern on the rail paint by the stair landing; a dead moth collection under the one working fixture | 2, 4, 5 |
| Exterior stair | `B02320` | one diagonal run, breezeway to room 4's landing | none | A handprint smudge at shoulder height on the stone pier everyone grabs; a loose tread that clacks, the only one; a flattened cigarette butt on every third step | 2, 3 |
| Parking lot | `B02320` | apron, two rows + aisle | Guests' cars; the manager's sedan by the office | A shopping cart from a store two blocks over, wheel locked, dumped in a corner stall; a faded "Reserved, Office" stencil on the asphalt in front of the office door; a puddle that never fully dries by stall 4, an oil stain under it | 2, 4, 6 |
| Ice machine and vending nook (back fence, by the cut gap) | `B02320` | lot-side alcove | none | A lost-cat flyer stapled to the ice machine, one tab left, a phone number with a digit scratched out; a vending machine with a hand-written "EXACT CHANGE, NO IOUS, ask office" taped over the coin slot; a trail of bottle caps pressed into the asphalt by the drain | 2, 4, 6 |
| Pole sign ("No Tell Motel") | `B02320` | freestanding, by the lot entrance | none | Three dead letters in the acrylic panel that used to spell "HARBORVIEW," so what's lit at night reads like "No Tell"; a plastic sleeve stapled below it with a weekly-rate flyer, rain-curled; a half-dead floodlight at its base that flickers at dusk | 3 (hero), 7, 8 |
| Roof sign ("MOTEL") | `B02320` | roof-mounted, over the breezeway | none | A row of dead moths under the one lit tube; a repair scaffold mark still chalked on the roof deck from the last bulb change; a gull's nest wedged behind the sign's back brace | 3, 8 |
| Back fence, cut gap and yard | `B02320` | chain-link, 60 m run, gap behind the ice machine | A stray cat colony the manager half-feeds | A loose section of fence peeled back and re-latched with a twist-tie, worn shiny from handling; a dumpster and a dead AC unit stacked against the cut wall as the climb; a row of cat food cans lined up on the garage roof edge | 2, 4, 6, 9 |
| Near corner (front street x side street, by `L08803`) | `L08803` | small building, corner | A shuttered kiosk, closed since the mill years | Boarded windows with a faded "Carver Daily Deliveries" sign still legible under grime; a payphone stripped of its handset, cord dangling; a milk crate someone uses as a step to sit on the ledge | 2, 4, 6 |
| Across the front street (`L07693`, `L07900`) | `L07693`, `L07900` | Old Harbor rowfront buildings | Background residents and a small office, per the sim's building pool | A hand-lettered "ROOM FOR RENT, ASK NEXT DOOR" taped in a window; a stoop with a broken step, one board replaced in new wood; a satellite dish bracket with no dish left on it | 2, 4, 5, 6 |
| Across the side street (`L08778`, yard `L08625`) | `L08778` | small Old Harbor warehouse/office, block 2509 | A freight-forwarding-style tenant per the sim | A faded "NO OVERNIGHT PARKING" stencil on the yard's gate; a stack of pallets along the fence, two broken; a roll-up door with a padlock hasp bent from a prior break-in | 2, 4, 6, 9 |

## Pass 2: layout and flow

**Routes in and out:** the front street into the parking apron is the obvious route; the stair (breezeway, between room 3 and the office) is the only way up to the walkway, landing at room 4. The back fence gap behind the ice machine is the start of "the motel cut" into the yards and on to Mercer Park (`01_world.md`); it is unmarked, found by poking around the ice machine/vending alcove or by trailing a resident who uses it.

**Chase loop:** lot -> stair -> walkway -> back down the stair (or jump the rail to a parked car roof below, mantle-down only, not a vault) -> through the fence gap -> yard -> the "CutGarage" climb chain (dumpster lid ~1.3 m, AC unit top ~2.3 m, garage roof ~3.2 m, each step a 0.5-1.6 m mantle) -> garage roof, which runs the fence line toward the next block, back around to the front street past the near corner kiosk (`L08803`). A pursuer on foot can cut across the lot while the player takes the roof, so the loop is only safe cover, not a guaranteed break, matching 01_world.md's "what it buys is cover."

**Roof route:** the back-fence climb chain (dumpster -> AC unit -> garage roof) is the block's one rooftop path; from the garage roof a player can walk the fence line to the next lot's yard without touching the street, continuing "the motel cut" toward Mercer Park.

**Hiding spots:** (1) behind the ice machine, in the gap itself, out of sightline from the lot and the office window; (2) under the stair, in the stair's shadow against the breezeway wall, out of the office's sightline but visible from the walkway above.

**Police sightlines:** the office window covers the whole lot and the stair's foot; a patrol car on the front street sees the whole facade and the pole sign but not the yard behind the fence, which is the point of the cut.

**Timed jogs from the motel** (measured 2026-12-08 by `game/tools/jog_times.gd`: best street route on the baked navmesh at the real jog, 3.6 m/s; table in `docs/screens/flow/jog_times.md`):

| Kind | Nearest place | By street | Straight line |
| --- | --- | --- | --- |
| Corner | Mercer Park | 102 s | |
| Store | Lucky's Mart | 124 s | 116 s |
| Supplier | Wendell's (moved next to the motel 2026-12-08) | 47 s | |
| Job | Big Nero's Pizza | 120 s | 99 s |
| Front | Suds 'n' Duds Laundromat | 71 s | |
| Fence | Marisol's Pawn & Loan | 86 s | |

Lucky's and Big Nero's sit right at the edge of "about two minutes". The routes are already near straight: the streets cross the Rail Cut within 20 m of both straight lines, so a footbridge saves nothing, and cutting alleys reshuffles lots across the district (tried 2026-12-08, reverted). Pass 2d's yard and fence routes south from the motel should beat both street times.

## Pass 3: architecture

Hero exterior built from `design/motel/motel_sketch.png` (the developer's layout) and `design/motel/reference_motel.jpg` (the look): fieldstone piers on every party wall, both floors; a door plus a wide picture window per room; two metal patio chairs outside every room; an open walkway with thin rails and a fascia band; the roof reaching out over the walkway; a cream "MOTEL" roof sign on posts.

**Modules:**
- Room bay (4.0 x 7.5 m): door + picture window front, fieldstone pier each side, two chairs outside. Reused 7 times (ground 11, 12, 13; upper 14 to 17) plus mirrored for the office.
- Walkway and rail: 1.6 m deep slab, thin top and mid rail between piers, fascia band, break only at the stair landing.
- One diagonal exterior stair, breezeway (between room 3 and the office) to the room 4 landing.
- Office with a street-facing counter: the graybox has an open counter and a key board; the hero pass should add the bulletproof glass partition `01_world.md` calls for ("a manager behind bulletproof glass") since nothing in the current graybox builds it. Flagged below.
- Pole sign on a single post by the lot entrance, reading "No Tell Motel" in the graybox; the hero version should read "HARBORVIEW MOTOR INN" with three letters dead so what's lit reads like "No Tell" (ties into `design/motel/notes.md`'s decided naming joke without hardcoding the wrong words).
- Parking lot paint: a faint double-yellow-style stop line at the apron's street cut, a stenciled "OFFICE" arrow by the entrance, individual stall lines worn thin.

**What the lots across the street need:** `L07693`/`L07900` read as ordinary Old Harbor rowfront buildings pushed to the building line (per `10_art_direction.md`'s street rules), 7 m module fronts, no storefront glazing, just doors and windows at floor height; `L08803` is a single shuttered kiosk, boarded, no interior needed; `L08778` reads as a small dockside warehouse/office front (roll-up door, no windows at ground level) with its yard `L08625` fenced and gated. None need hero treatment; they are background kit pieces that sell the street without pulling focus from the motel.

## Pass 4 to 9

**Set dressing (4):** chairs already modeled per room; add the ice machine's lost-cat flyer, the vending machine's "exact change" note, the office's weekly-rate card and key board, the pole sign's rain-curled flyer sleeve, a shopping cart and oil stain in the lot, cat food cans along the back fence.

**Lived in (5):** rooms 1, 4, 5, 7 read as occupied by their sim residents (hot plate, CB radio, drying shoes, blackout cardboard); rooms 3 and 6 read as vacant/turning over (tape outline, missing bulb). The linen room's tally chart and lost-and-found track housekeeping's actual schedule (11:00 round, per `07_economy.md`).

**Stories (6), at least three, swapped by the sim:**
1. **The vacancy cycle.** Rooms 3 and 6 swap between "just checked out" (luggage rack, stripped bed visible through a cracked door) and "new long-stay guest" (a different set of dressing) as the sim's citizen life events (move away, new tenancy) resolve. The sim swaps this per `04_alife.md`'s "Move away" event and vacancy-fill logic.
2. **A resident's bad week.** If the night-shift dock worker in room 7 loses his job (a life event), the blackout cardboard and dock badge are replaced within a few days by an unpaid-rent escalation echo: a note under his door, then an empty room. Mirrors the player's own missed-rent escalation in `07_economy.md` so the player can read their own future in a neighbor.
3. **The manager's week.** A "Do Not Disturb" sign that outstays its two-day limit (`07_economy.md`) triggers the manager letting himself in; if he becomes a witness to something, a strip of yellow tape or a note "Police were here, see office" appears on that room's door for a few days, swapped out once resolved.

**Signs and brands (7):** the pole sign carries the Harborview/"No Tell" letter joke above; the weekly-rate card and vending machine note are in chapter 01's voice (no em dashes, sincere); no parody brand items are placed here yet beyond the vending machine implying Mr. Sleezy/Choke-a-Cola stock (left as dressing, not named on screen, per Pass 4's "no 10 m stretch of street is bare").

**Light and mood (8):** the roof sign's one working tube flickers at dusk; the pole sign's floodlight is half-dead; lit windows follow which rooms are occupied (11, 14, 15, 17 lit evenings, 13 and 16 dark); the stair's shadow and the gap behind the ice machine are the block's two reliably dark hiding spots at night.

**Exploration (9):** the storeroom (locked, key TBD) holds the sign's spare acrylic letters and a leftover roll of chain-link, a loose-fence-plank-style secret tying into the cut gap's own maintenance history; the garage roof along the cut wall is a stash-spot candidate once stash systems exist (flag for Open questions, no stash system is in the bible yet to hang it on).

**Pass 2 built (2026-12-08, regrounded after review):** `game/scenes/world/blocks/harbor_motor_inn.tres`
(`BlockRoutes`), loaded by `game/tools/block_routes_loader.gd`. One chase loop
(`harbor_motor_inn_chase_loop`, 14 waypoints, closes back at the door): the door, through the
breezeway and the fence gap behind the ice machine, the yard, then the real `CutDumpster`/`CutAC`/
`CutGarage` mantle chain onto the cut wall's own top, a roof run along it, and the real `CutDrop`
landing on the street side. This reuses the exact proven path from `tests/unit/test_motel_cut.gd`
(the same local-space waypoints, transformed by the motel's real hero origin and yaw) rather than a
hand-placed kit: no synthetic fence/dumpster/AC pieces are added here, since the motel's own hero
scene already has this climb built and tested. `docs/screens/flow/block_routes.md` has its measured
length and jog time, and `game/tools/block_routes_check.gd` verifies every waypoint against the
built world with physics. The first pass's hand-placed fire escape/fence/dumpster for this block are
gone: the nearest real rowhouse wall was over 40 m away (outside this block's own claimed lot), so
there was nothing honest to attach them to. The ice-machine alcove and the stair's shadow are
data-only hiding spots (no hiding system yet).

Two simplifications, flagged rather than guessed around:
- There is no "stairs" leg in the route-data vocabulary (`walk|mantle|ladder|drop|roof`), so the
  breezeway stair up to the walkway is modeled as a ladder leg with a hand-placed `fire_escape`
  kit piece standing in for it at the same spot. The motel's hero scene keeps its real modeled
  stair in Pass 3; this placeholder only exists so the pass-2 ladder check has something to verify.
- "Mantle-down only" onto the parked car roof and the CutGarage's three stacked climbs are each
  modeled as a plain mantle leg (the rule treats a mantle's height band the same whether stepping
  up or down); the CutGarage uses a uniform 2-floor fire-escape height assumption where the brief's
  own numbers (dumpster 1.3 m, AC unit 2.3 m, garage roof 3.2 m) already fit the mantle band, so no
  further simplification was needed there.

## Proven when

- Pass 2: a chase can be broken on this block (lot -> stair -> walkway -> fence gap -> roof chain), no alley or yard here is empty for no reason, and all four timed core-place jogs land at or under chapter 01's two-minute rule, with Mercer Park matching "a little over a minute and a half."
- Pass 3: the motel reads as Port Carver without signs, matching `reference_motel.jpg`'s silhouette (piers, picture windows, open walkway, roof overhang), and the street it fronts reads as a real Old Harbor block, not a blank backdrop.
- Pass 4: no 10 m stretch of the lot, walkway or fence line is bare.
- Pass 5: rooms 1, 4, 5, 7 and the two vacant rooms (13, 16) each read differently from the others.
- Pass 6: a player stopping at the office, a lit room at night, or the back fence gap finds at least three scenes worth a second look, and at least one changes over a played week.
- Pass 7: every place above has a sign, flyer or marking in chapter 01's voice; the block has at least one tag.
- Pass 8: the block passes the style test day and night, and a tester can name the fence gap and the stair's shadow as the darkest spots.
- Pass 9: a playtester who checks the storeroom or the garage roof finds something worth it within two minutes.

## Open questions

1. **Room numbering (decided 2026-12-08).** The rooms are 1 to 7 as built (ground 1, 2, 3; upper 4 to 7), and the player starts in room 2. The bible now says room 2.
2. **Office has no bulletproof glass.** The graybox office (`_office()`) is an open counter with a key board; `01_world.md` calls for "a manager behind bulletproof glass." This brief assumes Pass 3 adds the glass partition; flagging in case the developer wants it handled differently (e.g., a half-wall with a small pass-through slot instead of full glass).
3. **Lot's long side, 83.8 m vs. 96.3 m.** `lots_v2.json`'s `B02320` gives length 83.8 m / width 59.0 m; the graybox script's own header comment says "the lot's long (96.3 m) side." I used `lots_v2.json` as the source of truth per this task's instructions; flagging the discrepancy rather than resolving it, since I don't know which number the world builder actually placed the lot at.
4. **Street names.** No street name is attached to this block yet; Pass 7 (Sign painter) owns street names per `10_art_direction.md`. This brief uses "the front street" and "the side street" as placeholders. Flag for Pass 7 to assign real names consistent with the rest of the Old Harbor.
5. **Who holds the storeroom key and whether a stash system exists.** The storeroom's three things assume a lock and a stash-worthy contents, but no stash/fence-contact system is specified in the bible yet for this block. Logged here rather than invented; add to `docs/IDEAS.md` if the developer wants a system hook.
6. **Vending machine stock.** I dressed it generically (soda brands implied, not spelled out) since the bible's parody-brand table doesn't assign a specific brand to this machine. A Sign painter pass could pick Mr. Sleezy or Choke-a-Cola explicitly.
