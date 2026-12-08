# 01. World

## Theme

**Everybody in Port Carver is collecting on a debt, and the only difference between a criminal and a businessman is the paperwork.**

The player climbs two ladders, street and straight, and the quiet argument of the game is that both lead to the same roof. The landlord at the top of the legal ladder evicts, extorts and launders too; he just has lawyers. The player feels this through systems, not speeches: the first hours are paying rent, the late game is collecting it.

### The spine: debt

Every relationship is a debt. The player owes the loan shark, the landlord, the payday store, the bail bondsman. Later, people owe the player. The arc of any playthrough is moving from debtor to creditor.

### Motifs

- **Keys.** The player starts by stealing keys off hooks and ends holding the master keys to whole buildings. Keys are a real item class, and key rings are a status object.
- **Ledgers.** Every faction keeps books. The player's ledger starts as a spiral notebook and ends as a bound accounts book. Stealing and reading other people's ledgers reveals who really runs the city.
- **Countdowns.** The casino billboard, the debt due date, rent day, a bond deadline, the police ETA on the watch. Everyone is on a clock someone else set.
- **The tide.** When the tide goes out at the docks, the old storm outfall under Pier 9 is exposed: an unguarded route into the container yard twice a day. When the water drops, you see what was underneath.

## The player

The protagonist has no name, face on screen or fixed backstory beyond the premise. A Ferrante shakedown closed the warehouse where they worked. They owe a loan shark $8,000, due in 30 days. Nobody in Port Carver is hiring.

**Nicknames.** Characters never say the player's name. They use nicknames the world gives the player:

| Trigger | Nickname examples |
| --- | --- |
| Start | "Hey." "You." "Kid." |
| Pizza job | "Pepperoni" |
| Taxi job | "Cabbie" |
| Known for burglary | "Housekey," "Second Story" |
| Known for product quality | "Chef," "Green Thumb" |
| Known for violence | "Hammer" |
| Known for paying debts on time | "Clockwork" |
| Owns a building | "Landlord," "Boss" |

The nickname with the highest underlying stat wins; contacts who knew the player early keep using the early nickname, which is a running joke and a small emotional beat.

## Port Carver

A city that already lost and is pretending it didn't. The city seal says *Ever Forward*. The mill closed in 1992. The docks are down to two shifts. Every bus bench carries a countdown billboard for the **Seaborne Casino and Residences**: *Grand Opening in 212 Days.* When the countdown ends, Downtown and Bayview change for good (see `04_alife.md`, World events).

Time period: the sandbox opens on **Monday, March 3, 2003** and runs indefinitely.

### Districts

The city is about 2.1 by 1.4 km with six districts (the Docks splits into the Old Harbor and the Container Port), cut in two by the Carver River. **Everything east of the river ships first:** Mercer Flats and the Docks. The five river bridges are barricaded until Update 1, and each update opens the next district west. The map is the build blueprint, not the player's in-game map: every street, block and building footprint on it is built 1:1 at 1.5 m per map pixel, and every place sits in a footprint sized for what it is (`design/map/`, see its README; `places_v2.csv` lists each place's lot, footprint and floors).

