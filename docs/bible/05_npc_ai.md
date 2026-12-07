# 05. NPC AI: perception, awareness and behavior

Embodied NPCs (see `04_alife.md`) use the rules below. Every rule must be readable: the player should be able to predict an NPC's reaction after a few encounters.

## Architecture

- **Behavior layer:** a small hierarchical state machine per NPC: Routine, Suspicious, Alerted, Fleeing, Confronting, Searching, Calling Police, Combat, Unconscious, Dead.
- **Decision layer:** inside Routine, a utility scorer picks the next activity from the NPC's schedule and needs.
- **Navigation:** Godot NavigationAgent3D on baked navmeshes per building and per street chunk. Doors are navigation links that NPCs open and close.
- **Update rate:** decisions at 4 Hz; perception at 10 Hz; movement every physics frame.

## Perception

### Sight

| Property | Value |
| --- | --- |
| Main cone | 110 degrees horizontal, 60 vertical |
| Peripheral cone | 160 degrees, detection rate x0.3 |
| Range in full light | 25 m |
| Range in darkness | 6 m |
| Light level | 0 to 1 sampled at the player's chest from light probes and dynamic lights |
| Effective range | lerp(6, 25, light level) |
| Crouch | Detection rate x0.6 |
| Moving fast | Detection rate x1.5 when sprinting, x1.2 when jogging |
| Carrying a two-handed object | Detection rate x1.3 and suspicion bonus if the object is valuable |

Sight checks raycast to three points on the player (head, chest, feet). Each visible point contributes a third of the rate.

### Hearing

Every sound event the player or world makes has a **radius** and a **type** (footstep, door, glass, impact, voice, alarm, gunshot, engine).

| Sound | Base radius (m) |
| --- | --- |
| Crouch step | 1.5 |
| Walk step | 3 |
| Jog step | 8 |
| Sprint step | 15 |
| Door opened (tap) | 6 |
| Door opened (hold, careful) | 1 |
| Drawer slammed / object dropped | 5 to 12 by weight |
| Glass broken | 25 |
| Kicked door | 20 |
| Shouting | 20 |
| Car alarm | 60 |
| Gunshot | 120 |

Walls reduce radius by 50% per wall (max two walls), closed doors by 30%. Sleeping NPCs hear at 40% of the radius; Heavy Sleeper trait halves that again.

## Awareness

Each NPC holds an awareness value from 0 to 100 toward the player and a suspicion value toward the environment.

| Awareness | State | Telegraph |
| --- | --- | --- |
| 0 to 29 | Unaware | None |
| 30 to 69 | Suspicious: turns toward the source, walks to investigate, says a bark ("Hello?" "Who's there?") | A bark plus a head turn. Rank 3 Stealth adds a faint audio pulse |
| 70 to 99 | Alerted: knows something is wrong, searches actively | A louder bark, they pick up a phone or a weapon if they have one |
| 100 | Spotted: identifies the player | They react according to temperament |

Awareness fills from sight and sound and decays at 8 per second when the stimulus stops. Suspicious NPCs who find nothing return to routine after 20 to 40 seconds but stay at a raised baseline (15) for the rest of the in-game hour.

**The three-step telegraph rule:** an NPC always gives at least two warnings (a sound and a visible action) before acting against the player. No instant detection from outside the main cone.

### Environmental suspicion

NPCs notice changes in their own spaces:

- A door or window they closed is open.
- A light they turned off is on.
- A valuable that was there is gone (only owners notice missing items in their own homes).
- A stranger in a private room.
- Their dog barking for more than 10 seconds.

Each raises suspicion by a set amount and triggers an investigation.

## Temperaments

When an NPC reaches 100 awareness against the player committing a crime, they react by temperament, weighted by traits and the situation:

| Temperament | Reaction |
| --- | --- |
| Freezer | Complies with demands, stays still, calls police after the player leaves |
| Fleer | Runs to the nearest exit or neighbor, calls police from there |
| Talker | Stalls, argues, tries to negotiate, keeps the player in place longer |
| Hero | Confronts, grabs a weapon if one is near, may fight |
| Opportunist | Offers to look the other way for a cut or a favor |

A store clerk's temperament is visible through behavior before a robbery: Heroes glance under the counter, Talkers chat with every customer, Freezers avoid eye contact.

## Witnesses

