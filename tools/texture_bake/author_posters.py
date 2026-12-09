"""Authors procedural wall-paper atlases (10_art_direction.md, "The three things rule" and
Grime decal kit) for Slumscape: posters, flyers and notices pasted, stapled and taped on
street-facing walls, in Port Carver's voice (01_world.md). Real print layouts drawn with PIL
and Windows system fonts (no downloads): bold headline, picture block, small lines, bold
two-colour shapes that read at a distance. Important text is solid and large, never halftoned,
per "Text in the world".

Each cell is a full 128 px poster/flyer/notice image (unlike graffiti's padded square: a paper
piece fills its whole quad, which WallPaper sizes to the cell's own width_m/height_m, not a
fixed square). A torn variant bakes a ragged edge straight into the alpha; a faded variant is
left to the shader (age channel, same mechanism as graffiti weathering).

Usage: python author_posters.py   (writes game/assets/textures/src/paper_atlas_NN.png and
                                    game/assets/textures/paper_index.json), then print_bake.py
"""
import os
import json
import hashlib

import numpy as np

import texel
from PIL import Image, ImageDraw, ImageFont

from author_base import OUT

CELL = 128
GRID = 4
ATLASES = 12  # 12 x 16 = 192 pieces: paper is meant to be common ("should be everywhere"),
              # unlike graffiti's one-of-a-kind pieces, so it needs more supply per block

FONT_DIR = "C:/Windows/Fonts/"
F_IMPACT = FONT_DIR + "impact.ttf"       # headline
F_BOLD = FONT_DIR + "arialbd.ttf"        # ad body / signage
F_SERIF = FONT_DIR + "georgiab.ttf"      # newspaper serif headline
F_MONO = FONT_DIR + "couri.ttf"          # typewriter documents


def font(path, size):
    return ImageFont.truetype(path, size)


# ---- colours (bold two-colour shapes, per "Text in the world") ----
INK = (24, 23, 28)
PAPER = (238, 232, 214)
PAPER_OLD = (214, 203, 174)
RED = (168, 28, 24)
BLUE = (22, 54, 110)
YELLOW = (224, 180, 24)
GREEN = (30, 92, 48)


def new_cell(bg=PAPER):
    img = Image.new("RGBA", (CELL, CELL), bg + (255,))
    return img, ImageDraw.Draw(img)


def center_text(d, xc, y, text, f, fill):
    w = d.textlength(text, font=f)
    d.text((xc - w / 2, y), text, font=f, fill=fill)


def tear_tabs(img, d, rng, phone, taken=0):
    """Vertical tabs along the bottom edge, a phone number rotated into each one, some torn off."""
    n = 6
    tab_w = CELL / n
    for i in range(n):
        x0 = i * tab_w
        if i < taken:
            d.line([(x0, CELL - 18), (x0 + tab_w, CELL - 18)], fill=INK, width=1)  # torn away: perforation stub
            continue
        d.rectangle([x0 + 1, CELL - 18, x0 + tab_w - 1, CELL - 2], outline=INK, width=1)
        strip = Image.new("RGBA", (40, 12), (0, 0, 0, 0))
        ImageDraw.Draw(strip).text((1, 1), phone, font=font(F_MONO, 8), fill=INK)
        strip = strip.rotate(90, expand=True)
        img.paste(strip, (int(x0 + tab_w / 2 - strip.width / 2), CELL - 17), strip)


def lost_pet_cell(rng, kind):
    img, d = new_cell(PAPER)
    headline = "LOST DOG" if kind == "dog" else "LOST CAT"
    name = rng.choice(["BISCUIT", "SOCKS", "MR. WIGGLES", "PEANUT", "DUKE", "OLIVE"])
    d.rectangle([4, 4, CELL - 5, 34], outline=INK, width=2)
    f_head = font(F_IMPACT, 20)
    center_text(d, CELL / 2, 6, headline, f_head, RED)
    # picture block: a simple silhouette box standing in for a photo
    d.rectangle([14, 40, CELL - 14, 86], fill=(90, 90, 92), outline=INK, width=2)
    d.text((18, 48), "PHOTO", font=font(F_BOLD, 10), fill=(230, 230, 230))
    d.text((18, 62), f'"{name}"', font=font(F_BOLD, 11), fill=(230, 230, 230))
    d.text((8, 88), "ANSWERS TO " + name, font=font(F_BOLD, 9), fill=INK)
    d.text((8, 99), "REWARD IF FOUND", font=font(F_BOLD, 9), fill=BLUE)
    phone = "555-0%03d" % rng.integers(100, 999)
    tear_tabs(img, d, rng, phone, taken=rng.integers(0, 3))
    return img, f"{headline} {name}"


