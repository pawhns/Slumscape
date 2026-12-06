"""Port Carver base map generator.

The city is laid out the way it grew: a fishing village at the river mouth (1690s), the Old Post Road
running inland, mills at the falls (1830s), the railroad (1872), the rowhouse and downtown grids of the
boom (1885 to 1930), Bayview's bluff mansions, the postwar cul-de-sacs (1950s), the expressway that cut
through it all (1962), the landfill container port (1974), and the decline that followed.

Outputs (in this folder): port_carver.tmx (Tiled), port_carver.svg, port_carver_map.png (print),
port_carver_bg.png (1 px = 1 m, Tiled background), lots.csv.
Units are metres, origin top-left, north up. Run: python build_map.py
"""
import math, csv, json, random, os
import numpy as np
from shapely.geometry import Polygon, LineString, Point, MultiPolygon, box
from shapely.ops import unary_union
from shapely import affinity
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
W, H = 1400, 1200
rng = random.Random(1690)

def smooth_line(pts, n=12):
    """Catmull-Rom through control points, for organic roads and coasts."""
    pts = [np.array(p, float) for p in pts]; out = []
    for i in range(len(pts) - 1):
        p0 = pts[max(i - 1, 0)]; p1 = pts[i]; p2 = pts[i + 1]; p3 = pts[min(i + 2, len(pts) - 1)]
        for t in np.linspace(0, 1, n, endpoint=False):
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    out.append(pts[-1]); return [tuple(p) for p in out]

# ------------------------------------------------------------------ nature
coast = smooth_line([(0, 1085), (140, 1072), (250, 1045), (330, 1012), (352, 1000)], 8) + \
        smooth_line([(392, 1000), (420, 1018), (470, 1034), (540, 1040), (610, 1020), (640, 1012)], 8) + \
        [(640, 1092), (985, 1092), (985, 1000)] + \
        smooth_line([(985, 1000), (1040, 962), (1095, 885), (1132, 800), (1118, 742), (1150, 700), (1178, 640),
                     (1196, 540), (1236, 420), (1286, 300), (1328, 180), (1360, 70), (1400, 40)], 10)
sea = Polygon(coast + [(1400, 1200), (0, 1200)]).buffer(0)
marina = Polygon(smooth_line([(1100, 760), (1070, 735), (1080, 700), (1120, 690), (1150, 705)], 6)).buffer(0)
sea = unary_union([sea, marina])
river_line = LineString(smooth_line([(432, 0), (414, 120), (372, 262), (346, 420), (352, 500), (348, 560), (344, 700),
                                     (352, 830), (366, 940), (372, 1010)], 10))
river = unary_union([river_line.buffer(18), LineString([(366, 940), (372, 1012)]).buffer(28)])
falls = Point(352, 505)
canal_line = LineString([(342, 430), (300, 470), (296, 560), (300, 640), (330, 690)])   # mill headrace, 1834
canal = canal_line.buffer(6)
water = unary_union([sea, river, canal])
land = box(0, 0, W, H).difference(water)

# ------------------------------------------------------------------ districts (by history)
D = {}
D['gilman'] = Polygon([(0, 0), (418, 0), (380, 240), (350, 380), (0, 380)]).difference(water)
D['ironside'] = Polygon([(0, 380), (350, 380), (346, 420), (352, 500), (344, 700), (352, 830), (366, 940), (300, 1050), (0, 1090)]).difference(water)
D['commons'] = Polygon([(440, 0), (900, 0), (900, 150), (395, 150), (414, 100)]).difference(water)
D['downtown'] = Polygon([(395, 150), (900, 150), (890, 600), (346, 600), (346, 420), (372, 262)]).difference(water)
D['mercer'] = Polygon([(346, 600), (890, 600), (840, 760), (760, 900), (560, 900), (500, 880), (372, 900), (352, 830), (344, 700)]).difference(water)
D['oldharbor'] = Polygon([(372, 900), (500, 880), (560, 900), (660, 905), (650, 1012), (392, 1000), (372, 1000)]).difference(water)
D['port'] = Polygon([(660, 905), (760, 900), (840, 760), (1100, 760), (1100, 1100), (640, 1100), (640, 1012), (650, 1012)]).difference(water).difference(marina)
D['bayview'] = Polygon([(900, 0), (1400, 0), (1400, 60), (1100, 760), (840, 760), (890, 600), (900, 150)]).difference(water)
DISTRICT_NAME = {'gilman': 'Gilman Heights', 'ironside': 'Ironside', 'commons': 'Carver Commons', 'downtown': 'Downtown',
                 'mercer': 'Mercer Flats', 'oldharbor': 'The Docks: Old Harbor', 'port': 'The Docks: Container Port', 'bayview': 'Bayview'}
DISTRICT_CODE = {'gilman': 'GH', 'ironside': 'IR', 'commons': 'CC', 'downtown': 'DT', 'mercer': 'MF', 'oldharbor': 'OH', 'port': 'CP', 'bayview': 'BV'}
ERA = {'oldharbor': '1690-1800 village', 'ironside': '1834-1900 mills', 'mercer': '1885-1915 rowhouses', 'downtown': '1895-1930 civic grid',
       'commons': '1896 park', 'bayview': '1890s mansions, 1980s condos', 'gilman': '1952-1965 suburbs', 'port': '1974 landfill port'}
ERA_TINT = {'oldharbor': (196, 160, 120), 'ironside': (150, 140, 128), 'mercer': (186, 120, 96), 'downtown': (150, 150, 170),
            'commons': (150, 175, 130), 'bayview': (176, 170, 140), 'gilman': (200, 186, 140), 'port': (140, 150, 156)}

# ------------------------------------------------------------------ roads, in the order they were laid
roads = []   # dict(name, line, width, kind, year)
def road(name, pts, width, kind='street', year=None, smooth=False):
    line = LineString(smooth_line(pts, 10) if smooth else pts)
    roads.append(dict(name=name, line=line, width=width, kind=kind, year=year)); return line

