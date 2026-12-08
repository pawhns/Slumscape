# 18. Building entry points

Every building in Port Carver has a full interior and the people who live or work in it keep real schedules (`05_npc_ai.md`). This chapter makes sure every one of those buildings also has **more than one way in**, so burglary, contract work, smuggling and heists reward the player who watches first and acts second.

It extends the **2 + 1 rule** from Burglary (`06_activities.md`) to the whole city: every enterable building has at least two obvious approaches plus one found by scouting. Security tiers are the ones from Store robbery, applied to all building types.

## Principles

- **Found, not listed.** No entry shows on a map until the player has seen it. Seeing it once (in person, through binoculars, from a pizza or taxi job, or from a tip) writes it into the notebook under that building.
- **Watch the people, not the walls.** The best entries come from NPC habits: the cook who smokes by the trash door at 10 PM, the night watchman who naps after 2 AM, the tenant who leaves the attic hatch open. Schedules make entries.
- **Some doors only exist at certain hours.** Loading docks, propped doors and delivery rides open on the schedule and close on it. The watch and the notebook show the window once it has been seen twice.
- **Gamified, not a locksmith sim.** Each entry is one or two interactions or one short minigame. Tools are items with a clear use. Rules are readable from the world.
- **The world remembers.** Every entry used and noticed has a consequence that persists in the building record: a repair, a new lock, a patrol, a guard on the dock, a neighbor who now watches.

## Shared terms

**Noise** (how far the act carries, feeds `05_npc_ai.md` hearing):

| Level | Meaning |
| --- | --- |
| Silent | No sound event. Only sight can catch it |
| Quiet | Heard within the same room or by an adjacent unit through a shared wall |
| Loud | Heard across the building and by anyone outside within 20 m |
| Alarm | Triggers an alarm or a 911 call on the spot, police countdown starts |

**Risk** is the chance it goes wrong when done correctly: **Low** (only bad luck), **Med** (one NPC in the wrong place ends it), **High** (needs timing or a distraction to work).

**Discovery** is how the entry first enters the notebook. Most entries have more than one discovery path; the table gives the main ones.

**Counterplay** is what the world does after the entry is used and **noticed** (by a witness, a found mess, missing goods, a sweep at opening time). An entry used cleanly, with nothing taken from that room and nothing left open, has a 50% chance of staying unnoticed.

**Building type codes** used in the tables: **H** homes, **A** apartments, **M** motels, **Ho** hotels, **S** stores and restaurants, **W** warehouses, **D** docks and port buildings, **O** offices, **G** police and government, **F** gang fronts.

---

## Structural

