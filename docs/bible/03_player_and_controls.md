# 03. Player, controls and interaction

## The player body

The player is a first-person body with visible arms and hands, and legs visible when looking down. No third-person camera. No name, no visible face except in mirrors and reflections, where the face is deliberately obscured by a cap and a heavy halftone print, like a bad photocopy.

### Movement

All speeds are tuning values in `data/tuning/player_movement.tres`.

| State | Speed (m/s) | Noise radius (m) on concrete | Notes |
| --- | --- | --- | --- |
| Crouch walk | 1.2 | 1.5 | Lowers silhouette; required to pass under some windows unseen |
| Walk | 1.8 | 3 | Default when holding a carried object with two hands |
| Jog | 3.6 | 8 | Default movement |
| Sprint | 6.0 | 15 | Drains stamina; impossible while carrying two-handed |
| Ladder climb | 1.0 vertical | 4 | |
| Swim | 1.2 | 6 | Only in the harbor; cold water drains stamina fast |

- **Acceleration:** 0 to jog in 0.15 s; stopping from sprint takes 0.3 s. Movement should feel weighty but never floaty.
- **Jump:** 0.45 m apex. The game is not a platformer.
- **Mantle:** automatic when jumping into a ledge between 0.5 m and 1.6 m high. Takes 0.6 s. Mantling is loud (noise radius 6 m).
- **Lean:** 25 degrees left or right, moves the camera 0.35 m sideways. Leaning does not move the body's collision, so peeking around corners is safe.
- **Fall damage:** starts above 3.5 m. Above 8 m is lethal.
- **Surface noise multipliers:** carpet 0.5, wood 1.0, concrete 1.0, metal 1.6, gravel 1.4, broken glass 2.0, puddles 1.3.

### Stamina

- 100 points. Sprint drains 12 per second. Regenerates 15 per second after 1 s of not sprinting.
- Hunger below 25 halves regeneration. Being awake past 04:00 caps stamina at 60 until the player sleeps.
- Stamina also drives lockpick steadiness and the shake on aim when throwing.

### Needs (light)

| Need | Drains | Effect when low | Fix |
| --- | --- | --- | --- |
| Hunger | 100 to 0 over about 1.5 in-game days | Below 25: slower stamina regen, shakier hands in minigames | Eat: corner store food, pizza, a fridge at home |
| Sleep | Not a meter; driven by the 04:00 rule | Stamina cap 60 | Sleep in any owned or rented bed |

Needs can never kill the player. They exist to make time and home matter.

### Health and injury

- 100 health. No regeneration above 40 without treatment.
- Injuries are visible on the arms (bandages, blood) and limit actions: a hand injury slows lockpicking and cooking by 30%.
- At 0 health the player collapses. Outcome: hospital (wake up in Port Carver General, $1,500 bill, carried dirty cash and product confiscated if police were present) or, if a rival crew did it, waking up in an alley robbed.
- First aid kits heal 30 over 5 seconds of animation.

## Camera

- Default FOV 75, adjustable 60 to 100.
- View bob on by default with an option to reduce or disable.
- Head height 1.65 m standing, 1.0 m crouched.
- Mouse sensitivity and gamepad curves exposed in settings. Gamepad has a light aim slowdown on interactables only, never on NPCs.

## Controls

Full remapping is required. Defaults:

| Action | Mouse and keyboard | Gamepad (Xbox layout) |
| --- | --- | --- |
| Move | WASD | Left stick |
| Look | Mouse | Right stick |
| Jog / walk toggle | Caps Lock | Click left stick (tap) |
| Sprint | Shift (hold) | Click left stick (hold) |
| Crouch | C (toggle), Ctrl (hold) | B |
| Jump / mantle | Space | A |
| Lean left / right | Q / E | LB / RB (hold) |
| Interact / use | F (tap) | X (tap) |
| Interact, careful (ease doors, quiet pickup) | F (hold) | X (hold) |
| Primary hand action (swing, throw, use tool) | Left mouse | Right trigger |
| Secondary (aim throw, block, brace) | Right mouse | Left trigger |
| Drop / put down held object | G | D-pad down (tap) |
| Inventory (bag) | Tab | View button |
| Phone / pager | P | D-pad up |
| Notebook | N | D-pad right |
| Map | M | D-pad left |
| Watch glance | Hold V | Hold Y |
| Quick slots 1 to 4 | 1 to 4 | Hold D-pad down, pick from a 4-slot wheel |
| Flashlight | L | Click right stick |
| Pause menu | Esc | Menu button |

