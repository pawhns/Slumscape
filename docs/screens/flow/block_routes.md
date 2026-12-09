# Starter block chase/roof routes

Every waypoint checked against the built world (`tools/block_routes_check.gd`, 96 chunks): a real surface within 0.3 m, no waypoint inside a building, every ladder leg matched to a built ladder VolumeArea. Walk/roof legs also checked against the navmesh (path <= 1.5x straight line). Loop length and jog time (3.6 m/s) sum every leg; a mantle leg also adds `mantle_time`.

## harbor_motor_inn
- **harbor_motor_inn_chase_loop** (chase_loop): 71 m, 21 s at a jog -- navmesh note: leg 5 (walk): 4 m navmesh vs 2 m straight

## mercer_dorsey
- **mercer_dorsey_chase_loop** (chase_loop): 330 m, 93 s at a jog
- **mercer_dorsey_roof_route** (roof_route): 26 m, 7 s at a jog

## mercer_lucky
- **mercer_lucky_chase_loop** (chase_loop): 606 m, 169 s at a jog -- navmesh note: leg 1 (walk): 114 m navmesh vs 56 m straight; leg 2 (walk): 120 m navmesh vs 15 m straight; leg 5 (walk): 184 m navmesh vs 100 m straight
- **mercer_lucky_roof_route** (roof_route): 38 m, 11 s at a jog -- navmesh note: leg 4 (roof): 23 m navmesh vs 10 m straight

