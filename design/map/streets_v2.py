"""Street geometry for the world builder, from the drawn street lines of the base map.

The base draws streets as 1 to 5 px white lines (1.5 to 7.5 m), far narrower than real ones,
and stair-stepped on diagonals. So instead of building the white pixels, this measures the
distance from every point to the nearest street pixel and puts the curb a fixed distance out:
every street gets a real two-lane road with smooth curbs, and main streets stay wider because
their drawn lines are. Building masses are then pulled back behind the sidewalk.

Writes, for the launch area only (the chunk grid in game/data/world/chunk_index.json):
  game/data/world/street_field.png   distance to the nearest street pixel, 0.05 m per step
  game/data/world/street_field.json  where the field sits and the curb and building lines
  game/data/world/lot_fit.json       lots pulled back off the street: centre and size in metres

Run after lots_v2.py, then rebuild the world (game/tools/build_world.gd).
Needs numpy and Pillow only.
"""

import json

import numpy as np
from PIL import Image

from annotate_v2 import ALLEYS, RAIL_CUT
import street_lines
from lots_v2 import M_PER_PX, label

HERE = __file__.rsplit("\\", 1)[0].rsplit("/", 1)[0]
WORLD = HERE + "/../../game/data/world/"

ROAD_M = 1.25  # curb distance from the nearest (sealed) street pixel centre: side streets come out about 6 m (two narrow lanes, thinned 2026-12-08)
SIDEWALK_M = 3.5  # curb to building line: wide walks, the building line stays at 4.75 m
CURB_SIMPLIFY_PX = 3.0  # curbs and markings: a junction cluster in the drawing leaves 2-3 px bumps a curb shouldn't follow
CURB_RETURN_M = 2.0  # corner curb radius: NACTO suggests 10-15 ft, but a larger radius also eats the narrow sidewalk point between two streets meeting at a shallow angle; 2 m keeps those and still reads as a rounded corner
MAX_ROAD_HALF_M = 5.0  # no road is wider than 10 m (two lanes and parking); the rest of a wide drawn street is sidewalk
CELL_M = 0.5  # field resolution
STEP_M = 0.05  # field value step (8-bit PNG, so it saturates at 12.75 m)
SEARCH_PX = 10  # 15 m: far enough to square buildings set well back from their street
MIN_HALF_M = 2.5  # a pulled-back building never gets thinner than 5 m
DROP_AREA_FRACTION = 0.3  # a placeless building fitted below this share of its drawn area is dropped
RAIL_CUT_W_M = 14.0  # two tracks between the trench walls (01_world.md, the Rail Cut)
RAIL_COPING_M = 2.2  # concrete band at street level along each edge; nothing is built on it
ALLEY_W_M = 4.0  # a service alley: one scooter or a trash truck
LAUNCH_DISTRICTS = (0, 1, 2)
BLOCK_FILL_MIN = 0.55  # every block lots_v2.py keeps: their axes follow their streets
BUILD_TO_DISTRICTS = (0, 1)
BUILD_TO_MAX_M = 10.0  # a front set back further than this is a building meant to sit back  # rowhouse streets get a continuous street wall; the port's sheds don't
STREET_MIN = 230  # street fill is 226 to 251 on the darkest channel, block interiors 213 to 224
BOTTOM_MARGIN_PX = 918  # image padding below the city, white but not a street


def street_mask() -> np.ndarray:
    rgb = np.asarray(Image.open(HERE + "/port_carver_v2_base.webp").convert("RGB")).astype(int)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    # Side streets are white; the main roads (Old Post Road, Carver Avenue, Harbor Boulevard...)
    # are yellow, as lots_v2.py's classify() already reads them.
    raw = (rgb.min(axis=2) > STREET_MIN) | ((r > 190) & (g > 190) & (b < 190))
    raw[BOTTOM_MARGIN_PX:, :] = False
    # Thin streets come out of compression broken into grey-edged pieces; growing them 1 px
    # seals them back into one network (the same rule lots_v2.py uses to find blocks).
    st = raw.copy()
    st[1:] |= raw[:-1]
    st[:-1] |= raw[1:]
    st[:, 1:] |= raw[:, :-1]
    st[:, :-1] |= raw[:, 1:]
    lab, n = label(st)
    sizes = np.bincount(lab.ravel(), minlength=n + 1)
    st &= sizes[lab] >= 40  # drop compression specks and the map's + marks; streets are long
    return st


