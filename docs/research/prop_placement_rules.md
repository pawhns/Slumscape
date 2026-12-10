# Prop Placement Rules: Street Furniture and Alley Clutter

Research base for the procedural set-dressing pass (world-build time, once per lot/block).
Sources are cited inline; anything without a citation is marked **(estimate)** and should be
treated as a tunable, not a fact.

## 1. Principles

- **Furniture zone vs. clear path.** Real sidewalks are split into zones: frontage zone (against
  the building), pedestrian through/clear zone (walking path), and furniture zone (against the
  curb, holds hydrants, poles, benches, trees, bike parking). NACTO's Urban Street Design Guide
  defines the furniture zone as the curb-side band for lighting, benches, utility poles, tree pits
  and bike parking, kept separate from the through zone. ([NACTO sidewalk zones](https://nacto.org/publication/urban-street-design-guide/street-design-elements/sidewalks/sidewalk-zones/))
  Minimum clear-path widths vary by city: Seattle 4 ft absolute / 5 ft standard, San Francisco 6 ft
  (4 ft in alleys), Portland 6 ft citywide, NYC 4–15 ft by corridor type. ([Seattle](https://streetsillustrated.seattle.gov/design-standards/sidewalks/%20), [SF Better Streets](https://sfbetterstreets.org/design-guidelines/sidewalk-zones), [Portland](https://www.portland.gov/transportation/sidewalk-zones), [NYC Street Design](https://www.nycstreetdesign.info/furniture/clear-path))
  **Rule for us:** never place a static prop inside the walking lane; everything freestanding goes
  in the furniture zone (curb side) or the frontage zone (building side), never in the middle band.
- **Frontage zone.** The strip right against the building face is where private clutter lives:
  stoops, planters, resident trash cans on collection day, A-frame signs, propped doors. It reads as
  "owned" space, unlike the furniture zone which reads as "public" space. Keep the two visually and
  functionally distinct.
- **Curb clearances are real and enforced.** Hydrants, driveways, crosswalks and bus zones all carry
  legally mandated no-prop buffers (see table). These exist for emergency access and sightlines, and
  they are exactly the kind of "why would that be there" error players will clock if violated.
- **Clustering, not scattering.** Real street clutter forms around *attractors*: a trash can
  collects litter and a second bag next to it; a loading dock collects pallets and a dumpster; a
  utility pole collects flyers, a staple gun's worth of posters, and sometimes a bike lock scar.
  Uniform random scatter is the single biggest tell of fake set dressing. Bethesda's own set-dressing
  guidance: artists place the "major elements" with intent first, then add small objects "to further
  define and personalize" around them. ([Xbox News on Starfield clutter](https://news.xbox.com/en-us/2023/12/13/starfield-clutter-and-the-story-behind-bethesdas-love-of-junk/))
- **Purpose-driven placement ("why is this here").** Every prop should answer a one-line question:
  who put it there and why. A milk crate is there because someone needed a step or a seat. An AC unit
  is there because a room needed cooling and the easiest wall was chosen. Functional logic — "how
  does this work, where does the power/water/exhaust go" — is cited repeatedly in environment-art
  writing as the test that separates believable dressing from random texture bombing.
  ([gamedesignskills.com on environmental storytelling](https://gamedesignskills.com/game-design/environmental-storytelling/), [GameDeveloper.com, Far Cry 4 / Splinter Cell postmortem](https://www.gamedeveloper.com/design/my-guiding-art-principles-retrospective-on-work-from-far-cry-4-splinter-cell-blacklist))
- **Negative space matters.** Not every wall needs a poster, not every alley needs three pallets.
  Empty, worn, "nothing happened here" stretches make the dressed spots read as intentional by
  contrast. Budget blank runs between clusters deliberately **(estimate: 40-60% of eligible wall/curb
  run should stay undressed)**.
- **Imperfection, not uniformity.** Posters peel, graffiti overlaps older graffiti, a dumpster sits
  slightly rotated off the wall it's backed against. A former Ubisoft/Far Cry 4 artist notes
  imperfection should apply at every scale, small litter up through whole level sections.
  ([GameDeveloper.com, same postmortem as above](https://www.gamedeveloper.com/design/my-guiding-art-principles-retrospective-on-work-from-far-cry-4-splinter-cell-blacklist))
- **Layered decals obey the same occupancy rule as props.** Posters, graffiti and grime claim wall
  footprint the same way a trash can claims sidewalk footprint. A poster never lands fully on top of
  a fresher graffiti tag or another poster; it can overlap at a torn edge (that's realistic — flyers
  get wheatpasted over each other over months) but the *newest* layer should be the one placed last
  in the occupancy history, not picked at random.

## 2. Rules table

Anchor types: **curb** (edge of roadway), **building** (wall face), **corner** (street corner),
**door**, **window**, **pole**, **alley wall**, **yard** (rear/side yard behind rowhouse).

| Prop | Anchor | Offset (m) | Spacing / density | Facing | Clusters with | Never touches / blocks | District variation |
|---|---|---|---|---|---|---|---|
| Fire hydrant | curb | 0.15–0.6 m back from curb face **(2 ft min from Morgan Hill, CA std, converted; some cities allow up to 8 ft — treat 0.5–1.8 m as the real range)** ([Morgan Hill hydrant notes](https://www.morganhill.ca.gov/DocumentCenter/View/15527)) | 1 per block face, roughly every 90–150 m **(estimate, varies hugely by jurisdiction and fire flow needs)** | perpendicular to curb | low curb paint, occasionally a sign post | keep a bubble of ~1.8–3 m (cited minimums range 3–10 ft depending on city) clear of any other prop or parked-car footprint; never block, and nothing else may spawn within that radius ([Fort Worth fire code](https://www.fortworthtexas.gov/files/assets/public/fire/documents/firelane-hydrant-code.pdf), [San Diego hydrant clearances](https://www.sandiego.gov/sites/default/files/hydrants.pdf)) | rowhouse: mid-block and at corners; downtown: corners only, often recessed; docks: sparse, near warehouse doors |
| USPS mailbox (resident curbside) | curb | 0.15–0.2 m back from curb face ([USPS consumer guidance](https://www.usps.com/manage/mailboxes.htm)) | 1 per house frontage, rowhouse only | facing street, door perpendicular to curb | house number, porch light | driveway apron, hydrant clearance | rowhouse only; downtown/docks use building-mounted slots instead |
| USPS collection box (blue drop box) | curb or corner | 0.3–0.6 m back from curb **(estimate; no public USPS siting spec found for collection boxes specifically — residential mailbox setback used as proxy)** | 1–2 per downtown block, rare elsewhere **(estimate)** | front panel faces sidewalk/pedestrian flow | post office or bank frontage, bus stop | wheelchair clear path, hydrant | downtown common; rowhouse rare (only near corner stores); docks absent |
| Newspaper vending box | curb, usually clustered at corners | 0.3–0.5 m back from curb, grouped side by side **(estimate, based on observed US city ordinances that cap row length and require gaps for sightlines)** | corners only, 2–5 boxes per cluster, 1 cluster per 1–2 blocks | facing sidewalk | bus stop, corner store, mailbox | corner sightlines, hydrant, curb ramp | downtown: present; rowhouse: rare, only near corner stores; docks: absent |
| Public trash can (sidewalk) | curb, often paired with a lamp post or corner | 0.3–0.5 m back from curb | 1 per corner or every ~60–100 m on commercial frontage **(estimate)** | opening toward pedestrian flow | litter, newspaper boxes, bus stop | door swing, ramp, hydrant radius | downtown: frequent; rowhouse: rare (public cans mostly at corners); docks: sparse, near gates |
| Bus bench / stop | curb | stop zone kept clear 10 ft (3 m) from crosswalk or curb return ([NACTO Transit Street Design Guide](https://nacto.org/publication/transit-street-design-guide/stations-stops/stop-configurations/curbside-pull-out-stop/)); loading pad 1.5 m parallel x 2.4 m deep min ([Arlington VA transit stop guide](https://www.arlingtonva.us/Government/Programs/Transportation/Vision-Zero/Action/Tools-and-Guidelines/Tools/Transit-Stops)) | 1 every 300–500 m on a bus route **(estimate; real headways vary by route design)** | bench faces street, shelter open side faces curb | trash can, newspaper box | crosswalk, curb ramp, hydrant | downtown: shelter + bench; rowhouse: pole + sign only; docks: none |
| Lamp post | curb, furniture zone | ~0.6–1 m back from curb, inside furniture zone band ([NACTO sidewalk zones](https://nacto.org/publication/urban-street-design-guide/street-design-elements/sidewalks/sidewalk-zones/)) | every 25–35 m on commercial streets, wider in rowhouse areas **(estimate)** | upright, no facing | posters, flyers stapled to the pole, flags | driveway apron, hydrant | downtown: tall cobra-head or decorative; rowhouse: shorter, wood or concrete; docks: industrial floodlight masts, wider spacing |
| Dumpster | alley wall or rear yard, against building or fence | flush or 0.1–0.3 m off the wall it's backed against; set back from the alley travel lane by at least 1.2 m **(estimate, modeled on commercial service-lane clearances)** | 1 per commercial building rear, 1 per 2–4 rowhouses sharing an alley | lid-opening side faces the alley/travel lane, not the wall | pallet stacks, cardboard, litter, graffiti on the wall behind it | alley travel lane, fire escape ladder drop zone, fence gate swing | downtown/commercial rear: common; rowhouse alley: shared between a few units; docks: large, near loading bays |
| Residential galvanized trash can | yard or alley wall, near rear door | within 1–2 m of the back door or gate **(estimate, "why is it here" rule: it's there because that's the shortest carry from the kitchen)** | 1–3 per rowhouse rear yard | lid up or ajar, no strict facing | recycling bins, milk crates | gate swing, fence line, window AC drip line | rowhouse rear yards/alleys mainly; downtown back-of-house similar but galvanized can is replaced by commercial bins; docks rare |
| Recycling bin | next to trash can | touching or within 0.3 m of the trash can it pairs with | 1 per trash can cluster | same as trash can | trash can, flattened cardboard | gate swing, fence line | rowhouse and downtown back-of-house; docks rare |
| Pallet stack | alley wall, near a loading door or dumpster | flush against the wall, 0.1–0.2 m gap | 1–3 stacks per service alley | stacked flat, top pallet often askew | dumpster, cardboard, forklift/cart prop | alley travel lane, door swing | docks and downtown commercial rears: frequent; rowhouse: occasional near a corner store's back door |
| Window AC unit | upper-floor window sill, street- or alley-facing | centered in window, sill height per floor (2.5–3 m for 2nd floor, +3 m per floor above) | 20–40% of rowhouse upper windows **(estimate, matches observed density in older US row-house blocks)** | protrudes outward from sill, slight downward tilt for drainage (manufacturer spec: ~1–2 cm per 30 cm depth) ([Sears install manual](https://c.searspartsdirect.com/doc/1804140L)) | nothing (freestanding on the facade) but pairs with a drip stain decal below it | ladder/fire-escape path, cannot overlap a window that already has one | rowhouse: common on upper floors; downtown mixed-use: occasional on upper residential floors; docks: rare, mostly on office trailers |
| Ground AC condenser | rear yard or alley, on a small concrete/paver pad | 0.3–0.5 m off the building wall (service clearance), away from the direct foot path | 1 per rear yard that has central air **(rare for 2003 East Coast rowhouses; most still use window units)** (estimate) | fan grille faces away from the wall | pad, nothing else usually | gate swing, window AC drip, fence line | rowhouse rear yards occasionally (richer/renovated units); downtown rear service yards; docks: industrial units on roofs, not ground, usually out of player reach |
| Chain-link fence | yard/lot boundary, alley wall gaps | runs the property line; posts every ~2.4–3 m **(estimate, standard fence-post spacing)** | continuous along rear-yard/alley boundaries | — | gate, "beware of dog" sign, overgrown weeds at the base | must not clip through pallet stacks, dumpsters, or building corners; gate must swing into clear space | rowhouse rear yards and alley dividers; docks: perimeter security fencing with razor wire topper; downtown: rare |
| Wooden fence | yard boundary, between adjacent rowhouse yards | along the property line, abutting the chain-link where lots change ownership style | continuous, mixed with chain-link in the same alley for variety | — | overgrown planting, leaning posts | same as chain-link | rowhouse only |
| Posters / flyers (wheatpaste) | building wall, flat vertical surface, eye height | 1.2–1.8 m off ground, centered on a flat unbroken wall panel | cluster of 2–6 overlapping sheets, 1 cluster per eligible wall segment, gaps between clusters | flush to wall | other posters (newest on top), graffiti tags nearby but not fully overlapped | doors, windows, address numbers, utility meters, A/C drip zones | downtown and rowhouse commercial fronts: dense; docks: sparse, mostly safety notices |
| Posters/flyers (stapled to pole) | lamp post, utility pole, sign post | wrapped around the pole, 1.2–1.6 m height band | 1–2 sheets per eligible pole, not every pole | wraps the pole | nothing; poles are usually a single-flyer or bare | can't overlap the pole's own street-sign plate | downtown and rowhouse; docks: safety signage only, no flyers |
| Posters/flyers (taped to window/door) | storefront glass or rowhouse door glass | centered in the lower glass panel, below eye level crowding | 1 per eligible door/window, occasional pair | flush to glass | "open/closed" sign, hours sticker | can't block the actual door handle/lock hardware | downtown storefronts common; rowhouse front doors occasional (lost cat flyers etc.); docks rare |
| Graffiti | building wall, especially blank ground-floor walls, loading doors, fence panels | ground level to ~2.5 m (roller/reach height), large tags can run higher **(estimate)** | 1–3 tags per eligible alley wall segment; downtown fronts rarer (cleaned more often) | flush to wall | other graffiti (newer over older, partial overlap), posters at the edges | can't fully occlude a poster that is supposed to read as "newer"; avoid covering windows/doors | docks and rowhouse alleys: heavy; downtown commercial fronts: light, mostly removed; residential upper floors: none |
| Litter | ground, pools around attractors | within ~1–2 m of a trash can, dumpster, bus stop, or gutter line **(estimate, this is the single strongest clustering signal — litter should almost never appear as pure scatter)** | density scales with nearby foot traffic/attractor count | lying flat, random rotation | trash cans, storm drains, bus stops | can't block a doorway, ramp, or crosswalk | downtown: moderate, cleaned more often; docks/rowhouse alleys: heaviest |

## 3. AC units and alley climb steps, specifically

**Window AC placement on 2000s East Coast rowhouses:** the realistic default is **window units at
upper-floor sills**, front- or alley-facing, one per occupied bedroom-ish window, installed inside
the existing double-hung sash with the expansion panel filling the gap above — not a dedicated sleeve.
Through-wall sleeves exist but are mostly a *commercial/apartment-building* detail (fixed metal sleeve,
rear-venting PTAC-style unit), uncommon in a converted single-family rowhouse. Ground condenser units
(central air, split system) are plausible only for renovated/wealthier units, sitting on a small pad
in the back yard, never on the street side. For an unrenovated rowhouse block (the likely majority of
your game's housing stock in 2003), window units dominate; ground condensers should be the exception
that marks a "nicer" building. (Install-manual detail on sill brackets and drainage tilt:
[Sears/Kenmore window AC manual](https://c.searspartsdirect.com/doc/1804140L); general installation
mechanics: [AJ Madison window AC guide](https://ajmadison.com/guides/air_conditioner/window/).)

**What serves as a climbable 0.5–0.9 m alley step (ranked by how naturally it reads):**
1. **Milk crates** stacked 1–2 high — the classic, assumed everywhere, cheap and disposable-looking.
2. **A single pallet, or a low pallet stack** (2 pallets ≈ 0.3 m; add a crate on top to reach 0.6–0.9 m).
3. **A ground AC condenser on its pad** — incidental height (~0.4–0.5 m), reads as "that's handy" rather than "placed to be climbed," which is the best kind of functional doubling.
4. **A dumpster** (lid closed) — taller (~1.1–1.3 m), use for a stretch/step-up rather than a comfortable sit-step.
5. **Galvanized trash cans**, lid on — similar height to a crate stack, wobblier reading, good for a "desperate" climb prop.
6. **A low wall or raised planter bed** — rarer in back alleys, more common at yard boundaries.
7. **A stoop** — front-of-building only, not alley-side; use for building-entry traversal, not alley climbs.
All of the above should double as ordinary set dressing first; treating them as a "climb prop" is a
secondary tag on an object that already has a reason to exist, not a floating invisible box.

## 4. Placement algorithm recommendation

**Approach: anchor slots from geometry, priority-ordered placement, shared occupancy grid.**

1. **Generate anchor candidates from world geometry**, once per lot/block at build time:
   - Curb line samples (every N m, see spacing column above) → candidate curb-furniture slots.
   - Building wall segments (flat runs between windows/doors, min width) → candidate wall-mount slots (posters, graffiti, AC sills at window centers).
   - Corners (intersection of two curb lines) → candidate corner slots (hydrant, mailbox cluster, newspaper boxes, bus stop).
   - Door frames → candidate "near door" slots (trash can, stoop clutter), each with an exclusion zone for the door swing arc.
   - Alley wall segments and alley centerline → candidate alley slots (dumpster, pallets, graffiti, climb props).
   - Yard polygons (rear lots) → candidate yard slots (trash/recycling, condenser pad, fence run).

2. **Priority order** (place in this order so later, lower-priority props yield space to earlier,
   higher-priority ones — mirrors real-world legal precedence: infrastructure first, decoration last):
   1. Fire hydrants, utility poles, lamp posts (infrastructure — fixed by civic placement rules)
   2. Mailboxes, bus stops, trash cans (civic furniture)
   3. Dumpsters, pallet stacks, condensers, fences (functional building/service clutter)
   4. Window AC units (building-attached, keyed to window positions)
   5. Posters/flyers, graffiti (surface decoration, lowest priority, fills remaining legal wall space)
   6. Litter (fills remaining ground space around already-placed attractors)

3. **Shared occupancy registry.** One registry per lot/block holding claimed footprints: ground-plane
   circles/boxes for freestanding props, and 2D rectangles on each wall's UV/local space for posters,
   graffiti and wall paper. Every placement, regardless of kind, must check and then write to this
   registry — a poster claims wall space exactly like a dumpster claims ground space.

   ```
   registry = OccupancyGrid(lot)   # ground-plane cells + per-wall 2D strips

   for prop_kind in PRIORITY_ORDER:
       for slot in candidate_slots(prop_kind, lot_geometry):
           if not district_allows(prop_kind, lot.district): continue
           footprint = prop_kind.footprint_at(slot)          # circle/box, with clearance radius baked in
           if registry.overlaps(footprint): continue          # rejection: collides with anything already placed
           if violates_hard_clearance(slot, prop_kind, lot):  # door swing, ramp, crosswalk, hydrant bubble...
               continue
           if not slot.has_anchor_reason(prop_kind):          # "why is this here" check, e.g. AC needs a window
               continue
           roll = lot.rng.randf()                             # seeded RNG per system, per the project convention
           if roll > prop_kind.density_for(lot.district):
               continue
           place(prop_kind, slot)
           registry.claim(footprint, owner=prop_kind, layer=current_layer_index)  # layer index lets later decals overlap earlier ones at the edge, not fully occlude
   ```

4. **Rejection rules** (hard fails, never relaxed):
   - Never overlap another prop's claimed footprint.
   - Never intrude into a door swing arc, ramp path, or the sidewalk's clear-path band.
   - Never sit inside a hydrant's clearance bubble or a crosswalk/curb-return buffer.
   - Never place a wall decal (poster/graffiti) across a window, door, meter, or address plaque.
   - Never place two "same kind" attractors (e.g. two dumpsters) touching with no clutter between them — force at least one small linking prop (bag, crate) or a gap.

5. **Soft rules** (bias, not hard fail):
   - Prefer slots adjacent to an already-placed same-tier or lower-tier prop (clustering bias) over
     isolated slots, up to the cluster-size cap in the table.
   - Apply district density multipliers (downtown clean/dense infrastructure, rowhouse domestic
     clutter, docks industrial/sparse-but-heavy) as a multiplier on `density_for(district)`.
   - Leave 40–60% of eligible slots unfilled **(estimate — ties back to the negative-space principle)**.

## 5. Reviewer checklist (screenshots)

- [ ] For every visible prop, can you answer "why is this here" in one sentence?
- [ ] No two props' meshes overlap or interpenetrate (dumpster vs. pallet, fence vs. building, AC vs. ladder).
- [ ] No prop blocks a door, gate, or window that is meant to open.
- [ ] No prop sits inside a hydrant clearance bubble, crosswalk, curb ramp, or bus loading pad.
- [ ] Posters/graffiti never fully cover a window, door, meter, or address number.
- [ ] Newest-looking poster/graffiti layer is visually on top at any overlap seam, not buried.
- [ ] Clutter reads in clusters anchored to something (trash can, dock, pole, corner), not scattered evenly.
- [ ] At least some stretches of wall/curb are intentionally bare (negative space check).
- [ ] District read is correct at a glance: downtown looks civic/dense, rowhouse looks domestic, docks look industrial/sparse-but-heavy.
- [ ] AC units only on upper-floor windows or on a yard pad, never floating on the ground or mid-wall with no window behind them.
- [ ] At least one plausible climb step exists in alleys that need traversal, and it is also a prop that would be there anyway (crate, pallet, condenser, dumpster, can), not a bare invisible box.
- [ ] Fences run continuously along their lot lines with no gaps into other props, and gates have clear swing space.
