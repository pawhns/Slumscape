# 17. Legal life: jobs, careers, businesses and Standing

The straight ladder is a full way to play. A player can live in Port Carver as a cab driver who becomes a fleet owner, a dock worker who becomes a union steward, or a locksmith who ends up owning the security company half the city pays for alarms. Every legal path also sits next to a crime it makes easier, so the player is always choosing between the clean career and what it lets them see.

## Design goals

1. **A fully legal run reaches an endgame.** Slower money, no raids, its own milestones and its own retirement front page.
2. **Every job is a career.** Each has ranks with new tasks, better pay and a new view into the city. Nobody stays a pizza boy unless they want to.
3. **Every job is a hands-on minigame** that improves with an existing skill (`03_player_and_controls.md`). No new skills are added for jobs; seniority is tracked per job as career rank.
4. **Every job reveals something** a criminal could use, and using it puts the job at risk.
5. **Legal life is not safe from crime.** Businesses get robbed, shaken down and burned. The criminal city pushes on the straight player too.

## Standing

Standing is the legal twin of Reputation (`02_core_loops.md`): a number from 0 to 1000 in five tiers. Rep is what the street thinks of you. Standing is what landlords, banks, employers, judges and the Ledger think of you. The player has both at once, and they mostly grow independently.

| Tier | Range | Name | Opens up |
| --- | --- | --- | --- |
| 1 | 0 to 99 | Drifter | Cash day jobs: pizza, taxi nights, dock shape-up. Weekly motel rooms. No bank account |
| 2 | 100 to 299 | Worker | A Fleece Bank checking account, a lease (the garage apartment needs a reference), steady jobs, promotions to rank 2 |
| 3 | 300 to 549 | Tradesman | Licenses (hack license, locksmith license, guard card, union card), a credit card, a car loan, the Carver Arms lease, career rank 3 |
| 4 | 550 to 799 | Owner | Small business loans, buying a business without laundering the down payment, the Chamber of Commerce, career rank 4 |
| 5 | 800 to 1000 | Pillar | Mortgages, city contracts, a vendor contract at the Seaborne, a seat at Harbor Light's table, a word with the council member |

### What moves Standing

| Event | Standing |
| --- | --- |
| A shift worked on time | +2 (+1 after the 5th shift of a week; anti-grind) |
| A promotion | +25 |
| Rent or a bill paid on time | +3 |
| A business week in profit | +5 |
| A good tenant review, a donation to St. Brendan's, coaching at the Iron Pier Gym | +2 to +10 |
| Late to a shift, a customer complaint | -3 |
| Fired | -40 |
| Missed rent, a bounced check | -15 |
| Arrested | -60, and -40 more if the Ledger prints your name |
| Convicted | Standing capped at Tier 3 until a lawyer gets the record sealed (expensive, slow, a thread) |

### What Standing does for a criminal

High Standing is cover. These effects are why a criminal player keeps a day job.

- **Stop and search** chance falls by up to 40% for a well-dressed player with Tier 4+ Standing.
- **Witnesses doubt themselves.** A witness who knows you as the cab driver or the guy who fixed their lock gives a weaker description.
- **Bail** is set lower, and judges grant it more often.
- **Fronts** run by a respected owner draw fewer audits, and the bank asks fewer questions about their deposits.
- **Detectives** need more evidence points before a warrant on a Tier 5 citizen.

The tradeoff: anything that ties the player's name to a crime costs Standing hard, and a high-Standing player has more to lose in one arrest.

## The jobs

Every job uses the same structure. Ranks are earned with shifts worked well (a hidden performance score from the minigame) plus a Standing requirement. A rank-up is a scene with the boss, never a pop-up.

