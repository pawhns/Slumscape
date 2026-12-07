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

The player climbs both at once. They feed each other.

| Stage | Street ladder | Straight ladder | How they connect |
| --- | --- | --- | --- |
| Rep 1: Nobody | Muggings, burglary of empty homes, a two-plant closet grow, selling small bags yourself, cigarette runs and swag | Pizza delivery by scooter, night-shift taxi | Deliveries and fares show which homes are empty and who carries cash |
| Rep 2: Hustler | A real grow room and a stove cook, selling to regulars, wholesaling to the Ferrante family, fencing, store robbery, side jobs on the docks | Tow truck and repo, night watchman, locksmith apprentice | Repo teaches car theft; the watchman job opens the warehouse you later rob or rent |
| Rep 3: Muscle | Mob collection jobs, protection, your first dealers on your own corners, the overseas catalog, cargo theft | Skip tracing for a bail bondsman | Both hunt people through the living city |
| Rep 4: Supplier | Become the source: bulk production, your own imports through the port, selling to other crews, lending money | Owning fronts (laundromat, pawn shop, car wash) and running them well | Fronts launder the supply money and hide production space |
| Rep 5: Kingpin | Heists, contract hits, lieutenants running districts, control of the waterfront | Landlord: buildings full of tenants, a nightclub, a car lot | Owned buildings hold stash units, grow floors and safe houses |

**Design rule:** every straight job doubles as reconnaissance for a crime. A shift is always a choice between earning clean money and noticing what to steal later.

## Reputation

Reputation is a single number, 0 to 1000, split into five tiers. It rises from successful sales, jobs, paid debts, held turf and product quality. It falls from arrests, unpaid debts, lost turf, and bad product.

| Tier | Range | Name | Opens up |
| --- | --- | --- | --- |
| Rep 1 | 0 to 99 | Nobody | Petty crime, gig jobs, Wendell, Big Tony, Lou, Marisol (buy-only) |
| Rep 2 | 100 to 299 | Hustler | Grow room gear, cooking station, Ferrante wholesale, fencing, odd jobs, Docks contacts |
| Rep 3 | 300 to 549 | Muscle | Mob collection, bounties, hiring dealers, protection, a street nickname |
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
