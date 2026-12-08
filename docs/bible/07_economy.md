# 07. Economy, properties and staff

All numbers here are starting tuning values. They live in `data/tuning/` resources and will change in playtesting.

## Two kinds of money

| | Dirty cash | Clean money |
| --- | --- | --- |
| Comes from | Every crime and product sale | Legal wages, laundered cash, legitimate business revenue |
| Where it lives | Physical stacks in pockets, bags, stashes and safes | Fleece Bank account |
| Can buy | Supplies, street goods, bribes, criminal staff wages, cheap rent | Property, legal vehicles, business licenses, lawyers, upscale rent |
| Risks | Stolen by rivals, seized in raids, lost on arrest | Audits if it grows faster than believable income |

Spending large amounts of dirty cash in the legal world (a $9,000 car paid in twenties) adds case file evidence. Depositing more than $10,000 cash at once gets reported; repeated deposits just under $10,000 also add evidence.

### Physical cash

- Cash is an item: rubber-banded stacks of $100, $500 and $1,000. A duffel full of cash is heavy (1 kg per ~$10,000 in twenties).
- Stashes are containers: under a floorboard, behind a vent, in a wall safe. Each has a capacity and a search difficulty for police and rivals.

## Laundering

Laundering moves dirty cash into clean money through fronts. It has three steps the player sees as three actions:

1. **Place:** put dirty cash into a front's daily takings (physically drop it in the front's office safe).
2. **Move:** the front's books show it as revenue; money moves between the player's businesses (a cork board action at Rep 4+, which reduces audit risk).
3. **Spend:** the clean money arrives in the Fleece Bank account next morning.

### Front capacity

A front can only launder what it could believably earn. **Believable revenue rises when the front is actually run well:** clean machines, stocked shelves, good service, foot traffic. The legal minigame feeds the criminal one.

| Front | Price (clean) | Base daily laundering cap | Fee | Unlock |
| --- | --- | --- | --- | --- |
| Suds 'n' Duds Laundromat | $25,000 | $800 | 10% | Rep 3 (v1) |
| Marisol's Pawn & Loan | $60,000 (after her thread) | $2,500 | 15% | Rep 3 |
| Car wash | $45,000 | $1,800 | 12% | Update 1 |
| Rusty's bar | $150,000 | $4,000 | 12% | Update 3 |
| The Seaborne casino (VIP account) | Relationship-gated | $20,000 | 20% | Update 4 |

- Front quality (0 to 100) multiplies the cap from x0.5 to x1.5.
- Laundering above 120% of a front's believable revenue for 3 days triggers an **audit**: a letter arrives, then an auditor visits. The player can fix the books (time and a Haggling check), pay a fine, or let the front take the fall (it closes).

## Prices and demand

`price = base_price x quality_multiplier x district_demand x haggle_result`

- **District demand** for each product sits between 0.6 and 1.5. Each unit sold in a district lowers demand by a small amount that recovers over 3 to 5 in-game days. Flooding a district crashes the price.
- **Rival supply** in a district lowers demand for the player's product. Arresting or removing a rival dealer raises it.
- **Supply shocks** come from the port: a seized shipment raises that product's price 20 to 60% for 1 to 3 weeks (`16_smuggling_and_rackets.md`).
- **The dock tax:** the Ferrantes take 15% of the value of contraband moving through the port, rising with port security. Catalog orders by container pay it on top of freight (10%) and Hollis's fee (10%).
- **Events** shift demand: a gang war lowers it (customers stay in), the casino opening raises it in Downtown, a crackdown lowers it everywhere in the district.

### Stolen goods values (fence pays 30 to 40%)

