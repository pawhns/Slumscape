"""Annotates the v2 base map (port_carver_v2_base.webp) with districts, places and the launch line.

Coordinates below are pixels in the 2000x960 base image. The output crops it to x 480..1880,
y 0..960 (about 2.1 by 1.4 km at 1.5 m per pixel) and scales it 3x for reading.
Run: python annotate_v2.py  ->  port_carver_v2_annotated.png
"""
from PIL import Image, ImageDraw, ImageFont

HERE = __file__.rsplit("\\", 1)[0].rsplit("/", 1)[0] if ("/" in __file__ or "\\" in __file__) else "."
X0, Y0, X1, Y1, S = 480, 0, 1880, 960, 3
PANEL = 2500
F = "C:/Windows/Fonts/"


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(F + name, size)


def t(p):
    return ((p[0] - X0) * S, (p[1] - Y0) * S)


# District: name, ships in, RGB, polygon, label position, one-line character, unique features.
DISTRICTS = [
    ("MERCER FLATS", "Launch", (196, 84, 60),
     [(1395, 415), (1450, 430), (1550, 450), (1640, 470), (1630, 600), (1640, 773), (1600, 760),
      (1480, 705), (1430, 935), (1185, 935), (1300, 630), (1360, 500)],
     (1320, 938), "Brick rowhouses on the riverbank grid. The starting district.",
     ["The Rail Cut: a track trench under the streets, shortcut and hiding place",
      "Mercer Boys hold the corners around Mercer Park",
      "Carver Avenue is the main drag: shops, bus stops, foot traffic all night",
      "South fringe goes vacant: cheap lots, empty garages, small grows"]),
    ("THE DOCKS: OLD HARBOR", "Launch", (40, 110, 150),
     [(1465, 282), (1690, 400), (1700, 455), (1752, 805), (1690, 790), (1640, 773), (1630, 600),
      (1640, 470), (1550, 450), (1450, 430), (1395, 415)],
     (1610, 288), "The 1690s fishing village. Crooked lanes, the bar strip.",
     ["Front Street: the crooked bar strip that follows the old shoreline",
      "Fish market trucks leave at dawn packed with ice",
      "Customs House and Pump Square: the oldest buildings in the city",
      "Port heat runs highest here (chapter 16)"]),
    ("THE DOCKS: CONTAINER PORT", "Launch", (60, 140, 120),
     [(1480, 705), (1600, 760), (1640, 773), (1690, 790), (1752, 805), (1765, 935), (1430, 935)],
     (1620, 938), "1970s landfill: container stacks, cranes, the union.",
     ["Container stacks change daily with ship schedules",
      "Storm outfall under Pier 9, reachable only at low tide",
      "The Seaborne casino fence: its countdown billboard is visible from everywhere"]),
    ("IRONSIDE", "Update 1", (120, 110, 100),
     [(850, 410), (1050, 505), (1250, 600), (1235, 640), (1190, 700), (1160, 800), (1130, 920),
      (800, 920), (820, 600)],
     (1000, 700), "Mills on the river's west bank. Scrap, body shops, empty warehouses.",
     ["Rail bridge is the only rail link east: the Rail Cut starts here",
      "Duffy Bros. export stolen cars from the yard by the river",
      "Big empty warehouses: the big grow ops live here"]),
    ("GILMAN HEIGHTS", "Update 2", (150, 140, 60),
     [(480, 235), (550, 268), (650, 315), (850, 410), (820, 600), (800, 920), (480, 920)],
     (640, 560), "The streetcar suburb gone quiet. Strip mall, high school, church.",
     ["High-value burglary: alarms, dogs, nosy neighbours",
      "Gilman Pain & Wellness writes scripts in the strip mall",
      "Suburban customers pay more and talk less"]),
    ("DOWNTOWN", "Update 3", (110, 90, 150),
     [(480, 0), (880, 0), (850, 150), (1000, 250), (1150, 350), (1310, 400), (1265, 500),
      (1250, 600), (1050, 505), (850, 410), (650, 315), (550, 268), (480, 235)],
     (990, 445), "The 1890s civic grid. City Hall, police, banks, the empty tower.",
     ["The casino countdown: Downtown changes for good when it ends",
      "Fleece Bank and the pawn row: laundering and big deposits",
      "Carver Commons: the city's one real park"]),
    ("BAYVIEW", "Update 4", (60, 130, 170),
     [(880, 0), (1060, 0), (1125, 92), (1390, 245), (1350, 300), (1310, 400), (1150, 350),
      (1000, 250), (850, 150)],
     (1150, 190), "Old mansions on the bay, condos, the marina.",
     ["Curving streets of 1890s mansions: heist targets",
      "Marina and yacht club: boats, the top of the ladder",
      "Harbor Light's condo towers going up on the shore"]),
]