# 1690s village: crooked lanes following the shore and the old cart track inland
road('Front Street', [(392, 990), (440, 975), (500, 968), (560, 975), (630, 985)], 10, 'lane', 1690, True)
road('Water Street', [(398, 955), (450, 940), (510, 932), (580, 940), (650, 950)], 9, 'lane', 1700, True)
road('Fish Lane', [(450, 940), (446, 975)], 7, 'lane', 1700)
road('Chandler Alley', [(520, 933), (528, 970)], 6, 'lane', 1720)
road('Ropewalk Lane', [(560, 905), (650, 915)], 6, 'lane', 1760)
road('Church Lane', [(395, 920), (430, 905), (475, 912)], 8, 'lane', 1710, True)
post_road = road('Old Post Road', [(480, 940), (520, 880), (560, 790), (612, 680), (660, 560), (705, 420), (745, 280), (780, 150), (800, 0)], 16, 'avenue', 1702, True)
# 1834 mills: Mill Road along the west bank, workers' lanes
road('Mill Road', [(330, 380), (318, 470), (318, 560), (322, 700), (332, 830), (330, 960)], 12, 'street', 1834, True)
road('Canal Street', [(0, 470), (296, 470)], 10, 'street', 1838)
for y, n in [(560, 'Foundry Avenue'), (650, 'Bobbin Street'), (880, 'Tannery Road'), (980, 'Slip Road')]:
    road(n, [(0, y), (330, y)], 11, 'street', 1850)
for x, n in [(80, 'Weaver Street'), (170, 'Loom Street'), (250, 'Shuttle Street')]:
    road(n, [(x, 380), (x + 8, 1060)], 9, 'street', 1855)
# 1872 rail: west, across the river, into the Mercer cut, down to the harbor
rail = LineString(smooth_line([(0, 770), (200, 772), (352, 776), (470, 790), (600, 812), (700, 850), (760, 900), (800, 960), (820, 1040)], 10))
rail_spur = LineString([(210, 772), (300, 700), (330, 600)])
# Carver Avenue: the streetcar spine, 1888
road('Carver Avenue', [(0, 600), (346, 600), (890, 600), (1000, 620), (1100, 640), (1180, 640)], 18, 'avenue', 1888, True)
# Mercer Flats grid (1885-1915), laid parallel to the shore, so it sits at an angle to downtown
def grid(region, origin, angle, sx, sy, width, prefix_v, prefix_h, year, names_v=None, names_h=None, skip_h=(), alley=None):
    lines = []
    big = 1800; ox, oy = origin
    i = 0
    for k in range(-12, 13):
        for (dx, dy, n, nlist, pre) in [(k * sx, 0, 'v', names_v, prefix_v)]:
            ln = LineString([(ox + dx, oy - big), (ox + dx, oy + big)])
            ln = affinity.rotate(ln, angle, origin=origin)
            seg = ln.intersection(region)
            if not seg.is_empty and seg.length > 30:
                nm = (nlist[i] if nlist and i < len(nlist) else f'{pre} {i + 1}'); i += 1
                lines.append((nm, seg))
    j = 0
    for k in range(-12, 13):
        if k in skip_h: continue
        ln = LineString([(ox - big, oy + k * sy), (ox + big, oy + k * sy)])
        ln = affinity.rotate(ln, angle, origin=origin)
        seg = ln.intersection(region)
        if not seg.is_empty and seg.length > 30:
            nm = (names_h[j] if names_h and j < len(names_h) else f'{prefix_h} {j + 1}'); j += 1
            lines.append((nm, seg))
    if alley:
        for k in range(-12, 13):
            ln = affinity.rotate(LineString([(ox - big, oy + k * sy + sy / 2), (ox + big, oy + k * sy + sy / 2)]), angle, origin=origin)
            seg = ln.intersection(region)
            if not seg.is_empty: lines.append((alley[0], seg, alley[1]))
    for item in lines:
        nm, seg = item[0], item[1]; wd = item[2] if len(item) > 2 else width; kd = 'alley' if len(item) > 2 else 'street'
        geoms = list(seg.geoms) if hasattr(seg, 'geoms') else [seg]
        for g in geoms:
            if g.geom_type == 'LineString' and g.length > 30:
                roads.append(dict(name=nm, line=g, width=wd, kind=kd, year=year))
mercer_inner = D['mercer'].buffer(-2)
grid(mercer_inner, (560, 760), -12, 82, 80, 11, 'St', 'St', 1885,
     names_v=['Second Street', 'Third Street', 'Mercer Street', 'Fourth Street', 'Fifth Street', 'Sixth Street', 'Seventh Street', 'Eighth Street'],
     names_h=['Hale Street', 'Dorsey Street', 'Pike Street', 'Quarry Street', 'Lowell Street'], skip_h=(0,), alley=('service alley', 4))
downtown_inner = D['downtown'].buffer(-2)
grid(downtown_inner, (620, 380), 0, 76, 76, 13, 'St', 'St', 1895,
     names_v=['River Street', 'Court Street', 'State Street', 'Liberty Street', 'Exchange Street', 'Commerce Street', 'Union Street', 'Bank Street'],
     names_h=['Granite Street', 'Elm Street', 'Pearl Street', 'Main Street', 'Market Street', 'Temple Street'], alley=('loading alley', 5))
# Bayview: Shore Drive follows the bluff; Bluff Road is the carriage road behind it (1890s)
bay_land = D['bayview']
for off, nm, wdt in [(55, 'Shore Drive', 11), (175, 'Bluff Road', 10)]:
    ring = sea.buffer(off).exterior
    seg = ring.intersection(bay_land.buffer(-3))
    for g in (seg.geoms if hasattr(seg, 'geoms') else [seg]):
        if g.geom_type == 'LineString' and g.length > 80:
            roads.append(dict(name=nm, line=g, width=wdt, kind='street', year=1891))
for y, nm in [(120, 'Larch Lane'), (300, 'Osprey Lane'), (470, 'Yacht Club Lane')]:
    road(nm, [(905, y), (1400, y)], 8, 'lane', 1895)