| Item | Street value | Weight | Volume |
| --- | --- | --- | --- |
| CRT TV (27") | $300 | 30 kg | 90 L |
| DVD player | $120 | 3 kg | 8 L |
| Stereo | $200 | 8 kg | 25 L |
| iPlod | $250 | 0.2 kg | 0.2 L |
| Laptop | $900 | 3 kg | 5 L |
| Jewelry box | $150 to $2,000 | 1 kg | 2 L |
| Handgun | $250 | 1 kg | 1 L |
| Car stereo | $180 | 2 kg | 4 L |

## Costs of living

| Cost | Amount | When |
| --- | --- | --- |
| Starting rent (Harborview Motor Inn, room 12) | $95 | Weekly, Sunday 18:00 |
| Starting debt to the Ferrantes | $8,000, 10% weekly interest on the unpaid balance after day 30 | Due day 30 |
| Enrun power bill | $30 base + equipment use | Monthly |
| Food | $3 to $12 per meal | As needed |
| Hospital visit | $1,500 | On collapse |
| Bail | Set by charge, $500 to $50,000 | On arrest |

### Missed rent

1. Day 1 late: a note under the door.
2. Day 3: a $25 late fee.
3. Day 5: the landlord lets himself in "to check the radiator." If product, a grow or loot is visible, he becomes a witness.
4. Day 8: eviction. Possessions on the curb for 24 in-game hours, where anyone can take them.

## The home ladder

Where you sleep is the clearest sign of how far you've come. There are four homes, each a real step up in comfort, customization and what you can get away with inside. Moving up needs money and, from the second step on, proof of a legal life, so housing ties the street ladder to the straight one.

| Step | Home | Where | Rent | Move-in needs | Customize | What it does for you |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **Harborview Motor Inn, room 12** | Old Harbor by the river, three blocks from Mercer Park | $95/wk, paid at the office window | Nothing. This is where you start | **Nothing.** Bolted-down furniture, a TV on a chain, a painting of a sailboat you can't take down | Bed (save, sleep), a dresser drawer (20 L stash), a mini-fridge, a microwave. No stove, no grow space except one plant in the bathtub. **Housekeeping** knocks at 11:00 every day unless the Do Not Disturb sign is out, and the sign only holds 2 days before the manager comes in himself |
| 2 | **Garage apartment** behind 1418 Dorsey Street | Mercer Flats, on the service alley | $130/wk + $400 deposit | Rep 1 milestone and the deposit | **Rearrange and add:** move furniture, buy secondhand pieces from the swap meet, hang things on the walls | Own door on the alley (customers can come by at night), a one-car garage bay (park a car or the scooter, strip parts, hide a car off the street), a hot plate and a two-burner stove, a closet tent (2 plants), 80 L storage, a workbench. The landlord, old Mr. Dombrowski, lives in the house and naps from 13:00 to 15:00 |
| 3 | **The Carver Arms, 4B** | Mercer Flats, Hale Street | $260/wk + $1,200 deposit | Two weeks of legal pay stubs (gig jobs or a front) and a reference | **Full:** furniture, paint, rugs, lighting, a real bed | The best building in Mercer Flats: a working buzzer (visitors are logged, raids are slowed), a kitchen with a full stove cook, a spare room for a 6-plant grow, 200 L storage, a hidden floor safe slot. Mrs. Okafor lives downstairs in 2A |
| 4 | **Chandlery Lofts, penthouse** | Old Harbor, Water Street | $650/wk + $3,500 deposit | A legal business you own, case file evidence under 40, and laundered income that covers the rent | **Full, plus upgrades:** a wall safe, a hidden room, security cameras, a home gym, a view of the harbor | A converted 1840 ship chandlery, Harbor Light's first condo project: exposed brick, a doorman who stops cops at the desk for 30 seconds and tips you off, 400 L storage, a guest room for staff meetings, a balcony over the bar strip. Intimidation +1 for meetings held here. Status: NPCs who visit treat you as Rep 4 |

**Rules for every home:**
- **Moving:** pay the deposit at the new place, then haul your things or pay movers ($80). Anything you leave behind is gone in a day. You can only rent one home at a time; safe houses and workspaces are separate properties (below).
- **Going backward:** miss rent at any step and the missed-rent escalation runs (above). An eviction drops you back to the motel, which always has a room.
- **Lived-in buff:** a customized home gives a morning buff that grows with what you've made of it: stamina regen, a better mood line from visitors, a small bonus to workout quality at home. Step 1 has none, by design.
- **Bayview later:** Update 4 adds houses on the bluff for sale, the step after the penthouse.

## Properties

Every owned or rented property is a base: a bed (save, sleep), storage, workspace slots and a cork board.

| Property | District | Price | Rent | Workspace | Staff slots |
| --- | --- | --- | --- | --- | --- |
| Harborview Motor Inn, room 12 (start) | Docks | Rented | $95/wk | 1 bathtub plant, microwave only | 0 |
| Garage apartment, 1418 Dorsey | Mercer Flats | Rented | $130/wk | Closet grow (2 plants), hot plate cook, workbench | 1 |
| Carver Arms 4B | Mercer Flats | Rented | $260/wk | Spare-room grow (6 plants), full stove cook, floor safe | 2 |
| Chandlery Lofts penthouse | Old Harbor | Rented | $650/wk | Wall safe, hidden room, guest room for meetings | 3 |
| Kessler Ave studio | Mercer Flats | Rented | $90/wk | 1 small room | 1 |
| Rowhouse basement | Mercer Flats | $12,000 | n/a | 8-plant room or cook station | 2 |
| St. Brendan's basement | Mercer Flats | Relationship with the parish | n/a | Large hidden room | 3 |
| Dockside storage unit | Docks | Rented | $60/wk | Storage only, no power | 0 |
| Fish market cold room | Docks | $30,000 | n/a | Cook station, perfect for moving product in ice trucks | 3 |
| Laundromat (front) | Mercer Flats | $25,000 | n/a | Back room cook or grow, laundering | 3 |
| Warehouse | Docks or Ironside | $110,000 | n/a | 60-plant grow or full lab | 10 |
| Apartment building | Any | $250,000 to $450,000 | Collects rent | Units become grows, stashes, safe houses | Building manager |

### Property upgrades

| Upgrade | Cost | Effect |
| --- | --- | --- |
| Wiring | $800 to $5,000 | Raises power limit (more lamps and stations without tripping the breaker) |
| Carbon filter | $250 per room | Removes grow smell |
| Vent fan / AC unit | $150 / $600 | Temperature control |
| Reinforced door | $1,200 | Kicking impossible; raids slowed |
| Hidden stash | $400 to $3,000 | Search difficulty for police and rivals |
| Security camera | $900 | Records intruders; warns the player by pager |
| Alarm | $1,500 | Wakes the property's staff; calls nobody (you don't want police) |
| Decor | Varies | Comfort for staff (loyalty), believable fronts (laundering cap) |

