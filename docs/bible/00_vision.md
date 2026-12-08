# 00. Vision

## The game in one paragraph

Slumscape is a first-person crime sandbox set in Port Carver, a dying East Coast port city, in 2003. You play a nameless nobody with an $8,000 debt and no job. You grow and cook product and get it onto the streets, first through the mob for a cut and later through your own dealers. You rob homes and stores, steal cars, collect debts, work humiliating jobs that double as scouting (or climb them into a real career, all the way to owning the company), and slowly buy your way into owning the buildings you used to rent in. The city lives on its own: citizens work and sleep, rival crews deal and get arrested, factions go to war, police chase whoever is loudest. Everything you do changes it for good. It is built like a PS2 game and printed like a 2003 flyer.

## Elevator pitch

Schedule I's grow, cook and sell loop, widened into a whole criminal economy, set in a city that runs on its own like A-Life in S.T.A.L.K.E.R., with light immersive sim rules from Thief and Deus Ex, built like a PS2 game and printed like a 2003 flyer in halftone spot inks.

## Design pillars

Every feature must serve at least one pillar. When two pillars conflict, the higher one wins.

1. **The city lives without you.** Citizens, crews, cops and factions run their own lives whether or not the player is watching. Nothing resets. Consequences are the content.
2. **You make the product.** Growing and cooking product is the economic heart of the game. The player starts at a single plant in a closet and ends as the source the whole city buys from.
3. **Every racket is a business.** Each activity has inputs, production, distribution and a way to hand it to staff. The player graduates from doing the work to running the work.
4. **Immersive sim light.** Jobs have no scripted solution. Doors, windows, light, noise, keys and people follow simple, consistent rules the player learns and exploits. Every job has at least two approaches plus one route found by exploring.
5. **Inked and dirty.** The Print Run style (PS2-era 3D and textures with baked ink lines, grime and a gritty grade) is the game's identity and carries gameplay information. Halftone print is saved for printed matter in the world. See `10_art_direction.md`.
6. **2003, played straight with a crooked grin.** Grounded systems and real stakes, populated by sincere, strange people and a world full of parody brands.

## What the player does, by the hour

| Hour of play | What it feels like |
| --- | --- |
| 1 | Delivering pizza on a scooter, mugging someone in an alley out of panic, buying the first seeds from a paranoid vacuum salesman |
| 5 | A closet grow and a stove-top cook, a pager full of customers, a first fence, rent paid with a day to spare |
| 15 | Product moving through the Ferrante family for a cut, a basement grow room, a laundromat front, two homes burgled and a store robbed |
| 30 | Your own dealers on three corners, a crew on the cork board, a rival crew pushing back, a detective asking questions |
| 60+ | The source: a warehouse lab, bulk sales to other crews, buildings full of tenants, heists that change the map |

## Target

- **Platform:** Windows PC, Steam. Steam Deck verified is a stretch goal.
- **Input:** mouse and keyboard, and gamepad with full parity.
- **Players:** single-player. Co-op is a post-launch option the architecture keeps possible.
- **Length:** open-ended sandbox. Reaching the top of both ladders takes 25 to 40 hours.
- **Release:** Early Access with the v1 city (two districts), then one district and one racket per major update.
- **Price:** $15 to $20.

## Reference games and what each contributes

| Game | What we take |
| --- | --- |
| Schedule I | Hands-on production minigames, customer loyalty and referrals, dealers who take a cut, automation through employees |
| S.T.A.L.K.E.R. (A-Life) | A world simulated online near the player and offline everywhere else, with persistent consequences |
| Shadows of Doubt | Every citizen has a home, a job, a bed and a routine; every building is enterable |
| HOOD | A nameless, broke protagonist and many crime types in one sandbox |
| GTA San Andreas and Vice City | Turf, property income, skills improved by use, the 2000s city |
| The Godfather (2006) | Extortion through each owner's pressure point |
| Scarface: The World Is Yours | Fronts that grow distribution, the rise from nothing |
| Mafia (2002) | Police who react to small infractions |
| Mafia III | Lieutenants who run territory, pay kickbacks and can betray you |
| Red Dead Redemption 2 | Debt collection and bounty hunting as structured side work |
| Hitman: Blood Money | Contract jobs with accident options and a notoriety meter |
| Yakuza 0 | Buying district property; absurd side stories inside a serious crime drama |
| Thief, Deus Ex, Dishonored | Light and noise stealth, layered access, consequences for chaos |
| Thief Simulator | Casing homes and learning residents' schedules |
| Bully | A strict daily clock and curfew |
| The Getaway | No HUD; information carried by the world |
| Manhunt, Silent Hill 2 | PS2 grime, fog and sound-driven stealth |

## Principles from the best in the industry

These are the working rules this bible is built on. They are paraphrased from widely shared ideas; use them as tests when designing anything new.

- **A game is a series of interesting decisions** (Sid Meier). Each choice needs a tradeoff, a situation that changes the best answer, lasting effects, enough information and visible feedback. If one option is always right, cut the choice.
- **Design from the feeling backward** (the MDA framework: mechanics, dynamics, aesthetics). Decide what the player should feel (dread before a job, mastery of a route, pride in a crop), then build the dynamics and mechanics that produce it.
- **Player expression over authored solutions** (Warren Spector and the Looking Glass and Ion Storm school). Provide tools and rules, not answers. If a player's clever idea should work, it works.
- **Build a story generator, not a story** (Tynan Sylvester, RimWorld and the book Designing Games). The simulation's job is to create situations that people retell. Tune systems for drama: rising tension, reversals, relief.
- **The toy comes before the game** (Will Wright). The simulation should be fun to poke with no goals at all. If watching a week of the city on the debug map is boring, no amount of content will fix it.
- **Find the fun, then cut toward it** (a practice shared by many veteran studios). Prototype fast, keep what is fun, cut the rest without mercy.
- **Readability beats realism.** Every threat is telegraphed before it punishes. Players forgive hard games; they never forgive unfair ones.

## Non-goals

- No authored campaign, cutscenes, or ending.
- No combat-centered gameplay. Fights exist, are short and costly, and are usually the worst option.
- No real drug synthesis or real recipes. Products and recipes are fictional and exist only as game mechanics.
- No multiplayer at launch.
- No procedural city layout. The map is hand-built; interiors of minor buildings are furnished procedurally from preset slots, with the same seed in every playthrough, so the whole city is learnable.
- No microtransactions.

## Working title and naming

- Title: **Slumscape**. Abbreviation in code and files: `slumscape` (folders, project name) and `ss_` only where a short prefix is needed.
- Meaning: the game is a portrait of a city's worst blocks and what the player builds on top of them. The view changes as you climb, from the motel window to the penthouse balcony, but it's the same slum.
- Codename and internal tide motif: **Low Tide**.
- Name check (Dec 2026): no game, Steam or itch.io listing named Slumscape was found. Before spending money on it (store page, domain, trademark), search the USPTO trademark database and register the domain and Steam app name together.