**Shared rules**
- Shifts are clocked in at the employer. Arriving more than 15 minutes late is a write-up. Three write-ups in 30 days is fired; the employer may rehire after 14 days at rank 1.
- Missing a shift without calling the employer from a payphone counts as two write-ups.
- Doing crime on the job (stealing from a customer's home, using a cab in a robbery) is safe only if nobody connects it to the job. If a case file links the crime to the employer, the player is fired and the employer becomes a witness.
- Each job's pay rises by rank. Tips and bonuses depend on the minigame.

### Pizza delivery (v1): Big Tony's

| Rank | Title | Pay | New tasks | New view of the city |
| --- | --- | --- | --- | --- |
| 1 | Delivery boy | $40 a shift + tips | Single orders by scooter | Doorways and front rooms |
| 2 | Driver | $55 + tips | Stacked orders (2 to 3 per run), the company hatchback | Back doors at the apartment blocks you deliver to |
| 3 | Catering runs | $75 + tips | Big orders to offices, parties and Bayview houses | Party guest lists, office layouts, rich kitchens |
| 4 | Shift manager | $110 | Run the night: assign drivers, count the drawer, deal with complaints | The cash drawer and Tony's safe; which drivers take side cash |
| 5 | Partner | A share of the second shop | Buy into a second Big Tony's location (Owner tier) | A legit business that fits a laundering front |

- **Minigame:** plan the route from the paper Carver Street Guide (2003, no GPS), keep the pizza hot (an insulated bag meter that drains on long trips), make change at the door, and stack orders well at rank 2+. Driving skill improves handling; a rough ride drops the topping meter.
- **Failure:** cold or wrecked pizzas cost tips; very late ones come out of pay. Tony forgives the first one a week.
- **Crime link:** every door logs to the notebook. A manager knows the drawer count and the safe schedule, which makes Big Tony's the easiest store robbery in the game and the one with the worst consequences.

### Night-shift taxi (v1): Carver Cab Co.

| Rank | Title | Pay | New tasks | New view |
| --- | --- | --- | --- | --- |
| 1 | Night driver | $60 + tips | Radio fares, nights only | Bars, clubs, the motel strip |
| 2 | Regular | $80 + tips | Day shifts, airport and train station runs | Travelers leaving town (empty homes for a week) |
| 3 | Licensed (hack license) | $100 + tips | Phone regulars who ask for you by name | Regulars' routines; a lawyer, a councilman's aide, a Quintero manager |
| 4 | Medallion owner | Fares minus the medallion loan | Own your cab, pick your own hours | Freedom to cruise any district at any hour as cover |
| 5 | Fleet owner | Medallion income | Buy more medallions, hire drivers, run dispatch | Every driver's radio chatter |

- **Minigame:** route from memory or the street guide, run the meter, and choose whether to talk to the passenger. Talking is a short dialogue that can raise the tip or surface a **lead** (an address and travel dates, a shipment time, a cheating spouse, a party where product sells). Silence is safe and earns less.
- **Failure:** fare jumpers (chase or let them go), drunks who throw up (cab out of service for the night), a robbery of the cab itself on a bad night.
- **Crime link:** the cab is the best getaway and delivery vehicle in the game. Using it for crime adds street heat to the cab and risks the license.

### Dock work (v1): Local 214

| Rank | Title | Pay | New tasks | New view |
| --- | --- | --- | --- | --- |
| 1 | Casual | $80 a shift if picked | Show up at the 6 AM shape-up and hope Teddy picks you; lashing and hauling | The terminal layout and the gates |
| 2 | Regular | $110 | Forklift and yard tractor; Teddy's side jobs open (chapter 16) | The yard at night, which containers sit where |
| 3 | Union card | $150 | Crane or straddle carrier (the best-paid minigame in v1) | Which boxes come off which ship, and when |
| 4 | Checker | $170 | Check seals and paperwork at the gate | The inside man's job: you decide what gets looked at |
| 5 | Steward | $200 + union influence | Speak for the members, sit in on hiring | Teddy's job, if you want it |

- **Shape-up:** getting picked at rank 1 depends on Teddy's opinion of you, which rises with work done well and favors done quietly. This is real waterfront history, and it is the first place the player feels how the Ferrantes own the docks.
- **Minigames:** lashing (twist-locks in order, a timer), forklift (pallets onto a truck without tipping), crane (swing a container onto a chassis with sway, the most skill-heavy legal minigame).
- **Crime link:** rank 4 checker is the smuggling hinge. As a checker the player can wave through their own imports, cut the inspection chance on anyone's box, or sell that service. Getting caught ends the career and brings Pruitt.
- **A-Life:** strikes shut the docks (no pay, no shifts); a new port security rule adds ID checks to the shape-up.

### Tow truck and repo (Update 1): Harbor Towing

| Rank | Title | New tasks |
| --- | --- | --- |
| 1 | Yard hand | Run the impound lot gate, release cars for fees |
| 2 | Tow driver | Parking and accident tows, the hook-up minigame |
| 3 | Repo man | Repossess cars from people behind on loans, often at night, sometimes with the owner awake |
| 4 | Lot manager | The impound lot keys, the auction list |
| 5 | Own the company | Police tow contract with the city |

- **Minigame:** back the truck up, hook and lift without scraping, and on repos, do it before the owner reaches the driveway.
- **Crime link:** teaches car theft; a tow truck takes any car, immobilizer or not; impounded cars hold their owners' stuff; the police tow contract puts you inside police business.

### Night watchman to security company (Update 1): Sentinel Guard Services

| Rank | Title | New tasks |
| --- | --- | --- |
| 1 | Watchman | Walk rounds at a warehouse, turning a watchclock key at each station on time |
| 2 | Guard (guard card) | Posts at the bank, the hospital, the casino construction site |
| 3 | Alarm installer | Install alarms in homes and stores; you set the codes |
| 4 | Supervisor | Schedule other guards, review incident reports |
| 5 | Own the company | Sell alarm and guard contracts to businesses across the city |

- **Minigame:** rounds against a clock with real attention: notice the propped door, the cut fence, the light that was on yesterday. Missed stations are write-ups; caught intruders are bonuses.
- **Crime link:** the strongest in the game. An installer knows codes and layouts. An owner knows every client's alarm. Every burglary of a client is also a hit on your company's reputation, and Szabo will notice the pattern.

### Locksmith (Update 1): Kessler Lock & Key

| Rank | Title | New tasks |
| --- | --- | --- |
| 1 | Apprentice | Cut keys at the counter |
| 2 | Lockout calls | Open locked homes and cars for owners |
| 3 | Licensed | Rekey after break-ins, install deadbolts, open safes for estates |
| 4 | Senior | Commercial jobs: stores, offices, the bank's back door |
| 5 | Own the shop | Your own shop, your own key records |

- **Minigame:** key cutting (follow the code on a duplicator), lockouts (the Lockwork minigame, legally).
- **Crime link:** every key you cut can be cut twice. Rekeying after a burglary shows you who was robbed and what they had.

### Skip tracer (Update 1): Dolan Bail Bonds

The bounty activity is a legal job.

- A bail bondsman posts skip contracts: a photo, last known address, bond amount, days left.
- **Minigame:** investigate through the living city (mail, coworkers, an ex, a bar, a phone book), then bring them in clean. Pay is 10% of the bond, more if unhurt.
- **Ranks:** rank 3 opens out-of-town skips (a bus ticket and a day trip), rank 5 opens your own bond office.
- **Crime link:** skip tracing teaches the same people-finding that mob collection and contract work use. Skips you catch can become informants.

### Bartender (Update 1): The Anchor

- **Minigame:** pour to the line, make change, cut off drunks before a fight starts, call a cab (Carver Cab pays a kickback).
- **Ranks:** barback, bartender, head bartender (the till and the keys), manager.
- **Crime link:** the bar is where people talk. Bookies take bets at the end of the bar, the poker machines pay out under the table, and dealers work the bathroom. A bartender sees all of it.

### Mechanic (Update 1): Dorsey Street Garage

- **Minigame:** diagnose by sound and look, then swap parts in first person. The same part-removal skills as the chop shop, in reverse.
- **Crime link:** the legal side of the chop shop; customers' cars sit in your bay overnight with their keys.

### Construction (Update 3): the Seaborne site

- **Minigame:** rebar tying, concrete finishing, crane signaling.
- **Ranks:** laborer, operator, foreman. The Ferrantes' concrete company supplies the job, so the foreman deals with them weekly.
- **Crime link:** the casino count room heist (Update 4) is much easier for someone who helped build the walls.

## Owning a business

At Owner Standing (or with laundered money at any tier), the player can buy and run a business for real. Every business works as a legitimate business first. Laundering is a second use of it (`07_economy.md`).

**The business loop**
1. **Buy** with clean money or a bank loan (Standing 4+). Price depends on the block's property value.
2. **Staff** it from applicants (clerks, cooks, drivers, mechanics), using the cork board (`07_economy.md`).
3. **Stock and price** it. Prices against competing A-Life businesses on the same blocks decide foot traffic.
4. **Run it hands-on** when you want: work the counter, fix a machine, take orders. Hands-on time raises business quality faster than staff do.
5. **Upgrade** it: signage, decor, equipment. Each upgrade raises quality and believable revenue.
6. **Defend** it from the city: robberies, shakedowns, health inspectors, competitors, a strike, a blackout.

| Business | Hands-on work | Legal income at quality 70 (per day) | Pressure from the city |
| --- | --- | --- | --- |
| Suds 'n' Duds Laundromat | Fix machines, empty coin boxes, refill soap | $150 to $300 | Coin box thefts, Ferrante machine "service" |
| Big Tony's second shop | Make and deliver pizzas, run the counter | $300 to $600 | Health inspector, drivers robbed |
| Carver Cab fleet | Dispatch and drive | $250 per medallion | Drivers robbed, insurance |
| Marisol's Pawn & Loan | Appraise, haggle, run the hot list | $200 to $700 | Police checks on hot goods |
| Car wash | Wash, wax, interiors | $250 to $500 | Weather, water bills |
| Kessler Lock & Key | Keys, lockouts | $200 to $400 | Customers who get robbed suspect you |
| Sentinel Guard Services | Install, patrol, contracts | $500 to $1,500 | Every client burglary hurts the brand |
| Rusty's bar (Update 3) | Bartend, book bands, stock | $400 to $1,200 | Fights, the liquor board, Vosko and Ferrante machine wars |

### Shakedowns

Any business the player owns in a block held by a faction gets a visit. A soldier asks for weekly protection.

| Choice | Result |
| --- | --- |
| Pay | Money each week; the faction leaves the business alone and protects it from others |
| Refuse | Escalation: a broken window, then a fire, then a beating. Each step is telegraphed by a visit |
| Call Szabo | Police pressure on that faction's block; the faction's relationship with you drops sharply; Standing rises |
| Hire guards | Costs wages; stops the small stuff; invites a real fight |
| Deal from strength | At Rep 3+, tell them who you are. If your Rep beats their local strength, they back off |

This is where a straight run and a criminal run meet. A legal player still has to answer the street.

## The straight run

A player who never commits a crime should still have a full game.

| Rep tier equivalent | Straight life looks like | Typical clean income per day |
| --- | --- | --- |
| Drifter | The motel, two shifts a day, eating at the diner | $60 to $150 |
| Worker | The garage apartment, one promoted job, a used car | $150 to $300 |
| Tradesman | The Carver Arms, a licensed trade, a side job | $300 to $700 |
| Owner | One or two businesses, a manager, the penthouse | $1,000 to $4,000 |
| Pillar | A business group, rental buildings, city contracts | $5,000 to $15,000 |

Straight income runs about a third of criminal income at each tier. In exchange it has no raids, no seizures and no dirty cash to launder, and its endgame is safer to keep.

**Straight milestones** (added to Long-term goals in `02_core_loops.md`):
- **Clocked in:** reach career rank 5 in any job.
- **Self-made:** own three businesses bought with clean money.
- **Pillar of Port Carver:** reach Standing 900.
- **Never touched it:** reach Owner tier without a single crime on any case file. The retire front page for this run is a feature profile in the Ledger's business section.

## Data

See `12_data_specs.md` (Jobs): `GigJobDef` gains `ranks: Array[JobRankDef]` (title, pay, tips, standing_required, shifts_required, unlocks, reveals) and `minigame: StringName`. Standing is a player stat beside Reputation with its own tuning table in `data/tuning/standing.tres`.

## Scope

| v1 | Update 1 | Update 2 | Update 3 |
| --- | --- | --- | --- |
| Standing tiers 1 to 4; pizza, taxi and dock work with all five ranks; owning the laundromat as a real business; shakedowns | Tow and repo, security company, locksmith, skip tracing, bartender, mechanic, the car wash | Landlord at scale (`06_activities.md`), the pawn shop as a business | Construction, Rusty's, Standing tier 5 and city contracts |