### Getting around (no driving)

**The player never drives a car.** This is a design decision, not a missing feature: Port Carver is a dense, on-foot city where every building opens, so the map is built for walking, alleys and rooftops (see `design/map/`). Cars stay in the world as NPC traffic, police cruisers, parked loot and things you hire.

| Way to travel | Speed | How | Notes |
| --- | --- | --- | --- |
| On foot | Walk 1.8, jog 3.6, sprint 6.0 m/s | Always | The default. Alleys, the Rail Cut, fences and fire escapes are the shortcut network |
| Bicycle | 6.5 m/s | Buy at the swap meet, steal one off a rack | Fits down alleys and through the Rail Cut; quiet; a bike lock is a 2-pin lockpick |
| Delivery scooter | 9 m/s, top out 11 | Big Tony's only, during a shift | Work vehicle, not yours. Taking it off route for crime is possible but Tony docks your pay if it comes back scratched |
| Pedicab | 4.5 m/s loaded | Carver Pedicab Co., during a shift | The taxi job (see `06_activities.md`) |
| City bus | Fixed routes, every 12 in-game minutes | $1.25 fare | Five routes linking the districts; buses are also where people talk |
| Ride in a cab | Fast travel between hailing spots | $6 to $18 | You sit in the back. Cabbies talk, and the meter is a money sink early on |
| Your driver | Call a car to any curb | Rep 4+, hired staff (`07_economy.md`) | Kingpin status: you ride in the back of your own Bulldozr H2. The driver moves bulk product and is a staff member who can be arrested or flip |

**Riding controls** (bicycle, scooter, pedicab): W / S or the triggers to pedal or throttle and brake, A / D or the left stick to steer, Space or A to hop off, H for the bell or horn. First person, with handlebars in view; the scooter has the pizza box topper.

## Interaction model

### The rule

Everything the player can use shows a small white dot that becomes a short label when looked at within 2 m: "Open," "Pick up (TV, 14 kg)," "Talk," "Water plant." No outline glow, no highlight through walls.

### Tap versus hold

- **Tap** does the normal action at normal speed and noise.
- **Hold** does the careful version: eases a door open over 1.5 s with no creak, sets an object down silently, slides a drawer slowly.
- This single rule is the player's main stealth tool and must apply consistently to every door, drawer, window, object and container.

### Holding and carrying

- **Pocket items** (keys, cash, small bags, a wallet, tools) go straight to inventory.
- **One-handed objects** (a bottle, a brick, a laptop, a bag of soil) are held in the right hand and can be thrown or stowed if they fit.
- **Two-handed objects** (a TV, a crate, a body, a 25 kg bag of grow medium) block the view lower third, force walk speed, and prevent opening doors without setting them down first (unless the door is already ajar: push it with the object, which is loud).
- **Throwing:** hold primary to charge 0.2 to 1.0 s; throw distance scales with charge and stamina. Thrown objects make noise on impact based on weight and surface.

### Inventory

- **Pockets:** 6 slots, small items only.
- **Bag:** volume-based. A backpack holds 20 L, a duffel 45 L, a hockey bag 70 L. Each item has a volume (L) and weight (kg). Over 25 kg total carried slows jog speed by 20%; over 40 kg forces walk.
- **Carriers** are volume containers: scooter pizza box 15 L, bicycle basket 10 L, pedicab seat locker 40 L, your driver's car trunk 900 L (Rep 4+).
- Inventory screen is diegetic: the player looks down into the open bag in first person and items are laid out as low-poly objects with labels. A list view toggle exists for accessibility.

### Doors, windows and locks

| Object | States | Notes |
| --- | --- | --- |
| Door | Closed, ajar, open, locked, jammed, broken | Kicking takes 1 to 4 kicks by material: hollow wood 1, solid wood 3, steel never |
| Window | Closed, open, locked, broken | Breaking is loud (25 m radius); a glass cutter is quiet but takes 8 s |
| Lock tiers | None, cheap, standard, deadbolt, keypad, safe-grade | Each has its own tool or method (see minigames) |
| Keys | Physical items with a target door id | NPCs keep keys on hooks, under mats, in cars and pockets |

## Hands-on minigames

Every task is physical and first person. No progress bars and no quick time events. Each minigame has a skill that improves with use (see Skills) and never fails on a hidden roll.

### Lockpicking

