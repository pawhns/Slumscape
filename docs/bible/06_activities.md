# 06. Activities

Every activity follows one template so a single set of systems (inventory, staff, heat, customers, A-Life) serves all of them:

| Part | Question it answers |
| --- | --- |
| Hands-on task | What does the player physically do? |
| Acquisition or production | Where does the value come from? |
| Channel | How does it become money? |
| Automation | How is it handed to staff later? |
| Heat signature | What evidence and attention does it create? |
| Collisions | Which other systems does it touch? (minimum two) |

Activities marked **v1** ship in Early Access. The rest arrive in updates (see `13_production_plan.md`).

---

## Product (v1): the core business

The player grows and cooks product and gets it onto the streets. This is the economic spine of the game, the Schedule I lineage. The player starts with one plant in a closet and ends as the source the whole city buys from.

**Content rule:** all products, recipes, ingredients and processes are fictional and exist only as game mechanics. No real chemistry, no real synthesis steps, no real ingredient names for cooked products. Growing uses generic gardening actions (soil, water, light, nutrients, trimming).

### Product lines

| Line | Made by | Unit | Base street price at Good quality | Unlock |
| --- | --- | --- | --- | --- |
| **Green** | Growing plants | Gram | $10 | Rep 1 |
| **Saltwater** | Cooking at a station (fictional) | Bag (1 unit) | $40 | Rep 2 |
| **Pearls** | Pressing Saltwater with a binder into pills | Pill | $18 | Rep 3 |

Base prices are tuning values in `data/tuning/product_prices.tres`. District demand and quality modify them (see `07_economy.md`).

### Quality

Every batch has quality from 0 to 100.

| Tier | Range | Price multiplier | Customer reaction |
| --- | --- | --- | --- |
| Trash | 0 to 29 | x0.4 | Complaints, chance of sick customer, rep loss |
| Street | 30 to 59 | x0.8 | Accepted by low-standard customers |
| Good | 60 to 79 | x1.0 | Standard |
| Premium | 80 to 94 | x1.4 | Referrals more likely, loyalty grows faster |
| Legendary | 95 to 100 | x2.0 | City-wide reputation, the mob takes notice |

### Green: growing

**Grow spaces**

| Space | Plants | Notes |
| --- | --- | --- |
| Bathtub (motel) / closet tent (garage apartment) | 1 / 2 | $400 kit from Wendell: tent, small lamp, 2 pots, timer |
| Bathroom grow | 4 | Needs a vent fan; humidity bonus |
| Basement room | 8 | Rowhouse basement property; needs wiring upgrade |
| Grow floor | 24 | An owned building floor; staff required to keep up |
| Warehouse | 60 | Ironside or Docks warehouse; full automation possible |

**Growth stages** (in-game days, at normal care)

| Stage | Length | Light schedule | What the player does |
| --- | --- | --- | --- |
| Seed / clone | 1 day | 18 h | Plant in soil, water lightly |
| Seedling | 2 days | 18 h | Keep moisture in band |
| Vegetative | 4 to 6 days | 18 h | Water, feed Grow formula, top or train (optional, +yield) |
| Flowering | 6 to 8 days | 12 h (the player must switch the timer) | Water, feed Bloom formula, watch for pests and smell |
| Harvest | Instant | | Cut branches with shears |
| Drying | 2 days | | Hang on a line in a dark room |
| Trimming | Player time | | Trim along each bud with scissors; staff can do it |
| Curing (optional) | 3 to 7 days | | Jar and burp daily; +1 quality per day up to +7 |

**Care factors.** Each factor has a target band. Quality is the weighted share of time each factor spent in band during vegetative and flowering, plus strain and curing bonuses.

| Factor | Weight | Visible signs out of band | Fix |
| --- | --- | --- | --- |
| Moisture | 30% | Dry: drooping leaves, pale soil. Wet: standing water, yellowing | Water carefully, add drainage |
| Light schedule | 20% | Wrong cycle stalls flowering | Turn the wall timer |
| Nutrients | 20% | Burnt leaf tips (too much), pale growth (too little) | Correct formula and dose |
| Temperature | 15% | Leaf curl from heat, slow growth from cold | Fans, AC unit, fewer lamps |
| Pests | 15% | Tiny spots, webbing on leaves (always visible for a full day before damage) | Sprayer; sticky traps prevent |