# Places: district index, name, note, sketch position. Numbered in this order. lots_v2.py moves
# each one into the nearest lot of the right size, so the sketch position is only a wish.
PLACES = [
    # Mercer Flats
    (0, "Lucky's Mart", "24 hr, first robbery target", (1400, 668)),
    (0, "Big Nero's Pizza", "pizza job, scooter out back", (1520, 638)),
    (0, "Carver Cab Co.", "taxi dispatch over a tire shop", (1350, 775)),
    (0, "The Carver Arms", "home 3, unit 4B", (1470, 555)),
    (0, "Cash Hustle Payday Advance", "legal loan shark", (1430, 748)),
    (0, "Mercer bus depot", "", (1320, 860)),
    (0, "Garage apartment, 1418 Dorsey", "home 2, Mr. Dombrowski", (1565, 580)),
    (0, "Suds 'n' Duds Laundromat", "first front for sale", (1345, 520)),
    (0, "Wendell's (over vacuum repair)", "first supplier", (1600, 705)),
    (0, "Mercer Park", "Mercer Boys corner", (1380, 620)),
    (0, "St. Brendan's", "closed church, usable basement", (1500, 480)),
    (0, "Iron Pier Gym", "old-school gym, Muscle staff", (1540, 520)),
    (0, "GreenGenie Hydro", "grow supplies, nosy clerk", (1585, 668)),
    (0, "Kessler Lock & Key", "locksmith job, ownable", (1380, 585)),
    (0, "Dorsey Street Garage", "mechanic job, keys overnight", (1600, 612)),
    (0, "Liquor store, Kessler Ave", "robbery tier 3", (1445, 605)),
    (0, "Check-cashing place", "robbery tier 4", (1305, 700)),
    (0, "Krispy Kop", "cop breaks, patrol gaps", (1365, 712)),
    (0, "Kessler Ave studio", "safe house, one room", (1480, 650)),
    (0, "Blockhead Video", "bootlegs undercut it", (1490, 820)),
    (0, "Own-It-Never", "rent-to-own, repo targets", (1375, 830)),
    (0, "Ruiz Boxing Club", "unlocks Boxing", (1290, 790)),
    (0, "Gas station", "robbery tier 2", (1250, 900)),
    # Old Harbor
    (1, "Pump Square", "old village green", (1560, 350)),
    (1, "Old Customs House (1798)", "", (1515, 318)),
    (1, "Hollis Freight Forwarding", "Desmond Hollis, the Book", (1605, 385)),
    (1, "Bait shop, Pier 6", "Otis Pell, guns in back", (1742, 488)),
    (1, "Harbor Fish Market", "4 AM to noon, ice trucks", (1680, 420)),
    (1, "Marisol's Pawn & Loan", "the fence", (1610, 462)),
    (1, "The Anchor", "bar", (1665, 600)),
    (1, "Rusty's", "bar, back-room card game", (1675, 648)),
    (1, "Chandlery Lofts", "home 4, the penthouse", (1718, 560)),
    # Container Port
    (1, "Harborview Motor Inn", "home 1, room 12 (start)", (1432, 406)),  # moved 2026-12-07: within a jog of Mercer Park
    (2, "Local 214 Union Hall", "Teddy Bracco", (1505, 768)),
    (2, "Black Sea Trading", "Vosko crew, 'auto parts export'", (1600, 790)),
    (2, "Container yard and gatehouse", "", (1555, 845)),
    (2, "Hollis bonded warehouse", "catalog night pickups", (1610, 870)),
    (2, "Quintero Fresh Produce", "importer's warehouse", (1470, 890)),
    (2, "Dockside storage units", "cheap, no power", (1720, 895)),
    (2, "Seaborne casino site", "the fence and the countdown", (1690, 915)),
    (2, "Pier 9 and the storm outfall", "outfall at low tide", (1790, 795)),
    # Ironside
    (3, "Carver Woolen Mill", "closed 1981", (1120, 640)),
    (3, "Ironside rail yard", "", (1080, 790)),
    (3, "Duffy Bros. Scrap", "chop shop, car exports", (960, 860)),
    (3, "Harbor Towing + impound lot", "tow and repo job", (1000, 560)),
    (3, "Sunday swap meet", "swag, bootlegs, cheap clothes", (900, 640)),
    (3, "Ferrante concrete plant", "pours the casino", (1080, 880)),
    (3, "Truck stop", "Merle's cigarette van", (830, 890)),
    (3, "Car wash", "ownable front", (900, 760)),
    # Gilman Heights
    (4, "Gilman Plaza", "the strip mall", (620, 700)),
    (4, "Gilman High School", "", (560, 820)),
    (4, "Gilman Community Church", "", (700, 450)),
    (4, "Gilman Pain & Wellness", "pill-mill clinic, Dr. Haskett", (660, 735)),
    (4, "Pharmacy", "the pharmacist who counts", (720, 790)),
    (4, "The mall", "Abercrummy & Fitch", (540, 620)),
    (4, "Port Carver General", "hospital, you wake up here", (600, 410)),
    # Downtown
    (5, "City Hall", "", (900, 260)),
    (5, "Police HQ (Central Precinct)", "", (1000, 380)),
    (5, "Carver Trust Building", "empty tower", (780, 220)),
    (5, "Carver Commons", "1896 park", (670, 140)),
    (5, "Fleece Bank", "clean money, the vault", (860, 350)),
    (5, "Courthouse and county jail", "", (790, 300)),
    (5, "Dolan Bail Bonds", "skip tracer job", (700, 245)),
    (5, "Harbor Light Development", "casino and condo money", (1150, 460)),
    (5, "Sentinel Guard Services", "security job, alarm codes", (560, 90)),
    (5, "Jewelry store", "robbery tier 5", (760, 60)),
    # Bayview
    (6, "Port Carver Yacht Club", "", (1300, 200)),
    (6, "Bayview Marina", "", (1150, 110)),
    (6, "Golden Bod Fitness", "upscale gym, networking", (1210, 285)),
    (6, "Mansions on the bluff", "party heist, homes later", (950, 60)),
]