# Carver Commons, 1896: carriage drives
road('Commons Drive', [(430, 120), (520, 60), (640, 40), (760, 70), (860, 130)], 9, 'drive', 1896, True)
road('Lake Path', [(560, 150), (600, 90), (690, 80), (730, 150)], 5, 'path', 1896, True)
# Gilman Heights, 1952-1965: collector loop, curving streets and cul-de-sacs
road('Gilman Parkway', [(0, 330), (90, 300), (170, 220), (250, 170), (330, 160), (386, 200)], 13, 'avenue', 1952, True)
road('Maple Drive', [(40, 300), (60, 200), (120, 110), (220, 60), (330, 50), (412, 70)], 10, 'street', 1954, True)
road('Birchwood Lane', [(170, 220), (180, 150), (230, 110)], 9, 'street', 1956, True)
road('Juniper Way', [(250, 170), (270, 260), (330, 320), (350, 360)], 9, 'street', 1958, True)
road('Gilman Road', [(0, 380), (350, 380)], 12, 'street', 1952)
BRIDGES = [  # (name, pts, year, note) - the only ways across the Carver River besides the rail bridge
    ('Gilman Bridge', [(330, 380), (410, 380)], 1953, 'Suburb to downtown. Commuter traffic jams 7-9 AM.'),
    ('Falls Bridge', [(296, 470), (402, 470)], 1838, 'Iron truss over the falls. Closed for repairs until the Ironside update (district gate).'),
    ('Carver Avenue Bridge', None, 1888, 'Streetcar bridge, the main crossing. Police roadblock point.'),
    ('Harbor Swing Bridge', [(330, 885), (378, 903)], 1901, 'Swings open for boats on a timetable: a chase escape the player can learn.'),
]
for nm, pts, yr, note in BRIDGES:
    if pts: road(nm, pts, 11, 'bridge', yr)
culs = []
for (a, b, nm) in [((90, 300), (110, 360), 'Robin Court'), ((120, 110), (60, 60), 'Aster Court'), ((330, 50), (330, 120), 'Dogwood Court'),
                   ((200, 380), (200, 300), 'Hemlock Court'), ((290, 380), (290, 320), 'Spruce Court'), ((60, 200), (140, 200), 'Larkspur Court')]:
    road(nm, [a, b], 8, 'court', 1960); culs.append(Point(b).buffer(14))
# 1962 Harbor Expressway, elevated, cutting between downtown and Bayview, then through the east edge of Mercer
expressway = LineString(smooth_line([(905, 0), (900, 300), (890, 560), (850, 700), (780, 830), (740, 930), (720, 1092)], 12))
roads.append(dict(name='Route 9 Harbor Expressway (elevated)', line=expressway, width=26, kind='expressway', year=1962))
# 1974 container port: straight haul roads on the landfill
road('Harbor Boulevard', [(372, 905), (560, 905), (660, 912), (760, 905), (1050, 905)], 16, 'avenue', 1974, True)
for x in [700, 800, 900]:
    road('Terminal Road', [(x, 905), (x, 1092)], 12, 'street', 1974)
road('Pier Road', [(640, 1000), (985, 1000)], 12, 'street', 1974)
road('Marina Way', [(1050, 905), (1080, 790)], 9, 'street', 1984)
# bridges are just where streets cross the river; mark them for the legend
bridges = []
for r in roads:
    inter = r['line'].intersection(river_line)
    if not inter.is_empty and r['kind'] != 'expressway':
        for p in (inter.geoms if hasattr(inter, 'geoms') else [inter]):
            if p.geom_type == 'Point': bridges.append((p, r['name']))

road_area = unary_union([r['line'].buffer(r['width'] / 2, cap_style=2) for r in roads if r['kind'] not in ('expressway', 'path')] + culs)
rail_area = unary_union([rail.buffer(9), rail_spur.buffer(6)])
xway_area = expressway.buffer(13)
xway_scar = expressway.buffer(42)          # blocks demolished for the expressway in 1962
# ------------------------------------------------------------------ blocks and lots
LOTSPEC = {   # frontage m, depth m, min area m2
    'oldharbor': (12, 22, 120), 'mercer': (14, 30, 200), 'downtown': (32, 34, 500), 'ironside': (55, 60, 900),
    'gilman': (28, 38, 500), 'bayview': (60, 70, 1500), 'port': (120, 90, 3000), 'commons': (999, 999, 999999)}
lots = []
def subdivide(block, dist):
    fw, dp, amin = LOTSPEC[dist]
    if dist == 'commons': return [block]
    mrr = block.minimum_rotated_rectangle
    if mrr.geom_type != 'Polygon': return [block]
    c = list(mrr.exterior.coords)[:4]
    e1 = np.subtract(c[1], c[0]); e2 = np.subtract(c[3], c[0])
    if np.linalg.norm(e1) < np.linalg.norm(e2): e1, e2 = e2, e1; c = [c[0], c[3], c[2], c[1]]
    L1, L2 = np.linalg.norm(e1), np.linalg.norm(e2)
    n1 = max(1, int(round(L1 / fw))); n2 = 2 if L2 > 1.6 * dp else 1
    if dist == 'oldharbor': n1 = max(1, n1 + rng.randint(-1, 1))      # irregular village plots
    out = []
    for i in range(n1):
        for j in range(n2):
            a = np.array(c[0], float)
            p = [a + e1 * (i / n1) + e2 * (j / n2), a + e1 * ((i + 1) / n1) + e2 * (j / n2),
                 a + e1 * ((i + 1) / n1) + e2 * ((j + 1) / n2), a + e1 * (i / n1) + e2 * ((j + 1) / n2)]
            cell = Polygon(p).intersection(block)
            for g in (cell.geoms if hasattr(cell, 'geoms') else [cell]):
                if g.geom_type == 'Polygon' and g.area > amin * 0.45: out.append(g.buffer(-0.8, join_style=2))
    return out

STATE_ODDS = {   # occupied, vacant (boarded), empty lot, parking
    'oldharbor': (0.62, 0.22, 0.10, 0.06), 'mercer': (0.68, 0.16, 0.12, 0.04), 'downtown': (0.55, 0.18, 0.05, 0.22),
    'ironside': (0.36, 0.34, 0.24, 0.06), 'gilman': (0.88, 0.07, 0.03, 0.02), 'bayview': (0.86, 0.08, 0.06, 0.0),
    'port': (0.55, 0.15, 0.20, 0.10), 'commons': (1, 0, 0, 0)}
ZONING = {'oldharbor': 'mixed', 'mercer': 'residential', 'downtown': 'commercial', 'ironside': 'industrial', 'gilman': 'residential',
          'bayview': 'estate', 'port': 'yard', 'commons': 'park'}