def room_rent_cell(rng):
    img, d = new_cell(PAPER)
    d.text((4, 6), "ROOM FOR RENT", font=font(F_BOLD, 12), fill=INK)
    d.line([(8, 24), (CELL - 8, 24)], fill=INK, width=2)
    rent = rng.choice([375, 400, 425, 450])
    lines = [f"${rent}/MO, UTIL INCL", "NO PETS, NO SMOKE", "FIRST + LAST"]
    for i, l in enumerate(lines):
        d.text((8, 32 + i * 13), l, font=font(F_MONO, 10), fill=INK)
    phone = "555-0%03d" % rng.integers(100, 999)
    d.text((8, 76), "CALL " + phone, font=font(F_BOLD, 11), fill=RED)
    tear_tabs(img, d, rng, phone, taken=rng.integers(0, 2))
    return img, "ROOM FOR RENT " + str(rent)


def band_gig_cell(rng):
    img, d = new_cell((20, 20, 22))
    band = rng.choice(["THE DROPOUTS", "RUSTBELT", "CARVER ROT", "THE SHUTOUTS", "LOW TIDE"])
    bar = rng.choice(["THE RUSTY ANCHOR", "DORSEY LANES BAR", "THE SCUPPER"])
    f_head = font(F_IMPACT, 17)
    center_text(d, CELL / 2, 8, band, f_head, YELLOW)
    center_text(d, CELL / 2, 32, "LIVE AT", font(F_BOLD, 10), (235, 235, 235))
    center_text(d, CELL / 2, 46, bar, font(F_BOLD, 11), (235, 235, 235))
    day = rng.choice(["FRI", "SAT"])
    d.rectangle([20, 70, CELL - 20, 100], fill=RED)
    center_text(d, CELL / 2, 78, f"{day} 10PM", font(F_BOLD, 14), (255, 255, 255))
    d.text((6, CELL - 14), "21 AND UP", font=font(F_MONO, 8), fill=(180, 180, 180))
    return img, "GIG " + band


def church_cell(rng, faded):
    bg = PAPER_OLD if faded else PAPER
    img, d = new_cell(bg)
    ink = (120, 110, 95) if faded else INK
    d.text((6, 6), "ST. BRENDAN'S", font=font(F_SERIF, 15), fill=ink)
    event = rng.choice(["PARISH SUPPER", "BINGO NIGHT"])
    d.text((6, 28), event, font=font(F_BOLD, 13), fill=ink)
    d.line([(6, 46), (CELL - 6, 46)], fill=ink, width=1)
    d.text((6, 52), "EVERY THURSDAY", font=font(F_MONO, 9), fill=ink)
    d.text((6, 64), "6:30 PM, PARISH HALL", font=font(F_MONO, 9), fill=ink)
    d.text((6, 76), "ALL WELCOME", font=font(F_MONO, 9), fill=ink)
    if faded:
        d.text((6, 96), "(CHURCH CLOSED)", font=font(F_MONO, 8), fill=(150, 60, 50))
    return img, event + (" FADED" if faded else "")


def seaborne_cell(rng):
    img, d = new_cell(BLUE)
    d.rectangle([0, 0, CELL - 1, CELL - 1], outline=(255, 215, 110), width=3)
    center_text(d, CELL / 2, 10, "SEABORNE", font(F_SERIF, 18), (255, 255, 255))
    center_text(d, CELL / 2, 32, "CASINO & RESIDENCES", font(F_BOLD, 8), (220, 230, 255))
    days = rng.integers(60, 300)
    center_text(d, CELL / 2, 56, "GRAND OPENING IN", font(F_BOLD, 10), (255, 255, 255))
    center_text(d, CELL / 2, 70, f"{days} DAYS", font(F_IMPACT, 24), (255, 215, 110))
    return img, f"SEABORNE {days}"