| Entry | Description | Discovery | Requirements | Noise / risk | Found on | Counterplay |
| --- | --- | --- | --- | --- | --- | --- |
| **Construction door** | A building partly under construction, its site door on a loose chain or left unlocked. Inside, unfinished floors connect to the finished part | Seen from the street; sites list in the Ledger's classifieds | None by day if wearing work clothes; at night, the site watchman's route | Silent / Low | A, O, S, W | Site gets a padlock and a watchman for 7 days. Finished construction removes the entry for good |
| **Window washer rig** | A washer's platform or scaffold left hanging against the face; the washer leaves windows unlatched on floors they are working | Seen from the street; the washer's schedule (weekday mornings) | Climb (Stamina), a crank to move the platform (2 floors per crank minigame) | Quiet / Med (visible from the street in daylight) | O, Ho, A (high-rise) | Rig is taken down early; building staff latch all windows on that face |
| **Skylight** | A roof skylight with a cheap latch or a cracked pane | From a neighboring roof or a fire escape | Roof access; screwdriver for the latch, or a crowbar to break it (Loud) | Quiet or Loud / Med | S, W, O, H (older) | Bars fitted over the skylight. A tier 3+ building also wires it to the alarm |
| **Air vent** | A duct large enough to crawl, entered from an exterior grille or a roof unit | Seeing the grille; a blueprint from the Records Office (Update) | Screwdriver; nothing bulky carried (one hand slot, no long guns) | Quiet / Low; crawling makes a thump heard in the room below | O, Ho, S, W, G | Grille screwed and riveted. Tier 4+ adds a vent sensor |
| **Laundry chute** | A chute from the basement laundry to every floor; climb up from the bottom bin | Inside the basement laundry; a hotel or motel job | Climb (Stamina); the bin empty, which follows the laundry schedule | Quiet / Med (staff throw laundry down on their schedule) | Ho, M, A (older) | Hatch on each floor locked. Laundry staff check the chute |
| **Weakened wall** | A damp, crumbling section in a basement or alley wall, shared with an adjacent building | Seen as a water stain and loose brick; heard as hollow on a knock | Crowbar or sledgehammer; 30 to 60 s of work | Loud / High | S, W, A (old brick), F | Wall bricked up and reinforced. Both buildings flag the alley and add a light |
| **Fire escape** | Iron stairs with a raised drop ladder; upper windows are often unlatched for a smoker | Seen from the street | Something to stand on: a dumpster, a car roof, a stacked crate. Jump and pull the ladder down | Quiet / Med (the ladder rattles; windows face the street) | A, M, Ho, S, O (older) | Window gets a latch or a window gate. Super chains the ladder up |
| **Coal chute / delivery hatch** | An old iron hatch in the sidewalk or the base of the wall, leading to a basement | Seen on the sidewalk; older buildings only | Crowbar to lift, or the hatch is loose (rolled per building) | Quiet / Low (Loud if pried rusted) | H, A, S (pre-war) | Hatch welded or padlocked |
| **Crawlspace** | The gap under a raised house or shop, with a floor hatch or a loose board into a closet | Seen as a lattice or vent around the base | Crouch, flashlight; a pry bar for the floorboard | Quiet / Low; a dog in the yard raises it to Med | H, S (raised) | Lattice nailed shut. Owner moves the hatch rug and adds a lock |
| **Shared attic** | Row buildings sharing one attic across units. Enter one unit (rented, empty, or burgled), cross the joists, drop through the target's hatch | Inside any unit of the row: the attic hatch | Access to one unit; flashlight. Walking on joists is a balance check; missing puts a foot through the ceiling (Loud) | Quiet / Med (see Neighbors) | H (row), A (walk-up), S (row shops) | Firewall boards nailed between units. Target padlocks their hatch |
| **Elevator shaft** | Pry the doors on an unused or closed floor, climb the shaft's ladder to the target floor | Seeing a closed floor (renovation, vacancy) on the directory | Crowbar for the doors; climb (Stamina); timing the car | Quiet / High (the car moves; a fall is injury) | O, Ho, A (high-rise), G | Doors on that floor fitted with a lock. Building runs the car with an operator for 7 days |
| **Drop ceiling** | A public bathroom in a mixed building (lobby, ground-floor store). Stand on the stall, lift a ceiling tile, crawl over a wall into a private room | Using the public bathroom; seeing the tiles | Climb; nothing heavy carried. Each tile crossing is a quiet step check | Quiet / Med (tiles can give way, dropping the player into the room) | O, Ho, S, G | Bathroom locked to customers only, then key-only. Ceiling above the private room gets a wire mesh |
| **Dumbwaiter** | A small lift between an old kitchen and the floors above | Inside the kitchen (a delivery job, a meal) | Small enough: Fat level 3 or under (`15_body_food_training.md`). A partner pulls the rope, or a crank minigame from inside | Quiet / Med | S (restaurants, older), Ho (older) | Dumbwaiter door locked on upper floors. Kitchen staff check it at close |
| **Rotted window AC** | A window unit in a rotten frame; push it in and climb through | Seen from the street: rust stains, a sagging unit | A shove from outside (Fit level helps), or a crate to reach it. Falls inside with a crash | Loud / Med | A, M, H, S (cheap) | Unit replaced and bracketed. In summer, tenants notice the empty frame first |

## Underground

| Entry | Description | Discovery | Requirements | Noise / risk | Found on | Counterplay |
| --- | --- | --- | --- | --- | --- | --- |
| **Utility tunnel** | Steam and cable tunnels under the older districts, with locked hatches into basements along the route | A manhole or service door; a Port Carver Power uniform; a tip from a city worker | Manhole hook or the service key; flashlight. Tunnels are a small maze; the notebook draws what the player has walked | Silent / Med (city crews on a schedule) | O, G, Ho, A, S (on a tunnel line) | Hatch into that basement bolted. City sends a crew to the tunnel for 3 days |
| **Storm drain outflow** | Drain pipes that open at the waterline and run up into old basement sumps | From the water (boat) or walking the seawall at low tide | Low tide (a tide clock on the radio forecast); wading boots or getting wet (wet clothes are a witness tag); a bolt cutter for the grate | Silent / Med (high tide floods it; the player has a timer) | W, D, S, A (waterfront) | Grate replaced and welded. Port heat +1 if the building is a port asset |

