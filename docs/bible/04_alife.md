# 04. A-Life: the city runs without you

This is the most important system in the game. Like A-Life in S.T.A.L.K.E.R., every citizen, rival criminal, cop and faction keeps living whether or not the player is around, and everything that happens leaves a lasting mark. Multiple solutions to a job are table stakes; a world that moves on its own and remembers what you did to it is what makes this game.

**Build it first.** A-Life is prototyped before any 3D content, as a headless simulation with a top-down debug view. If a simulated week is interesting to watch with no player in it, the game works.

## Goals

1. The city produces stories with no player input: arrests, robberies, businesses closing, turf changing hands.
2. The player's actions enter the same simulation as everyone else's and are treated by the same rules.
3. Nothing resets. Consequences persist until other consequences change them.
4. It runs within budget: 600 citizens at full city scale (250 in v1) on a mid-range 2020 PC.

## Two levels of simulation

| Level | Where | Rate | What runs |
| --- | --- | --- | --- |
| **Online (embodied)** | Within about 120 m of the player, or inside the building the player is in | Every physics frame for movement; AI decisions at 4 Hz | Full NPC scenes: navigation, perception, animation, dialogue |
| **Offline (abstract)** | Everywhere else | Once per in-game minute for schedules; once per in-game hour for event resolution | Data only: location id, activity, needs, relationships, inventory summary |

When an NPC enters the online radius, it is **materialized**: a scene is spawned at a plausible spot matching its abstract state (a citizen whose abstract state is "home, sleeping" spawns in their bed). When it leaves, it is **dematerialized** and its scene is freed. The handoff must be invisible: never spawn or despawn within the player's view frustum or inside 40 m; defer until the NPC is out of sight.

## The simulation layers

### 1. Citizens

Every citizen is a record, not a scene.

| Field | Example |
| --- | --- |
| id, name, age | `cit_0412`, Darnell Hughes, 34 |
| home | `bld_mercer_014` unit 2B |
| job | `bld_docks_fishmarket` 04:00 to 12:00, Tue to Sat |
| haunts | Rusty's bar, Mercer Park court |
| wealth | 0 to 100 (drives what they own, carry and buy) |
| traits | 2 to 3 from a list: Nosy, Brave, Drunk, Paranoid, Gossip, Heavy Sleeper, Night Owl, Dog Owner, Religious, Debtor, User |
| needs | Money, Social, Product (for users) |
| relationships | Up to 6 links: partner, roommate, friend, coworker, enemy, dealer |
| memory | Recent events involving them (robbed, witnessed X, bought from Y) |
| possessions | Summary: car model, valuables list, cash on hand, keys held |
| status | Normal, Injured, Arrested, Dead, Moved Away |

**Life events** (rolled offline once per in-game day per citizen, weighted by traits and district state):

| Event | Effect |
| --- | --- |
| Lose job | Wealth drops, may become a Debtor or User, may move |
| Get promoted / new job | Wealth rises, new schedule |
| Buy a car | New vehicle appears on their street |
| Fall into debt | Added to the Ferrante or Cash Hustle debtor pools |
| Get robbed (by anyone) | Changes locks within 2 days; Paranoid trait gain chance; may buy a dog |
| Start using | Becomes a potential customer |
| Get sick or injured | Stays home for days |
| Move away | Vacancy opens; a new citizen may move in after rent and vacancy checks |
| Die | Permanent. Funeral at St. Brendan's after 3 days (if any relationships) |

Citizens are **generated at new game** from a seed, assigned to real homes and real jobs in the map. When citizens move away or die, replacements are generated to keep population within the district's capacity, shaped by its current rent and crime levels.

### 2. Rival criminals

Rival criminals follow the same rules the player does, through the same systems.

- **Burglars** (3 to 5 per district) pick targets from the same building pool, prefer empty homes, and can be caught by police or residents.
- **Dealers** belong to factions, hold corners, have customer lists, and compete with the player's dealers for the same customers using the same pricing rules.
- **Robbers** occasionally hit stores, which raises chain security tiers exactly as the player's robberies do.
- **Car thieves** steal from the same parked-car pool.