STREETS = [  # name, base-image position, angle in degrees
    ("CARVER AVENUE", (1000, 482), -26), ("CARVER AVENUE", (1555, 725), -21),
    ("OLD POST ROAD", (1258, 820), 68), ("HARBOR BOULEVARD", (1728, 690), -84),
    ("WATER STREET", (1590, 333), -27), ("BAYVIEW DRIVE", (1260, 158), -29),
    ("GILMAN ROAD", (520, 330), 66), ("FRONT STREET", (1648, 520), -80),
]

BRIDGES = [("Water St. bridge", (1432, 262)), ("", (1357, 393)), ("", (1290, 548)),
           ("Carver Ave. bridge", (1275, 615)), ("Rail bridge", (1205, 760))]

RAIL_CUT = [(1185, 765), (1300, 720), (1420, 640), (1560, 540)]
# Service alleys, 4 m and paved, no sidewalks (13_production_plan.md Phase 3). Hand drawn: the
# base layout has none. The first runs off the street to the garage apartment behind 1418 Dorsey.
ALLEYS = [[(1573, 551), (1559, 555)]]


def halo_text(d, xy, text, fnt, fill, halo=(255, 255, 255), w=4, anchor="la"):
    d.text(xy, text, font=fnt, fill=fill, anchor=anchor, stroke_width=w, stroke_fill=halo)