def distance_field(st: np.ndarray, x0: float, z0: float, w: int, h: int) -> np.ndarray:
    xs = x0 + (np.arange(w) + 0.5) * CELL_M
    zs = z0 + (np.arange(h) + 0.5) * CELL_M
    px = np.floor(xs / M_PER_PX).astype(int)
    pz = np.floor(zs / M_PER_PX).astype(int)
    d = np.full((h, w), 99.0)
    H, W = st.shape
    for dz in range(-SEARCH_PX, SEARCH_PX + 1):
        for dx in range(-SEARCH_PX, SEARCH_PX + 1):
            if dx * dx + dz * dz > (SEARCH_PX + 1) ** 2:
                continue
            qx = np.clip(px + dx, 0, W - 1)
            qz = np.clip(pz + dz, 0, H - 1)
            hit = st[np.ix_(qz, qx)]
            ddx = xs[None, :] - (qx[None, :] + 0.5) * M_PER_PX
            ddz = zs[:, None] - (qz[:, None] + 0.5) * M_PER_PX
            dist = np.sqrt(ddx * ddx + ddz * ddz)
            d = np.where(hit, np.minimum(d, dist), d)
    return d


def round_corners(curb: np.ndarray, level: float, radius: float) -> np.ndarray:
    """Rounds every convex sidewalk corner (the curb line at `level`) to `radius`: a morphological
    opening of the walk. Shrink it by the radius, grow the rest back by the radius: straight curbs
    come back where they were, corners come back as arcs, and slivers thinner than twice the
    radius (the point between two streets meeting at a shallow angle) become a rounded nose.
    Building lines sit further back than level + radius, so no building loses its sidewalk."""
    core = curb > level + radius
    k = int(np.ceil((level + radius) / CELL_M)) + 1
    h, w = curb.shape
    pad = np.pad(core, k)
    d = np.full(curb.shape, np.inf)
    for dz in range(-k, k + 1):
        for dx in range(-k, k + 1):
            r = np.hypot(dx, dz) * CELL_M
            if r > k * CELL_M:
                continue
            hit = pad[k + dz:k + dz + h, k + dx:k + dx + w]
            d = np.where(hit & (r < d), r, d)
    return np.where(core, curb, np.clip(level + radius - d, 0.0, None))


def smooth(d: np.ndarray, passes: int = 4, r: int = 4) -> np.ndarray:
    """Box blur (9 cells, 4.5 m, four times; about a 2.5 m Gaussian): irons out the bumps that pixel-wide street
    edges leave in the curb line, without moving straight curbs."""
    for _ in range(passes):
        for axis in (0, 1):
            p = np.pad(d, [(r, r) if a == axis else (0, 0) for a in (0, 1)], mode="edge")
            c = np.cumsum(p, axis=axis)
            c = np.concatenate([np.zeros_like(np.take(c, [0], axis=axis)), c], axis=axis)
            n = d.shape[axis]
            d = (np.take(c, range(2 * r + 1, n + 2 * r + 1), axis=axis) - np.take(c, range(0, n), axis=axis)) / (2 * r + 1)
    return d


