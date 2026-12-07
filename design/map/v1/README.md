# Port Carver base map

A starting layout for the city, built in the order a real New England port town grows and dies. Use it as the base for placing businesses, then hand it to Claude Code for the Godot world builder.

| File | Use |
| --- | --- |
| `port_carver_map.png` | Labelled print map (4200 x 3600 px): districts, street names, lot numbers, the 30 places already in the bible |
| `port_carver_growth.png` | How the city grew, 1700 to 2003 |
| `port_carver.tmx` | **Tiled project.** Open in Tiled (free). Layers: base image, Water, Districts, Roads and rail, Lots, Landmarks, and an empty **Businesses (yours)** layer |
| `port_carver_bg.png` | Plain background for Tiled, 1 px = 1 m |
| `port_carver.svg` | Same map as vectors, for Inkscape or Illustrator. Each lot is a path with its lot ID |
| `lots.csv` | Every lot: ID, district, era, zoning, state, area, centre, business, notes. Open in any spreadsheet |
| `build_map.py` | Regenerates everything. Edit roads or districts here and rerun `python build_map.py` |

**Scale:** 1 px = 1 m, north up. The map is 1.4 km by 1.2 km with 660 lots.

## How the city grew (why it looks the way it does)

1. **1690s, the village.** Fishermen settle where the Carver River meets a sheltered cove. Front Street and Water Street bend along the old shoreline. The lanes are narrow and crooked and the lots are tiny, because nothing was planned. The old village green is now Pump Square.
2. **1702, the Old Post Road.** A cart track inland from the harbor. It's the only diagonal street in the city and still cuts across every later grid.
3. **1834, the mills.** The river falls provided water power. A canal was dug along the west bank, and the Carver Woolen Mill and worker streets went up in Ironside on big industrial blocks.
4. **1872, the railroad.** It comes in from the west, crosses the river and runs through the Rail Cut, a trench through what became Mercer Flats, down to the harbor.
5. **1885 to 1915, the boom.**
   - **Mercer Flats:** speculators laid out a rowhouse grid parallel to the shore, so it sits at an angle to everything else.
   - **Downtown:** a square civic grid north of Carver Avenue, the old streetcar line.
   - **Bayview:** captains' and mill owners' mansions along the bluff.
   - **Carver Commons:** a park, set aside in 1896.
6. **1952 to 1965, the suburbs.** Gilman Heights gets curving streets and cul-de-sacs on the hill northwest of the river, for families leaving the old city.
7. **1962, the Harbor Expressway.** An elevated highway cut straight through between downtown and Bayview, then through the east edge of Mercer Flats. The blocks under it were cleared and are still parking and empty lots.
8. **1974, the container port.** Landfill east of the old cove. The finger piers and the Old Harbor lost their trade.
9. **1981 onward, the decline.**
   - **Ironside:** the mill closed.
   - **Downtown:** the bank failed in 1991, and the Carver Trust tower is empty.
   - **Everywhere:** about a third of the old districts are boarded up, demolished or turned into parking.
   - **Bayview:** got condos and a marina, dug in 1984.
   - **The casino site:** the Seaborne casino is going up on the port.

## Lot states and zoning

- **States:**
  - `occupied`
  - `vacant` (a boarded-up building)
  - `empty lot` (the building was demolished)
  - `parking` (a building used to stand there)
  - Decline is heaviest in Ironside and under the expressway.
- **Zoning:**
  - `mixed`: shop on the ground floor, flats above. Along Carver Avenue, the Post Road and the Old Harbor.
  - `residential`, `commercial`, `industrial`, `estate` and `yard`
  - `park` and `civic`

## Placing businesses

- **In Tiled:**
  1. Open `port_carver.tmx`.
  2. Select a lot in the Lots layer.
  3. Fill its `business` property.
  4. To mark a spot on its own, drop a point in the **Businesses (yours)** layer.
- **In the spreadsheet:** fill the `business` and `notes` columns in `lots.csv`.
- **Either way:** Claude Code can read both when it builds the world (`04_alife.md` blocks and businesses, `12_data_specs.md` world definitions).

Lot IDs use a district code and a number: GH Gilman Heights, IR Ironside, CC Carver Commons, DT Downtown, MF Mercer Flats, OH Old Harbor, CP Container Port, BV Bayview.

## Lessons from real game cities, and where they show up on this map