def main() -> None:
    base = Image.open(HERE + "/port_carver_v2_base.webp").convert("RGB").crop((X0, Y0, X1, Y1))
    base = base.resize((base.width * S, base.height * S), Image.LANCZOS)
    W, H = base.width, base.height

    # District tints, then hatching over everything that is locked at launch.
    tint = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    td = ImageDraw.Draw(tint)
    for i, (_, ships, col, poly, *_rest) in enumerate(DISTRICTS):
        pts = [t(p) for p in poly]
        td.polygon(pts, fill=col + (70 if ships == "Launch" else 40,))
    hatch = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hatch)
    for k in range(-H, W, 28):
        hd.line([(k, H), (k + H, 0)], fill=(60, 50, 40, 55), width=3)
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    for _, ships, _c, poly, *_r in DISTRICTS:
        if ships != "Launch":
            md.polygon([t(p) for p in poly], fill=255)
    tint.paste(hatch, (0, 0), Image.composite(hatch, Image.new("RGBA", (W, H)), mask).split()[3])
    img = Image.alpha_composite(base.convert("RGBA"), tint)

    # Each place's real footprint (building, open lot or whole block) from lots_v2.
    import numpy as np
    import lots_v2
    _lots, lab, blk, rows = lots_v2.build()
    fp = np.zeros((lab.shape[0], lab.shape[1], 4), np.uint8)
    pos = {}
    for row in rows:
        col = DISTRICTS[[d[0] for d in DISTRICTS].index(row["district"])][2]
        pos[row["num"]] = (row["cx"], row["cy"])
        if not row["lot"]:
            continue
        src = blk if row["lot"].startswith("B") else lab
        m = src == int(row["lot"][1:])
        # Grow 2 px and shrink 1: fills compression specks and takes in the drawn outline.
        for _ in range(2):
            m = m | np.roll(m, 1, 0) | np.roll(m, -1, 0) | np.roll(m, 1, 1) | np.roll(m, -1, 1)
        edge = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1))
        fp[m] = tuple(int(c * 0.85) for c in col) + (200,)
        fp[edge] = (20, 15, 10, 255)
    fpi = Image.fromarray(fp, "RGBA").crop((X0, Y0, X1, Y1)).resize((W, H), Image.NEAREST)
    img = Image.alpha_composite(img, fpi)
    d = ImageDraw.Draw(img)

    for _, _s, col, poly, *_r in DISTRICTS:
        pts = [t(p) for p in poly]
        d.line(pts + [pts[0]], fill=col + (255,), width=6, joint="curve")

    # Launch boundary along the river: the playable area at launch is east of it.
    d.line([t(p) for p in [(1462, 240), (1400, 250), (1340, 400), (1280, 560), (1230, 680),
                           (1175, 800), (1140, 930)]], fill=(220, 40, 30, 255), width=10)
    fb = font("arialbd.ttf", 34)
    halo_text(d, t((1395, 470)), "LAUNCH BOUNDARY", fb, (200, 30, 20), anchor="mm")
    for name, p in BRIDGES:
        x, y = t(p)
        d.rounded_rectangle([x - 26, y - 26, x + 26, y + 26], 8, fill=(255, 140, 0), outline=(40, 30, 20), width=4)
        d.line([x - 14, y - 14, x + 14, y + 14], fill=(40, 30, 20), width=6)
        d.line([x - 14, y + 14, x + 14, y - 14], fill=(40, 30, 20), width=6)
        if name:
            halo_text(d, (x - 34, y), name, font("arialbd.ttf", 24), (120, 60, 0), anchor="rm")

    for alley in ALLEYS:
        d.line([t(p) for p in alley], fill=(90, 80, 70), width=6)
    rc = [t(p) for p in RAIL_CUT]
    for a, b in zip(rc, rc[1:]):
        n = 14
        for k in range(0, n, 2):
            d.line([a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n,
                    a[0] + (b[0] - a[0]) * (k + 1) / n, a[1] + (b[1] - a[1]) * (k + 1) / n],
                   fill=(50, 40, 30), width=8)
    halo_text(d, t((1330, 690)), "Rail Cut", font("arialbi.ttf", 28), (50, 40, 30), anchor="mm")

    fs = font("ARIALNB.TTF", 26)
    for name, p, ang in STREETS:
        lab = Image.new("RGBA", (700, 60), (0, 0, 0, 0))
        ImageDraw.Draw(lab).text((350, 30), name, font=fs, fill=(90, 80, 20), anchor="mm",
                                 stroke_width=4, stroke_fill=(255, 250, 200))
        lab = lab.rotate(-ang if ang else 0, expand=True, resample=Image.BICUBIC)
        x, y = t(p)
        img.alpha_composite(lab, (int(x - lab.width / 2), int(y - lab.height / 2)))
    d = ImageDraw.Draw(img)

    fd = font("impact.ttf", 54)
    ft = font("arialbd.ttf", 30)
    for name, ships, col, _p, lp, *_r in DISTRICTS:
        x, y = t(lp)
        halo_text(d, (x, y), name, fd, tuple(int(c * 0.6) for c in col), w=6, anchor="mm")
        tag = "PLAYABLE AT LAUNCH" if ships == "Launch" else f"LOCKED · OPENS IN {ships.upper()}"
        halo_text(d, (x, y + 46), tag, ft, (200, 30, 20) if ships != "Launch" else (20, 110, 40), anchor="mm")

    fn = font("arialbd.ttf", 26)
    fl = font("ARIALNB.TTF", 26)
    # Markers sit on their footprints; each label takes the first nearby spot that is free.
    taken = []
    for n in pos:
        x, y = t(pos[n])
        taken.append((x - 18, y - 18, x + 18, y + 18))

    def free(r):
        return 0 <= r[0] and r[2] <= W and 0 <= r[1] and r[3] <= H and not any(
            r[0] < o[2] and o[0] < r[2] and r[1] < o[3] and o[1] < r[3] for o in taken)

    fn = font("arialbd.ttf", 20)
    for n, (di, name, _note, _sketch) in enumerate(PLACES, 1):
        x, y = t(pos[n])
        col = DISTRICTS[di][2]
        d.ellipse([x - 17, y - 17, x + 17, y + 17], fill=col, outline=(255, 255, 255), width=3)
        d.text((x, y), str(n), font=fn, fill="white", anchor="mm")
        tw = d.textlength(name, font=fl) + 8
        spots = []
        for dy in (0, -30, 30, -60, 60, -90, 90):
            spots += [(x + 22, y + dy - 15), (x - 22 - tw, y + dy - 15)]
        spots += [(x - tw / 2, y - 52), (x - tw / 2, y + 22)]
        for sx, sy in spots:
            r = (sx, sy, sx + tw, sy + 30)
            if free(r):
                break
        else:
            sx, sy = spots[0]
            r = (sx, sy, sx + tw, sy + 30)
        taken.append(r)
        if abs(sy + 15 - y) > 20:  # a leader line when the label had to move off the marker row
            d.line([(x, y), (sx + (tw if sx < x else 0), sy + 15)], fill=(25, 20, 15), width=2)
        halo_text(d, (sx + 4, sy + 15), name, fl, (25, 20, 15), anchor="lm")

    # Legend panel.
    out = Image.new("RGB", (W + PANEL, H), (240, 234, 222))
    out.paste(img.convert("RGB"), (0, 0))
    ld = ImageDraw.Draw(out)
    x = W + 50
    y = 40
    ld.text((x, y), "PORT CARVER, 2003", font=font("impact.ttf", 72), fill=(30, 25, 20))
    y += 90
    ld.text((x, y), "Map v2, official. Scale 1 px of the base = 1.5 m (city about 2.1 x 1.4 km). Shaded shapes are real footprints.", font=font("ariali.ttf", 28), fill=(70, 60, 50))
    y += 40
    ld.text((x, y), "Launch: everything east of the river. Bridges barricaded until Update 1.", font=font("ariali.ttf", 28), fill=(170, 30, 20))
    y += 40
    ld.text((x, y), "Off-map (taxi fares only): the airport and the train station.", font=font("ariali.ttf", 28), fill=(70, 60, 50))
    y += 60
    fh = font("arialbd.ttf", 34)
    fc = font("ariali.ttf", 25)
    fi = font("arial.ttf", 25)
    top = y
    for di, (name, ships, col, _p, _lp, char, feats) in enumerate(DISTRICTS):
        if di == 3:
            x, y = W + 50 + 1250, top
        ld.rectangle([x, y + 4, x + 30, y + 34], fill=col)
        ld.text((x + 44, y), f"{name}  ({ships})", font=fh, fill=tuple(int(c * 0.6) for c in col))
        y += 44
        ld.text((x + 44, y), char, font=fc, fill=(60, 50, 40))
        y += 34
        for f in feats:
            ld.text((x + 44, y), "· " + f, font=fi, fill=(40, 35, 30))
            y += 30
        for n, (pd, pname, note, _pp) in enumerate(PLACES, 1):
            if pd != di:
                continue
            ld.ellipse([x + 44, y + 2, x + 74, y + 32], fill=col)
            ld.text((x + 59, y + 17), str(n), font=font("arialbd.ttf", 18), fill="white", anchor="mm")
            row = rows[n - 1]
            if row["lot"]:
                fl_ = f", {row['floors']} fl" if row["floors"] else ""
                dims = f"  [{float(row['length_m']):.0f} x {float(row['width_m']):.0f} m{fl_}]"
            else:
                dims = "  [on the water]"
            ld.text((x + 86, y), pname + (f": {note}" if note else "") + dims, font=fi, fill=(25, 20, 15))
            y += 34
        y += 22
    out.save(HERE + "/port_carver_v2_annotated.png", optimize=True)
    print(out.size, "legend ends at y", y)


if __name__ == "__main__":
    main()