class Placer:
    """Fits every lot to the streets, in priority order: squared to its street, fronts pulled
    up to the building line (rowhouse districts), everything behind that line, and no lot
    overlapping one placed before it."""

    def __init__(self, field: np.ndarray, x0: float, z0: float, line_m: float, block_angles: dict):
        self.field, self.x0, self.z0, self.line = field, x0, z0, line_m
        self.block_angles = block_angles  # block id -> the block's axis, for blocks that are near-rectangles
        self.taken = np.zeros(field.shape, dtype=bool)

    def reserve_line(self, pts, half_m: float) -> None:
        """Keeps every lot off a corridor along a polyline (the Rail Cut)."""
        zs = self.z0 + (np.arange(self.taken.shape[0]) + 0.5) * CELL_M
        xs = self.x0 + (np.arange(self.taken.shape[1]) + 0.5) * CELL_M
        gx, gz = np.meshgrid(xs, zs)
        for (ax, az), (bx, bz) in zip(pts, pts[1:]):
            dx, dz = bx - ax, bz - az
            t = np.clip(((gx - ax) * dx + (gz - az) * dz) / (dx * dx + dz * dz), 0.0, 1.0)
            self.taken |= np.hypot(gx - ax - t * dx, gz - az - t * dz) < half_m

    def _cell(self, p):
        return int((p[1] - self.z0) / CELL_M), int((p[0] - self.x0) / CELL_M)

    def dist(self, p) -> float:
        i, j = self._cell(p)
        h, w = self.field.shape
        return float(self.field[min(max(i, 0), h - 1), min(max(j, 0), w - 1)])

    def _blocked(self, p) -> bool:
        i, j = self._cell(p)
        h, w = self.field.shape
        return 0 <= i < h and 0 <= j < w and (self.field[i, j] < self.line or self.taken[i, j])

    def _side(self, c, u, v, half, axis, sign):
        ax, other = (u, v) if axis == 0 else (v, u)
        o_half = half[1 - axis]
        ts = np.linspace(-o_half + 0.1, o_half - 0.1, max(2, int(o_half * 4) + 1))
        return [c + ax * sign * (half[axis] - 0.1) + other * t for t in ts]

    def street_axis(self, c, r: float):
        """The grid direction of the streets around c: gradients sampled on a ring, averaged
        with their angles times four, so streets at right angles agree instead of cancelling."""
        acc = 0j
        for t in np.linspace(0, 2 * np.pi, 24, endpoint=False):
            p = c + r * np.array([np.cos(t), np.sin(t)])
            if self.dist(p) > self.line + 6.0:
                continue
            g = np.array([self.dist(p + [1, 0]) - self.dist(p - [1, 0]), self.dist(p + [0, 1]) - self.dist(p - [0, 1])])
            if np.linalg.norm(g) > 0.2:
                acc += np.exp(4j * np.arctan2(g[1], g[0])) * np.linalg.norm(g)
        return None if abs(acc) < 1e-6 else np.degrees(np.angle(acc) / 4.0)

    def place(self, lot: dict, build_to: bool) -> dict:
        a = np.radians(lot["angle_deg"])
        c = np.array([lot["cx"], lot["cy"]]) * M_PER_PX
        half = [lot["length_m"] / 2.0, lot["width_m"] / 2.0]
        axes = lambda ang: (np.array([np.cos(ang), np.sin(ang)]), np.array([-np.sin(ang), np.cos(ang)]))
        u, v = axes(a)
        # The street-facing side is the one nearest a street.
        sides = [(ax, sg) for ax in (0, 1) for sg in (1, -1)]
        near = lambda: min(sides, key=lambda s: min(self.dist(p) for p in self._side(c, u, v, half, *s)))
        front = near()
        mid = c + (u if front[0] == 0 else v) * front[1] * half[front[0]]
        g = np.array([self.dist(mid + [1, 0]) - self.dist(mid - [1, 0]), self.dist(mid + [0, 1]) - self.dist(mid - [0, 1])])
        # Square to the block when it is a clean rectangle (its axes are its streets), else to
        # the nearest street's direction.
        target = self.block_angles.get(lot.get("block"))
        ring = self.street_axis(c, max(half) + 6.0)
        if target is None or (ring is not None and abs((ring - target + 45.0) % 90.0 - 45.0) > 15.0):
            target = ring  # an odd-shaped block's axis can be off; the streets themselves are not
        if target is not None:
            delta = (target - np.degrees(a) + 45.0) % 90.0 - 45.0
            if abs(delta) <= 30.0:
                a += np.radians(delta)
                u, v = axes(a)
                front = near()
        if build_to:
            gap = min(self.dist(p) for p in self._side(c, u, v, half, *front)) - self.line
            if 0.3 < gap <= BUILD_TO_MAX_M:
                c = c + (u if front[0] == 0 else v) * front[1] * (gap - 0.1)
        for _ in range(400):
            changed = False
            for axis, sign in sides:
                if half[axis] > MIN_HALF_M and any(self._blocked(p) for p in self._side(c, u, v, half, axis, sign)):
                    half[axis] -= 0.125
                    c = c - (u if axis == 0 else v) * sign * 0.125
                    changed = True
            if not changed:
                break
        # A drawn building squeezed to a stub between the street and its neighbours was a
        # duplicate or a map slip: a 5 m cube on the curb reads as a bug, so it is left out.
        if not lot.get("place") and (half[0] * half[1] * 4.0 < DROP_AREA_FRACTION * lot["length_m"] * lot["width_m"]
                                     or self.dist(c) < self.line + MIN_HALF_M):
            return {"dropped": True}
        self._take(c, u, v, half)
        return {"cx_m": round(float(c[0]), 2), "cz_m": round(float(c[1]), 2), "angle_deg": round(float(np.degrees(a)), 2),
                "length_m": round(half[0] * 2.0, 2), "width_m": round(half[1] * 2.0, 2)}

    def _take(self, c, u, v, half):
        r = np.hypot(*half)
        i0, j0 = self._cell(c - r)
        i1, j1 = self._cell(c + r)
        h, w = self.taken.shape
        i0, j0, i1, j1 = max(i0, 0), max(j0, 0), min(i1 + 1, h), min(j1 + 1, w)
        if i0 >= i1 or j0 >= j1:
            return
        zs = self.z0 + (np.arange(i0, i1) + 0.5) * CELL_M
        xs = self.x0 + (np.arange(j0, j1) + 0.5) * CELL_M
        dx, dz = xs[None, :] - c[0], zs[:, None] - c[1]
        inside = (np.abs(dx * u[0] + dz * u[1]) <= half[0]) & (np.abs(dx * v[0] + dz * v[1]) <= half[1])
        self.taken[i0:i1, j0:j1] |= inside


