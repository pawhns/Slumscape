# 02. Core loops and progression

## The three nested loops

| Loop | Length | What happens | Feeling |
| --- | --- | --- | --- |
| Moment | 30 seconds to 3 minutes | A hands-on task: tending plants, cooking a batch, bagging, picking a lock, a tense handoff, sneaking past a dog | Tactile focus, small mastery |
| Day | One in-game day, 24 real minutes | Check the pager, tend the grow, fill orders, run one job, restock, pay what's due, sleep | Juggling, planning, relief at bedtime |
| Week | About 3 real hours | Harvest, expand a grow, buy property, hire, take a corner, survive a crackdown, pay rent | Growth, pressure, pride |

## The money loop

```
Buy supplies -> Grow or cook product -> Sell (yourself, the mob, or your dealers)
     ^                                              |
     |                                              v
 Expand (space, staff, gear) <- Launder dirty cash into clean money
```

Production and sales generate heat. Laundering and expansion are where the player spends to scale and to bleed heat off. Every other activity (burglary, robbery, gig jobs, collection) feeds this loop with cash, tools, information or space.

## Time

- **1 in-game minute = 1 real second.** One in-game day is 24 real minutes.
- Sleeping fast-forwards to a chosen hour (max 10 in-game hours). While sleeping, the A-Life simulation resolves offline at its normal hourly rate.
- **Forced day end at 04:00:** if the player is still awake at 04:00, they get a stamina penalty until they sleep. This creates a natural session stop point without forcing a save.
- The week starts Monday. **Rent is due Sunday at 18:00.**

### Day structure

| Time | City state | Player focus |
| --- | --- | --- |
| 06:00 to 10:00 | Commuters, suppliers open, police shift change at 07:00 | Restock supplies, water plants, tend production |
| 10:00 to 18:00 | Homes empty during work hours, stores busy | Burglary, fencing, legal jobs, managing fronts |
| 18:00 to 23:00 | Peak customer demand, bars busy, people home | Selling, deliveries, taxi shift, social jobs |
| 23:00 to 04:00 | Patrols thin out, docks active, bars close at 02:00 | Car theft, store robbery, smuggling, night burglary of sleeping homes |

## Two ladders

The player climbs both at once. They feed each other. Street crime is measured by **Reputation**; legal life is measured by **Standing** (`17_legal_life.md`). A player can climb one, the other, or both, and every combination is a supported way to play.

| Stage | Street ladder | Straight ladder | How they connect |
| --- | --- | --- | --- |
| Rep 1 / Drifter | Muggings, burglary of empty homes, a two-plant closet grow, selling small bags yourself, cigarette runs and swag | Pizza delivery by scooter, night-shift taxi, dock shape-up | Deliveries and fares show which homes are empty and who carries cash |
| Rep 2 / Worker | A real grow room and a stove cook, selling to regulars, wholesaling to the Ferrante family, fencing, store robbery, side jobs on the docks | Promotions: catering runs, day cabs, forklift on the docks; tow and repo, night watchman, locksmith apprentice | Repo teaches car theft; the watchman job opens the warehouse you later rob or rent |
| Rep 3 / Tradesman | Mob collection jobs, protection, your first dealers on your own corners, the overseas catalog, cargo theft | Licensed trades: hack license, union card, alarm installer, skip tracer | Both hunt people through the living city |
| Rep 4 / Owner | Become the source: bulk production, your own imports through the port, selling to other crews, lending money | Owning businesses (laundromat, a cab medallion, the pawn shop, a security company) and running them well | Fronts launder the supply money and hide production space |
| Rep 5 / Pillar | Heists, contract hits, lieutenants running districts, control of the waterfront | Landlord, a business group, city contracts, a seat at Harbor Light's table | Owned buildings hold stash units, grow floors and safe houses |

**Design rule:** every straight job doubles as reconnaissance for a crime.

## Ways to live

Each path below is playable from the motel to the endgame, with its own hands-on work, its own progression and its own milestone. Most players mix two or three. Product stays the most profitable path; the others are full alternatives, never filler.

| Path | Core activities | Hands-on fantasy | Endgame | Milestone |
| --- | --- | --- | --- | --- |
| **The Producer** | Grow, cook, press; distribution channels; dealers | The craft of a perfect batch | The source the whole city buys from | The source |
| **The Smuggler** | Cigarettes, swag, dock side jobs, the Book, imports, boat runs | Knowing the ship schedule and the gaps in it | Control of the waterfront and the dock tax | Own the docks (new) |
| **The Thief** | Pickpocketing, burglary, car theft, store robbery, fencing, heists | Getting in and out unseen | The Seaborne count room | Clean sweep (new): finish every heist |
| **The Muscle** | Mugging, collection, protection, lending | Pressure used carefully | Running a district's protection and the biggest loan book in the city | Run a district |
| **The Hitman** | Messages, street work, faction contracts, high-profile jobs, the book | The professional nobody notices | The broker who decides who in Port Carver dies | Unsolved (new): 10 contracts with no case closed against you |
| **The Operator** | Bootlegs, gambling, counterfeiting, blackmail, insurance jobs | Working the angles | A book, a machine route and a file on every powerful person | Everyone owes you (new): 10 people in your book or your files at once |
| **The Straight** | Jobs, careers, businesses, landlord | Rising by the rules in a city that doesn't have many | A business group and Pillar Standing | Pillar of Port Carver, Never touched it |
| **The Tycoon** | Fronts, laundering, properties, landlord, both ladders | Turning dirty money into a respectable name | Rep 5 and Standing 5 at once | Walk away clean |