When a citizen sees a crime (awareness reached 100 while the player committed a crime, or they found evidence), they become a **witness** and store a description.

### Description tags

A description holds up to three tags:

| Tag | Captured from | Cleared by |
| --- | --- | --- |
| Clothes | Top and outerwear colors at the time | Changing clothes |
| Vehicle | Model and color, plate if close and lit | Repainting at a garage, swapping plates, ditching the car |
| Face | Only if within 5 m in light above 0.4 for 2+ seconds | A disguise item (cap and sunglasses, mask) worn at the time; otherwise not clearable |
| Extra flavor | "Smelled like Musk," "had a pizza box," "limped" | Situational |

**People who know the player** (customers, contacts, coworkers, neighbors, anyone with a relationship link) skip tags and **name** the player. A naming witness adds evidence straight to the player's case file.

### What witnesses do

- Report to police (immediately by phone, or at the next opportunity) unless they are Opportunists, scared (fear above 60 toward the player), or paid off.
- Gossip to relationship links (see rumors in `04_alife.md`).
- Remember the player's face for 7 in-game days (longer if they were the victim).

Witnesses can be intimidated, bribed, or persuaded, with consequences: intimidation raises fear and may lead to a later police report out of anger; bribery costs money and leaves them as a potential future informant.

## Schedules

Each citizen's day is a list of schedule blocks:

```
06:30 wake (home)
07:15 commute (walk to bus stop -> bus -> work)
08:00 work (Harbor Fish Market)
12:00 lunch (Big Tony's) [weekday]
16:00 commute home
18:00 home (cook, TV)
21:00 haunt (Rusty's) [Fri, Sat]
23:30 home sleep
```

- Blocks can be interrupted by events (an emergency, a robbery, a party invitation) and resume after.
- **Night owls** shift everything 4 hours later. **Unemployed** citizens have loose daytime blocks at home and haunts.
- Schedules are written to the player's notebook as they observe them (casing). Watching a home's door for a full day reveals the full schedule.

## Home behavior

Homes are where burglary stealth plays out, so home AI is the most detailed:

- **Occupancy states:** Empty, Asleep, Awake.
- **Asleep:** NPCs lie in bed; they wake on noises above their hearing threshold, on a light turned on in their room, or on the player standing within 2 m for more than 4 seconds. They wake groggy: 3 seconds of slow reactions.
- **Awake at home:** they move between rooms on a small loop (kitchen, couch, bathroom, bedroom) with TV and radio noise masking player sounds by 30% in the same room.
- **Dogs:** smell the player within 6 m regardless of light, bark, and wake owners. Treats from the corner store distract a dog for 30 seconds.
- **Phones:** landlines work unless the line is cut at the outside junction box or the home is on dial-up (America Offline) while someone is online. Cell phones exist for wealthier citizens.

## Store clerk behavior (for robbery)

- Clerks have a temperament, a "hands visible" state, and the store's security tier.
- At tier 3+, a silent alarm button is under the counter. A clerk who reaches it triggers a police response without any sound. Keeping the clerk's hands in view (a prompt the player issues with the Talk key during a robbery: "Hands where I can see them") prevents it, as long as the player is watching them.
- Clerks hand over the register in 4 to 8 seconds by temperament. Safes take longer (see `06_activities.md`).

## Police officer behavior

- Patrol on foot or by car on routes from the police pressure system.
- React to what they **see**: a running person at night, someone carrying a TV at 02:00, a broken car window, a known description match.
- **Stop and question:** a short conversation where the player can answer, show a legal job (pizza box, taxi), or run. Carrying product or obvious stolen goods while stopped leads to a search: hidden compartments in bags and vehicles reduce detection odds visibly (the officer's search animation targets visible slots first).
- **Chases:** officers pursue on foot at sprint speed with no stamina limit but lose sight after 4 seconds without line of sight, then search the last known position for 30 seconds. Cars pursue with radio calls that bring a second unit after 30 seconds.

## Barks

- Each archetype has a bark set per awareness state. 6 to 12 lines per state per voice profile. Barks are captioned in small tiles placed toward the speaker, with one or two grunt syllables instead of per-letter blips (`09_ui_audio.md`).
- No line repeats within 90 seconds per NPC, or 30 seconds across NPCs in earshot.
- Barks carry information: "Is someone downstairs?" tells the player the NPC is coming downstairs.