Problems are always telegraphed visually at least one in-game day before they cost quality. No hidden failure.

**Strains** (fictional): Mercer Haze (easy, average yield), Dockside Kush (heavy yield, smells strong), Low Tide OG (slow, high quality ceiling), Sour Seaborne (Rep 4, Legendary ceiling, picky about temperature). Seeds come from Wendell. At Green Thumb rank 5, the player can take clones from a mother plant and skip seed costs.

**Yield:** 20 to 60 g per plant, by pot size, lamp tier, training and strain.

**Grow heat sources:**
- **Smell** during flowering: neighbors with the Nosy trait within 15 m notice after 2 days without a carbon filter. A noticed grow becomes a rumor and eventually a tip.
- **Power:** each lamp tier draws more watts; the property's power use shows on the Enrun bill. Only a detective with an open case subpoenas power records.
- **Supply purchases:** buying more than 3 grow items at GreenGenie Hydro in a week makes the clerk suspicious (he remembers you; he can become an informant if Szabo leans on him).

### Saltwater: cooking (fictional)

- **Station:** a hot plate in the garage apartment at first (the motel has only a microwave) (smell and fire risk telegraphed), later a proper station in a rented space: mixing vessel, burner with heat dial, cooling tray, breaker.
- **Inputs:** fictional supplies bought from Wendell and later Teddy's dock contacts: **Base** (unmarked jugs), **Reagent** (sealed cans), **Binder** (a white powder in sacks). Additive brands are bought at corner stores.
- **The cook (minigame):** follow the recipe card's order. Each step asks the player to add an input while holding a drifting heat needle inside a target band for a set time. Time in band sets quality. Leaving the band lowers quality; staying far out of band for 10 seconds scorches the batch (quality capped at Trash) with a visible smoke telegraph first. Nothing explodes.
- **Batch size** scales with vessel tier: 10, 25, 60, 150 units.
- **Cook heat:** strong smell (neighbors notice faster than grows), smoke if scorched, and supply buys tracked by contacts who can be leaned on.

### Pearls: pressing

- Requires a pill press (Rep 3, bought from a contact). Load Saltwater, Binder and a dye, choose a **stamp** (anchor, crown, smiley, fish, star).
- **Stamps become brands.** Each stamp builds its own reputation with customers. A good stamp sells itself; a stamp linked to a sick customer loses value city-wide. Rivals can counterfeit a popular stamp with worse product, which damages its reputation unless the player deals with them.
- Pressing minigame: timed lever pulls. Uneven pressure breaks pills (lost product).

### Additives and effects

Additives are dropped in during the last cooking step, or mixed into Green during curing. Each adds one effect tag. Up to one additive at Chemistry rank 1 to 2, two at rank 3+.

| Additive (brand) | Effect tag | Notes |
| --- | --- | --- |
| Mr. Sleezy | Chatty | Party customers love it |
| Choke-a-Cola | Fizzy | Cheapest; young customers love it |
| Bull Rush Energy | Wired | Night-shift workers want it |
| ThermaSlim | Jittery | Some customers pay extra; others refuse |
| Snoozy Bear Tea | Mellow | Older customers, users who sleep badly |
| Hellmouth Hot Sauce | Spicy | Niche, high loyalty |
| Mama Pearl's Baby Powder | Cut | +30% yield, -20 quality. A business decision, not an effect |

Effects are fictional tags that match customer preferences. Combining two tags can create a named combo (Chatty + Wired = "Party Line") that some customers seek out. Combos are discovered, recorded in the notebook, and named by the game.

### Packaging

- Baggies (cheap, standard), jars (Green only, +5% price, bulky), blister packs (Pearls, +10%, look professional, raise suspicion if found).
- Packaging affects stop-and-search: jars and blister packs are easier for police to spot in a bag.

### Distribution channels

The central strategic choice of the early and mid game is **how product reaches the street.**

#### Channel 1: Sell it yourself (Rep 1+)

- Customers text the pager (later the phone) with orders: product, quantity, effect preference, meeting spot and time window.
- The player meets them, hands over the product, gets paid, and can count the cash.
- Customers have traits: **budget**, **preferred product**, **preferred effects**, **quality floor**, **attention** (do they notice short weight), **loyalty**, **referral chance**, **orders per week** (3 to 5), and a hidden **risk** flag (informant, undercover).
- **Free samples** recruit new customers: give one to a citizen with the User trait or a customer's referral.
- **Undercover risk** appears at Rep 2+. Telegraph: the customer asks too many questions, wants to meet somewhere new, or is a stranger with no referral. Players who sell only to referrals never meet one.
- Heat: every hand-to-hand deal is a potential witnessed crime.

