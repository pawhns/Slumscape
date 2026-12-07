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

## Legal jobs (v1: pizza, taxi, dock work)

Legal jobs pay less, are always clean, and each reveals something a criminal can use. Each one is a five-rank career with its own minigame. Full design, ranks, Standing and owning businesses are in `17_legal_life.md`.

| Job | Rank 1 pay per shift | What it reveals | Ships |
| --- | --- | --- | --- |
| Pizza delivery (Big Tony's) | $40 + tips | Which homes are empty, what's inside the door | v1 |
| Night-shift taxi (Carver Cab) | $60 + tips | Overheard leads: addresses, shipments, secrets | v1 |
| Dock work (Local 214) | $80 if picked | Ship schedules, the yard, which containers matter | v1 |
| Tow truck and repo | $90 | Car theft skill, impound lot access | Update 1 |
| Night watchman to security company | $50 | Layouts, guard rounds, alarm codes | Update 1 |
| Locksmith | $70 | Copies of customers' keys | Update 1 |
| Skip tracer | 10% of the bond | People-finding | Update 1 |
| Bartender, mechanic | $50, $70 | Gossip; cars and keys overnight | Update 1 |
| Construction at the Seaborne | $120 | The casino's walls, from inside | Update 3 |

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
- **Casing:** watch from outside to learn the schedule (logged in the notebook). Pizza and taxi jobs reveal interiors.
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

These are designed now so v1 systems support them, and built later. Each one follows the activity template at the top of this chapter and has its own internal progression, so a player can specialize in it from first try to mastery. Legal jobs and careers are in `17_legal_life.md`.

### Pickpocketing (Update 1, Rep 1)

- **Fantasy:** the quiet thief in a crowd. No weapon, no confrontation.
- **Hands-on:** walk close behind a target in a crowd (bus stops, the fish market at 5 AM, the casino line). A pocket view opens: the hand moves toward a wallet, a watch or a key ring while the target's awareness meter rises with every jostle. Pulling too fast or too long spikes it.
- **Progression:** rank up through Stealth. Rank 2 lifts keys without the target noticing for an hour, rank 4 swaps a wallet for a dummy so the theft is found later, rank 5 works a target while talking to them.
- **Money:** small cash, but keys and ID matter more. A lifted key ring starts a burglary or a car theft on the target's schedule.
- **Risk and heat:** a caught lift is a shout and a chase. Crowds mean witnesses, but they also mean cover.
- **Automation:** recruit a pickpocket crew at Rep 3 (staff role) to work crowds; they bring back keys and IDs for the cork board.
- **Collisions:** burglary (keys), blackmail (IDs and photos in wallets), A-Life (victims change locks and report).

### Car theft and chop shop (Update 1)

- **Fantasy:** knowing every car in the city and what it is worth in pieces.
- **Hands-on:** specific models park in specific places on schedules. Methods: slim jim and hot-wire, stolen keys (pickpocketing, burglary), the tow truck. Newer cars have immobilizers and need keys or the tow.
- **Order sheets:** Duffy Bros. and independent shops post weekly parts orders. Each model has a parts list. The player hunts specific models to fill orders, and some orders name a car seen only in Bayview on Sundays.
- **Stripping:** first person in a rented bay: unbolting doors, pulling the radio, removing seats, cutting the catalytic converter. Parts pay more than the whole car but take shop time.
- **Export:** whole cars go into dock containers through Kevin Duffy (chapter 16). Less money per car, less work, and federal attention per box.
- **Progression:** a chop shop property (a garage bay, then a full shop), better tools (air wrench, plasma cutter), a VIN plate swap at Rep 4 to sell whole cars locally as clean.
- **Risk and heat:** stolen cars are reported within hours; driving one past a patrol is a pursuit. Parts are traced only if the player sells to a shop with a cop customer.
- **Automation:** thieves and strippers as staff; the player picks orders and keeps the cork board full.
- **Collisions:** the mechanic job, the tow job, the dock export, A-Life citizens buying new cars (new targets) and losing theirs (insurance claims, anger).

### Bootlegs (Update 1, Rep 1)

- **Fantasy:** a back room full of burner towers and the sound of discs spinning. Very 2003.
- **Hands-on:** load blank CDs and DVDs into a tower, feed it a source disc, print and cut covers on a color printer, shrink-wrap with a heat gun. Quality depends on the source and the print.
- **Money:** $3 to $8 a disc through swap meet sellers, bodegas, barbershops and the player's own table at the Sunday swap meet.
- **Progression:** one tower in the motel, then a room of towers; screener sources from a cinema projectionist contact; bulk orders from the Vosko crew.
- **Risk and heat:** very low street heat; an industry investigator event can raid a big operation.
- **Automation:** the first activity that fully runs on staff. It teaches the cork board before product does.
- **Collisions:** the overseas catalog (Goods), fronts (a video store), the swap meet economy.

### Mob collection (Update 1, Rep 3)

- **Fantasy:** the guy the Ferrantes send. Fear used carefully.
- **Hands-on:** Rosa gives the player a debtor list from the A-Life debtor pool. Each debtor has a hidden **pressure point** found by snooping: the car they love, the bar they drink at, the secret their partner doesn't know.
- **The pressure dial:** talk, threaten, take property. Too little and they stall; too much and they flee town or call the police. Finding the pressure point first widens the sweet spot.
- **Money:** 15% of what the player collects; bonuses for hard cases.
- **Progression:** bigger debtors (a bar owner, a councilman's brother-in-law), then a collection crew of the player's own, then the player's own book (Lending).
- **Risk and heat:** a debtor who calls the police becomes a witness; a debtor who flees takes the money with them.
- **Collisions:** debtors can become informants, customers, staff or enemies; skip tracing uses the same people-finding.

### Protection and turf (Update 2)

- **Fantasy:** the block is yours and everyone on it knows it.
- **Hands-on:** turf is earned by taking it from a faction: push their dealers out, win the fights, or buy the corner. Businesses in held blocks are visited and offered protection.
- **The lean:** for each business the player sets how hard to lean (a weekly price). Light protection keeps owners loyal; heavy protection pays more and pushes businesses toward closing (A-Life health).
- **What protection buys:** protected businesses become safe houses, informants, laundering partners and places to stash product.
- **Duties:** the player must actually protect. When a protected store is robbed by someone else, the player has days to find the robber, or the owner stops paying and talks.
- **Risk and heat:** rivals raid protected businesses; owners who feel squeezed call Szabo.
- **Collisions:** the shakedown system in `17_legal_life.md` from the other side; A-Life business health; faction turf.

### Lending (Update 2, Rep 4)

- **Fantasy:** the player becomes Rosa.
- **Hands-on:** borrowers come through contacts and bars. The player sets amount, weekly interest (the vig) and terms, then collects or sends collectors.
- **The decision:** high interest earns more until borrowers default, flee or go to the police. A borrower who cannot pay can pay in other ways: a key, a favor, a unit in their building.
- **Progression:** a bigger book, collectors on staff, lending to businesses (which can end in the player owning them).
- **Collisions:** mirrors the debt the player started with; A-Life Debtor trait; collection; landlord.

### Blackmail (Update 2, Rep 2)

- **Fantasy:** knowing something about someone who has a lot to lose.
- **Sources:** taxi leads, documents and photos from burglary, a pickpocketed wallet, a disposable camera and a long lens, gossip from the bartender job.
- **Hands-on:** build a **file** in the notebook: at least two pieces of proof. Then make the approach (a letter, a phone call, a meeting). The target's response depends on what they stand to lose and their traits: pay, negotiate, run, call the police, or send someone after you.
- **Money and favors:** blackmail pays in cash or in favors (a councilman kills a zoning change, a cop loses a file, a bank manager approves a loan).
- **Risk and heat:** every target is a potential enemy forever; asking for too much too often pushes them to desperate moves.
- **Collisions:** Standing (exposure ruins your own if traced), detectives (a cop under blackmail can make a case go away), factions.

### Insurance jobs (Update 2, Rep 3)

- **Fantasy:** the failing business owner who needs a fire.
- **Source:** A-Life businesses with health under 20 and a desperate owner sometimes ask around. The offer reaches the player through Marisol or the bartender.
- **Hands-on:** case the building at night, make sure nobody is inside (the job fails and becomes a different, much worse case if anyone is), make it look like an accident (an old space heater, bad wiring), and be gone before the fire is seen.
- **Money:** a cut of the payout, paid weeks later after the claim clears. The owner may stiff you or talk to the insurance investigator.
- **Risk and heat:** an arson investigator visits every fire; a fire that looks set opens a case on the owner, who may name the player.
- **Consequences:** the building stays burned until someone buys and rebuilds it (A-Life). Neighboring blocks lose value. The Ledger runs the story.

### Gambling (Update 3)

- **Fantasy:** the house always wins, and you are the house.
- **Hands-on:** three businesses with their own minigames:
  - **Back-room card games:** host a game in a bar's back room, deal, and optionally cheat with a marked deck or a dealer signal. Getting caught cheating at your own table ends the game and starts a fight.
  - **Poker machines:** place "for amusement only" video poker machines in bars, pay winners under the table, collect the cash weekly. Bars already have Ferrante or Vosko machines, so placing yours is a turf move.
  - **Sports book:** take bets by payphone and pager, set the line, and manage exposure so one big game doesn't break you. Lay off risk to the Ferrantes for a cut.
- **Progression:** one table, then a weekly game with high rollers, then a machine route, then a book with runners.
- **Risk and heat:** vice squad raids; losing bettors who can't pay become debtors (collection); a casino opening (day 212) cuts demand for back-room games and raises demand for loans.

### Counterfeiting (Update 3)

- **Fantasy:** making money, literally.
- **Hands-on:** print on a press with paper and inks from the overseas catalog (Paper section), cut, then age the bills (crumple, stain, wash). Bill quality sets how often a passer gets caught. Everything is abstracted into fictional steps.
- **Passing:** sell bills wholesale at 30% of face to passers, or pass them yourself at busy stores at night, one bill at a time, buying cheap items for change.
- **Risk and heat:** federal attention builds slowly with every caught bill. Serial patterns let the feds connect bills to one source.
- **Progression:** better plates, better paper, a network of passers out of town.

### Smuggling (v1 core, expanded in updates)

Smuggling is the spine of the city's crime. Full design in `16_smuggling_and_rackets.md`. In short:

- **Rep 1:** cigarette runs off Merle Dawkins's van, sold to corner stores and bars; swag bought in Rusty's back room and resold.
- **Rep 2:** dock day labor with Teddy's side jobs; the Ferrante dock tax on anything the player imports.
- **Rep 3:** the overseas catalog (the Book) through Desmond Hollis; cargo theft from the container yard; car export for Duffy Bros. (Update 1).
- **Rep 4:** the player's own import slot; boat runs to the Pier 9 outfall (Update 3); Ines Quintero's offer.
- **Rep 5:** control the waterfront and set the dock tax (Update 4).

### Contract hits (Update 4, Rep 5)

- A contract board offered by factions: a target, their routine, a deadline, a bonus for making it look like an accident.
- Approaches use the same world systems as burglary (schedules, access, light, noise). Accident options are environmental set pieces built per contract (a loose balcony rail, a falling sign) and resolved off-screen, never graphic.
- Refusing is always allowed and costs relationship with the faction that asked. Some contracts can be turned around: warn the target, fake the job, and gain a hidden ally.
- Every contract has heavy heat and faction consequences. Notoriety grows with witnesses. The dead stay dead in the A-Life sim, so every contract removes a person from the city permanently.

### Heists (Update 4, Rep 5)

- Four to six hand-built set pieces: an armored car, the Seaborne count room, a federal evidence lockup, a Bayview mansion during a party, the Fleece Bank vault on a holiday weekend.
- **Planning phase:** scout, buy tools, recruit crew from staff (each crew member's skill, loyalty and heat risk matter), choose an approach, and gather inside knowledge. Legal jobs feed heists directly: a guard post, an alarm install, the construction crew, a catering run.
- **Execution:** first person, with the same systems as every other crime. Plans break; the crew reacts by their stats.
- **Aftermath:** the take is hot and big, so laundering it is its own problem. Heists permanently change the place they hit.

### Landlord (Update 2, Rep 4 to 5 or Standing 4 to 5)

Landlord is legal and criminal at once. The legal side is in `17_legal_life.md`.

- Buy residential buildings with existing A-Life tenants. Set rents. Collect weekly in person (knock on doors, hear excuses) or let a building manager do it.
- Fix things or don't: repairs keep tenants and Standing; neglect raises profit and drives the block down.
- Tenants behind on rent: evict, wait, or make a deal (a unit becomes a stash or grow room). Evicted tenants move to cheaper blocks.
- Owned buildings hold grow floors, stash units and safe houses. Raising rents changes the block (see `04_alife.md`, development spread). Mrs. Okafor's building is the emotional test of this path.