Their crimes raise district street heat and create witnesses. Police can mistake the player for them, or them for the player, if descriptions match. This gives the player cover and a way to frame rivals.

### 3. Factions

Each faction takes a **strategic turn once per in-game week** (Sunday 03:00), plus **reactive turns** when something big happens (a lieutenant killed, a corner lost, a raid).

| Faction state | Meaning |
| --- | --- |
| Treasury | Money available for actions |
| Turf | List of corners and blocks held, each with a pressure value |
| Members | Lieutenants and soldiers, each a citizen record with a faction tag |
| Products and supply | What they sell, from whom they buy, at what quality, and which weekly ship their supply arrives on |
| Relationships | -100 to 100 with every other faction and with the player |
| Goals | 1 to 3 weighted goals: Expand, Defend, Retaliate, Get Rich, Go Legit, Lie Low |

**Strategic actions** (chosen by utility scoring each turn):

- Expand: send dealers to an unclaimed or weakly held corner.
- Attack: raid a rival corner, stash or business (including the player's).
- Recruit: turn citizens with Debtor or User traits into soldiers.
- Buy: purchase supply (from the player if the player is a supplier and the relationship allows).
- Bribe: lower police pressure in their turf.
- Retaliate: target whoever hurt them, prioritized by evidence and rumor.
- Negotiate: offer the player a deal, a truce, or a threat via phone call.

**Supply runs through the port.** Imported supply arrives as simulated shipments on the weekly ship schedule and rolls against inspection (`16_smuggling_and_rackets.md`). A seizure costs the faction money, raises street prices for that product 20 to 60% for 1 to 3 weeks, and sends the faction looking for whoever talked. The player can cause a seizure by tipping off Szabo or Pruitt.

**Power vacuums:** when a faction loses all members or turf in a district, the vacuum score rises. After 7 to 21 in-game days, a new crew forms from local citizens (named from a generator: "the Kessler Street Kings," "the 8th Avenue Boys") or an existing faction expands into it.

### 4. Police

- Police are a faction with no treasury goals and a **Pressure budget** per district, allocated each in-game day from that district's street heat and recent crimes.
- **Patrols** are spawned online along routes weighted by pressure; offline they exist as probabilities that a crime in that block is interrupted.
- **Detectives** each work up to 3 open cases. Cases have evidence points. A case against anyone (the player or a rival) can close in arrest, go cold, or be dropped through bribery.
- **Corruption level** per district changes with bribes and with the political world state.

### 5. Blocks and businesses

Every city block has a state record:

| Value | Range | Changes when |
| --- | --- | --- |
| Rent level | $ per month per unit | Property values change, landlords (including the player) set rents |
| Property value | $ | Crime falls or rises, development spreads, casino opens |
| Crime index | 0 to 100 | Crimes in the block, decays daily |
| Vacancy | % | Citizens move out or in |
| Foot traffic | 0 to 100 | Time of day, businesses open, events |
| Business mix | List of businesses | Openings and closings |

**Businesses** have revenue, costs, security tier and health. A business with health below 20 for 14 in-game days closes and the building becomes vacant, then for sale or for rent. Repeated robberies, a high crime index or losing foot traffic all lower health. New businesses open in vacancies when property value and foot traffic support them.

**Development spread:** after the casino opens (or Harbor Light buys property in a block), adjacent blocks gain property value and rent each week. Vacancy rises among low-wealth citizens, who move to cheaper blocks. The city gentrifies or decays block by block, visibly.

## Lasting impact rules

- **The dead stay dead.** Named contacts can die if the sim kills them (protected only during their active thread step).
- **Closed stays closed** until the sim reopens something in that space.
- **Owned stays owned.** Every building has an owner record (citizen, faction, city, Harbor Light, the player).
- **Physical changes persist:** broken windows get boarded up within 2 days, then repaired after 7 if the owner can afford it. Graffiti marks turf changes. Burned buildings stay burned until bought and rebuilt.
- **Rumors persist:** what citizens saw becomes gossip that spreads along relationship links (one hop per in-game day for Gossip trait holders, slower for others) and eventually reaches factions and police.

## Weather (decided 2026-12-10)

`WeatherSystem` (`scripts/sim/systems/weather_system.gd`) owns the day's weather, seeded like every system. At midnight it rolls tomorrow from today (a Markov chain in `data/tuning/weather.tres`) and builds up or burns off the haze. A change of weather lands at a set hour of the day. `sample(minute)` gives the look layer the state, rain intensity, wetness, haze and golden amount. It runs headless and is tested (`tests/unit/test_weather.gd`). What the weather does to people, stealth and police comes in later phases (`docs/IDEAS.md`). Chapter 10, Weather, has the look.

## World events

Big changes come from the simulation crossing thresholds, never from a script.

| Event | Trigger | Result |
| --- | --- | --- |
| Crackdown | District crime index above 70 for 5 consecutive days | Patrols tripled for 7 days, random stop-and-search, dealers arrested in bulk |
| Gang war | Two factions with relationship below -60 and turf pressure overlapping | Daily violent encounters at border corners for 1 to 3 weeks; citizens avoid the area; foot traffic drops |
| Casino opening | Countdown reaches zero (day 212) | Downtown and Bayview property values jump; new jobs and customers appear; development spread starts |
| Rolling blackout | Enrun schedule (random district, 1 to 2 per week in summer) | Lights and electric alarms off in that district for 2 hours |
| Federal task force | Citywide federal attention above 60 | Agent Pruitt arrives; long investigations; raids on high-value properties |
| Strike at the docks | Union relationship with the city low and Harbor Light pressure high | Docks shut for days; ships wait offshore, supply dries up, boat runs get easier, legal work disappears |
| New port security rules | Day 60 to 90, or federal attention above 50 | Port security level +1: inspections up, dock tax +5 points, import prices up 15% |
| Big seizure | A faction loses a shipment worth over $50,000 | Shortage and price spike; the faction hunts for the snitch; Ledger front page |
| Dock tax war | Vosko relationship with the Ferrantes below -60 | Bars switch poker machines, a brawl at the union hall, cargo theft doubles for 2 weeks |
| Heat wave | Summer weeks | Citizens out later, more fights, grow rooms need cooling |

## Making the simulation visible

The player must see the city moving, or the simulation is wasted work.

- **The Carver Ledger** front page and police blotter each morning, generated from the event log (the 3 to 5 most notable events of the previous day).
- **WCRV talk radio** reacts to the same events in its morning segment.
- **Physical traces:** boarded windows, police tape for 24 hours, flowers at a death site, new graffiti, a For Lease sign, a new dog behind a fence.
- **Contacts gossip** about events in dialogue openers.
- **The pager and phone** receive texts from customers who heard things ("heard Deuce got picked up, u still good?").

## Debug and tuning tools (build in Phase 1)

- **Top-down debug map:** every citizen a dot colored by activity, every faction's turf as a tint, police pressure as a heat overlay, a clickable inspector for any record.
- **Time controls:** pause, 1x, 10x, 100x, and "run 7 days."
- **Event log viewer** with filters by type, district and actor.
- **Seed control** to reproduce any run.
- **Soak test runner:** headless, runs N in-game days, outputs a summary report (population, businesses open, faction turf share, crimes per day, arrests) and fails if any invariant breaks.

### Invariants checked by soak tests

- Population stays within 85% to 110% of district capacity.
- Every citizen has a valid home or is flagged as homeless with a shelter location.
- No faction holds 100% of a district for more than 60 consecutive days in a no-player run (the city must not lock up).
- At least one crime per district per in-game day on average, and no more than 25.
- No record references a deleted id.

## Performance budget

| Item | Budget |
| --- | --- |
| Offline minute tick (all citizens) | Under 2 ms per tick at 600 citizens |
| Offline hourly event resolution | Under 8 ms, spread across frames if needed |
| Embodied NPCs at once | 40 max, 25 typical |
| Faction strategic turn | Under 50 ms, runs during the 03:00 tick behind a short fade if the player is awake |
