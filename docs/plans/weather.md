# Weather: a rain city with rare clear days (plan)

Status: **built 2026-12-10** (go given). Steps 1 to 6 done. Still open: matching HOOD's rain once a reference clip arrives, and weather sound (chapter 09, with the audio work).

## What the developer asked for (2026-12-10)

- Port Carver is mainly rainy. Clear days come sparsely in between.
- The first clear day after rain shows a hot, smoggy haze left over from the wet days before it.
- If it stays clear for several days, the haze lifts into a beautiful golden-sun city.
- The city must look as good in rain as it does clear.
- Rain modelled after the rain in HOOD.

## The weather over days (simulation)

The weather is one simulation value, so it runs headless and is saved. It lives in a new `WeatherSystem` under `scripts/sim/`, with its own seeded RNG, and announces changes on the event bus (`weather_changed`).

| State | Share of days (target) | Looks like |
| --- | --- | --- |
| Rain | about 45% | Steady rain all day, wet everything, puddles, grey-green fog |
| Downpour | about 10% | Heavy slanted rain, short sight lines, gutters running, occasional thunder |
| Drizzle | about 15% | Light rain or mist, wet ground, soft fog |
| Clear | about 30% | Dry, sun out. Its look depends on the haze (below) |

- **Days come in spells, not coin flips.** Tomorrow's weather is picked from a table keyed by today's (a Markov chain), so rain runs for several days and a clear day is an event. The table and the target shares live in `data/tuning/weather.tres`.
- **Haze is its own number (0 to 1).** Each rain day pushes it up (humidity). Each clear day multiplies it down (by 0.45 per day, tunable).
  - First clear day after rain: haze is high, which gives the hot smoggy haze. The sun is a pale disc, the fog is warm grey-yellow and close, and distant blocks wash out.
  - Clear day 2 to 3: the haze thins.
  - When haze drops below 0.2: **golden city**. The sun is low and warm, the shadows are long, the air is clear, and the fog pulls back far.
- **The weather can change within a day.** Rain can start or stop at a set hour, and fade in over about 10 minutes of game time, so a day is not locked to one state.
- **Debug:** a console or debug-map key sets the weather and haze directly, for screenshots and tuning.

## The look (rendering)

The weather does not replace the day, dusk and night presets. It sits on top of them, as a `WeatherLook` resource per state. That resource scales fog density and colour, sun energy and tint, ambient light and glow, and sets the surface wetness, so every time of day works in every weather.

**Rain, in the Clean PS2 style:**
- **Streaks:** thin slanted streak quads in a box that follows the camera, angled with the wind, with density by state. Under street lamps they catch the light: an additive sodium tint inside lamp pools at night.
- **Splashes:** small splash sprites on the ground near the player, and drips off roof edges and fire escapes.
- **Wet surfaces:** one global `wetness` value in `world_surface.gdshader` and the prop shaders.
  - Albedo darkens about 30%. Roughness drops, so lamps, windows and neon smear into long reflections on the asphalt.
  - Puddles sit in the gutters and low spots from a noise mask, with ripple rings while it rains.
  - Walls get dark run-off streaks under ledges and sills.
- **Air:** fog closes in and goes grey-green by day and navy by night. The light halos around lamps grow, using the volumetric fog that is already in the dusk and night presets.
- **Rainy nights are the money shot:** near-black streets with every practical (sodium, neon, lit windows) doubled in wet reflections. That is how rain looks as good as the clear days.
- **After rain:** surfaces dry over a couple of game hours. Puddles shrink last.

**Clear, by haze:**
- **Hazy:** warm grey fog close in, a soft sun, low contrast, and a slightly yellow-brown sky colour (smog).
- **Golden:** low warm sun (`#ffc488` pushed warmer), long shadows, far fog, and the highest saturation of the four states.

## About "like the rain in HOOD"

*Assumption:* I could not find footage or a description of rain in HOOD. The HOOD on itch.io (by woodenwatch) is a 320x200 DOOM-like and mentions no weather, and the bible's notes on HOOD (chapter 10, "Low Tide grade") cover only its grade. The plan above uses the usual PS2-era rain recipe: camera-following streaks, wet reflective ground, and fog plus halos. **Please send a screenshot or a short clip of the HOOD rain you mean**, and I will match its streak density, angle and colour, and how wet the ground reads.

## Sound

Rain loops by state, layered by surface: on the street, on awnings and metal, and dripping in alleys. Gutters run during a downpour, with distant thunder. Indoors, the rain is muffled on windows. Clear golden days get the busier street bed (chapter 09, "The city never goes quiet").

## Later hooks (not in this plan, go to IDEAS)

- NPCs: umbrellas, fewer people out in a downpour, people sheltering under awnings (Phase 4).
- Stealth: rain masks footsteps and shortens witness sight lines (chapter 05).
- Activities: wet roofs slip on rooftop routes. Grows care about humidity. Fewer cops on foot in a downpour (chapter 08).

## Steps (on "go")

1. `WeatherTuning` resource and `data/tuning/weather.tres`. `WeatherSystem` in `scripts/sim/` with seeded day spells and haze. GUT tests: shares over a 365-day soak land within ±5% of the targets, and haze reaches golden after N clear days.
2. `WeatherLook` resources (rain, downpour, drizzle, clear hazy, clear golden), blended into the LightRig on top of the time-of-day preset.
3. Wetness in the world and prop shaders: darkening, roughness, puddle mask, ripples, run-off streaks.
4. Rain streaks, splashes and drips, as GPU particles that follow the camera.
5. A weather debug key, plus a shot tool: the same street in each weather × day/dusk/night, as a contact sheet.
6. Bible: a new weather section in chapter 10 (look), chapter 04 (sim value and event) and chapter 12 (data spec), plus a production plan line. Proposal: weather goes into Phase 3B next to the look work, because the look has to be proven wet as well as dry. The gameplay hooks stay in later phases.

Checks: build, placement check, route check, GUT (with the new weather tests), the weather contact sheet, and a qa-playtest run at night in rain.
