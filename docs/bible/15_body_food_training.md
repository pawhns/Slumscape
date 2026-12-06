# 15. Body, food and training

The player and every citizen have a body that changes over time. You get heavier on a corner-store diet, harder from working out, and softer when you stop. NPCs are built the same way, so the city is full of different people, and some of them change as their lives change. Pillar served: **a world you live in**. Body systems give the days a rhythm (eat, work, train, sleep), turn the apartment and the gym into places with a purpose, and feed directly into crime systems (intimidation, chases, witness descriptions, pat-downs).

Design stance: **gamified, not a health simulator.** No calorie numbers, no scales, no "ideal" body. Each body has real advantages and drawbacks, and the game never comments on how anyone looks.

## The two tracks

Every body has two independent tracks with 5 levels each: **Fat** and **Fit**. A body can be high on both (a strongman), low on both (a skinny kid), or anything in between: 25 combinations.

| Level | Fat | Fit |
| --- | --- | --- |
| 1 | Lean | Untrained |
| 2 | Average | Active |
| 3 | Soft, a visible gut | Toned |
| 4 | Heavy | Strong |
| 5 | Very heavy | Peak (rare) |

The player starts at **Fat 2 / Fit 1**.

### How levels move: points and thresholds

Each track has hidden points from 0 to 100. Levels are thresholds on the points, and the thresholds at the extremes are far apart, so the last level each way takes real commitment:

| Level | Fat points needed | Fit points needed |
| --- | --- | --- |
| 1 | 0 | 0 |
| 2 | 15 | 15 |
| 3 | 35 | 35 |
| 4 | 60 | 62 |
| 5 | 90 | 92 |

- **Hysteresis:** you drop a level only when points fall 5 below its threshold. A single bad day never flips the body back and forth.
- **Body changes apply when you sleep,** with a short "Huh." moment the next morning in the bathroom mirror. Nothing pops mid-scene.

### Fat points

Calculated once per in-game day, at sleep:

```
balance = fuel_eaten - fuel_burned          (fuel units, see Food)
fat_points += clamp(balance * 0.12, -2.5, +2.0)
```

- **Burned:** base 10 per day. Add walking and running (1 per km), sprint time, jobs (a scooter delivery shift is 3, a pedicab shift is 7, a moving job is 6), and workouts (2 to 6 each).
- **Daily cap:** the clamp makes gaining from Fat 1 to Fat 5 take about **40 in-game days** of eating far over your needs and never moving: a lot of ignoring it. Losing is a little faster than gaining, so a player who wants to come back can.
- **Skipping meals** never speeds loss beyond the cap. Hunger under 25 still applies its penalties (slower stamina, shaky hands), so starving is always worse than eating normally.

### Fit points

```
per workout session: fit_points += session_gain * quality * (1 - fit_points / 115)
detraining: after 3 days without training, fit_points -= 0.4 per day (never below the level 2 floor once you've reached level 3)
```

- **Session gain:** 0.6 to 1.6 by exercise (see Workouts), times a 0 to 1 quality score from the minigame.
- **Diminishing returns:** the `(1 - fit_points / 115)` term makes Fit 5 take about **60 in-game days** of near-daily good sessions with a decent diet.
- **Gates for Fit 5:**
  - a gym membership, since home equipment tops out at Fit 4
  - protein (Fuel eaten at least matches Fuel burned on training days)
  - at most 2 missed days in any 7
- **Recovery:** the same muscle group trained two days running gives half the gain (sore). Sleeping in your own bed gives full recovery, a motel bed or a couch 70%.

## What the body does in play

Every level has a mechanical effect, and every extreme has a cost. These are additions to the stats in `03_player_and_controls.md`.

| Effect | Fat 1 | Fat 3 | Fat 5 | Fit 1 | Fit 3 | Fit 5 |
| --- | --- | --- | --- | --- | --- | --- |
| Max stamina | 100 | 95 | 80 | 90 | 105 | 125 |
| Sprint speed | x1.0 | x0.97 | x0.88 | x0.95 | x1.0 | x1.06 |
| Melee damage | x0.9 | x1.0 | x1.1 | x0.85 | x1.0 | x1.3 |
| Knock-down resistance | low | mid | high | low | mid | high |
| Carry limit (kg, before slowdown) | 25 | 27 | 30 | 22 | 27 | 36 |
| Intimidation (collections, muggings, bounties) | 0 | +1 | +2 | 0 | +1 | +3 |
| Pat-down concealment slots | 1 | 2 | 3 | 1 | 1 | 1 |
| Climb and vault speed | x1.1 | x1.0 | x0.75 | x0.9 | x1.0 | x1.15 |
| Squeeze through windows and vents | yes | yes | no | yes | yes | yes |
| Noise on stairs and floors | x0.9 | x1.0 | x1.25 | x1.0 | x1.0 | x1.0 |

**Intimidation** adds to the existing collection and mugging checks. A debtor facing a Fit 5 collector pays up a stage earlier. A shopkeeper behind the counter is more likely to hand over the register to a Fat 5 robber in a puffer jacket. Big bodies also hide more under clothes, so a Fat 5 player in a puffer gets 4 pat-down slots.