for dist, reg in D.items():
    blocks = reg.difference(road_area).difference(rail_area).difference(xway_area)
    for b in (blocks.geoms if hasattr(blocks, 'geoms') else [blocks]):
        if b.geom_type != 'Polygon' or b.area < 150: continue
        for k, g in enumerate(subdivide(b, dist)):
            if g.is_empty or g.area < 80: continue
            g = g if g.geom_type == 'Polygon' else max(g.geoms, key=lambda q: q.area)
            o = STATE_ODDS[dist]; r = rng.random()
            state = 'occupied' if r < o[0] else 'vacant' if r < o[0] + o[1] else 'empty lot' if r < o[0] + o[1] + o[2] else 'parking'
            if g.intersects(xway_scar) and dist in ('mercer', 'downtown', 'port') and rng.random() < 0.75:
                state = rng.choice(['empty lot', 'parking', 'empty lot'])        # cleared in 1962 and never rebuilt
            zoning = ZONING[dist]
            if dist == 'mercer' and (g.distance(post_road) < 25 or g.centroid.distance(LineString([(0, 600), (900, 600)])) < 45): zoning = 'mixed'
            if dist == 'downtown' and g.centroid.y > 520: zoning = 'mixed'
            lots.append(dict(geom=g, district=dist, state=state, zoning=zoning, business='', notes=''))
lots.sort(key=lambda l: (l['district'], round(l['geom'].centroid.y / 60), l['geom'].centroid.x))
counter = {}
for l in lots:
    counter[l['district']] = counter.get(l['district'], 0) + 1
    l['id'] = f"{DISTRICT_CODE[l['district']]}-{counter[l['district']]:03d}"

# ------------------------------------------------------------------ places already decided in the bible, plus landmarks
PLACES = [
    ('Harborview Motor Inn (home 1, room 12)', (705, 920), 'port', 'yard', 'occupied', 'Player starts here. Weekly rates. Mrs. Okafor in room 11.'),
    ('Garage apartment, 1418 Dorsey (home 2)', (520, 700), 'mercer', 'residential', 'occupied', 'Off the service alley. Landlord Mr. Dombrowski.'),
    ('The Carver Arms (home 3, unit 4B)', (470, 640), 'mercer', 'residential', 'occupied', 'Best building in Mercer Flats. Mrs. Okafor later moves to 2A.'),
    ('Chandlery Lofts (home 4, penthouse)', (585, 945), 'oldharbor', 'mixed', 'occupied', '1840 ship chandlery, Harbor Light condos. Doorman.'),
    ("Lucky's Mart (24 hr)", (602, 615), 'mercer', 'mixed', 'occupied', 'First robbery target, security tier 1.'),
    ("Big Tony's Pizza", (700, 640), 'mercer', 'mixed', 'occupied', 'Pizza job; scooter out back.'),
    ('Carver Pedicab Co. (under the expressway)', (820, 690), 'mercer', 'mixed', 'occupied', 'Pedicab job. Dispatcher Lou.'),
    ("Suds 'n' Duds Laundromat", (560, 700), 'mercer', 'mixed', 'occupied', 'First front the player can buy.'),
    ('Cash Hustle Payday Advance', (650, 610), 'mercer', 'mixed', 'occupied', 'Legal loan shark.'),
    ("Wendell's (over vacuum repair)", (720, 720), 'mercer', 'mixed', 'occupied', 'First supplier.'),
    ("St. Brendan's (closed church)", (500, 840), 'mercer', 'civic', 'vacant', 'Usable basement. Built 1868 for dock families.'),
    ('Mercer Park', (630, 800), 'mercer', 'park', 'occupied', 'Basketball court; the Mercer Boys corner.'),
    ('Mercer bus depot', (790, 650), 'mercer', 'civic', 'occupied', 'Hub for the five bus routes.'),
    ("Marisol's Pawn & Loan", (540, 895), 'oldharbor', 'mixed', 'occupied', 'The fence. Between the docks and Mercer.'),
    ('Harbor Fish Market', (470, 985), 'oldharbor', 'mixed', 'occupied', 'Open 4 AM to noon. The village fish market since 1702.'),
    ('The Anchor (bar)', (420, 965), 'oldharbor', 'mixed', 'occupied', 'Oldest bar in Port Carver.'),
    ("Rusty's (bar, back-room card game)", (600, 960), 'oldharbor', 'mixed', 'occupied', ''),
    ('Old Customs House (1798)', (520, 955), 'oldharbor', 'civic', 'vacant', 'Boarded since 1979. Landmark plaque.'),
    ('Pump Square (old village green)', (470, 925), 'oldharbor', 'park', 'occupied', 'Where the village started.'),
    ('Local 214 Union Hall', (690, 930), 'port', 'yard', 'occupied', "Teddy Bracco's office."),
    ('Container yard and gatehouse', (850, 1040), 'port', 'yard', 'occupied', 'Stacks change daily with ship schedules.'),
    ('Seaborne casino construction site', (950, 960), 'port', 'yard', 'empty lot', 'Fence line visible from everywhere.'),
    ('City Hall', (620, 460), 'downtown', 'civic', 'occupied', '1911.'),
    ('Police HQ (Central Precinct)', (700, 520), 'downtown', 'civic', 'occupied', ''),
    ('Carver Trust Building (empty tower)', (560, 380), 'downtown', 'commercial', 'vacant', 'Bank failed 1991. Top floors dark.'),
    ('Carver Woolen Mill (closed 1981)', (270, 505), 'ironside', 'industrial', 'vacant', 'At the falls. Big grow-op space.'),
    ('Ironside rail yard', (150, 800), 'ironside', 'industrial', 'occupied', ''),
    ('Duffy Bros. Scrap', (100, 920), 'ironside', 'industrial', 'occupied', ''),
    ('Gilman Plaza (strip mall)', (300, 360), 'gilman', 'commercial', 'occupied', '1961.'),
    ('Gilman High School', (90, 160), 'gilman', 'civic', 'occupied', ''),
    ('Gilman Community Church', (230, 290), 'gilman', 'civic', 'occupied', ''),
    ('Port Carver Yacht Club', (1150, 560), 'bayview', 'estate', 'occupied', ''),
    ('Bayview Marina', (1110, 740), 'bayview', 'estate', 'occupied', 'Basin dug 1984 with the condos.'),
]
for name, pt, dist, zoning, state, note in PLACES:
    cand = [l for l in lots if l['district'] == dist and not l['business']]
    if not cand: continue
    l = min(cand, key=lambda q: q['geom'].distance(Point(pt)))
    l.update(business=name, zoning=zoning, state=state, notes=note)