#### Channel 2: The Ferrante arrangement (Rep 2+)

The mob moves product for the player. Safe, scalable and costly.

| Deal type | How it works | Player gets |
| --- | --- | --- |
| **Wholesale** | Drop product at the Rusty's back room or a fish market ice truck; Rosa's people weigh it and pay on the spot | 40% of street value, scaled by quality |
| **Consignment** | The crew sells it through their soldiers and pays out every 3 days | 60% of what they actually sold; they decide what "sold" means |
| **Standing order** | A weekly quota at a set quality floor in exchange for a better rate | 50% wholesale; missing quota costs relationship and adds interest to any debt |

**Dependency:** the game tracks what share of the player's product income goes through the Ferrantes. Above 60%, Rosa raises her cut by 5 points every two weeks. Below 30%, while the player runs their own dealers on neighboring corners, the Ferrantes start treating the player as competition (see `04_alife.md`, factions).

**The reversal:** at Rep 4, if the relationship holds, the Ferrantes stop being the player's distributor and start buying from the player as their source. The player sets the terms now. This is the emotional high point of the product arc.

**The Mercer Boys** are a second, worse buyer: they pay 30% wholesale, ask no questions, and bring street heat with them. Useful when the Ferrantes are angry.

#### Channel 3: Your own dealers (Rep 3+)

- Hire dealers from applicants introduced by contacts and referrals. Each has a cut (default 20%), skill, loyalty, ambition (1 to 3) and heat risk.
- Assign each dealer a **corner** and up to 8 customers. Set prices per product.
- Dealers need restocking (by the player or a runner) and cash collection. Uncollected cash sits with the dealer and invites skimming or robbery.
- **Corners** belong to factions or are neutral. Putting a dealer on a neutral corner is free. A faction corner must be taken or bought, and taking a Ferrante corner damages the arrangement.
- Dealers get arrested, robbed or flip. An arrested dealer can be bailed out, left to rot, or kept quiet with money.

#### Channel 4: The source (Rep 4+)

- Bulk supply contracts with other factions, including the Ferrantes after the reversal.
- Contracts specify product, weekly volume, quality floor and price. Missing delivery hurts relationship; overdelivering high quality raises it.
- Supplying both sides of a gang war is possible and extremely lucrative until one side finds out.

### Production staff (Rep 3+)

| Role | Does | Notes |
| --- | --- | --- |
| Grower | Waters, feeds, harvests, trims assigned plants | Quality capped at grower skill + 10 |
| Cook | Runs cook stations on a recipe card the player wrote | The player must have cooked that recipe once |
| Presser | Runs the pill press | Rep 3 |
| Runner | Moves supplies and product between properties and dealers | Can be stopped by police |

Staff are assigned on the property's cork board. See `07_economy.md`.

### Collisions

- Grows and cooks need **power** (Enrun), **space** (properties), **supplies** (contacts), and **staff** (cork board).
- Customers are **A-Life citizens**: they lose jobs, get arrested, move away and get sick from bad product.
- The **mob relationship** shapes distribution and turns into conflict as the player grows.
- **Smell and supply purchases** feed rumors and police cases.

---

## Gig jobs (v1: pizza and pedicab; others in updates)

Gig jobs pay little, are always legal, give clean money, and each reveals something useful. The first ones are meant to sting: a squeaking scooter horn, a paper hat, a dispatcher who insults you.

| Job | Pays per shift | What it reveals | Ships |
| --- | --- | --- | --- |
| Pizza delivery by scooter | $40 + tips | Which homes are empty, what's inside the door | v1 |
| Night-shift pedicab | $45 + tips | Overheard leads: addresses, shipments, secrets | v1 |
| Parking boot crew | $70 | Which cars sit where all night, impound lot access, very angry citizens | Update 1 |
| Night watchman | $50 | The warehouse layout, guard rounds, codes | Update 1 |
| Locksmith apprentice | $70 | Copies of customers' keys | Update 1 |
| Dock day labor | $80 | Ship schedules, which containers matter | v1 (optional) |

### Pizza delivery (v1)