**Witnesses** record build along with clothes: "skinny", "average", "heavy-set", "big", "built". Changing your body is the slowest disguise in the game but the hardest to see through. A player who bulks up over a month after a famous robbery stops matching the sketch.

**First person:** your forearms, hands and belly (when you look down) come from your actual body, so the change is visible in normal play, not only in mirrors. Sleeves and shirts refit automatically, because every garment is generated from the body (chapter 10).

**Clothes:** nothing ever stops fitting. Clothing has no sizes, because garments are built from the body.

## Food

Food has two numbers the player never sees as numbers: **Fuel** (energy, shown as 1 to 5 pips) and **Hunger** (how much of the hunger bar it fills). There's also a **type**, shown as an icon.

| Type | Examples (parody brands, chapter 1) | Fuel | Notes |
| --- | --- | --- | --- |
| Junk | Choke-a-Cola, Mr. Sleezy, corner-store hot dog, Dunkin' Donuts parody (Dunkin' Dozen) | High for the hunger filled | Cheap, everywhere, gives a short stamina kick |
| Takeout | Big Tony's slice, Chinese takeout, Clucky's bucket | High | Can be delivered to your door from Rep 2 |
| Home-cooked | Groceries cooked on your stove (a simple 3-step minigame) | Medium | Cheaper per meal; cooking at home also +5% to "lived-in" apartment buffs |
| Lean | Diner egg-white plate, tuna, salad bar, Bull Rush Zero | Low | Fills hunger, little fuel |
| Protein | Shakes from the gym bar, chicken from the deli | Medium | Counts toward the Fit 5 gate on training days |
| Booze | Sudz Light | Medium, empty | Lowers next-day workout quality by 30% |

- **Fuel needs:** an inactive day burns about 10 fuel. A slice is 3, a corner-store hot dog 2, a full takeout meal 5, home cooking 2 to 3, a lean meal 1.
- **Junk food is a convenience trade:** fast, everywhere and cheap, at the cost of fat points. Home cooking is cheaper but needs a kitchen, groceries and time.
- **Fridge and pantry:** in your apartment they hold groceries that spoil over in-game days. A full fridge is a small, satisfying sign of a life getting together.

## Workouts and the minigames

Every exercise is a short first-person minigame. You see your own arms do the work, with the equipment in your hands. All of them follow three rules:
- **Rhythm over mashing:** spamming the button gives sloppy reps that don't count.
- **Fatigue shows on the body:** the animation slows, the arms shake, the breathing gets louder.
- **Quality score:** each set ends with a quality score from 0 to 1, from clean reps out of the target count. That feeds Fit points.

A session is 3 sets, 2 to 4 minutes of real time, and advances the clock by 45 in-game minutes.

### Curls (dumbbells; home or gym)

- **Goal:** 20 reps per set, both arms in view, each holding a dumbbell.
- **Controls:** click (or the right trigger) to curl. Both forearms rise together on the press and lower on release, so each click is one rep.
- **Rhythm:** a rep counts only if the arms reach the top and come back down before the next click. A small ring around the crosshair fills as the arms lower and turns green at the bottom. Clicking before green gives a half rep (the arm jerks, a grunt plays, no count).
- **Fatigue:** each rep slows the lowering by 3%. From rep 14 the arms shake and the green window narrows.
- **Failure:** 3 bad reps in a row ends the set early.
- **Rank feel:** at Fit 4+ the same weight moves visibly faster. Heavier dumbbells unlock at Fit 3 (swap meet or gym) and give 1.3x gain.

### Push-ups (home, anywhere)

- **Controls:** hold to lower and release to push. The camera dips toward the floor and your hands frame the view.
- **Timing:** release at the bottom marker for a clean rep. Releasing too early gives a half rep.
- **Fatigue:** the push gets slower and the camera trembles.

### Sit-ups (home)

- Alternate left and right clicks in rhythm with the breathing sound. The camera rocks up toward your knees.

### Bench press (gym, needs a spotter for heavy weight)

- **Controls:** hold to lower the bar, then mash to press it back up.
- **Weight:** the bar can be loaded with plates.
- **Failure:** if the bar stalls, the gym NPC spotting you (if you asked one) helps it up. Without a spotter you're pinned and lose 10 health and some dignity: the gym laughs, and it gets mentioned in the next day's gossip at the gym.

### Heavy bag (gym, boxing club)

- **Controls:** on-screen prompts call jab, cross, hook, using left and right clicks with a direction.
- **Training value:** counts for melee training. It improves the new Boxing skill and gives a small amount of Fit.

### Pull-up bar (parks, the gym)

- **Controls:** hold to pull and release to lower, while keeping a swing meter centered.
- **Social:** public. NPCs at the park may stop and watch, and fellow regulars nod at you after a week.

### Running (anywhere)

- **Mechanics:** a jogging route through the district. Keep pace inside a band by tapping (like the cooking heat band), with burn shown by breathing and vignette.
- **Training value:** builds stamina and burns fuel. Fewer Fit points than strength work but no equipment needed.
- **Side effect:** you see the neighborhood: a running route is a scouting route.