def cash_hustle_cell(rng):
    img, d = new_cell(YELLOW)
    center_text(d, CELL / 2, 8, "CASH HUSTLE", font(F_IMPACT, 16), INK)
    center_text(d, CELL / 2, 28, "PAYDAY ADVANCE", font(F_BOLD, 10), INK)
    d.rectangle([10, 46, CELL - 10, 70], fill=RED)
    center_text(d, CELL / 2, 50, "$500 TODAY", font(F_BOLD, 14), (255, 255, 255))
    center_text(d, CELL / 2, 78, "NO CREDIT CHECK", font(F_BOLD, 10), INK)
    center_text(d, CELL / 2, 92, "SHORT-TERM LOANS", font(F_MONO, 8), INK)
    center_text(d, CELL / 2, 102, "LONG-TERM RELATIONSHIPS", font(F_MONO, 8), INK)
    return img, "CASH HUSTLE"


def rent_to_own_cell(rng):
    img, d = new_cell(GREEN)
    center_text(d, CELL / 2, 8, "OWN-IT-NEVER", font(F_IMPACT, 15), (255, 255, 255))
    item = rng.choice(["TVs", "SOFAS", "FRIDGES", "LAPTOPS"])
    center_text(d, CELL / 2, 30, item, font(F_BOLD, 14), YELLOW)
    center_text(d, CELL / 2, 50, "$19.99/WK", font(F_BOLD, 13), (255, 255, 255))
    center_text(d, CELL / 2, 70, "PAY FOR IT 3 TIMES", font(F_MONO, 9), (235, 235, 235))
    center_text(d, CELL / 2, 82, "OWN IT ONCE. MAYBE.", font(F_MONO, 9), (235, 235, 235))
    return img, "OWN-IT-NEVER " + item


def big_nero_cell(rng):
    img, d = new_cell((250, 245, 230))
    center_text(d, CELL / 2, 6, "BIG NERO'S", font(F_SERIF, 16), RED)
    center_text(d, CELL / 2, 26, "PIZZA", font(F_SERIF, 16), GREEN)
    d.line([(10, 46), (CELL - 10, 46)], fill=INK, width=1)
    items = [("LARGE CHEESE", 11), ("PEPPERONI", 12), ("THE WORKS", 15)]
    for i, (name, price) in enumerate(items):
        d.text((10, 52 + i * 13), name, font=font(F_MONO, 9), fill=INK)
        d.text((CELL - 28, 52 + i * 13), f"${price}", font=font(F_MONO, 9), fill=INK)
    center_text(d, CELL / 2, 96, "30 MIN OR IT'S FREE", font(F_BOLD, 9), RED)
    return img, "BIG NEROS MENU"


def blockhead_cell(rng):
    img, d = new_cell((20, 20, 60))
    center_text(d, CELL / 2, 10, "BLOCKHEAD", font(F_IMPACT, 16), (255, 255, 255))
    center_text(d, CELL / 2, 30, "VIDEO", font(F_IMPACT, 16), YELLOW)
    center_text(d, CELL / 2, 56, "BE KIND.", font(F_BOLD, 11), (235, 235, 235))
    center_text(d, CELL / 2, 70, "REWIND.", font(F_BOLD, 11), (235, 235, 235))
    center_text(d, CELL / 2, 86, "PAY $4.99.", font(F_BOLD, 11), RED)
    return img, "BLOCKHEAD VIDEO"


def krispy_kop_cell(rng):
    img, d = new_cell((255, 240, 200))
    center_text(d, CELL / 2, 10, "KRISPY KOP", font(F_IMPACT, 16), RED)
    center_text(d, CELL / 2, 34, "HOT NOW", font(F_BOLD, 13), INK)
    d.rectangle([20, 54, CELL - 20, 78], fill=BLUE)
    center_text(d, CELL / 2, 59, "COPS ALWAYS", font(F_BOLD, 11), (255, 255, 255))
    center_text(d, CELL / 2, 88, "DOZEN $3.99", font(F_MONO, 10), INK)
    return img, "KRISPY KOP"


