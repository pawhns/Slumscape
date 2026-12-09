"""District outlines for the game: each district's slug, name and polygon in world metres.

Writes game/data/world/districts.json. The day/night driver (game/scripts/world/day_night.gd) reads it to
give each district its own light (data/tuning/districts/<slug>.tres). Run after editing DISTRICTS in
annotate_v2.py. Needs nothing beyond the standard library.
"""

import json
import re

from annotate_v2 import DISTRICTS
from lots_v2 import M_PER_PX

HERE = __file__.rsplit("\\", 1)[0].rsplit("/", 1)[0]


def slug(name: str) -> str:
    return re.sub(r"[^a-z]+", "_", name.split(":")[-1].lower()).strip("_")


if __name__ == "__main__":
    out = [{"slug": slug(d[0]), "name": d[0].title(),
            "polygon": [[round(x * M_PER_PX, 1), round(y * M_PER_PX, 1)] for x, y in d[3]]} for d in DISTRICTS]
    json.dump({"districts": out}, open(HERE + "/../../game/data/world/districts.json", "w"), indent=1)
    print(", ".join(d["slug"] for d in out))
