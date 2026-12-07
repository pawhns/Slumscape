# 14. Glossary

| Term | Meaning |
| --- | --- |
| **A-Life** | The city simulation that runs whether or not the player is present. Named after the system in S.T.A.L.K.E.R. |
| **Online / embodied** | An NPC that exists as a scene near the player with full AI |
| **Offline / abstract** | An NPC that exists only as a data record, simulated cheaply |
| **Materialize / dematerialize** | Spawning a record as a scene, or folding a scene back into its record |
| **Record** | Runtime state for a sim entity (citizen, building, faction), saved to JSON |
| **Definition (Def)** | Read-only content data in a Godot Resource under `data/` |
| **Tuning resource** | A `.tres` under `data/tuning/` holding numbers designers change |
| **Event bus** | The `Events` autoload; the only way game systems talk to each other |
| **Event log** | The sim's history of notable events, feeding news, rumors and cases |
| **Rep** | Reputation, 0 to 1000, in five tiers: Nobody, Hustler, Muscle, Supplier, Kingpin |
| **Street heat** | Per-district police attention, 0 to 100 |
| **Case file** | Evidence a detective holds against the player; 100 means a warrant |
| **Federal attention** | Citywide attention from large-scale crime (Update 3+) |
| **Witness tags** | Clothes, vehicle, face and flavor details a witness remembers |
| **Naming witness** | A witness who knows the player and names them directly |
| **Temperament** | How an NPC reacts when they catch the player: Freezer, Fleer, Talker, Hero, Opportunist |
| **Telegraph rule** | NPCs give at least two warnings before acting against the player |
| **Tap / hold rule** | Tap does an action normally; hold does it carefully and quietly |
| **2 + 1 rule** | Every hand-built job has at least two approaches plus one route found by exploring |
| **Green** | The grown product line (fictional strains) |
| **Saltwater** | The cooked product line (fictional recipe) |
| **Pearls** | Pressed pills made from Saltwater; each has a stamp |
| **Stamp** | A pill design that builds its own brand reputation |
| **Effect tag** | A fictional effect added by an additive (Chatty, Fizzy, Wired, Jittery, Mellow, Spicy) |
| **Combo** | A named pairing of effect tags that some customers seek |
| **The arrangement** | The player's distribution deal with the Ferrante family: wholesale, consignment or standing order |
| **Dependency** | The share of product income flowing through the Ferrantes |
| **The reversal** | The Rep 4 moment when the Ferrantes start buying from the player as their source |
| **Corner** | A selling spot owned by a faction or neutral, where dealers work |
| **Front** | A legitimate business used to launder money |
| **Believable revenue** | How much a front could plausibly earn; caps its laundering |
| **Cork board** | The diegetic staff and station management board in each property |
| **Grudge timer** | Warning that an ambitious staffer without a promotion will soon skim, quit or flip |
| **Security tier** | A store's or home's protection level, 1 to 5, each adding a new rule |
| **Hot goods** | Stolen items still traceable; they pay less when fenced |
| **Gig job** | A legal job that pays a little and reveals something useful |
| **World event** | A big city change triggered by sim thresholds, never scripted |
| **Power vacuum** | Empty turf that a new or existing crew fills over time |
| **Development spread** | Rising rents and values spreading block by block from investment |
| **Thread** | A contact's short personal job line that permanently changes their situation |
| **Port Carver** | The city. Districts: Mercer Flats, the Docks, Ironside, Gilman Heights, Downtown, Bayview |
| **Print Run** | The visual style: PS2-era 3D and textures with baked ink lines and grime, finished by a gritty grade. Halftone print only on special screens |
| **Key / spot / fluoro ink** | The three inks of a district print: dark tones, color identity, and things that glow or matter |
| **Black stock** | The special-screen print at night: inks printed light on dark paper |
| **Misregistration** | Ink layers slightly out of alignment; grows with the player's adrenaline |
| **Low Tide** | The project codename; also the tide mechanic exposing the Pier 9 outfall |

| Fat / Fit | The two body tracks, 5 levels each, for the player and every NPC (chapter 15) |
| Fuel | Hidden energy value of food; daily Fuel eaten minus Fuel burned moves Fat points at sleep |
| Session quality | 0 to 1 score from a workout minigame's clean reps; multiplies Fit gain |
| Dock tax | The Ferrantes' cut (15% base) of any contraband moving through the port (chapter 16) |
| The Book | Desmond Hollis's binder: the overseas black-market catalog, unlocked at Rep 3 |
| Swag | Stolen cargo that "fell off" a container, sold in Rusty's back room |
| Port security level | 1 to 3; raises inspection chance, dock tax and import prices citywide |
| Controlled delivery | A seized order let through on purpose so the feds can watch who collects it |
| Buttlegging | Running untaxed cigarettes with fake tax stamps; the player's first smuggling work |
| Standing | The legal twin of Reputation, 0 to 1000 in five tiers: Drifter, Worker, Tradesman, Owner, Pillar (chapter 17) |
| Career rank | 1 to 5 per legal job; raises pay and opens new tasks and views of the city |
| Shape-up | The 6 AM pick at the union hall where Teddy chooses who works the docks that day |
| Write-up | A strike on a job; three in 30 days and you are fired |
| Shakedown | A faction asking a player-owned business for weekly protection |
| Ways to live | The eight supported paths through the game (`02_core_loops.md`) |
| Contract | A paid job from Sully's board: a message (Rep 1) or a killing (Rep 2+) |
| MO | Method, weapon, time and district of a contract; matching MOs let Albano link cases |
| Name | Hidden underworld standing from contract work; brings better contracts and counter-contracts |
| Counter-contract | A contract someone takes out on the player |
| The Hitman | One of the eight ways to live (`02_core_loops.md`) |
| LCD module | The one pager-screen component every HUD element uses: captions, replies, barks, page alerts, the status strip |
| Voice blip | The short per-letter sound that gives a speaker a voice without voice acting |
| VoiceProfile | A speaker's blip syllables, pitch, rate and timbre |
| The clip | The default HUD layout: one pager-shaped LCD stack bottom left (status row, line, replies) |
| The thread | The conversation layout: a phone-shaped LCD column on the right with a scrolling history and soft keys |
