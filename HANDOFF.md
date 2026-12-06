# Handoff: from planning to Claude Code

Everything planned in the design sessions is in this folder. This page says how to start.

## 1. Put the folder on your desktop machine

Download `Possession-With-Intent-Repo.zip` from the chat on your desktop and unzip it where you keep projects. It is already a git repository with one commit. To keep it on GitHub, create an empty private repo and run:

```
git remote add origin https://github.com/<you>/possession-with-intent.git
git push -u origin main
```

## 2. Install the tools

- **Godot 4**, latest stable 4.x (the bible was written against 4.7). Use the standard build: the game is GDScript only.
- **Claude Code** (`npm install -g @anthropic-ai/claude-code`, or see the Claude Code docs).
- Optional, for the look prototype: Node 18+ (`cd prototype && npm install && npx playwright install chromium`).
- Optional, for the NPC pipeline: Python 3.11+ and Blender 4.x with the **MPFB2** add-on.

## 3. Start Claude Code in the folder

```
cd possession-with-intent
claude
```

Paste this as the first message:

> Read CLAUDE.md, then docs/bible/00_vision.md, docs/bible/11_technical_architecture.md and docs/bible/13_production_plan.md, then docs/PROGRESS.md. We are starting Phase 0. Write me a short plan for Phase 0 that quotes the plan's exit criteria, list anything you need from me (Godot path, version), then build it. Don't start Phase 1.

From then on, work one phase at a time. Start each session with "Read CLAUDE.md and docs/PROGRESS.md, then continue the current phase."

## 4. What is in here

| Path | What it is |
| --- | --- |
| `CLAUDE.md` | Rules Claude Code follows every session |
| `docs/bible/` | The design bible, chapters 00 to 14 (source of truth) |
| `docs/bible/img/` | Look frames, wardrobe and face sheets |
| `docs/bible/reference/print_run_v5.glsl` | The Print Run shader (both passes) to port to a Godot CompositorEffect |
| `docs/PROGRESS.md`, `docs/IDEAS.md` | The running log and the parking lot for ideas |
| `prototype/` | The three.js look prototype: street, NPC kits, wardrobe, first-person view, both print modes. Reference only, not game code |
| `tools/npc_pipeline/` | Python scripts that built the NPC kits from free MakeHuman assets. Reference for budgets and rules; production uses MPFB2 in Blender |
| (separate download) `Possession-With-Intent-Pocket-Bible.pdf` | The phone version of the bible |

## 5. Where the look work lands in the phases

- **Print Run shader:** Phase 2 (style test). Port `print_run_v5.glsl` as two compute passes; match the prototype frames in `docs/bible/img/`.
- **Citizens:** build them in Blender with MPFB2 (morphs, game rig, MakeHuman CC0 clothes), export glTF, import into Godot. Follow the budgets in chapter 10: head 1,100 triangles, body 1,000, outfit about 3,000, plus the face-painting and no-gap rules.
- **Wardrobe:** the item list, garment parameters and gameplay hooks are in chapter 10, Wardrobe. The data schema for clothing items goes into `12_data_specs.md` when the inventory phase starts.

## 6. Running the prototype (optional)

```
cd prototype
npm install
npx playwright install chromium
npm run serve          # open http://localhost:8080, keys 1 to 8 switch shots
npm run render         # writes PNGs to prototype/renders/
```