## Rooftops

| Entry | Description | Discovery | Requirements | Noise / risk | Found on | Counterplay |
| --- | --- | --- | --- | --- | --- | --- |
| **Neighbor roof** | Use a lower-security neighbor as a staging point: in through its easy entry, up to its roof, across to the target's roof door, skylight or vent | From any roof, or reading heights from the street | A gap the player can jump (about 2 m), a plank carried up (one hand slot) for wider gaps, or a ladder laid flat | Quiet / Med (roof doors often have a bell or a bar) | Any building with a flat roof and a close neighbor | Target's roof door gets a bar and an alarm contact. Neighbor's roof access gets a padlock |

## Port and waterfront

| Entry | Description | Discovery | Requirements | Noise / risk | Found on | Counterplay |
| --- | --- | --- | --- | --- | --- | --- |
| **Container stack** | Containers stacked against a warehouse wall make stairs to a roof hatch | Seen from the yard; dock work shifts | Climb; dock work clothes by day | Quiet / Med (yard lights, the gate guard's loop) | W, D | Stack moved by the next shift. Roof hatch padlocked. Port heat +1 |
| **Under-dock ladder** | Maintenance ladders under the pier lead up through a hatch into pier-side buildings | From a boat, or swimming at slack water | A boat (rented, stolen or the smuggling skiff); timing the harbor patrol | Silent / Med | D, W (pier-side), S (fish market) | Hatch bolted from inside. Harbor patrol adds that pier to its loop |
| **Crane drop** | Climb a crane or gantry, ride or walk the boom, drop by rope onto a fenced roof | Seen from anywhere at the port | Climb (high Stamina cost), a rope (one hand slot), night or a crane operator's break | Quiet / High (visible from the whole yard; a fall kills) | D, W (port side) | Crane cab locked at shift end. Yard spotlight added. Port heat +2 |

## Deliveries and timing

| Entry | Description | Discovery | Requirements | Noise / risk | Found on | Counterplay |
| --- | --- | --- | --- | --- | --- | --- |
| **Ride inside** | Hide in a delivery truck's box or a laundry cart before it is wheeled in | Watching deliveries; the delivery company's route board at its depot | Get in during the driver's stop (a 1 to 3 minute window); stay still inside (a hold-breath meter when someone checks) | Silent / Med | S, Ho, M, W, O | Driver locks the box at every stop. Receiving staff open and check carts for 7 days |
| **Loading dock window** | Dock doors open during shift changes and deliveries | Watching twice writes the window into the notebook | Being in the right place at the right minute; work clothes lower suspicion | Silent / Med | W, S (big), Ho, D, O | Dock gets a guard during deliveries for 7 days. Tier 3+ adds a camera |
| **Propped trash door** | An employee props the trash room or back door with a brick while smoking | Seeing the smoke break (the habit repeats on the NPC's schedule) | Wait until the smoker walks off or turns away; a distraction (a thrown bottle) helps | Silent / Low | S, Ho, O, A, M | Manager reprimands; that NPC stops propping for 14 days. A door closer is fitted |
| **Freight elevator** | A worker calls the freight elevator from the dock; the player steps in or rides on top | Seeing the elevator from the dock | Be at the dock as it is called; ride on the roof (Climb) to skip the operator | Quiet / Med | W, Ho, O, S (big) | Freight elevator needs a key for upper floors |

## Disguise and social

| Entry | Description | Discovery | Requirements | Noise / risk | Found on | Counterplay |
| --- | --- | --- | --- | --- | --- | --- |
| **Employee clothes** | Wear a worker's uniform and walk in the staff door. See the rules below | Seeing staff come and go in uniform | A uniform from that business or one like it | Silent / Med (coworkers know each other's faces) | S, Ho, M, O, W, D | Staff told to check faces. A named coworker who sees through it names the player |
| **Inspector / exterminator** | A fake visit: outfit plus a clipboard. Staff lead the player to the back rooms | Any building with a back office | Inspector or exterminator outfit, a clipboard item; works once per building per 30 days | Silent / Med (a manager may phone the city to check) | S, Ho, M, A, O, W | Manager phones the city to confirm future visits. The fake becomes a witness description |
| **Bribe staff** | Pay the night watchman or a janitor to leave a door open or look away for an hour | Talking to them off shift (the bar, the bus stop) | Cash: $50 at tier 1, $200 at tier 2, $500 at tier 3, $1,500 at tier 4, refused at tier 5. Greedy NPCs take less, Honest ones refuse and remember | Silent / Low if paid; Med if they lose their nerve | W, O, Ho, A, D, S | If the job is traced, that NPC is fired and replaced; the new hire cannot be bribed for 30 days. A bribed NPC can be leaned on by police and name the player |
| **Legit visit** | Book a hotel room or an apartment viewing, then move through the building from inside | The Ledger classifieds; the front desk | Cash for the room or a clean name for the viewing (Standing 1+); no matching witness tags | Silent / Low (you are a guest) | Ho, M, A | The booking name is on file. A crime traced to that night ties the room to the player's case file |

### Employee clothes: the rules

- **Only from workers at businesses**: hotels, motels, stores, restaurants, warehouses, offices, the port. Never from homes or citizens off the clock.
- **Ways to get one:** pickpocket it from a locker room, take it from a staff laundry cart, lift it from a worker who is knocked out or asleep, or buy it at the uniform supply store (only generic ones: janitor, cook, security).
- **Temporary outfits.** They go into the existing switchable outfit slots (`10_art_direction.md`, Wardrobe) tagged with their workplace. The player can take one off at any time. It is removed automatically once the player is 200 m from its building, or after 24 in-game hours, and becomes a bag item that can be worn again only for that building.
- **What it does:** staff and guests treat the player as a coworker in staff areas. It does not beat a face that a coworker knows, and it does not beat a keycard door.

## Keys and access

| Entry | Description | Discovery | Requirements | Noise / risk | Found on | Counterplay |
| --- | --- | --- | --- | --- | --- | --- |
| **Lifted keys or keycard** | Pickpocket a key ring or keycard from an employee or tenant; it opens their doors until they report it lost | Seeing where they keep it (belt, lanyard, coat pocket) | Pickpocketing (`06_activities.md`). Rank 2 delays the loss by an hour | Silent / Med (the lift itself) | All | Owner notices on their next use of it, reports it, and keycards are canceled within 1 hour (keys: locks changed within 3 days). The key item shows "dead" once canceled |
| **Copied key** | Borrow an original for a few hours, copy it at a hardware store, return it before it is missed | Same as lifted keys; the hardware store | Hardware store open, $8 per copy, a few in-game hours. The original must be back before the owner's next use, or it counts as lost | Silent / Low | H, A, M, S, W (not keycards) | None if the original comes back in time. If not, locks changed |
| **Door code** | A keypad code on a sticky note near the pad, or read off a worker's hand | Looking at the keypad wall; binoculars from across the street (watch 2 entries) | Binoculars, line of sight and daylight or a lit keypad | Silent / Low | O, A, W, Ho, G, F | Code changed weekly at tier 3+, on the next day at tier 4+ once a break-in is traced |
| **Garage remote** | Lift a garage remote from a car parked outside | Seeing the remote on the visor through the car window | Car entry (breaking a window is Loud, a slim jim is Quiet) | Quiet / Med | H, A, O (underground parking) | Owner reports the car break-in; the garage code is reset |
| **Cut the alarm** | Disable the alarm at the exterior junction box or the phone line before going in | Following the alarm wire from the keypad sticker to the box | Wire cutters (tier 2 to 3); a bypass kit from the overseas catalog for tier 4 (`16_smuggling_and_rackets.md`). Tier 5 has a backup line and a cellular unit | Silent / Med (a cut line at tier 3+ makes the alarm company phone the owner within 10 minutes) | H, S, O, W | Junction box moved inside and locked. Alarm upgraded one tier |

## Loud entries

| Entry | Description | Discovery | Requirements | Noise / risk | Found on | Counterplay |
| --- | --- | --- | --- | --- | --- | --- |
| **Ram it** | Drive a car through a roll-up door or a storefront. Fast, and everyone knows | Seeing a ground-level door with a run-up | A car (it gets damaged); a run-up of about 15 m | Alarm / High | S, W, O | Bollards installed. Glass replaced with shutters. The car is a witness tag until ditched or repainted |
| **Through the drywall** | Cut through a shared wall from a neighboring unit the player rents or breaks into | Knocking on walls inside a unit; checking which side the target's rooms are on | Drywall saw or a hammer; 2 minutes; a unit next door | Loud / Med (see Neighbors) | A, M, Ho, S (strip mall), O | Wall patched and reinforced with metal studs. The neighbor unit is flagged and the landlord checks tenants |

---

## Building types and their entries

Which entry types a building **commonly** has. A building rolls its actual set from this list when it is generated (seeded per building), then hand-built targets add their own.

| Entry | Homes | Apts | Motels | Hotels | Stores | Warehouses | Docks | Offices | Police / gov | Gang fronts |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Construction door | | ● | | | ● | ● | | ● | | |
| Washer rig | | ● | | ● | | | | ● | | |
| Skylight | ● | | | | ● | ● | | ● | | ● |
| Air vent | | | | ● | ● | ● | | ● | ● | |
| Laundry chute | | ● | ● | ● | | | | | | |
| Weakened wall | | ● | | | ● | ● | | | | ● |
| Fire escape | | ● | ● | ● | ● | | | ● | | ● |
| Coal chute / hatch | ● | ● | | | ● | | | | | ● |
| Crawlspace | ● | | | | ● | | | | | |
| Shared attic | ● | ● | | | ● | | | | | ● |
| Elevator shaft | | ● | | ● | | | | ● | ● | |
| Drop ceiling | | | | ● | ● | | | ● | ● | |
| Dumbwaiter | | | | ● | ● | | | | | ● |
| Rotted AC | ● | ● | ● | | ● | | | | | |
| Utility tunnel | | ● | | ● | ● | | | ● | ● | |
| Storm drain | | | | | ● | ● | ● | | | ● |
| Neighbor roof | ● | ● | ● | ● | ● | ● | | ● | ● | ● |
| Container stack | | | | | | ● | ● | | | |
| Under-dock ladder | | | | | ● | ● | ● | | | ● |
| Crane drop | | | | | | ● | ● | | | |
| Ride inside | | | ● | ● | ● | ● | ● | ● | | |
| Loading dock | | | | ● | ● | ● | ● | ● | | |
| Propped trash door | | ● | ● | ● | ● | | | ● | | |
| Freight elevator | | | | ● | ● | ● | | ● | | |
| Employee clothes | | | ● | ● | ● | ● | ● | ● | ● | |
| Inspector visit | | ● | ● | ● | ● | ● | | ● | | |
| Bribe staff | | ● | ● | ● | ● | ● | ● | ● | ● | ● |
| Legit visit | | ● | ● | ● | | | | | | |
| Lifted keys | ● | ● | ● | ● | ● | ● | ● | ● | ● | ● |
| Copied key | ● | ● | ● | | ● | ● | | | | ● |
| Door code | | ● | | ● | | ● | | ● | ● | ● |
| Garage remote | ● | ● | | | | | | ● | | |
| Cut the alarm | ● | | | | ● | ● | | ● | | |
| Ram it | | | | | ● | ● | | ● | | ● |
| Through the drywall | | ● | ● | ● | ● | | | ● | | |

**Police and government** are the hardest by design: few physical entries, so the way in is social (uniforms, bribes, lifted keycards) or through the building's shared infrastructure (tunnels, ceilings, vents). **Gang fronts** look like weak buildings but their people are armed and know each other's faces, so disguises fail there and bribes go to the faction (`16_smuggling_and_rackets.md`).

## How entries change as security scales

Security tiers 1 to 5 from Store robbery apply to every building.

| Tier | Typical buildings | What changes |
| --- | --- | --- |
| 1 | Row homes, cheap motels, corner stores | Everything on the building's list is open. Locks are tier 1. No alarm or a fake sticker |
| 2 | Apartments, chain stores, small warehouses | Ground floor windows latched. A camera on one door. Fire escape ladders chained up half the time |
| 3 | Hotels, offices, big warehouses, check cashing | Real alarm with keypads. Vents and skylights screwed shut. Door codes change weekly. A night watchman. Loading docks have a guard during deliveries |
| 4 | Corporate offices, the port authority, jewelry, faction money rooms | Keycards on staff doors (cancel within 1 hour). Vent and skylight sensors. Guards check faces. Bribes cost $1,500 and Honest staff are common |
| 5 | Police, City Hall, the bank, faction headquarters | Only social, keycard, infrastructure (tunnel, ceiling, shaft) and loud entries remain. Backup alarm line. Guards in pairs. Bribes refused |

**Rules:**
- Each tier removes some physical entries and makes the remaining ones need a tool or a window. It never removes all of them. Every tier keeps **at least three** possible entries, at least one of them social.
- After a break-in that is noticed, the building goes **up one tier for that entry type** (the counterplay column) and **stays there**. A building hit three times goes up one full tier.
- Tier upgrades cost the owner money in the A-Life (`04_alife.md`). A poor landlord may fix only the entry that was used. A rich one fixes the whole face.
- Repairs take time: 1 to 3 in-game days for a lock or a latch, 7 for bars and bollards. Until then the building puts a person on the weak point instead (a guard, a tenant who now stays home).

## Neighbors on shared walls and attics

Shared-attic and through-the-wall entries pass through or beside other people's homes. Those people are on their own schedules and are the main obstacle.

- **Who is home.** The notebook shows the neighbor's schedule once the player has cased it, like any target. The best window is when both the neighbor and the target are out.
- **Hearing.** Quiet acts are heard by an adjacent unit when the neighbor is awake and in the room on that wall. Loud acts are heard by anyone awake in the adjacent unit, and wake a light sleeper.
- **What a neighbor does when they hear something**, by temperament (`05_npc_ai.md`):
  - **Nosy:** knocks on the wall, then on the door, then calls the super. Remembers the noise and tells others.
  - **Scared:** calls 911 straight away.
  - **Opportunist:** comes to look, and may want a cut.
  - **Ignorer:** turns the TV up.
- **Attic crossings** pass over every unit between the entry and the target. Each unit with someone home and awake is one hearing check. A foot through a ceiling drops dust and plaster into that unit, which is noticed on the spot if anyone is in the room.
- **Renting next door.** A unit the player rents is a legitimate base, but the landlord and the other tenants know the player's face. A drywall job from a rented unit names the player if it is traced.
- **Afterwards.** A neighbor who heard something becomes watchful for 14 days: they look out at noises and they report the player on sight if they match a description.

## Implementation order

Ordered by how much each entry reuses systems that already exist or are already planned. Entries share one data shape: an `EntryPoint` resource on the building record with its type, its location, its requirements, its schedule window (if any), its noise and its state (open, found, used, fixed). It lives in the building record so the A-Life can repair and upgrade it headless.

1. **Fire escape, propped trash door, loading dock window, crawlspace, coal chute.** Doors, windows, climbing and NPC schedules only. Phase 8 (Burglary) territory.
2. **Lifted keys, copied key, door code, cut the alarm.** Reuse the key items, lock tiers and alarm from Burglary, plus pickpocketing and binoculars.
3. **Employee clothes, bribe staff, legit visit.** Reuse the wardrobe, witness tags, temperaments and the hotel and apartment rentals.
4. **Neighbor roof, skylight, rotted AC, ram it, through the drywall.** Reuse climbing, noise events, the car and the neighbors' hearing checks.
5. **Shared attic, drop ceiling, air vent, dumbwaiter, laundry chute, elevator shaft.** Need crawl spaces built into interiors and the attic and ceiling volumes that connect units.
6. **Ride inside, freight elevator, inspector visit, window washer rig, construction door.** Need delivery vehicles and lifts that carry the player, and new outfit types.
7. **Container stack, under-dock ladder, crane drop, storm drain, utility tunnel, weakened wall.** Need the port, boats, tides and the tunnel network. Built with the smuggling and heist updates.