### Where to train

| Place | What | Cost | Notes |
| --- | --- | --- | --- |
| Apartment floor | Push-ups, sit-ups | Free | Caps at Fit 3 |
| Home dumbbells, bench | Curls, light bench | $60 to $240 at the swap meet, or stolen | Caps at Fit 4; takes floor space |
| Parks | Pull-up bar, running | Free | Public, social, NPCs watch |
| Iron Pier Gym (Mercer Flats) | Everything plus the heavy bag | $35 a month | Old-school; the owner is retired muscle and knows people; a place to recruit Muscle-tier staff |
| Golden Bod Fitness (Bayview) | Everything, nicer | $90 a month | Mirrors everywhere, rich regulars, good for networking legal businesses |
| Ruiz Boxing Club | Heavy bag, sparring | $20 a month | Sparring with NPCs; unlocks the Boxing skill |

### New skill: Boxing (replaces Driving, since the player never drives)

- **Improves by:** heavy bag, sparring and fights won.
- **Effects per rank:** faster punches, a block window, rank 3 counter-punch, rank 5 one-hit knock-down on unaware targets.
- **Ties to the crime loop:** it fits the beating-up-debtors loop and the bounty work.

## NPC bodies

Every citizen is generated with a Fat and Fit level, weighted by district, age and job:

| Group | Typical Fat | Typical Fit |
| --- | --- | --- |
| Dockworkers | 2 to 4 | 3 to 4 |
| Office and downtown | 2 to 3 | 1 to 2 |
| Teens and corner kids | 1 to 2 | 1 to 3 |
| Cops | 2 to 4 | 2 to 3 |
| Ferrante muscle and bouncers | 3 to 5 | 3 to 5 |
| Gym regulars | 1 to 3 | 3 to 5 |
| Retirees | 2 to 4 | 1 |

- **Bodies change with lives (A-Life):** the offline simulation moves NPC points once per in-game week from their routine.
  - Citizens with a gym habit go to the gym in their schedule and slowly firm up.
  - Someone who gets rich (a dealer you supply, a business owner) gets heavier from eating out.
  - Someone the player ruined gets thinner.
  - Regulars at your fronts notice changes in each other and gossip about them.
- **Mechanical effects use the same table as the player:**
  - Fit 4+ NPCs fight back when mugged and chase you faster.
  - Fat 4+ NPCs give up chases sooner but knock you down if they connect.
  - Big, fit NPCs are the ones you can hire as Muscle.
- **Visible variety:** 25 shapes times the existing skins, faces and outfits.

## Making it feel lived in

- **Mirror moments:** the bathroom mirror, shop windows and car windows show your real body.
- **Comments:** your mother on the phone, Mrs. Okafor, and the gym owner react to big changes in a line or two, written to tease, not shame.
- **Gym routine:** the same NPCs are at the gym at the same times. Spot one and they'll spot you.
- **Sweat:** shirts darken under the arms after workouts and running until you change or shower. NPCs within 2 m notice.
- **Shower:** at home or the gym. It resets sweat and gives a small morning stamina buff.

## Settings

- **Body changes: On / Off.** Off locks your body at the start levels; food and training still work for stamina and skills.
- **Workout minigames: Full / Short / Auto.** Short is 1 set. Auto skips the minigame at quality 0.7.
- **Rhythm windows:** widened by the minigame-assist setting from chapter 3.

## Tech notes

- **Fit reads as athletic, not bodybuilder:** shoulders, back and arms carry the change. The waist is never pinched and the chest stays nearly flat, because big pecs and a narrow waist on low-poly bodies read as grotesque.
- **Body shapes:** the MakeHuman body uses per-level shape targets plus the macro weight and muscle sliders (`tools/npc_pipeline/bodytypes.py`). Level 5 pushes past MakeHuman's slider maximum on purpose, because levels must read at 20 m in a PS2-resolution game.
- **Godot implementation:**
  - Export the 25 combinations as blend shapes on one rigged body: Fat 2 to 5 and Fit 2 to 5 as 8 shapes, combined at runtime.
  - Garments get the same blend shapes, transferred in Blender with MPFB2's fit tools, so clothes follow the body without regeneration.
- **Applying changes:** body levels change only at sleep, so blend shape weights change once per day per body.

## Production

- **Phase 4 (embodied NPCs):** NPCs spawn with their Fat and Fit levels, and the blend shapes are in.
- **Phase 5 (money, apartment):** food types, fridge, fuel balance at sleep and Fat points for the player, plus the mirror.
- **Phase 11 (gig jobs):** workouts at home (push-ups, sit-ups, curls), the Fit track, and running routes.
- **Phase 15 (v1 content):**
  - Iron Pier Gym, bench and heavy bag, and the Boxing skill
  - NPC body drift in the A-Life simulation
  - the comments and gym regulars
- **Scope levers:** the boxing club, sparring, sweat, and Golden Bod can move to after launch.

![Fat levels 1 to 5, and Fit levels 1 to 5](img/body_levels.jpg)