## Staff

### Roles

| Role | Unlock | Wage per week | Works at |
| --- | --- | --- | --- |
| Grower | Rep 3 | $250 | Grow spaces |
| Cook | Rep 3 | $400 | Cook stations |
| Presser | Rep 3 | $300 | Pill press |
| Runner | Rep 3 | $200 | Moves supplies and product |
| Dealer | Rep 3 | 20% cut | A corner |
| Clerk | Rep 3 | $220 | A front's counter |
| Guard | Rep 4 | $350 | A property |
| Lieutenant | Rep 4 | $800 + 5% of their district | Runs a district's dealers and runners |
| Building manager | Rep 5 | $500 | Collects rent, handles tenants |

### Staff stats

- **Skill** 1 to 5: speed and quality cap.
- **Loyalty** 0 to 100: rises with on-time pay, safe work, comfort, promotions; falls with late pay, danger, arrests of coworkers, and blocked promotion.
- **Ambition** 1 to 3: how much they want a lieutenant slot.
- **Heat risk** 0 to 100: chance per week of drawing police attention or talking if arrested.

### Loyalty and betrayal

- Each crew has a few **lieutenant slots** (1 per district held). Ambitious staff with no open slot start a **grudge timer** (shown on the cork board as a frown sticker) before they skim, quit, or flip.
- Below 30 loyalty: skimming (ledger shortfalls the player can catch by counting).
- Below 15 loyalty: quitting with product, or becoming an informant if police lean on them.
- **Arrested staff** can be bailed out, left in jail (loyalty of all staff drops), or kept quiet with a lawyer and money.

### The cork board

Management happens on a physical cork board on the wall of each property, never in a menu.

- Each staffer is a Polaroid photo pinned to the board. Each station or corner is an index card.
- The player assigns staff by dragging photos to cards with the mouse or stick. String links runners to routes.
- Every card shows a plain status tag: **Working**, **Waiting on supplies**, **Output full**, **No worker**, **Worker absent**, **Power out**.
- A ledger clipped to the board shows the week's income, expenses and shortfalls.
- Problems glow faintly red on the board when the player walks in.

## Banks and loans

- **Fleece Bank:** checking account for clean money. Deposits over $10,000 cash are reported (see `08_heat_and_police.md`).
- **Cash Hustle:** legal payday loans at brutal rates. A desperate player can borrow up to $1,000.
- **The Ferrantes:** the starting debt; more loans at Rep 2+ with collection consequences.