**Every district is a small world (decided).** Each district is a microcosm of its style and the people who live there: compact, easy to cross, and dense with things to do, so a player could spend hours in one without needing the rest of the city. The everyday loop sits close together: from each home, the nearest place of each kind its day uses (the corner to buy or sell, the supplier, the job, the front, the store, the fence) is at most about two minutes away on foot at a jog (3.6 m/s) by the best route, and the way between them is worth taking. The rule is about each home's loop, not every corner of the district to every other: the far corners of Mercer Flats are two and a half minutes apart, and that is fine (decided 2026-12-08, `game/tools/jog_times.gd` measures it). The motel, the first home, sits at the edge: its store (Lucky's Mart, 124 s) and job (Big Nero's Pizza, 120 s) are about two minutes by street, and the yard and fence routes south of it are meant to beat that. Streets, alleys, yards and rooftops are all routes. Vertical routes are built from things that would really be there, never from obvious climbing walls: trash cans to a dumpster lid to a wall, an AC unit to a fire escape, a vent hood to a garage roof, a stack of pallets to a container. Every step is sized to the player's movement (mantle 0.5 to 1.6 m, `03_player_and_controls.md`). Each district has its own vertical language: Mercer Flats climbs by fire escapes, back fences and tar roofs; the Docks by containers, crane stairs and warehouse catwalks.

Example, Mercer Flats, measured on the street navmesh before any shortcuts (pass 2, 2026-12-08): walking out of Suds 'n' Duds, Mercer Park's corner is about 45 seconds away at a jog, the Carver Arms under a minute, the garage apartment a minute and a half. From the Harborview Motor Inn, the first home, just across the line in the Old Harbor, the park is a little over a minute and a half at a jog by the street, less by the shortcut through the yards.

| District | Character | Main activities | Ships in |
| --- | --- | --- | --- |
| Mercer Flats | Brick rowhouses, corner stores, laundromats, a check-cashing place, a bus depot. The starting district. | Selling, small grows, burglary, muggings, store robbery, pizza and taxi | v1 |
| The Docks | Container yard, Pier 9, union hall, two bars, a fish market, the old storm outfall | Smuggling routes, cargo theft, dock day labor, fencing | v1 |
| Ironside | The closed mill, scrapyards, body shops, empty warehouses | Chop shop, big grow ops, scrap | Update 1 |
| Gilman Heights | Suburban cul-de-sacs, a strip mall, a high school, a church | High-value burglary, suburban customers | Update 2 |
| Downtown | Offices, City Hall, police HQ, pawn shops, the casino site | Laundering, gambling, mob work | Update 3 |
| Bayview | Waterfront mansions, a marina, the yacht club | Heists, boats, the top of the ladder | Update 4 |

![Port Carver map v2](img/port_carver_v2.jpg)


### Mercer Flats in detail (v1)

Rowhouse blocks on the east bank of the Carver River, between Old Post Road along the riverbank and the Old Harbor's crooked lanes. Carver Avenue crosses it on a diagonal from the Carver Avenue Bridge to the coast. The Rail Cut runs from the rail bridge northeast under the streets. The south edge thins out into vacant lots and the bus depot. Key places:

- **The Carver Arms**, the best building in Mercer Flats: four floors, eight units, a buzzer that actually works, a landlord who checks references. Unit 4B is the player's third home (see the home ladder in `07_economy.md`). Mrs. Okafor lives in 2A.
- **The garage apartment** behind 1418 Dorsey Street, on the service alley: the player's second home, rented from old Mr. Dombrowski.
- **Lucky's Mart**, a 24-hour corner store (the first robbery target, security tier 1).
- **Big Nero's Pizza**, where the pizza job starts. The scooter lives out back.
- **Carver Cab Co.**, a dispatch office over a tire shop.
- **Suds 'n' Duds Laundromat**, the first front the player can buy.
- **Cash Hustle Payday Advance**, a legal loan shark.
- **The Rail Cut**, a trench of tracks under the streets, used as a shortcut and a hiding place.
- **Mercer Park**, two benches, a basketball court, a corner the Mercer Boys hold.
- **Wendell's apartment** above a vacuum repair shop, a short walk south of the Harborview Motor Inn (moved 2026-12-08 so the first supplier sits inside the first home's loop). The first supplier.
- **St. Brendan's**, a closed church with a usable basement.
- **The motel cut**, the locals' shortcut from the Harborview Motor Inn to Mercer Park. On the motel side a loose section of chain-link behind the ice machine peels back into the overgrown yards behind the motel. On the park side the yards end at a wall: a dumpster lid, an AC unit and a garage roof get you over it, and you drop into the alley by the basketball court. Nobody marks it and the street route is the obvious one, so the player finds it by poking around or by following a resident who uses it. It takes a little over a minute and a half to the park at a jog, no quicker than the street, which runs almost straight there. What it buys is cover: nobody on the street sees you go, and cars can't follow, which makes it a good way to lose one.

### The Docks in detail (v1)

