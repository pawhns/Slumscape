# NPC pipeline (prototype)

Builds PS2-budget citizens from free MakeHuman assets and writes kits the three.js prototype loads.

| File | What it does |
| --- | --- |
| `mhkit.py` | Loads the base mesh and morph targets, morphs (race mix, muscle, weight, height), poses from A-pose to a relaxed stand (or the first-person pose), fits MakeHuman proxies, texture-aware decimation, packing |
| `garments.py` | Generates garments from the body itself (tees, hoodies, puffers, flannels, jeans, cargos, hats...), with painted fabric textures |
| `faces.py` | Face-shape morphs per character and the refined head texture (baked light, sockets, lips, pores, stubble) |
| `bodytypes.py` | Fat 1 to 5 and Fit 1 to 5 shape recipes (chapter 15) |
| `wardrobe.py` | Characters, garment catalogue, parody prints, outfits; builds each outfit kit |

```
./fetch_assets.sh
pip install -r requirements.txt
python wardrobe.py                # all outfits
python wardrobe.py o1_choke fp_puffer   # some
```
Output goes to `../../prototype/npc/<outfit>/kit.json` plus textures.

**In the Godot game this pipeline is replaced by MPFB2 in Blender** (MakeHuman's Blender add-on: morphs, game rig, fitted clothes, glTF export). Keep these scripts as the reference for budgets, garment parameters, face painting and the no-gap rules in `docs/bible/10_art_direction.md`.
