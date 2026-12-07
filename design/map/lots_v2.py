"""Map v2 geometry: pulls every building footprint and open lot out of the base image, then puts
each place into a lot of the right size for what it is.

Writes lots_v2.json (every lot, for the Phase 3 world builder) and places_v2.csv (each place,
its lot, footprint and floors). Run: python lots_v2.py
Needs only numpy and Pillow.
"""
import csv
import json
from collections import deque

import numpy as np
from PIL import Image

from annotate_v2 import DISTRICTS, HERE, PLACES

# The base image is a schematic: at 1.5 m per pixel its rowhouses come out about 7.5 m wide and
# its streets about 9 m, both right for an old East Coast city. At 1 m they'd be 5 m streets.
M_PER_PX = 1.5
M2_PER_PX = M_PER_PX * M_PER_PX

# Size classes: allowed lot kinds, ground footprint range in m2, floors.
# "building" is a drawn footprint; "open" is a large rectangle with no buildings in it
# (an empty block or lot) that a yard, park, campus or big shed fills edge to edge.
# "block" is a whole city block, street to street: the drawn buildings in it are replaced
# by the one big use. Open lots are preferred over blocks when both fit.
SIZES = {
    "kiosk":     (("building",), 70, 220, 2),
    "shop":      (("building",), 100, 400, 2),
    "rowhouse":  (("building",), 60, 220, 3),
    "apartment": (("building",), 200, 500, 4),
    "bar":       (("building",), 120, 450, 2),
    "office":    (("building",), 100, 450, 3),
    "garage":    (("building",), 180, 700, 1),
    "gym":       (("building",), 300, 1000, 2),
    "church":    (("building",), 300, 1200, 1),
    "hall":      (("building",), 300, 1200, 2),
    "market":    (("open", "block"), 500, 6000, 1),
    "motel":     (("open", "block"), 500, 6000, 2),
    "lofts":     (("building",), 300, 1500, 5),
    "mansion":   (("building",), 250, 1000, 3),
    "tower":     (("building",), 450, 1500, 14),
    "highrise":  (("building",), 400, 1500, 8),
    "civic":     (("open", "block"), 1200, 9000, 4),
    "warehouse": (("open", "block"), 1200, 9000, 1),
    "sheds":     (("building", "open", "block"), 250, 9000, 1),
    "lot":       (("building", "open"), 300, 3000, 1),
    "yard":      (("open", "block"), 2000, 99999, 1),
    "campus":    (("open", "block"), 3000, 99999, 2),
    "bigcampus": (("open", "block"), 6000, 99999, 3),
    "park":      (("open", "block"), 600, 99999, 0),
    "point":     ((), 0, 0, 0),
}

SIZE_OF = {
    "Lucky's Mart": "shop", "Big Nero's Pizza": "shop", "Carver Cab Co.": "garage",
    "The Carver Arms": "apartment", "Cash Hustle Payday Advance": "kiosk", "Mercer bus depot": "yard",
    "Garage apartment, 1418 Dorsey": "rowhouse", "Suds 'n' Duds Laundromat": "shop",
    "Wendell's (over vacuum repair)": "kiosk", "Mercer Park": "park", "St. Brendan's": "church",
    "Iron Pier Gym": "gym", "GreenGenie Hydro": "shop", "Kessler Lock & Key": "kiosk",
    "Dorsey Street Garage": "garage", "Liquor store, Kessler Ave": "kiosk",
    "Check-cashing place": "kiosk", "Krispy Kop": "shop", "Kessler Ave studio": "rowhouse",
    "Blockhead Video": "shop", "Own-It-Never": "shop", "Ruiz Boxing Club": "gym",
    "Gas station": "lot",
    "Pump Square": "park", "Old Customs House (1798)": "hall", "Hollis Freight Forwarding": "office",
    "Bait shop, Pier 6": "point", "Harbor Fish Market": "market", "Marisol's Pawn & Loan": "shop",
    "The Anchor": "bar", "Rusty's": "bar", "Chandlery Lofts": "lofts",
    "Harborview Motor Inn": "motel", "Local 214 Union Hall": "hall", "Black Sea Trading": "office",
    "Container yard and gatehouse": "yard", "Hollis bonded warehouse": "warehouse",
    "Quintero Fresh Produce": "warehouse", "Dockside storage units": "sheds",
    "Seaborne casino site": "yard", "Pier 9 and the storm outfall": "point",
    "Carver Woolen Mill": "bigcampus", "Ironside rail yard": "yard", "Duffy Bros. Scrap": "yard",
    "Harbor Towing + impound lot": "yard", "Sunday swap meet": "yard",
    "Ferrante concrete plant": "yard", "Truck stop": "yard", "Car wash": "lot",
    "Gilman Plaza": "campus", "Gilman High School": "bigcampus", "Gilman Community Church": "church",
    "Gilman Pain & Wellness": "kiosk", "Pharmacy": "shop", "The mall": "campus",
    "Port Carver General": "bigcampus",
    "City Hall": "civic", "Police HQ (Central Precinct)": "civic", "Carver Trust Building": "tower",
    "Carver Commons": "park", "Fleece Bank": "hall", "Courthouse and county jail": "civic",
    "Dolan Bail Bonds": "kiosk", "Harbor Light Development": "highrise",
    "Sentinel Guard Services": "office", "Jewelry store": "kiosk",
    "Port Carver Yacht Club": "hall", "Bayview Marina": "point", "Golden Bod Fitness": "gym",
    "Mansions on the bluff": "mansion",
}