def main() -> None:
    index = json.load(open(WORLD + "chunk_index.json"))
    x0, z0 = index["world_offset"]["x"], index["world_offset"]["z"]
    cs = index["chunk_size_m"]
    nx = max(c["ix"] for c in index["chunks"]) + 1
    nz = max(c["iz"] for c in index["chunks"]) + 1
    w, h = int(nx * cs / CELL_M), int(nz * cs / CELL_M)

    st = street_mask()
    xs = x0 + (np.arange(w) + 0.5) * CELL_M
    zs = z0 + (np.arange(h) + 0.5) * CELL_M
    segs = street_lines.trace(st)
    # Straight streets from their centre lines; plazas and aprons keep their drawn (smoothed) edge.
    plaza = smooth(distance_field(street_lines.wide(st), x0, z0, w, h))
    field = np.minimum(street_lines.field(segs, xs, zs, M_PER_PX, SEARCH_PX * M_PER_PX), plaza)
    # Curbs come from the capped field, with dead-end caps reaching real stub tips that trace()'s
    # noise pruning cut short; lots above keep the plain uncapped segs, so no building moves.
    # Curbs and markings use one width per street (no wobble); lots keep the raw trace above, so no
    # building moves.
    segs_even = street_lines.even_widths(street_lines.trace(st, CURB_SIMPLIFY_PX))
    curb_segs = segs_even + street_lines.dead_end_caps(st, segs_even)
    curb = np.minimum(street_lines.field(curb_segs, xs, zs, M_PER_PX, SEARCH_PX * M_PER_PX,
                                         ROAD_M, ROAD_M + SIDEWALK_M, MAX_ROAD_HALF_M), plaza)
    curb = round_corners(curb, ROAD_M, CURB_RETURN_M)
    print(len(segs), "straight street segments")
    img = np.clip(np.round(curb / STEP_M), 0, 255).astype(np.uint8)
    Image.fromarray(img, "L").save(WORLD + "street_field.png")
    rail = [[round(x * M_PER_PX, 2), round(y * M_PER_PX, 2)] for x, y in RAIL_CUT]
    json.dump({"origin": {"x": x0, "z": z0}, "cell_m": CELL_M, "step_m": STEP_M,
               "road_m": ROAD_M, "building_line_m": ROAD_M + SIDEWALK_M,
               "rail_cut": rail, "rail_cut_width_m": RAIL_CUT_W_M, "rail_coping_m": RAIL_COPING_M,
               "alleys": [[[round(x * M_PER_PX, 2), round(y * M_PER_PX, 2)] for x, y in a] for a in ALLEYS],
               "alley_width_m": ALLEY_W_M,
               # Centre lines with each road's half-width to the curb, for the painted markings.
               "lines": [[round(a * M_PER_PX, 2), round(b * M_PER_PX, 2), round(c * M_PER_PX, 2), round(d * M_PER_PX, 2),
                          round(min(half * M_PER_PX + ROAD_M, max(MAX_ROAD_HALF_M, ROAD_M)), 2)] for a, b, c, d, half in segs_even]},
              open(WORLD + "street_field.json", "w"), indent=1)

    lots = json.load(open(HERE + "/lots_v2.json"))
    lots = lots["lots"] if isinstance(lots, dict) else lots
    todo = [l for l in lots if l["district"] in LAUNCH_DISTRICTS
            and (l["kind"] in ("building", "open") or "place" in l)]
    # Hero places claim their ground first, then buildings big to small, then open lots.
    todo.sort(key=lambda l: (0 if "place" in l else 1 if l["kind"] == "building" else 2, -l["area_m2"]))
    blocks = {l["block"]: l["angle_deg"] for l in lots if l["kind"] == "block"
              and l["area_m2"] / (l["length_m"] * l["width_m"]) >= BLOCK_FILL_MIN}
    placer = Placer(field, x0, z0, ROAD_M + SIDEWALK_M, blocks)
    placer.reserve_line(rail, RAIL_CUT_W_M / 2.0 + RAIL_COPING_M + 0.5)
    for alley in ALLEYS:
        placer.reserve_line([[x * M_PER_PX, y * M_PER_PX] for x, y in alley], ALLEY_W_M / 2.0 + 0.5)
    fits = {}
    for lot in todo:
        fits[lot["id"]] = placer.place(lot, lot["kind"] == "building" and lot["district"] in BUILD_TO_DISTRICTS)
    json.dump(fits, open(WORLD + "lot_fit.json", "w"), indent=1)
    print(f"field {w}x{h} cells; {len(fits)} lots fitted to the streets")


def _check_round_corners() -> None:
    # An L of road (field 0) around a square block: the block's corner comes back as an arc, its
    # straight edges stay put.
    n = 60
    yy, xx = np.mgrid[0:n, 0:n] * CELL_M
    curb = np.minimum(xx, yy)  # roads along x = 0 and z = 0: distance to the nearer one
    out = round_corners(curb, ROAD_M, CURB_RETURN_M)
    edge = n // 2
    assert abs(out[edge, int(ROAD_M / CELL_M)] - curb[edge, int(ROAD_M / CELL_M)]) < CELL_M  # straight curb kept
    c = int((ROAD_M + 0.3) / CELL_M)
    assert curb[c, c] > ROAD_M and out[c, c] < ROAD_M  # the sharp corner is now road
    assert np.all(out[curb > ROAD_M + CURB_RETURN_M] == curb[curb > ROAD_M + CURB_RETURN_M])


if __name__ == "__main__":
    _check_round_corners()
    main()