- Clock in at Big Tony's. Orders print on a ticket: address, items, deadline (30 in-game minutes).
- Ride the scooter, find the door, knock, hand over, collect. Late delivery means no tip; very late means it comes out of your pay.
- At each door the player sees a slice of the interior and the occupant. The notebook logs it: "2B Kessler: TV, stereo, lives alone, works nights."
- Tips scale with speed and the customer's wealth.

### Night-shift pedicab (v1)

The taxi job, without a car. **Carver Pedicab Co.** rents bicycle rickshaws out of a garage under the Harbor Expressway. The city licensed them in 2001 to bring "a European feel" to the Old Harbor bar strip and to shuttle visitors past the casino construction site. Nobody local takes one sober.

- Clock in with Dispatcher Lou, who runs the pedicabs over a walkie-talkie from a folding chair. Fares wave you down on the bar strip (Front Street, Water Street) or Lou calls them in.
- Pedal them where they want to go: the passenger sits behind you, so you hear everything and see nothing. Hills (the Post Road up toward downtown, the Gilman Bridge) cost stamina; a full shift is real cardio and burns fuel (`15_body_food_training.md`).
- Passengers talk. Every few fares, one drops a **lead**: a rich passenger's address and travel dates, a shipment time at the docks, a cheating spouse (blackmail), a party where product sells.
- **Pay:** a flat rate per fare plus tips. Tips scale with speed, a smooth ride, and not being recognized. Drunk passengers tip big and sometimes throw up.
- **Cover:** the pedicab is the player's legal cover vehicle. It has a locking seat box (40 L), and cops wave pedicabs through the bar strip. Stuffing product in it is tempting; a search of a pedicab during a stop finds it.
- **Humiliation, by design:** the Carver Pedicab Co. vest, a bicycle bell, Lou's nicknames ("Legs"), and Bayview kids yelling "mush!" from the sidewalk.

---

## Mugging (v1)

- Pick a target. Wealth cues are visible: watch, shoes, briefcase, a fat wallet bulge.
- Approach (stealth or casual), then confront with the Talk key: "Wallet. Now." The target reacts by temperament.
- Fast cash, phones, keys (which open their home and car: a mugging can start a burglary). High witness risk; victims remember faces in good light.
- Heat: high street heat for the block; muggings in a block raise its crime index quickly.

---

## Burglary (v1)

The immersive sim showcase.

- **Targets** are real citizen homes and businesses. Each has a schedule, occupancy state, entry points, security and loot.
- **Casing:** watch from outside to learn the schedule (logged in the notebook). Pizza and pedicab jobs reveal interiors.
- **Entry points:** front door, back door, windows (each floor), fire escape, basement, a pet door, the garage. Keys on hooks, under mats or copied by a locksmith.
- **Occupancy:** Empty, Asleep, Awake (see `05_npc_ai.md`). Occupied homes are harder and pay with things empty homes never have: wallets, car keys on the hook, personal documents for blackmail.
- **Security:** none, alarm sticker (sometimes fake), real alarm with a keypad and a 30-second entry delay, a dog, motion lights, a nosy neighbor.
- **Loot** has weight and volume and must physically leave the building. Electronics, jewelry, cash in drawers, guns in closets, product in some homes, an iPlod in every third suburban home.
- **Hot goods:** stolen items are tagged hot for 5 in-game days. Fencing hot goods pays less and risks a trace.
- **2 + 1 rule:** every hand-built burglary target has at least two approaches plus one route found by exploring (a loose basement window, a key in the doghouse).

---

## Store robbery (v1)

Push-your-luck under a visible clock.

1. Enter, read the clerk (temperament tells), the cameras, the layout.
2. Start the robbery with the Talk key while threatening (a weapon in hand or a convincing bluff). The clerk reacts by temperament.
3. If an alarm is triggered, the watch shows a **police countdown** set by the district's response time (Mercer Flats 120 s, the Docks 150 s).
4. The register opens in 4 to 8 seconds. The safe takes longer (by tier). The back room holds the real stash. Every extra grab trades time for cash.
5. Leave, lose descriptions, change clothes.

### Security tiers

| Tier | New rule | How to beat it | Example store |
| --- | --- | --- | --- |
| 1 | A lone clerk | Speed | Lucky's Mart at night |
| 2 | A camera recording to a VHS tape in the back room | Steal the tape, or wear a disguise | Gas station |
| 3 | A silent alarm under the counter | Keep the clerk's hands visible | Liquor store |
| 4 | An armed clerk | Read the temperament, or come in from the back | Check cashing |
| 5 | A guard and a time-locked safe | A real plan: inside help, timing, a distraction | Jewelry store (Update 2) |