def wcrv_cell(rng):
    img, d = new_cell((40, 40, 40))
    center_text(d, CELL / 2, 8, "WCRV 1180", font(F_IMPACT, 17), (255, 255, 255))
    center_text(d, CELL / 2, 30, "THE MORNING GRIND", font(F_BOLD, 9), YELLOW)
    center_text(d, CELL / 2, 44, "WITH BUCK DANVERS", font(F_BOLD, 8), YELLOW)
    center_text(d, CELL / 2, 62, "WEEKDAYS 6-9 AM", font(F_MONO, 9), (220, 220, 220))
    center_text(d, CELL / 2, 80, "CALL IN LIVE", font(F_MONO, 9), (220, 220, 220))
    return img, "WCRV BUCK DANVERS"


def strike_poster_cell(rng):
    img, d = new_cell(PAPER_OLD)
    center_text(d, CELL / 2, 8, "LOCAL 41 ON STRIKE", font(F_BOLD, 13), RED)
    center_text(d, CELL / 2, 28, "SINCE MARCH 1998", font(F_MONO, 10), (90, 80, 70))
    d.line([(10, 48), (CELL - 10, 48)], fill=(90, 80, 70), width=1)
    center_text(d, CELL / 2, 56, "FAIR WAGES NOW", font(F_BOLD, 11), (90, 80, 70))
    center_text(d, CELL / 2, 74, "NO SCABS", font(F_BOLD, 11), (90, 80, 70))
    center_text(d, CELL / 2, 96, "MERCER MILLWORKERS", font(F_MONO, 8), (120, 110, 95))
    return img, "STRIKE 1998"


def no_soliciting_cell(rng):
    img, d = new_cell((250, 250, 250))
    d.rectangle([3, 3, CELL - 4, CELL - 4], outline=RED, width=3)
    center_text(d, CELL / 2, 30, "NO", font(F_IMPACT, 26), RED)
    center_text(d, CELL / 2, 62, "SOLICITING", font(F_IMPACT, 18), RED)
    return img, "NO SOLICITING"


def condemned_cell(rng, eviction):
    img, d = new_cell((255, 230, 150))
    label = "EVICTION NOTICE" if eviction else "CONDEMNED"
    f_head = font(F_IMPACT, 16 if eviction else 20)
    center_text(d, CELL / 2, 8, label, f_head, INK)
    d.line([(8, 32), (CELL - 8, 32)], fill=INK, width=1)
    if eviction:
        d.text((8, 40), "CASE #" + str(rng.integers(1000, 9999)), font=font(F_MONO, 9), fill=INK)
        d.text((8, 54), "VACATE BY ORDER", font=font(F_MONO, 9), fill=INK)
        d.text((8, 68), "OF THE COURT", font=font(F_MONO, 9), fill=INK)
    else:
        d.text((8, 40), "UNFIT FOR HUMAN", font=font(F_MONO, 9), fill=INK)
        d.text((8, 54), "OCCUPANCY", font=font(F_MONO, 9), fill=INK)
        d.text((8, 68), "BY ORDER OF THE", font=font(F_MONO, 9), fill=INK)
        d.text((8, 82), "CITY OF PORT CARVER", font=font(F_MONO, 9), fill=INK)
    d.rectangle([8, CELL - 20, CELL - 8, CELL - 6], outline=INK, width=1)
    return img, label


def buy_houses_cell(rng):
    img, d = new_cell((255, 255, 255))
    center_text(d, CELL / 2, 14, "WE BUY", font(F_IMPACT, 20), RED)
    center_text(d, CELL / 2, 40, "HOUSES", font(F_IMPACT, 20), RED)
    center_text(d, CELL / 2, 66, "CASH", font(F_IMPACT, 24), BLUE)
    phone = "555-0%03d" % rng.integers(100, 999)
    center_text(d, CELL / 2, 96, phone, font(F_MONO, 10), INK)
    return img, "WE BUY HOUSES"