# group Mercer Park and Pump Square: neighbouring lots become park too
for l in lots:
    if l['business'] in ('Mercer Park', 'Pump Square (old village green)'):
        for m in lots:
            if m is not l and not m['business'] and m['district'] == l['district'] and m['geom'].distance(l['geom']) < 3 and m['geom'].centroid.distance(l['geom'].centroid) < 40:
                m.update(zoning='park', state='occupied', notes=f"part of {l['business']}")

# skyline landmarks: visible from most streets, so the player navigates by them without the map (GTA IV skyline, Mafia's bridge)
SKYLINE = [((262, 500), 'Mill smokestack (60 m)', 'chimney'), ((560, 380), 'Carver Trust tower (dark top floors)', 'tower'),
           ((870, 1050), 'Container cranes', 'crane'), ((960, 960), 'Seaborne casino tower crane', 'crane'),
           ((120, 140), 'Gilman water tower', 'tank'), ((640, 470), 'City Hall clock', 'clock'), ((450, 905), 'Pump Square harbor light', 'light')]
# piers (old finger piers in the cove; Pier 9 is the westmost)
piers = []
for i, x in enumerate([600, 560, 520, 480, 440]):
    n = 5 + i
    piers.append((f'Pier {n}', box(x - 6, 1032 - (6 if x > 560 else 0), x + 6, 1110)))
outfall = Point(452, 1040)

