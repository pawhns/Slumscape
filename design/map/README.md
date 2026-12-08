# Port Carver map v2 (official)

The build blueprint for the city. It's for the team building the world, not the map the player sees in game. Everything here is meant to be built 1:1.

| File | Use |
| --- | --- |
| `port_carver_v2_annotated.png` | The blueprint: districts, launch boundary, bridges, street names, and every place shaded on its real footprint with size and floors in the legend |
| `port_carver_v2_base.webp` | The developer's street layout, untouched. All coordinates are pixels in this image (x east, y south) |
| `lots_v2.json` | Every lot pulled from the base: drawn buildings, open lots, leftover yards and whole blocks, with centre, angle, length, width, area and district. The Phase 3 world builder reads this |
| `places_v2.csv` | Each place: its lot, size class, footprint, floors, and how far it moved from the sketch |
| `lots_v2.py` | Extracts the lots and fits the places. Size classes and the place-to-class table are at the top |
| `annotate_v2.py` | Draws the blueprint. District shapes, sketch positions, streets and bridges are tables at the top |
| `streets_v2.py` | Street geometry for the world builder: a distance field from the drawn street lines (curbs at a fixed offset, so every street is two lanes with smooth curbs) and the lots pulled back behind the sidewalk. Writes into `game/data/world/`; run it after `lots_v2.py`, then rebuild the world |
| `v1/` | The old generated map (1.4 x 1.2 km, Tiled project, growth history). Archived, not used |

Regenerate everything: `python annotate_v2.py` (it runs `lots_v2.py` too). Needs Python with numpy and Pillow.

## Scale

**1 px of the base = 1.5 m.** The city is about 2.1 by 1.4 km and the launch area (east of the river) about 0.7 by 1 km. At this scale the drawn rowhouses come out about 7.5 m wide, blocks about 50 by 100 m, and the streets about 9 m: two lanes with tight sidewalks, right for an old East Coast city. To change it, edit `M_PER_PX` in `lots_v2.py` and rerun.

## Districts

| District | Where | Opens |
| --- | --- | --- |
| Mercer Flats | East bank, inland of the Old Harbor | Launch |
| The Docks: Old Harbor | North tip of the east side and the crooked Front Street strip along the coast | Launch |
| The Docks: Container Port | South of Carver Avenue along the coast | Launch |
| Ironside | West bank, south of Carver Avenue | Update 1 |
| Gilman Heights | Southwest | Update 2 |
| Downtown | North of Carver Avenue, west of Bayview | Update 3 |
| Bayview | The north shore | Update 4 |

The five river bridges are barricaded at launch.

## How places get their buildings

Each place has a size class (`SIZES` in `lots_v2.py`): which lot kinds it can use, a ground footprint range in m², and floors. A shop takes a 100 to 400 m² drawn building, the Carver Arms a 200 to 500 m² one at 4 floors, and a yard, campus or park takes an open lot or a whole block. When a place takes a whole block, the small buildings drawn in it are replaced by that one use. The fitter picks the nearest free lot of the right class inside the place's district. Piers, the marina and the bait shop are on the water and have no lot.

## Known rough spots

- The Seaborne casino site took a superblock that spans the faint curved streets in the Container Port. That works for a fenced construction site, but those streets don't exist until the casino opens.
- Carver Commons is about 90 x 42 m. The layout has no larger open space north of Carver Avenue, so the bible's "one real park" is small.
- The Rail Cut route is drawn by hand. The base layout has no rail line.
- Service alleys are drawn by hand too (`ALLEYS` in `annotate_v2.py`); so far only the garage apartment's.
