# Overnight log

Started 2026-12-08 23:06. Developer asleep; working without input.

- 23:06 litter decals subagent running (flyers, newspapers, cardboard, cups, butts).
- 23:07 Blender MCP not connected: pass 3 architecture and pass 4 props (hydrants, dumpsters, cars) wait for the developer. Next after litter: pass 7 wall paper (flyers, posters, notices in the 01_world voice, three-things rule), placed like graffiti. Fixed two stale notes in PROGRESS.md.
- 23:09 Blender connected (5.1.1). Props subagent started on the pass 4 street kit: hydrant, dumpster, trash can, Carver Ledger news box, mailbox, bus bench, chain-link fence (models, textures, Godot scenes, prop_study renders day/night).
- 23:20 Litter agent done (5 new kinds, 9-row atlas). Lead review: redrew cups on their side, coloured handbill flyers, kraft cardboard, softer stain edges; found litter mostly dropped because placement assumed the drawn street width (roads are capped), rewrote it to measure the real curb and building line, added a gutter pass and small piles, raised density. Props agent delivered 3 of 7 (hydrant, dumpster, trash can) below the bar; sent back with notes and to finish newsbox, mailbox, bench, fence.
- 23:28 Asphalt: patch seams and cracks were near-black leftovers from the Print Run look; now tar-grey sealed seams (author_base.asphalt). Litter density raised again (sidewalk every 1.5-4.5 m, gutter every 2-6 m), gutter pieces moved off the curb face. New review tool game/tools/litter_shots.gd aims the camera at real placed decals.
- 23:36 Committed 3f16035: litter and the Clean PS2 ink sweep (GUT 89/89, block routes pass). Next: sidewalk texture stretching into streaks at some wide corners and plazas.
- 05:54 Fixed sidewalk streaks at bends and corners: vertices handed the two street frames over in distance order, so a triangle across the bisector interpolated a mix; WalkFrames now orders the pair by a stable key (GUT 89/89). Props agent stopped at the usage limit (resets 03:10 Pacific) with all 7 scenes started; reviewing what it left.