Every path has to pass the Interesting decisions checklist below, and every path's activities collide with at least two other paths (a thief's keys feed a blackmailer, a straight cab driver's leads feed a smuggler). A shift is always a choice between earning clean money and noticing what to steal later.

## Reputation

Reputation is a single number, 0 to 1000, split into five tiers. It rises from successful sales, jobs, paid debts, held turf and product quality. It falls from arrests, unpaid debts, lost turf, and bad product.

| Tier | Range | Name | Opens up |
| --- | --- | --- | --- |
| Rep 1 | 0 to 99 | Nobody | Petty crime, Sully's message jobs, gig jobs, Wendell, Big Nero, Lou, Marisol (buy-only) |
| Rep 2 | 100 to 299 | Hustler | Grow room gear, cooking station, Ferrante wholesale, fencing, odd jobs, Docks contacts |
| Rep 3 | 300 to 549 | Muscle | Mob collection, hiring dealers, protection, a street nickname |
| Rep 4 | 550 to 799 | Supplier | Bulk supply deals, lending, fronts at scale, other crews as buyers |
| Rep 5 | 800 to 1000 | Kingpin | Heists, contract hits, whole buildings, lieutenants |

**Rules:**
- Every district is open from the start. What is gated is access: which contacts deal with you, what suppliers sell you, who opens the door.
- Dropping below a tier's floor for 3 in-game days demotes you. Contacts stop answering until you earn it back.
- Reputation gains have diminishing returns per activity type per week (see Anti-grind), so variety climbs faster than repetition.

### Reputation sources (starting tuning)

| Event | Rep |
| --- | --- |
| Completed customer sale | +1 (+2 if product quality 70+) |
| Wholesale batch accepted by the Ferrantes | +5 per 100 g equivalent |
| Debt payment on time | +15 |
| Paying off the starting debt | +60 (one time) |
| Successful burglary | +3 to +10 by loot value |
| Successful store robbery | +8 to +25 by tier |
| Corner taken from a rival | +40 |
| Arrest | -40 |
| Customer gets sick from bad product | -10 |
| Missed debt payment | -30 |
| Corner lost | -40 |

## Long-term goals

There is no ending. The game tracks optional milestones the player can chase in any order. Nothing ends the save unless the player chooses to **retire**, which prints a final front page of the Carver Ledger written from the sim's event log about the player.

- **Debt free:** pay off the starting $8,000.
- **Green thumb:** harvest a crop of quality 90+.
- **The source:** supply product to two other crews at once.
- **Own the block:** buy every building on one street.
- **Run a district:** hold all its corners for a full in-game month.
- **Topple a faction:** take a rival's last property or lieutenant.
- **Unsolved:** complete 10 contracts with no case closed against you.
- **Own the docks:** set the dock tax for a full in-game month.
- **Clean sweep:** complete every heist.
- **Everyone owes you:** hold 10 people at once as borrowers or blackmail files.
- **Clocked in:** reach career rank 5 in any legal job.
- **Pillar of Port Carver:** reach Standing 900.
- **Never touched it:** reach Owner Standing without a crime on any case file.
- **Walk away clean:** pay every debt, keep a low case file, launder $250,000, and retire.

## Income curve

Income roughly triples each tier while costs climb with it, keeping the next goal in sight and just out of reach.

| Tier | Typical take per in-game day | Next big purchase |
| --- | --- | --- |
| Rep 1 | $80 to $250 | Weekly motel rent $95; the $8,000 debt; first grow tent $400 |
| Rep 2 | $500 to $1,500 | Rowhouse basement $12,000 |
| Rep 3 | $2,000 to $5,000 | Laundromat $25,000 or a second grow property |
| Rep 4 | $10,000 to $25,000 | Warehouse lab $110,000 |
| Rep 5 | $40,000 and up | Apartment buildings $250,000 to $450,000 |

## Anti-grind

- Each activity type has a **weekly saturation** counter. After the 5th instance in a week, rep from that type halves; after the 10th, it quarters. Money is not affected.
- Robbing a store bumps its whole chain up a security tier for 7 in-game days.
- Selling too much in one district floods demand and drops prices there (see `07_economy.md`).

## Interesting decisions checklist

Every new system must offer at least one recurring decision that passes this test:

| Question | Example: where to sell tonight |
| --- | --- |
| Is there a real tradeoff? | Higher prices in hot districts vs more patrols |
| Does the situation change the best answer? | A rival got arrested on Kessler; that block is wide open tonight |
| Can different playstyles choose differently? | Cautious players wholesale to the mob, bold players sell themselves |
| Does it persist? | District heat lasts days |
| Does the player have enough information? | Scanner chatter, customer texts, heat bars |
| Is there feedback? | The radio talks about it in the morning |
