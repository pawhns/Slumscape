# Handoff: from planning to Claude Code

Everything planned in the design sessions is in this folder. This page says how to start.

## 1. Put the folder on your desktop machine

Download `Slumscape-Repo.zip` from the chat on your desktop and unzip it where you keep projects. It is already a git repository with the full planning history. To keep it on GitHub, create an empty private repo and run:

```
git remote add origin https://github.com/<you>/slumscape.git
git push -u origin main
```

## 2. Install the tools

- **Godot 4.5 or newer**, standard build (the look test was run on 4.5.1). The game is GDScript only.
- **Claude Code** (`npm install -g @anthropic-ai/claude-code`, or see the Claude Code docs).
- Optional, for the look prototype: Node 18+ (`cd prototype && npm install && npx playwright install chromium`).
- Optional, for the NPC pipeline: Python 3.11+ and Blender 4.x with the **MPFB2** add-on.

## Pre-flight checklist (Windows desktop)

- [ ] Unzip `Slumscape-Repo.zip` somewhere short, like `C:\dev\slumscape` (long paths and OneDrive folders cause trouble).
- [ ] Install **Git for Windows**, **Godot 4.5+** (standard, not .NET), **Node.js 18+** and **Claude Code**.
- [ ] In the folder run `git log --oneline` and check the history shows (it's already a repository).
- [ ] Optional now, needed in Phase 2: `cd prototype`, `npm install`, `npx playwright install chromium`, `npm run export:glb`, then open `reference/godot_look_test/project.godot` in Godot and press F5 to see the look running.
- [ ] Optional: install **Tiled** (free) to place businesses in `design/map/port_carver.tmx`.
- [ ] For modeling (needed from Phase 3): **Blender 4.x** with the **blender-mcp** add-on connected to Claude Code, and **MPFB2** for characters. Steps in `10_art_direction.md`, "Modeling workflow with Claude".

## 3. Start Claude Code in the folder

```
cd C:\dev\slumscape
claude
```

Paste this as the first message:

> Read CLAUDE.md, then docs/bible/00_vision.md, docs/bible/11_technical_architecture.md and docs/bible/13_production_plan.md, then docs/PROGRESS.md. We are starting Phase 0. Write me a short plan for Phase 0 that quotes the plan's exit criteria, list anything you need from me (Godot path, version), then build it. Don't start Phase 1.

From then on, work one phase at a time. Start each session with "Read CLAUDE.md and docs/PROGRESS.md, then continue the current phase."

## 4. What is in here

| Path | What it is |
| --- | --- |
| `CLAUDE.md` | Rules Claude Code follows every session |
| `docs/bible/` | The design bible, chapters 00 to 17 (source of truth) |
| `docs/bible/img/` | Look frames, wardrobe and face sheets |
| `docs/bible/reference/` | The tested Godot post and skin shaders, the halftone print shader for special screens, and the HUD mockup (`captions_mockup.png`) |
| `reference/godot_look_test/` | Godot project that renders the look; copy its shaders and presets into the game |
| `tools/texture_bake/` | Texture bake tool for the look |
| `design/map/` | City base map, lots table and Tiled project |
| `docs/PROGRESS.md`, `docs/IDEAS.md` | The running log and the parking lot for ideas |
| `prototype/` | The three.js look prototype: street, NPC kits, wardrobe, first-person view, both print modes. Reference only, not game code |
| `tools/npc_pipeline/` | Python scripts that built the NPC kits from free MakeHuman assets. Reference for budgets and rules; production uses MPFB2 in Blender |
| (separate download) `Slumscape-Pocket-Bible.pdf` | The phone version of the bible |

## 5. Where the look work lands in the phases

- **The look:** Phase 2. Start from `reference/godot_look_test/` (tested shaders and light presets) and `tools/texture_bake/`. Match `docs/bible/img/godot_look_test.jpg`.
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
