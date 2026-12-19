# First-pass checklist

The Modeller reads this before round 1 of every new piece. It comes from what later rounds had to rebuild on the facade kit, front dressing, building sides, row ends, billboards and landmarks, sofa, bed and kitchen set (2026-12-11 to 2026-12-12). Approved by the developer 2026-12-12. Upkeep 2026-12-19 after the bath set: lines on material, joints, placement and variety sharpened; "No visible repeat" (last caught on building sides, more than six approvals back) cut, its lessons L-028 and L-029 stay in `lessons.md`. The full analysis is in the project files (`modeller-agent/first_pass_checklist.md`).


1. **Parts and budget.** Name the real object and its era, list every part it has (seams, rims, hinges, handles, trim, vents, fixings), and aim at 60 to 90% of the class budget. Anything the player touches, climbs or sees at 1 m is geometry, not paint. *(L-008, L-010, L-018; last caught: counter, stove, fridge)*
2. **Depth that reads.** Doors, panels, grates and trim stand proud or sit back at least 2 cm, with darker lower and lock-side bevels in vertex colour. Round hardware (knobs, roses, locks) is turned, never a box. Thin repeated parts (slats, louvres) get a lit face and a dark face so a stack reads as layers. Judge it from 3.6 m and at arm's length. *(L-027, L-041; last caught: door kit, blinds)*
3. **Material on round 1.** First-pass texture at the density cap. Name the cue for each surface (weave, grain, enamel, brick bond). One flat base hue per part, wear as small clustered blotches (chips one texel, no rims on small ones, nothing on steep walls in a top-down projection), no soft grime clouds or gradients. Show a 1 m close-up from Godot. *(R4, R6, L-030, L-043; last caught: bath set)*
4. **Joints flush and closed.** Measure every resting joint (target 0 mm). Hems close onto the surface below. Nothing hollow from any side: cap rings, give open ends a dark bore. Attached parts sit on what holds them. Run `mesh_audit.py` and show joint close-ups at arm's length; fix any joint over 1 mm before round 1. *(L-011, L-033, L-035; last caught: bath set)*
5. **Built the way the game places it.** Shoot the real asset in Godot through the scene or assembler that places it, with its neighbours. No stand-in boxes. Front, side, back and above, plus from inside if it has glass. For fitted sets, count every room it lands in and which pieces each got; rank the pieces so small rooms keep the minimum set. *(R1, L-021, L-026, L-028, L-042; last caught: bath set)*
6. **Day, night and distance.** Day and night shots with lit parts lit. Every LOD distance in a fresh run. Tall pieces checked at their real viewing distance through fog. *(L-021, L-034; last caught: billboards and landmarks)*
7. **Scale and use.** A 1.8 m stand-in in every shot. Measure openings, steps and floor heights against the player and the interior minimums. Trace any walk path in the collider and shoot it from eye height. *(L-020, L-022, L-023; last caught: facade kit)*
8. **Variety.** For anything placed many times: neighbours differ in silhouette, not only paint. Shoot 8 seeds side by side and count repeats. Fixtures in many flats get a per-flat tint at least. *(L-019, L-039; last caught: bath set)*
9. **Text.** Proofread against the bible word for word. Letters at least 12 px at the density cap. Wear thins paint, never cuts holes. Check square-on from 12 m. *(L-039; last caught: door kit)*
10. **Export traps.** Read vertex colour back from the glb, set material slots after every bevel, flag normal maps on import, quantise ids. *(L-024, L-032, L-035; last caught: bed)*

## Keeping it short

- **On each approval:** if a later round fixed something no line covered, add one line (or sharpen an existing one). Update "last caught" on any line whose area a later round had to fix.
- **Trim:** a line whose last catch is 6 approved pieces back gets cut. Its lesson stays in `lessons.md`.
- **Cap:** 12 lines. A new line past the cap replaces the stalest one.
