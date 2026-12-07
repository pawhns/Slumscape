"""Bake the Print Run look into every source texture.

Usage (from anywhere):  python game/tools/bake_textures.py
Reads  game/assets/textures/src/**  (png/jpg/tga), writes game/assets/textures/<same relative path>.png
Preset: the first-level subfolder name if it is a preset (src/brick/wall.png -> brick), else the
print_bake.py filename hints (*_skin*, *asphalt*, *sidewalk*, *shirt*, ...), else default.
Empty or missing src folder is fine (does nothing). Run before Godot imports the textures.
"""
import subprocess, sys, tempfile, shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BAKE = ROOT / "tools" / "texture_bake" / "print_bake.py"
SRC = ROOT / "game" / "assets" / "textures" / "src"
OUT = ROOT / "game" / "assets" / "textures"
PRESETS = {"default", "brick", "sidewalk", "asphalt", "clothing", "skin"}
EXT = {".png", ".jpg", ".jpeg", ".tga"}

def main():
    files = [f for f in SRC.rglob("*") if f.suffix.lower() in EXT] if SRC.exists() else []
    for f in files:
        rel = f.relative_to(SRC)
        preset = rel.parts[0] if len(rel.parts) > 1 and rel.parts[0] in PRESETS else None
        with tempfile.TemporaryDirectory() as tmp_in, tempfile.TemporaryDirectory() as tmp_out:
            shutil.copy(f, tmp_in)  # print_bake.py works on whole folders; one file at a time keeps presets per-file
            cmd = [sys.executable, str(BAKE), tmp_in, tmp_out] + (["--preset", preset] if preset else [])
            subprocess.run(cmd, check=True)
            dest = OUT / rel.with_suffix(".png")
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(Path(tmp_out) / (f.stem + ".png"), dest)
    print(f"baked {len(files)} texture(s)")

if __name__ == "__main__":
    main()