# ------------------------------------------------------------------ render
def render(scale, labels=True, lot_ids=True, path=None):
    S = scale; img = Image.new('RGB', (W * S, H * S), (233, 225, 204)); d = ImageDraw.Draw(img, 'RGBA')
    F = lambda sz, bold=False: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf' % ('-Bold' if bold else ''), int(sz * S / 2))
    FC = lambda sz: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed.ttf', int(sz * S / 2))
    def poly(g, fill=None, outline=None, width=1):
        for p in (g.geoms if hasattr(g, 'geoms') else [g]):
            if p.geom_type != 'Polygon' or p.is_empty: continue
            d.polygon([(x * S, y * S) for x, y in p.exterior.coords], fill=fill, outline=outline, width=max(1, int(width * S / 2)))
            for h in p.interiors: d.polygon([(x * S, y * S) for x, y in h.coords], fill=(233, 225, 204))
    def line(g, color, width):
        for ln in (g.geoms if hasattr(g, 'geoms') else [g]):
            if ln.geom_type == 'LineString': d.line([(x * S, y * S) for x, y in ln.coords], fill=color, width=max(1, int(width * S)), joint='curve')
    poly(land, fill=(222, 213, 190))
    for k, reg in D.items():
        t = ERA_TINT[k]; poly(reg, fill=(t[0], t[1], t[2], 34))
    # water with hatching
    poly(water, fill=(152, 176, 188))
    for yy in range(0, H, 9):
        seg = LineString([(0, yy), (W, yy)]).intersection(sea.buffer(-6))
        line(seg, (128, 154, 168), 0.6)
    poly(Point(falls).buffer(9), fill=(222, 236, 240))
    # lots
    for l in lots:
        g = l['geom']; t = ERA_TINT[l['district']]
        if l['zoning'] == 'park': fill = (150, 178, 120)
        elif l['state'] == 'parking': fill = (176, 176, 172)
        elif l['state'] == 'empty lot': fill = (214, 206, 178)
        else: fill = tuple(int(c * 0.55 + 230 * 0.45) for c in t)
        poly(g, fill=fill, outline=(60, 52, 46), width=0.9)
        if l['state'] == 'vacant':
            minx, miny, maxx, maxy = g.bounds
            for k in range(int(minx) - int(maxy - miny), int(maxx), 5):
                seg = LineString([(k, maxy), (k + (maxy - miny), miny)]).intersection(g)
                line(seg, (70, 56, 50), 0.35)
        if l['state'] == 'empty lot':
            c = g.representative_point(); d.text((c.x * S, c.y * S), '·', font=F(6), fill=(110, 100, 80), anchor='mm')
        if l['state'] == 'parking' and g.area > 300:
            c = g.representative_point(); d.text((c.x * S, c.y * S), 'P', font=F(5, True), fill=(90, 90, 90), anchor='mm')
        if l['business']:
            poly(g, outline=(20, 18, 24), width=2.2)
    # expressway scar outline
    # rail
    for rl in (rail, rail_spur):
        line(rl, (34, 30, 30), 2.6)
        for k in np.arange(0, rl.length, 7):
            p = rl.interpolate(k); q = rl.interpolate(min(rl.length, k + 0.5)); dx, dy = q.x - p.x, q.y - p.y; n = math.hypot(dx, dy) or 1
            ox, oy = -dy / n * 4, dx / n * 4
            d.line([((p.x - ox) * S, (p.y - oy) * S), ((p.x + ox) * S, (p.y + oy) * S)], fill=(34, 30, 30), width=max(1, S // 2))
    cut = rail.intersection(D['mercer'].buffer(6))
    for g in (cut.geoms if hasattr(cut, 'geoms') else [cut]):
        if g.geom_type == 'LineString': line(g.buffer(11).exterior, (34, 30, 30), 0.7)
    # roads
    for r in sorted(roads, key=lambda r: r['width']):
        if r['kind'] == 'expressway': continue
        if r['kind'] == 'path': line(r['line'], (196, 186, 160), r['width']); continue
        if r['kind'] == 'alley': line(r['line'], (120, 108, 96), r['width']); continue
        line(r['line'], (48, 42, 38) if r['kind'] != 'bridge' else (20, 20, 24), r['width'] + (1.4 if r['kind'] != 'bridge' else 5))
    for r in sorted(roads, key=lambda r: r['width']):
        if r['kind'] in ('expressway', 'path', 'alley'): continue
        line(r['line'], (246, 241, 228) if r['kind'] != 'avenue' else (250, 236, 196), r['width'])
    for c in culs: poly(c, fill=(246, 241, 228), outline=(48, 42, 38), width=0.7)
    # canal and river labels later; piers
    for nm, p in piers: poly(p, fill=(172, 150, 118), outline=(48, 42, 38), width=0.8)
    # expressway on top (elevated): shadow, deck, centre line
    line(expressway.parallel_offset(6, 'right') if False else expressway, (0, 0, 0, 70), 34)
    line(expressway, (40, 40, 44), 26); line(expressway, (96, 96, 100), 22)
    for k in np.arange(0, expressway.length, 14):
        a = expressway.interpolate(k); b = expressway.interpolate(min(expressway.length, k + 7))
        d.line([(a.x * S, a.y * S), (b.x * S, b.y * S)], fill=(236, 210, 90), width=max(1, S // 2))
    for p, nm in bridges: d.ellipse(((p.x - 3) * S, (p.y - 3) * S, (p.x + 3) * S, (p.y + 3) * S), outline=(30, 26, 24), width=max(1, S // 2))
    if lot_ids:
        for l in lots:
            g = l['geom']
            if g.area < 90: continue
            c = g.representative_point(); sz = 3.4 if g.area < 700 else 4.2
            d.text((c.x * S, c.y * S + (3 if l['state'] in ('empty lot', 'parking') else 0) * S), l['id'].split('-')[1], font=FC(sz), fill=(40, 34, 30, 200), anchor='mm')
    if labels:
        def label(txt, x, y, sz=10, col=(26, 24, 30), bold=True, angle=0, halo=True):
            f = F(sz, bold)
            if angle == 0:
                if halo: d.text((x * S, y * S), txt, font=f, fill=col, anchor='mm', stroke_width=max(1, int(S * 1.2)), stroke_fill=(240, 233, 214))
                else: d.text((x * S, y * S), txt, font=f, fill=col, anchor='mm')
            else:
                tw = int(d.textlength(txt, font=f)) + 12; th = int(sz * S) + 8
                t = Image.new('RGBA', (tw, th), (0, 0, 0, 0)); td = ImageDraw.Draw(t)
                td.text((tw / 2, th / 2), txt, font=f, fill=col, anchor='mm', stroke_width=max(1, int(S)), stroke_fill=(246, 241, 228))
                t = t.rotate(angle, expand=True, resample=Image.BICUBIC); img.paste(t, (int(x * S - t.width / 2), int(y * S - t.height / 2)), t)
        for k, (x, y) in {'gilman': (170, 250), 'ironside': (150, 640), 'commons': (640, 110), 'downtown': (520, 300), 'mercer': (610, 760),
                          'oldharbor': (530, 1000), 'port': (870, 950), 'bayview': (1080, 300)}.items():
            label(DISTRICT_NAME[k].upper(), x, y, 15)
            label(ERA[k], x, y + 13, 7, (90, 60, 50), False)
        # street names along their lines
        done = set()
        for r in roads:
            if r['kind'] in ('court', 'path') or r['name'] in done or r['line'].length < 120: continue
            if r['name'].startswith('Terminal'): continue
            done.add(r['name']); ln = r['line']; p = ln.interpolate(0.5, normalized=True)
            a = ln.interpolate(0.45, normalized=True); b = ln.interpolate(0.55, normalized=True)
            ang = -math.degrees(math.atan2(b.y - a.y, b.x - a.x))
            if ang > 90: ang -= 180
            if ang < -90: ang += 180
            label(r['name'], p.x, p.y, 4.6 if r['kind'] != 'expressway' else 6, (30, 26, 24) if r['kind'] != 'expressway' else (250, 240, 200), r['kind'] in ('avenue', 'expressway'), ang)
        label('CARVER RIVER', 395, 330, 7, (40, 70, 90), True, -75)
        label('mill canal (1834)', 278, 600, 4.5, (40, 70, 90), False, -88)
        label('THE FALLS', 380, 505, 5, (40, 70, 90))
        label('PORT CARVER HARBOR', 380, 1140, 16, (40, 70, 90))
        label('ATLANTIC', 1300, 700, 16, (40, 70, 90), True, -70)
        label('the Rail Cut (1872, trench)', 455, 805, 4.6, (30, 26, 24), True, -8)
        for nm, p in piers: label(nm, p.centroid.x, 1120, 4.2, (40, 30, 24))
        for (x, y), nm, kind in SKYLINE:
            d.polygon([(x * S, (y - 9) * S), ((x - 6) * S, (y + 4) * S), ((x + 6) * S, (y + 4) * S)], fill=(32, 60, 120), outline=(255, 246, 230))
            label(nm, x, y + 11, 4.6, (32, 60, 120))
        brs = [(r['line'], r['name']) for r in roads if r['kind'] == 'bridge'] + [(LineString([(330, 600), (380, 600)]), 'Carver Avenue Bridge')]
        for ln, nm in brs:
            c = ln.interpolate(0.5, normalized=True); label(nm, c.x, c.y - 12, 4.8, (20, 20, 24))
        label('storm outfall', outfall.x, outfall.y + 2, 4, (40, 70, 90)); d.ellipse(((outfall.x - 3) * S, (outfall.y - 9) * S, (outfall.x + 3) * S, (outfall.y - 3) * S), fill=(40, 40, 40))
        # named places: numbered markers + key
        named = [l for l in lots if l['business']]
        for i, l in enumerate(named, 1):
            c = l['geom'].representative_point()
            d.ellipse(((c.x - 5.5) * S, (c.y - 5.5) * S, (c.x + 5.5) * S, (c.y + 5.5) * S), fill=(178, 52, 40), outline=(255, 246, 230), width=max(1, S // 2))
            d.text((c.x * S, c.y * S), str(i), font=F(5.5, True), fill=(255, 246, 230), anchor='mm')
        # key panel
        kx, ky = 1010 * S, 778 * S
        d.rectangle((kx - 8 * S, ky - 8 * S, W * S - 6 * S, H * S - 6 * S), fill=(240, 233, 214, 238), outline=(40, 34, 30), width=S)
        d.text((kx, ky), 'PORT CARVER, 2003', font=F(11, True), fill=(26, 24, 30))
        yy = ky + 16 * S
        for i, l in enumerate(named, 1):
            d.text((kx, yy), f"{i:>2}  {l['id']}  {l['business']}", font=FC(6.4), fill=(26, 24, 30)); yy += 8.6 * S
        yy += 4 * S
        for fill, txt in [((214, 206, 178), 'empty lot (demolished)'), ((176, 176, 172), 'parking (was buildings)'), (None, 'vacant / boarded (hatched)'),
                          ((150, 178, 120), 'park'), ((250, 236, 196), 'historic avenue')]:
            d.rectangle((kx, yy, kx + 10 * S, yy + 5 * S), fill=fill or (222, 213, 190), outline=(40, 34, 30))
            if fill is None:
                for k in range(0, 10, 2): d.line((kx + k * S, yy + 5 * S, kx + (k + 5) * S, yy), fill=(70, 56, 50), width=1)
            d.text((kx + 14 * S, yy), txt, font=FC(6), fill=(26, 24, 30)); yy += 8 * S
        d.text((kx, yy + 2 * S), 'Lot numbers: district code + number (MF-041).', font=FC(4.2), fill=(60, 50, 44))
        # scale bar and north arrow
        sx, sy = 30 * S, 1170 * S
        for k in range(5):
            d.rectangle((sx + k * 40 * S, sy, sx + (k + 1) * 40 * S, sy + 4 * S), fill=(30, 26, 24) if k % 2 == 0 else (240, 233, 214), outline=(30, 26, 24))
        d.text((sx, sy - 9 * S), '0', font=FC(5), fill=(30, 26, 24)); d.text((sx + 200 * S, sy - 9 * S), '200 m', font=FC(5), fill=(30, 26, 24))
        d.polygon([(40 * S, 1110 * S), (34 * S, 1130 * S), (40 * S, 1125 * S), (46 * S, 1130 * S)], fill=(30, 26, 24)); d.text((40 * S, 1102 * S), 'N', font=F(7, True), fill=(30, 26, 24), anchor='mm')
    if path: img.save(path)
    return img

render(3, True, True, os.path.join(HERE, 'port_carver_map.png'))
render(1, False, False, os.path.join(HERE, 'port_carver_bg.png'))

# ------------------------------------------------------------------ data out
with open(os.path.join(HERE, 'lots.csv'), 'w', newline='') as f:
    w = csv.writer(f); w.writerow(['lot_id', 'district', 'era', 'zoning', 'state', 'area_m2', 'centre_x_m', 'centre_y_m', 'business', 'notes'])
    for l in lots:
        c = l['geom'].centroid
        w.writerow([l['id'], DISTRICT_NAME[l['district']], ERA[l['district']], l['zoning'], l['state'], int(l['geom'].area), int(c.x), int(c.y), l['business'], l['notes']])

def esc(s): return (s or '').replace('&', '&amp;').replace('"', '&quot;').replace('<', '&lt;').replace("'", '&apos;')
def tiled_poly(oid, name, g, props, typ=''):
    g = g if g.geom_type == 'Polygon' else max(g.geoms, key=lambda q: q.area)
    pts = list(g.exterior.coords)[:-1]; x0, y0 = pts[0]
    ps = ' '.join(f'{x - x0:.1f},{y - y0:.1f}' for x, y in pts)
    pr = ''.join(f'<property name="{k}" value="{esc(str(v))}"/>' for k, v in props.items())
    return f'  <object id="{oid}" name="{esc(name)}" type="{typ}" x="{x0:.1f}" y="{y0:.1f}"><properties>{pr}</properties><polygon points="{ps}"/></object>\n'
def tiled_line(oid, name, ln, props, typ=''):
    pts = list(ln.coords); x0, y0 = pts[0]
    ps = ' '.join(f'{x - x0:.1f},{y - y0:.1f}' for x, y in pts)
    pr = ''.join(f'<property name="{k}" value="{esc(str(v))}"/>' for k, v in props.items())
    return f'  <object id="{oid}" name="{esc(name)}" type="{typ}" x="{x0:.1f}" y="{y0:.1f}"><properties>{pr}</properties><polyline points="{ps}"/></object>\n'
oid = 1; layers = []
def layer(name, color, body, lid):
    return f' <objectgroup id="{lid}" name="{name}" color="{color}">\n{body} </objectgroup>\n'
body = ''
for p in (water.geoms if hasattr(water, 'geoms') else [water]): body += tiled_poly(oid, 'water', p, {'kind': 'water'}, 'water'); oid += 1
layers.append(layer('Water', '#4f86a0', body, 2)); body = ''
for k, reg in D.items():
    for p in (reg.geoms if hasattr(reg, 'geoms') else [reg]):
        if p.area > 500: body += tiled_poly(oid, DISTRICT_NAME[k], p, {'code': DISTRICT_CODE[k], 'era': ERA[k]}, 'district'); oid += 1
layers.append(layer('Districts', '#a0603c', body, 3)); body = ''
for r in roads:
    body += tiled_line(oid, r['name'], r['line'], {'width_m': r['width'], 'kind': r['kind'], 'year': r['year'] or ''}, 'road'); oid += 1
body += tiled_line(oid, 'Rail (1872)', rail, {'kind': 'rail', 'year': 1872}, 'rail'); oid += 1
body += tiled_line(oid, 'Mill spur', rail_spur, {'kind': 'rail'}, 'rail'); oid += 1
layers.append(layer('Roads and rail', '#303030', body, 4)); body = ''
for l in lots:
    body += tiled_poly(oid, l['business'] or l['id'], l['geom'], {'lot_id': l['id'], 'district': DISTRICT_NAME[l['district']], 'zoning': l['zoning'],
                       'state': l['state'], 'area_m2': int(l['geom'].area), 'business': l['business'], 'notes': l['notes']}, 'lot'); oid += 1
layers.append(layer('Lots', '#c84a32', body, 5)); body = ''
for nm, p in piers: body += tiled_poly(oid, nm, p, {'kind': 'pier'}, 'pier'); oid += 1
for (x, y), nm, kind in SKYLINE:
    body += f'  <object id="{oid}" name="{esc(nm)}" type="skyline" x="{x}" y="{y}"><point/></object>\n'; oid += 1
for nm, pts, yr, note in BRIDGES:
    p = pts[0] if pts else (355, 600)
    body += f'  <object id="{oid}" name="{esc(nm)}" type="bridge" x="{p[0]}" y="{p[1]}"><properties><property name="note" value="{esc(note)}"/><property name="year" value="{yr}"/></properties><point/></object>\n'; oid += 1
body += f'  <object id="{oid}" name="Storm outfall" type="landmark" x="{outfall.x}" y="{outfall.y}"><point/></object>\n'; oid += 1
body += f'  <object id="{oid}" name="The Falls" type="landmark" x="{falls.x}" y="{falls.y}"><point/></object>\n'; oid += 1
layers.append(layer('Landmarks', '#2050a0', body, 6))
layers.append(' <objectgroup id="7" name="Businesses (yours)" color="#e0a020">\n </objectgroup>\n')
tmx = f'''<?xml version="1.0" encoding="UTF-8"?>
<map version="1.10" tiledversion="1.11.0" orientation="orthogonal" renderorder="right-down" width="{W // 8}" height="{H // 8}" tilewidth="8" tileheight="8" infinite="0" nextlayerid="8" nextobjectid="{oid}">
 <properties><property name="units" value="1 px = 1 m, north up"/><property name="city" value="Port Carver, 2003"/></properties>
 <imagelayer id="1" name="Base map (reference)" opacity="0.85" locked="1"><image source="port_carver_bg.png" width="{W}" height="{H}"/></imagelayer>
{''.join(layers)}</map>
'''
open(os.path.join(HERE, 'port_carver.tmx'), 'w').write(tmx)

# SVG for Inkscape / Illustrator
def svgp(g, cls, extra=''):
    out = ''
    for p in (g.geoms if hasattr(g, 'geoms') else [g]):
        if p.geom_type != 'Polygon': continue
        dd = 'M' + ' L'.join(f'{x:.1f},{y:.1f}' for x, y in p.exterior.coords) + ' Z'
        for h in p.interiors: dd += ' M' + ' L'.join(f'{x:.1f},{y:.1f}' for x, y in h.coords) + ' Z'
        out += f'<path class="{cls}" d="{dd}" {extra}/>\n'
    return out
svg = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W * 2}" height="{H * 2}">',
       '<style>.land{fill:#ded5be}.water{fill:#98b0bc}.lot{fill:#e6dcc4;stroke:#3c342e;stroke-width:.5}.lot.vacant{fill:#cdbfa6}.lot.empty{fill:#d6ceb2}.lot.parking{fill:#b0b0ac}.lot.park{fill:#96b278}.road{fill:none;stroke:#f6f1e4;stroke-linecap:butt}.xway{fill:none;stroke:#606064}.rail{fill:none;stroke:#222;stroke-width:2.6}text{font-family:DejaVu Sans,sans-serif}</style>',
       f'<g id="land">{svgp(land, "land")}</g>', f'<g id="water">{svgp(water, "water")}</g>', '<g id="lots">']
for l in lots:
    cls = 'lot ' + {'vacant': 'vacant', 'empty lot': 'empty', 'parking': 'parking'}.get(l['state'], '') + (' park' if l['zoning'] == 'park' else '')
    svg.append(svgp(l['geom'], cls, f'id="{l["id"]}" data-business="{esc(l["business"])}" data-state="{l["state"]}"'))
svg.append('</g><g id="roads">')
for r in roads:
    cls = 'xway' if r['kind'] == 'expressway' else 'road'
    svg.append(f'<polyline class="{cls}" stroke-width="{r["width"]}" points="{" ".join(f"{x:.1f},{y:.1f}" for x, y in r["line"].coords)}"><title>{esc(r["name"])}</title></polyline>')
svg.append(f'</g><polyline class="rail" points="{" ".join(f"{x:.1f},{y:.1f}" for x, y in rail.coords)}"/></svg>')
open(os.path.join(HERE, 'port_carver.svg'), 'w').write('\n'.join(svg))

from collections import Counter
print('lots', len(lots), Counter(l['district'] for l in lots), Counter(l['state'] for l in lots), 'named', sum(1 for l in lots if l['business']))

# ------------------------------------------------------------------ growth timeline: what existed by each year
def era_panel(year, title):
    S = 0.5; img = Image.new('RGB', (int(W * S), int(H * S)), (222, 213, 190)); d = ImageDraw.Draw(img)
    def poly(g, fill):
        for p in (g.geoms if hasattr(g, 'geoms') else [g]):
            if p.geom_type == 'Polygon': d.polygon([(x * S, y * S) for x, y in p.exterior.coords], fill=fill)
    built = {'oldharbor': 1690, 'ironside': 1834, 'mercer': 1885, 'downtown': 1895, 'commons': 1896, 'bayview': 1890, 'gilman': 1952, 'port': 1974}
    w = water if year >= 1974 else unary_union([water, D['port'].buffer(1)])
    if year < 1984: w = w.difference(marina) if year >= 1974 else w
    for k, reg in D.items():
        if year >= built[k]: poly(reg, tuple(int(c * 0.6 + 222 * 0.4) for c in ERA_TINT[k]))
    poly(w, (152, 176, 188))
    for r in roads:
        y0 = r['year'] or 1900
        if y0 <= year:
            col = (40, 40, 44) if r['kind'] == 'expressway' else (250, 244, 230)
            d.line([(x * S, y * S) for x, y in r['line'].coords], fill=col, width=max(1, int(r['width'] * S * 0.8)))
    if year >= 1872: d.line([(x * S, y * S) for x, y in rail.coords], fill=(30, 26, 24), width=2)
    if year >= 1981:
        for l in lots:
            if l['state'] in ('vacant', 'empty lot'):
                c = l['geom'].centroid; d.rectangle((c.x * S - 1, c.y * S - 1, c.x * S + 1, c.y * S + 1), fill=(120, 30, 24))
    f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 22)
    d.rectangle((0, 0, img.width, 36), fill=(26, 24, 30)); d.text((10, 6), title, font=f, fill=(255, 154, 46))
    return img
panels = [(1700, '1700: fishing village at the river mouth'), (1840, '1840: the Post Road and mills at the falls'),
          (1900, '1900: railroad, rowhouses, downtown grid, mansions'), (1960, '1960: postwar suburbs on the hill'),
          (1980, '1980: expressway cuts through, landfill port opens'), (2003, '2003: mills shut, red dots are vacant or cleared')]
ims = [era_panel(y, t) for y, t in panels]; pw, ph = ims[0].size
sheet = Image.new('RGB', (pw * 3, ph * 2), (20, 20, 20))
for i, im in enumerate(ims): sheet.paste(im, ((i % 3) * pw, (i // 3) * ph))
sheet.save(os.path.join(HERE, 'port_carver_growth.png'))