SEARCH_PX = 140  # how far a place may move from where it was sketched, in base pixels


def classify(rgb: np.ndarray) -> np.ndarray:
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    water = b > r + 15
    yellow = (r > 190) & (b < 190)
    street = np.minimum(np.minimum(r, g), b) > 243
    line = lum < 205  # generous, so compression gaps in outlines still close
    land = ~(water | yellow | street | line)
    return land, street | yellow | water


def label(mask: np.ndarray) -> tuple[np.ndarray, int]:
    h, w = mask.shape
    lab = np.zeros((h, w), np.int32)
    flat = mask.ravel()
    lflat = lab.ravel()
    n = 0
    for start in np.flatnonzero(flat):
        if lflat[start]:
            continue
        n += 1
        lflat[start] = n
        q = deque([start])
        while q:
            p = q.popleft()
            y, x = divmod(p, w)
            for nb, ok in ((p - 1, x > 0), (p + 1, x < w - 1), (p - w, y > 0), (p + w, y < h - 1)):
                if ok and flat[nb] and not lflat[nb]:
                    lflat[nb] = n
                    q.append(nb)
    return lab, n


def inside(pt, poly) -> bool:
    x, y = pt
    hit = False
    for (x1, y1), (x2, y2) in zip(poly, poly[1:] + poly[:1]):
        if (y1 > y) != (y2 > y) and x < x1 + (y - y1) * (x2 - x1) / (y2 - y1):
            hit = not hit
    return hit


def district_of(pt) -> int:
    for i, d in enumerate(DISTRICTS):
        if inside(pt, d[3]):
            return i
    return -1


def measure(px, py):
    """Footprint along the principal axes (the grids run at angles, not along x and y)."""
    area = len(py)
    cx, cy = px.mean(), py.mean()
    dx, dy = px - cx, py - cy
    cov = np.cov(np.vstack([dx, dy])) if area > 2 else np.eye(2)
    ax = np.linalg.eigh(cov)[1][:, 1]
    u = dx * ax[0] + dy * ax[1]
    v = -dx * ax[1] + dy * ax[0]
    # +2.5 px puts back the outline the interior was measured inside.
    length = u.max() - u.min() + 2.5
    width = v.max() - v.min() + 2.5
    fill = area / ((length - 1.5) * (width - 1.5))
    return area, cx, cy, ax, length, width, fill


def components(lab, n):
    ys, xs = np.nonzero(lab)
    order = np.argsort(lab[ys, xs], kind="stable")
    ys, xs = ys[order], xs[order]
    bounds = np.searchsorted(lab[ys, xs], np.arange(1, n + 2))
    for i in range(n):
        yield i + 1, xs[bounds[i]:bounds[i + 1]], ys[bounds[i]:bounds[i + 1]]


def record(lid, label_no, kind, px, py, extra_area_px, cx, cy, ax, length, width, blk):
    return {
        "id": lid, "label": label_no, "kind": kind, "block": blk,
        "district": district_of((cx, cy)), "cx": round(float(cx), 1), "cy": round(float(cy), 1),
        "angle_deg": round(float(np.degrees(np.arctan2(ax[1], ax[0]))), 1),
        "length_m": round(float(max(length, width) * M_PER_PX), 1),
        "width_m": round(float(min(length, width) * M_PER_PX), 1),
        "area_m2": round(float((len(px) + extra_area_px) * M2_PER_PX)),
    }