- The lock fills the lower screen. A tension wrench sits in the keyhole; the pick is controlled by the mouse or right stick.
- Hold secondary to apply tension. Move the pick across 3 to 6 pins (by tier). Each pin has a "set" zone; when the pick is in it, a small click sound plays and the wrench nudges.
- Too much tension or too fast a movement drops pins. Breaking a pick happens only when tension is maxed while forcing a pin, and is telegraphed by a creaking sound first.
- Time: about 6 s for a cheap lock by a novice, 2 s by a master.

### Car break-ins

- Slide a slim jim down the window seal and feel for the linkage: a short timing minigame with a click when you catch it. Older cars only; newer cars need a smashed window (loud, see `05_npc_ai.md` car alarm noise).
- Once inside: the stereo, anything on the seats, the glovebox, and sometimes house keys or a garage opener. The player never drives the car away.

### Planting and tending

- Pots, soil and plants are physical. Water with a watering can by holding primary over the soil until the soil darkens. Overwatering shows standing water and yellowing leaves within an in-game day.
- Nutrients are poured by bottle; a measuring cap shows the dose. Light schedules are set by turning a timer dial on the wall.
- Harvesting: cut branches with shears, hang them on a drying line, trim leaves by clicking along the bud with scissors, then jar or bag.

### Cooking (fictional products)

- Stations are fictional and abstract: a mixing bowl, a burner with a heat dial, a tray. Ingredients are fictional supplies bought from contacts.
- The core skill is **holding heat in a band**: a needle gauge drifts and the player corrects it while adding ingredients in the order shown on a recipe card. Staying in the band raises quality; leaving it lowers quality, never explodes.
- Additives (parody brands like Choke-a-Cola) are dropped in during the final step and add an effect tag.

### Bagging and pressing

- Bagging: scoop product onto a scale, watch the digital readout reach the target weight, then seal the bag. Over-filling gives away product; under-filling angers customers if they notice (based on their Attention trait).
- Pill pressing: load mix into the hopper, pull the lever with a timed press. Uneven pressure creates broken pills.

### Haggling

- Prices are offered on a slider. The NPC's patience meter is a face that grows visibly annoyed. Haggling skill widens the acceptable window and shows the NPC's comfort zone more clearly.

### Counting cash

- Cash is physical: bills in rubber-banded stacks. Counting a stack is a short satisfying animation the player can skip after the first time. Short-changed payments from customers can only be caught by counting.

## Skills

Skills improve through use, never through points. Six skills, five ranks each. Each rank has a clear visible effect.

| Skill | Improves by | Rank effects (1 to 5) |
| --- | --- | --- |
| Green Thumb | Tending, harvesting, trimming | Yield +5% per rank; reads plant problems a day earlier at rank 3; rank 5 unlocks cloning |
| Chemistry | Cooking and pressing | Heat band widens per rank; rank 3 unlocks a second additive slot; rank 5 unlocks signature recipes |
| Lockwork | Picking locks, car break-ins | More pins forgiven, faster, rank 4 opens keypads with a reader, rank 5 cracks safes by ear |
| Stealth | Time spent undetected near NPCs | Footstep noise -8% per rank; rank 3 shows a subtle tension pulse when an NPC turns toward you |
| Boxing | Heavy bag, sparring and fights won (`15_body_food_training.md`) | Faster punches, a block window, rank 3 counter-punch, rank 5 one-hit knock-down on unaware targets |
| Haggling | Successful haggles | Wider window, better wholesale offers, rank 5 lets you re-negotiate a mob cut |

Thresholds are tuning values. Target: rank 3 in most skills by about 15 hours of play.

## Death and failure

There is no game over. Every failure opens content:

- **Arrested:** holding cell, phone call, bail or jail (see `08_heat_and_police.md`).
- **Collapsed:** hospital bill or robbed in an alley.
- **Evicted:** possessions on the curb for 24 in-game hours.
- **Robbed by a rival crew:** a revenge job opens.

## Saving

- Save anywhere outside active pursuit or an active alarm.
- Autosave every in-game day at 04:00 and on entering any owned property.
- Three manual slots plus a rotating autosave set of three.
- Hardcore option: single autosave slot, no manual saves.

## Accessibility (required, not optional)

- Full remapping, toggle vs hold for every hold action.
- Subtitles with speaker names and background contrast.
- Separate volume sliders for radio, dialogue, effects and ambience.
- Minigame assist: wider windows for lockpicking, heat band and timing.
- Colorblind-safe indicators on the watch and phone.
- Flat HUD option that mirrors diegetic info (time, heat bars, money) on screen.
- Motion options: view bob, head sway and camera shake each adjustable.