# kind -> (renderer, width_m, height_m, category); category sets ground_only-equivalent band and torn chance
KINDS = {
    "lost_dog": (lambda rng: lost_pet_cell(rng, "dog"), 0.22, 0.28, "flyer"),
    "lost_cat": (lambda rng: lost_pet_cell(rng, "cat"), 0.22, 0.28, "flyer"),
    "room_rent": (room_rent_cell, 0.22, 0.28, "flyer"),
    "band_gig": (band_gig_cell, 0.22, 0.28, "flyer"),
    "church": (lambda rng: church_cell(rng, True), 0.2, 0.3, "notice"),
    "seaborne": (seaborne_cell, 0.45, 0.6, "poster"),
    "cash_hustle": (cash_hustle_cell, 0.45, 0.6, "poster"),
    "rent_to_own": (rent_to_own_cell, 0.45, 0.6, "poster"),
    "big_nero": (big_nero_cell, 0.22, 0.28, "flyer"),
    "blockhead": (blockhead_cell, 0.45, 0.6, "poster"),
    "krispy_kop": (krispy_kop_cell, 0.45, 0.6, "poster"),
    "wcrv": (wcrv_cell, 0.45, 0.6, "poster"),
    "strike": (strike_poster_cell, 0.2, 0.3, "notice"),
    "no_soliciting": (no_soliciting_cell, 0.2, 0.3, "notice"),
    "condemned": (lambda rng: condemned_cell(rng, False), 0.2, 0.3, "notice"),
    "eviction": (lambda rng: condemned_cell(rng, True), 0.2, 0.3, "notice"),
    "buy_houses": (buy_houses_cell, 0.22, 0.28, "flyer"),
}


def tear_edge(img, rng):
    """Bakes a torn edge into alpha: a jagged line removes a strip off one random side."""
    a = np.array(img)
    side = rng.integers(0, 4)
    depth = rng.integers(6, 16)
    n = CELL
    cut = depth + (rng.random(n) * depth * 0.6).astype(int)
    for i in range(n):
        c = cut[i]
        if side == 0:
            a[0:c, i, 3] = 0
        elif side == 1:
            a[n - c:n, i, 3] = 0
        elif side == 2:
            a[i, 0:c, 3] = 0
        else:
            a[i, n - c:n, 3] = 0
    return Image.fromarray(a, "RGBA")


def main():
    rng = np.random.default_rng(5101)
    order = list(KINDS.keys())
    index = {}
    all_hashes = set()
    cell_i = 0
    for atlas_idx in range(ATLASES):
        sheet = np.zeros((CELL * GRID, CELL * GRID, 4), np.uint8)
        cells = []
        for slot in range(GRID * GRID):
            kind = order[cell_i % len(order)]
            cell_i += 1
            renderer, w_m, h_m, category = KINDS[kind]
            seed = 20_000 + atlas_idx * 100 + slot
            crng = np.random.default_rng(seed)
            img, text = renderer(crng)
            faded = category != "flyer" and crng.random() < 0.3
            torn = crng.random() < 0.35
            if torn:
                img = tear_edge(img, crng)
            wj = round(float(w_m * crng.uniform(0.92, 1.08)), 3)
            hj = round(float(h_m * crng.uniform(0.92, 1.08)), 3)
            # Drawn sharp, then painted down to the world's texel density (texel.py) so a flyer is
            # no crisper than the wall it's taped to: a blocky headline, the small print a texture.
            img = texel.chunky(img, wj * texel.MAX_PX_PER_M, hj * texel.MAX_PX_PER_M, colors=6)
            arr = np.array(img)
            h = hashlib.md5(arr.tobytes()).hexdigest()
            # a duplicate render (same kind, same seed roll) gets a tiny shift so pieces never repeat pixel-for-pixel
            k = 0
            while h in all_hashes:
                k += 1
                arr[:, :, 0] = np.array(img)[:, :, 0] ^ k # the whole piece, so its blocks stay whole (texel.py counts them)
                h = hashlib.md5(arr.tobytes()).hexdigest()
            all_hashes.add(h)
            r, c = divmod(slot, GRID)
            sheet[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL, :] = arr
            cells.append({"row": r, "col": c, "kind": kind, "text": text,
                          "width_m": wj, "height_m": hj, "faded": bool(faded), "torn": bool(torn)})
        name = f"paper_atlas_{atlas_idx:02d}.png"
        Image.fromarray(sheet, "RGBA").save(os.path.join(OUT, name))
        index[name] = {"cells": cells}
        print(f"wrote {name}")

    with open(os.path.join(os.path.dirname(OUT), "paper_index.json"), "w") as f:
        json.dump(index, f, indent=1, sort_keys=True)
    print(f"{len(all_hashes)} unique pieces")


if __name__ == "__main__":
    main()
