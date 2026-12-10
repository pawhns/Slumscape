# Housing blocks like Bronx walk-ups (direction, for Phase 3B pass 3)

Status: **direction noted 2026-12-10, waiting for the developer's "go"** before any lot, floor count or kit change.

## What the developer asked for

Housing areas like New York apartments: steps outside, walk-down entries, and an immersive streetscape like the Bronx.

## What that means on the street (proposal)

- **Walk-up apartment buildings:** 4 to 6 storeys of brick with a cast-stone or pressed-metal cornice, and 2 to 4 windows per floor per unit width. They line the street wall to wall, with no gaps.
- **Stoops:** 4 to 7 steps up to a raised first floor, with iron railings and a landing at the door. People sit on them (pass 5, "Lived in": "a chair on the stoop").
- **Walk-downs (areaways):** a short stair down beside or under the stoop to a basement door (super's flat, a laundry, a storefront church, a small grow room later). They sit behind low iron fences, with trash cans in the areaway.
- **Street life layers:** fire escapes on the fronts, window AC units, clotheslines in the backyards, corner bodegas at the ends of blocks, and elevated-track or rail-cut views where the map has them (the Rail Cut runs through Mercer Flats).

## Fit with the bible

- Chapter 10, pass 3 already lists "rowhouse facades, storefronts, **stoops**, fire escapes". Walk-downs and taller walk-up masses are additions to that kit, not a conflict.
- Chapter 18 gains real entry points: an areaway basement door, a stoop door and an under-stoop crawl.
- Mercer Flats is described as "brick rowhouses" (chapter 01). Walk-ups mixed in among the rowhouses is a refinement. If the developer wants Mercer to be mostly 5 to 6 storey walk-ups, the floor ranges in `default_floor_ranges` change, which is a big change by the working rules (it raises many buildings and moves rooftop routes). That needs its own written plan and a "go".

## Steps (on "go")

1. Kit, one archetype per request (working rules): stoop (purpose, about 1.8 m wide, 4 to 7 risers of 0.18 m, cast stone, box collision per step run, pivot at the sidewalk front edge centre) → areaway stair with railing → walk-up facade bay modules → cornice.
2. Block rules in the world builder: which lots get stoops, and which get walk-downs.
3. Bible updates: chapters 01, 10 and 18.