Robbing a store bumps its whole chain up one tier for 7 in-game days. A store robbed too often may close (A-Life), taking its jobs and customers with it.

---

## Fencing (v1)

- Marisol buys stolen goods at 30 to 40% of value, less for hot goods.
- Appraisal minigame: spot fakes (a watch with the wrong font), test gold with acid, check serial numbers against her "hot list."
- Later, owning the pawn shop lets the player set prices, sell to walk-in customers, and launder through sales.

---

## Updates: later activities

These are designed now so v1 systems support them, and built later.

### Car stripping and the chop shop (Update 1)

The player never drives off in a car. The work is stripping cars where they park and sourcing cars for crews who move them.

- **Stripping on the street:** break in (`03_player_and_controls.md`), then pull the stereo, airbags, rims or the battery. Every part is a timed first-person job with growing risk the longer you stay; parts go to Ironside Salvage or Marisol.
- **Order sheets:** chop shop buyers post weekly parts orders. Each model has a parts list. The player hunts specific models where they park on schedules (the boot crew job shows where cars sit all night).
- **Whole cars:** the player finds the car, gets the keys (from a mugging, a burglary key hook, a valet stand), and sells the location and keys to Ironside Salvage's drivers, or (Rep 4+) hands them to their own driver. Export through dock containers.

### Mob collection (Update 1, Rep 3)

- Rosa gives the player a debtor list from the A-Life debtor pool.
- Each debtor has a hidden **pressure point** found by snooping: the car they love, the bar they drink at, the secret their partner doesn't know.
- Collection uses a **pressure dial**: talk, threaten, take property. Too little and they stall; too much and they flee town or call the police. Finding the pressure point first widens the sweet spot.
- The player keeps 15% of what they collect. Debtors can become informants, customers or enemies.

### Bounties (Update 1, Rep 3)

- A bail bondsman posts skip contracts: a photo, last known address, bond amount, deadline in days.
- Investigate through the living city: mail, coworkers, an ex, a bar. Bring them in clean for a bonus. Pay is 10% of the bond, nothing on failure.

### Protection and turf (Update 2)

- Turf is earned by taking it from a faction. Businesses in held blocks pay weekly; the player chooses how hard to lean. Protected businesses become safe houses, informants and laundering partners. Rivals raid businesses the player protects.

### Lending (Update 2, Rep 4)

- The player becomes the loan shark: set rates and terms, collect or send collectors. Mirrors the debt the player started with.

### Counterfeiting (Update 3)

- A printer, paper, ink and an aging process. Bill quality determines how often a passer gets caught. Federal attention builds slowly.

### Bootlegs (Update 1)

- CD and DVD burner towers in a back room, printed covers, sellers at swap meets. Low risk, low margin, teaches automation.

### Gambling (Update 3)

- Back-room card games where the player deals and can cheat, fixed poker machines placed in bars, a sports book run over payphones.

### Smuggling (Update 3)

- Ship schedules, containers, a fishing boat, the Pier 9 outfall at low tide. Moves contraband in and stolen cars out.

### Contract hits (Update 4, Rep 5)

- A contract board offered by factions: a target, their routine, a deadline, a bonus for making it look like an accident.
- Approaches use the same world systems as burglary (schedules, access, light, noise). Accident options are environmental set pieces built per contract (a loose balcony rail, a falling sign) and resolved off-screen, never graphic.
- Every contract has heavy heat and faction consequences. Notoriety grows with witnesses.

### Heists (Update 4, Rep 5)

- Four to six hand-built set pieces: an armored car, the casino count room, a federal evidence lockup, a Bayview mansion during a party.
- A planning phase: scout, buy tools, recruit crew from staff, choose an approach.
- Heists permanently change the place they hit.

### Landlord (Update 2, Rep 4 to 5)

- Buy residential buildings with existing A-Life tenants. Set rents. Collect weekly or let a building manager do it.
- Tenants behind on rent: evict, wait, or make a deal (a unit becomes a stash or grow room). Evicted tenants move to cheaper blocks.
- Owned buildings hold grow floors, stash units and safe houses. Raising rents changes the block (see `04_alife.md`, development spread).