| Game | What it does well | Applied here |
| --- | --- | --- |
| **GTA III** (2001), Liberty City, about 8 km² | Three islands opened one at a time; bridges "closed" by a bomb threat and repairs until the story unlocks them | Four named crossings over the Carver River are the only links between districts. The **Falls Bridge is closed for repairs** until the Ironside update; Gilman and Downtown gate the same way by update. Bridges are also where police set roadblocks |
| **GTA IV** (2008), Liberty City | Navigation by skyline: you know where you are from the towers you can see | Seven skyline landmarks (blue triangles): mill smokestack, Carver Trust tower, container cranes, casino tower crane, water tower, City Hall clock, harbor light. Each is visible from most streets |
| **Mafia** (2002), Lost Heaven | A period city whose districts each read as a different decade and class | Each district is a different era with its own lot size, street pattern and building type (village lanes, mill blocks, rowhouse grid, civic grid, cul-de-sacs, landfill yards) |
| **Yakuza / Like a Dragon**, Kamurocho | A tiny district packed with places; developers say density and vertical, multi-tenant buildings make it memorable, and players learn it by heart | v1 is only 0.28 km² (Mercer Flats and the Docks). Every lot is enterable and most mixed lots stack a shop with flats above. Depth instead of size |
| **Shadows of Doubt** | A dense block city where every apartment is a real home on a schedule | 660 lots, each with an ID, state and zoning, so the A-Life simulation can give every one an owner, tenants and hours |
| **Bully** (2006), Bullworth | A small town with clear districts and short trips between them | Whole city is 1.4 by 1.2 km: about 6 minutes to jog end to end at 3.6 m/s |
| **Thief** and **Dishonored** | Rooftops, back alleys and service routes give stealth a second map on top of the streets | **Service alleys** run through the middle of every Mercer Flats block and loading alleys through downtown, the real Baltimore and Philadelphia rowhouse pattern. They are the burglary, foot-chase and dealing network |
| **The Getaway** (2002) | A real city's road hierarchy makes driving readable without a minimap | Expressway > avenues (Carver Avenue, Old Post Road, Harbor Boulevard) > streets > alleys. Avenues are tinted on the map |

**Metrics used (from the Wireframe "CityCraft" articles on game city scale):**
- **Blocks:** a small block should take 30 to 40 seconds to walk in a game. Mercer blocks are 82 by 80 m, about 23 seconds at jog.
- **Street proportions:** a building-height-to-street-width ratio near 1:1 feels walkable. Rowhouse streets are 11 m wide with 3 to 4 storey buildings (11 to 14 m tall).
- **Road layout:** use T-junctions and varied block sizes instead of a perfect grid. Here the two grids meet at an angle and the Post Road cuts diagonally across both.

![Scale compared with GTA maps](port_carver_scale.png)

Sources:
- [Insider Gaming: every GTA map and its size](https://insider-gaming.com/a-list-of-every-gta-map-and-its-size/)
- [PC Gamer: how zakkyo buildings make Like a Dragon's cities compact and memorable](https://pcgamer.com/games/action/a-unique-aspect-of-japanese-architecture-turned-out-to-be-a-key-reason-the-like-a-dragon-games-can-reuse-assets-so-effectively-and-deliver-more-compact-memorable-open-worlds-than-western-cities)
- [Wireframe: CityCraft, ten tips for building better game cities](https://wireframe.raspberrypi.com/articles/citycraft-ten-tips-for-building-better-game-cities)
- [Wireframe: making cities, the importance of size, scale and metrics](https://wireframe.raspberrypi.com/articles/making-cities-the-importance-of-size-scale-and-metrics)

## Map v2 draft (2026-12-07)

The developer's new street layout, annotated: `port_carver_v2_annotated.png` (base image `port_carver_v2_base.webp`, regenerate with `python annotate_v2.py`; all district polygons and place positions are tables at the top of that script). Cropped to x 480..1880 of the base, about 1.4 by 0.96 km at 1 px = 1 m, the same footprint as v1.

- **Launch is east of the river:** Mercer Flats, the Docks: Old Harbor, the Docks: Container Port. The five river bridges are barricaded until Update 1.
- **West of the river, locked:** Ironside (Update 1, the riverbank mills), Gilman Heights (Update 2), Downtown (Update 3, Carver Commons inside it), Bayview (Update 4, the north shore).
- Draft only: the bible and `lots.csv` still describe v1 until the developer approves v2.