def extract():
    rgb = np.asarray(Image.open(HERE + "/port_carver_v2_base.webp").convert("RGB")).astype(int)
    land, gap = classify(rgb)
    h, w = land.shape
    # The image's own margins (blank land west and south of the drawn city) would merge the
    # edge blocks into one, so treat them as street.
    gap[:, :143] = True
    gap[918:, :] = True  # the bottom margin is image padding, not land
    lab, n = label(land)
    lots = []
    for i, px, py in components(lab, n):
        if len(px) < 8:
            continue  # specks from compression
        if px.min() == 0 or py.min() == 0 or px.max() == w - 1 or py.max() >= h - 3 or len(px) > 12000:
            continue  # the land beyond the city and the beaches
        area, cx, cy, ax, length, width, fill = measure(px, py)
        if fill < 0.72:
            kind = "yard"  # leftover space around buildings inside a block
        elif area * M2_PER_PX >= 1800 and width * M_PER_PX >= 25:
            kind = "open"
        else:
            kind = "building"
        lots.append(record(f"L{i:05d}", i, kind, px, py, 1.25 * (length + width), cx, cy, ax,
                           length, width, 0))
    # Blocks: everything between streets. Street interiors are only 2 to 4 px of white and the
    # compression breaks them, so grow the street mask by 1 px to seal them.
    rgb_min = np.minimum(np.minimum(rgb[..., 0], rgb[..., 1]), rgb[..., 2])
    st = (rgb_min > 236) | gap
    sealed = st.copy()
    sealed[1:] |= st[:-1]
    sealed[:-1] |= st[1:]
    sealed[:, 1:] |= st[:, :-1]
    sealed[:, :-1] |= st[:, 1:]
    blk, nb = label(~sealed)
    for i, px, py in components(blk, nb):
        if len(px) < 300 or len(px) > 9000 or px.min() == 0 or py.min() == 0 or px.max() == w - 1:
            blk[py, px] = 0
            continue
        area, cx, cy, ax, length, width, fill = measure(px, py)
        if min(length, width) * M_PER_PX < 20 or fill < 0.55:
            blk[py, px] = 0
            continue  # beaches and slivers between roads
        # +1 px all round gives back what sealing took off.
        lots.append(record(f"B{i:05d}", i, "block", px, py, 1.0 * (length + width), cx, cy, ax,
                           length - 0.5, width - 0.5, i))
    for lot in lots:
        if lot["kind"] != "block":
            lot["block"] = int(blk[int(lot["cy"]), int(lot["cx"])])
    return lots, lab, blk


def assign(lots):
    used, out = set(), []
    for num, (di, name, note, pos) in enumerate(PLACES, 1):
        size = SIZE_OF[name]
        kinds, lo, hi, floors = SIZES[size]
        best = None
        if kinds:
            for lot in lots:
                if lot["id"] in used or lot["kind"] not in kinds or lot["district"] != di:
                    continue
                if not lo <= lot["area_m2"] <= hi:
                    continue
                dist = ((lot["cx"] - pos[0]) ** 2 + (lot["cy"] - pos[1]) ** 2) ** 0.5
                if lot["kind"] == "block":
                    dist += 40  # prefer an open lot to tearing down a block
                if dist <= SEARCH_PX + 40 and (best is None or dist < best[0]):
                    best = (dist, lot)
        row = {"num": num, "place": name, "district": DISTRICTS[di][0], "size_class": size, "floors": floors}
        if best:
            dist, lot = best
            used.add(lot["id"])
            if lot["kind"] == "block":
                dist -= 40
            lot["place"] = name
            row.update(lot=lot["id"], length_m=lot["length_m"], width_m=lot["width_m"],
                       area_m2=lot["area_m2"], moved_m=round(dist * M_PER_PX), cx=lot["cx"], cy=lot["cy"])
        else:
            row.update(lot="", cx=pos[0], cy=pos[1],
                       moved_m="POINT" if not kinds else "NO FIT")
        out.append(row)
    return out


def build():
    lots, lab, blk = extract()
    places = assign(lots)
    with open(HERE + "/lots_v2.json", "w", encoding="utf-8") as f:
        json.dump({"m_per_px": M_PER_PX, "origin": "base image pixel (0,0), x east, y south",
                   "districts": [d[0] for d in DISTRICTS], "lots": lots}, f, indent=0)
    cols = ["num", "place", "district", "size_class", "floors", "lot", "length_m", "width_m",
            "area_m2", "moved_m", "cx", "cy"]
    with open(HERE + "/places_v2.csv", "w", newline="", encoding="utf-8") as f:
        wr = csv.DictWriter(f, cols)
        wr.writeheader()
        wr.writerows(places)
    return lots, lab, blk, places


if __name__ == "__main__":
    lots, _, _, places = build()
    kinds = {}
    for lot in lots:
        kinds[lot["kind"]] = kinds.get(lot["kind"], 0) + 1
    print(len(lots), "lots", kinds)
    for p in places:
        if not p["lot"] or (isinstance(p["moved_m"], int) and p["moved_m"] > 60):
            print(p["num"], p["place"], p["size_class"], p["moved_m"])