- **The Harborview Motor Inn** in the Old Harbor by the river, three blocks from Mercer Park (moved here 2026-12-07 so the first home sits inside Mercer Flats' two-minute world), a motel block with its parking lot: where the player starts, in room 2. Weekly rates, a manager behind bulletproof glass, housekeeping at 11:00.
- **Chandlery Lofts** on Harbor Boulevard: an 1840 ship chandlery Harbor Light turned into condos. The top of the home ladder, with a doorman and a view of the bar strip.
- **Pier 9** and the **storm outfall** beneath it (accessible at low tide).
- **The container yard** with a gatehouse, cranes, stacks that change daily with ship schedules.
- **Local 214 Union Hall**, Teddy Bracco's office.
- **The Anchor** and **Rusty's**, two bars. Rusty's has a back room card game.
- **Harbor Fish Market**, open 4 AM to noon. Ice trucks are perfect for moving product.
- **Marisol's Pawn & Loan**, the fence, on the street between the docks and Mercer Flats.
- **The Seaborne construction site** fence line at the district's south edge, visible from everywhere.

## Factions

Each faction is a version of the American dream with a cost attached. Factions are simulated actors (see `04_alife.md`).

Port Carver's crime runs on the port: almost everything illegal in the city came in on a ship, goes out on one, or pays the people who decide which containers get opened. The full rackets, the smuggling chain and the overseas catalog are in `16_smuggling_and_rackets.md`. Factions are written as businesses run by specific people, never as ethnic types.

| Faction | Base | Business | Their dream | What it costs them | In v1 |
| --- | --- | --- | --- | --- | --- |
| The Ferrante family | Downtown, Rusty's back room, the Local 214 hall | The dock tax on contraband, union hiring and no-show jobs, cargo theft, bookmaking and bar poker machines, loansharking, casino concrete | Old money that finally looks clean | Half the old guard is in federal prison; Rosa wants out and Sal won't let the name go | Yes (creditor, distributor, the docks through Teddy) |
| Quintero Fresh Produce | A produce importer's warehouse in the container port | Wholesale cocaine and heroin hidden in real cargo, sold by the kilo to crews | A legitimate company that no longer needs the other half | Every dollar of dock tax they pay the Ferrantes, and every seized box | Yes (supplier to the Mercer Boys; contact at Rep 3) |
| The Mercer Boys | Mercer Flats | Corner dealing, muggings | Respect, right now | They buy on credit from the Quinteros, and one seizure upstream puts them in debt | Yes |
| Black Sea Trading (the Vosko crew) | An auto parts export office on the edge of the Container Port | Cigarettes with counterfeit tax stamps, ecstasy from Europe, fuel tax scams, knockoffs | Take the waterfront from men they think are too old to hold it | A war with the Ferrantes neither side can afford | Yes (cigarette supply via Merle); war in Update 2 |
| Duffy Bros. Salvage (Ironside Salvage Co.) | The Ironside scrapyard | Stolen cars exported in containers, chop shop parts, fencing stolen cargo | A family business to hand down | The family is the business, so every betrayal is personal | Background; Update 1 |
| Gilman Pain & Wellness | A strip-mall clinic in Gilman Heights | A doctor writing painkiller scripts for cash; crews fill and resell them | Debts paid off, the golf membership kept | One pharmacist who keeps count | Background; Update 2 |
| Harbor Light Development | Downtown offices | The casino, condos, buying the waterfront | Pure capital | Nothing, which is the point. They never break a law on screen | Background only |

### The Ferrante family and the player's product

The Ferrantes are the player's first creditor and first distributor. Early on, they are the safest way to move product in bulk: they buy at wholesale or take it on consignment for a cut. The price is dependence. They set quotas, take a bigger cut when the player needs them more, and treat the player as a rival once the player's own dealers start cutting into their corners. This is the central relationship of the early and mid game. See `06_activities.md`, Product.

## Characters

| Character | Role | Hook | Voice sample |
| --- | --- | --- | --- |
| Wendell Pruss | First supplier of seeds, gear and supplies | Sells vacuum cleaners door to door; paranoid about everything except the obvious | "Never trust a man with a clean van. Clean van means he's got a reason." |
| Rosa Ferrante | Ferrante lieutenant, holds the player's debt, runs distribution | Polite, patient, wants out of the family business | "My father thinks debt is about money. It's about knowing where someone sleeps." |
| Sal Ferrante | Head of the Ferrante family | Seventy-four, three friends in federal prison; rarely seen, speaks through Rosa | "Tell the kid the interest doesn't care about his feelings." |
| Det. Gary Szabo | Recurring detective | Builds cases slowly; part-time wedding DJ | "I've got a wedding Saturday. Either you tell me something useful, or I spend my weekend thinking about you instead of the Electric Slide." |
| Marisol Vega | Fence, owner of Marisol's Pawn & Loan | Exact change only; will sell the shop to a player she trusts | "Twenty-two fifty. Not twenty-two. Twenty-two fifty. I am not a charity and I am not a calculator." |
| Teddy Bracco | Local 214 foreman, the Ferrantes' man on the docks | Decides who works, which checker stands at which gate, and what gets "lost" | "Everything that comes off a boat in this city, I already touched it." |
| Mrs. Adaeze Okafor | Long-term resident at the Harborview Motor Inn (room 11), later the Carver Arms 2A | Fed the player when they were broke | Broke: "You eat. Pay me back when you're rich." After the player buys her building: "So you're rich now." |
| Dwayne "Deuce" Carter | Mercer Boys leader | Twenty years old, smart, tired | "You want this corner? It comes with my problems. All of them." |
| Big Nero Russo | Pizza shop owner | Loves the player's punctuality, hates their driving | "Thirty minutes or it's free, and if it's free it comes out of your check." |
| Dispatcher Lou | Carver Cab Co. | Insults every driver over the radio | "Pepperoni. You're late, you're slow, and you smell like pepperoni. Fare at the Marriott. Don't talk to him." |
| Buck Danvers | WCRV morning host | Outraged at everything, especially the player's crimes | "Another liquor store hit on Kessler Avenue. I blame video games, the fluoride, and whoever keeps letting these people have cars." |
| Ines Quintero | Operations manager, Quintero Fresh Produce | Runs the import side like a logistics firm; never raises her voice | "Bananas rot in nine days. Everything in my business is on a clock, including you." |
| Desmond Hollis | Freight forwarder, Hollis Freight Forwarding | Eighty percent honest customs paperwork; the other twenty is the Book | "Everything is legal until somebody opens the box. My job is the box." |
| Arkady Vosko | Head of Black Sea Trading | Former ship's engineer who came ashore in 1994 | "The old men count money with their fingers. I count it with a machine." |
| Merle Dawkins | Runs the cigarette van at the truck stop | The player's first smuggling boss; always talking about the boat he'll buy | "A carton's a carton. The stamp's the only thing anybody looks at, and nobody looks." |
| Kevin Duffy | Car export at Duffy Bros. (Update 1) | Wants the family business modern; his father wants it quiet | "Dad thinks a computer is a thing you sell for scrap." |
| Dr. Neil Haskett | Gilman Pain & Wellness (Update 2) | Owes everyone; writes scripts to pay them | "Pain is subjective. That's the beautiful thing about it." |
| Ray "Sully" Sullivan | Contract broker, payphone at the back of The Anchor | Retired bookie; never says the word "kill" | "It's a job like any job. Somebody's unhappy, somebody fixes it, and I never met either of you." |
| Otis Pell | Sells guns from the back of a bait shop on Pier 6 (Rep 2) | Knows the history of every gun he sells and charges for it | "Clean ones cost more. Dirty ones come with a story, and you don't want the story." |
| Det. Ruth Albano | Homicide squad | Patient, remembers every MO, eats lunch at her desk | "Everybody has a habit. I just wait for yours." |
| Agent Lyle Pruitt | Leads the federal port task force (Customs, Coast Guard, FBI) | Arrives when federal attention runs high (Update 3+) | "Detective Szabo builds cases. I build careers." |

Contacts have **threads**: three to five jobs that permanently change their situation. Threads are optional and the A-Life simulation can end them first. Examples:

- **Wendell:** expands his supply line, gets watched by police, and either gets busted or retires to Florida depending on whether the player warns him.
- **Marisol:** gets robbed by a rival crew, asks for protection, and sells the pawn shop to the player if the player handles it.
- **Szabo:** works a case against the player or a rival. The player can feed him tips. He gets promoted, transferred, or bought.

## Moments the sandbox should produce

These are not scripted. The systems are tuned so they happen often, and writing exists to make them land.

- **The debtor you know.** Mob collection jobs draw from the city's debtor pool, which includes people the player has met: a pizza regular, a former coworker, a customer.
- **Mrs. Okafor's rent.** She is a real tenant. If the player buys the Carver Arms, she is behind on rent like everyone else, and the game remembers she fed the player.
- **The casino opens.** A world event, not a story beat. Downtown and Bayview shift permanently whether the player fought it, joined it or ignored it.
- **A rival falls.** A dealer gets arrested, a crew boss gets shot by his own lieutenant, and corners are suddenly up for grabs.
- **The mob notices.** The player's own dealers start outselling the Ferrante family on a block, and Rosa calls to "talk about the arrangement."

## Satire targets

The satire aims at hypocrisy wherever it sits: corporate fraud dressed as innovation, tough-on-crime politicians invested in the casino, color-coded terror alerts on every TV, reality shows, the condo boom, payday lenders, rent-to-own, and the drug war as a funding stream. No group of ordinary people is the punchline; institutions and the powerful are.

## Parody brands

Every brand mocks something true about its target and does something in the game.

| Brand | Mocks | Tagline | In-game use |
| --- | --- | --- | --- |
| Mr. Sleezy | Dr Pepper and its 23 flavors | 23 flavors. All of them inappropriate. | Vending soda; product additive (Chatty effect) |
| Choke-a-Cola | Coca-Cola and the Pop Rocks legend | Now with Fizz Rocks. Swallow responsibly. | Cheapest additive (Fizzy effect); a shaken can thrown bursts loudly as a distraction |
| ThermaSlim | Ephedra diet pills | Lose 30 pounds or die trying. | Gas station shelf item; additive (Jittery effect) |
| Bull Rush Energy | Energy drink ads | Wings not included. | Additive (Wired effect); restores stamina |
| Mama Pearl's Baby Powder | Talc brands | So gentle you'll forget the lawsuit. | Cut for product: raises yield, lowers quality |
| Enrun Power and Light | Enron | Ask Why. Then stop asking. | The utility. Bills track equipment power use; rolling blackouts cut alarms in a district on a schedule |
| Fleece Bank | Fleet Bank and fees | Your money. Our fees. | Holds clean money; large cash deposits get reported |
| Blockhead Video | Blockbuster late fees | Be kind. Rewind. Pay $4.99. | Bootleg DVDs undercut it |
| Krispy Kop | Krispy Kreme hype | Hot now. Cops always. | Patrol officers take breaks here, opening gaps in nearby patrols |
| America Offline | AOL trial CDs | 1,000 free hours. Zero free minutes. | A home on dial-up cannot call 911 while someone is online |
| Nokio Brick | Nokia 3310 | Survives everything except texting. | The player's first phone and the burner model |
| Bulldozr H2 | Hummer H2 | Seats five. Parks in three. | Status car with a huge trunk; witnesses always remember it |
| Musk Body Spray | Axe ads | They'll smell you coming. | Customers like it; witnesses add "smelled like Musk" to descriptions |
| iPlod | iPod silhouette ads | 1,000 songs in your pocket. None in your wallet. | High-value burglary loot |
| Own-It-Never | Rent-to-own stores | Pay for it three times. Own it once. Maybe. | Repo job targets |
| Cash Hustle Payday Advance | Payday lenders | Short-term loans. Long-term relationships. | Legal competitor to the player's lending |
| Coughin' Nails | Marlboro cowboy ads | Smooth all the way down. | Cigarettes are currency in holding and jail |
| Sudz Light | Bud Light "Whassup" ads | Whassup with your liver. | Drunk NPCs make worse witnesses |
| GreenGenie Hydro | Grow shop catalogs | For tomatoes. Obviously. | The grow supply store; buying a lot raises suspicion with its clerk |
| Abercrummy & Fitch | Mall brands with shirtless greeters | Smells like the store. | Mall clothing store; its long-sleeve tees are the "respectable" look for meetings with suppliers |
| No Clue | No Fear slogan tees | Life is a game. I didn't read the rules. | Cheap tees at the swap meet |
| Quitters | Starter team jackets | For fans who left at halftime. | Port Carver track jackets; the local team is famously bad |
| Big Nero's Pizza | Every neighborhood pizza uniform | Thirty minutes or it's free. | The pizza job uniform (polo and cap) |

## Radio and press

| Outlet | Format | Purpose |
| --- | --- | --- |
| WCRV 1180 AM, "The Morning Grind with Buck Danvers" | Talk and call-in | Reacts to the previous night's crimes the next morning, using real sim events |
| WPLS 98.3 The Pulse | Hip-hop and R&B | News breaks, ads for Mr. Sleezy and Cash Hustle |
| WRCK 103.9 The Wreck | Rock and nu-metal | A DJ fired four times who keeps coming back on air |
| The Carver Ledger | Daily newspaper | Front page and police blotter generated from the sim's event log; a paper box on most corners |

Ads follow the city's state. While the docks are dying, ads sell payday loans and rent-to-own. As condos go up, they sell the Seaborne.

## Voice rules for all writing

- Characters are funny because they are completely sincere. Nobody winks at the camera.
- The joke is never on the stakes, only on the people.
- Brand jokes live on signs, ads and packaging, not in dialogue.
- Short lines. Most dialogue lines are under 15 words. Barks are under 6.
- No em dashes anywhere in game text.
- Every interior tells one small story without words: a strike poster from 1998 in a bar window, foreclosure notices stacked inside a door, a kid's height marks on a doorframe in an apartment about to be burgled.
