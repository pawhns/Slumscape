# 08. Heat, police and consequences

Heat is three separate meters, because a cop chasing a speeding car and a detective building a case are different threats. All three show on the phone as simple bars with no exact numbers. A flat HUD option can show them on screen.

## The three meters

| Meter | Scope | Range | Fed by | Decays by |
| --- | --- | --- | --- | --- |
| **Street heat** | Per district | 0 to 100 | Witnessed crimes, reports, gunfire, stolen cars spotted, suspicious behavior seen by patrols | 5 per in-game day without incidents, bribes, the player staying out of the district |
| **Case file** | Personal, per detective | Evidence points 0 to 100 | Naming witnesses, fingerprints, CCTV tapes, informants, staff who talk, traced loot, power subpoenas, bank reports | Destroying evidence, lawyers, intimidating or paying witnesses, the detective being transferred or bought |
| **Federal attention** | Citywide | 0 to 100 | Port smuggling (catalog orders, your own imports, cargo theft, seizures), Pearls at scale, counterfeiting, large laundering, bulk supply to multiple factions | Almost nothing. It is managed, not cleared. Tracked from v1 because the docks are in v1; it raises port inspection rates. Pruitt's task force arrives in Update 3 |

### Street heat thresholds

| Heat | Police behavior in the district |
| --- | --- |
| 0 to 24 | Normal patrols |
| 25 to 49 | Extra patrol car; officers stop people who match descriptions |
| 50 to 74 | Foot patrols on corners; random stop-and-search at night; plainclothes officers |
| 75 to 89 | Two extra cars, informants among customers become active |
| 90+ | A crackdown world event can trigger (see `04_alife.md`) |

### Street heat sources (starting tuning)

| Event | Heat |
| --- | --- |
| Hand-to-hand sale seen by a witness | +3 |
| Mugging reported | +8 |
| Burglary reported | +6 |
| Store robbery | +15 |
| Shots fired | +25 |
| Car theft reported | +7 |
| Running from police | +10 |
| A rival's crime in the district | Same values, applies to the district not the player |

## Detectives and cases

- Each detective (Szabo in v1) works up to 3 open cases: against the player, rival dealers, or crews.
- **Evidence** comes in as points. At 40, the detective starts surveillance (an unmarked car near the player's known properties; telegraphed by the same car showing up twice). At 70, he interviews people the player knows. At 100, he gets a **warrant** for one property.
- **Subpoenas:** at 50+, the detective can request power records for a property (a big Enrun spike adds evidence) or bank records (large or patterned deposits add evidence).
- **Homicide** cases go to Det. Ruth Albano instead (`06_activities.md`, Contract work). She gets more evidence per clue, links cases that share an MO (method, weapon, time of day, district) and pools their evidence, and can't be bribed below Rep 5.
- The player can feed the detective tips about rivals (becoming an informant). Each tip lowers the player's case by 5 to 15 and raises the target's. Getting caught informing destroys faction relationships.

## Police on the street

- Patrols follow routes weighted by street heat and recent crime.
- Officers react to what they see (see `05_npc_ai.md`): running, carrying a TV at 02:00, a broken car window, a description match.
- **Response time** to an alarm or 911 call: Mercer Flats 120 s, Docks 150 s, Gilman Heights 70 s, Downtown 60 s. Krispy Kop break times add 30 s in nearby blocks.
- **Pursuits** end when the player breaks line of sight for 4 s and the search of the last known position (30 s) fails. Changing clothes and vehicles drops description tags. No magic star timer.

## Stop and search

1. An officer calls out and approaches.
2. The player can comply, talk (show a pizza box, a taxi license, a legal job), or run.
3. Complying with nothing illegal visible: a short questioning, then released. If the player matches a description, a search follows.
4. **Search:** the officer checks pockets, then the bag. Each item has a **conspicuousness** value; hidden compartments (bag liners, car stash spots) reduce it. Found product or loot leads to arrest.

## Arrest

Arrest is a setback, never a game over.

1. **Confiscation:** everything carried (product, loot, dirty cash, weapons) is taken. Owned property and stashes are untouched unless a warrant follows.
2. **Holding cell:** 1 in-game day. The player gets one phone call: a lawyer (if hired), a contact, or nobody. Coughin' Nails cigarettes are currency here.
3. **Charge:** set by what was found plus the case file. Bail $500 to $50,000.
4. **Outcomes:**
   - Pay bail and walk out with a court date. Missing it makes the player a bounty target.
   - A lawyer reduces charges (cost scales with the case).
   - Conviction on serious charges means a **jail stretch**: a short playable sequence (2 to 7 in-game days condensed to about 10 minutes) while the A-Life sim runs on. Staff loyalty decides whether the operation survives.
5. Reputation drops by 40. Customers hear about it.

## Raids

- When a case file reaches 100, detectives raid one property.
- If the player has a source in the department (bribed officer or a tip), they get **one in-game day of warning** by pager.
- In that window, the player can move product and cash, destroy evidence, or let a front take the fall.
- Raided properties lose everything inside and are sealed for 7 days. Staff present are arrested.

## Witness management

| Option | Effect | Risk |
| --- | --- | --- |
| Pay them | Removes the report; costs $100 to $2,000 by severity | They may ask again later |
| Intimidate | Raises fear; report withdrawn if fear above 60 | Anger can trigger a later report; adds street heat if seen |
| Persuade | Haggling check; works on friends and customers | Fails on Brave or Nosy witnesses |
| Leave it | Report stands | Evidence and description tags remain |

## Corruption

- Each district has a corruption level (0 to 100). Some officers take bribes, some sell information, one per district is a recurring named character.
- Bribing a clean cop adds evidence. Corruption rises with bribes over time and falls after a crackdown or a federal arrival.

## Port heat

Customs and the port police work the docks. The 2003 setting matters here: Customs has just become part of the new Bureau of Customs and Border Protection, port IDs and new scanning rules arrive during the year, and every security change raises the inspection chance on every shipment (`16_smuggling_and_rackets.md`). Customs officers on the docks can be bribed only through Teddy's people. A paid checker halves the inspection chance for one week.

## Faction heat

Factions track the player separately through relationship and rumor. Hitting a faction's corner, stash, dealer or business lowers relationship and can trigger retaliation (a raid on the player's property, a dealer robbed, a beating in an alley). See `04_alife.md`.
