class_name MassDetail
extends RefCounted
## What hangs on a rowhouse's back and exposed sides (developer, 2026-12-11: texture, overhangs and
## pipes where they naturally would be). A flat rowhouse roof drains back: a scupper through the rear
## parapet into a leader head and a downspout to the yard. The kitchens and baths are at the back, so
## the cast-iron soil stack climbs the rear wall and vents above the parapet, and the gas comes in at
## grade through a meter. Rear windows have stone lintels, the rear wall a corbelled brick cornice,
## the back door a sheet-metal canopy. Exposed sides carry a corbel course under the coping, a
## conduit run and now and then an old stove flue. Party sides stay plain: a neighbour hides them.

const CELL: Dictionary = HouseMass.CELL


static func rear(m: MassMesh, t: HouseMassTuning, rng: RandomNumberGenerator, hx: float, depth: float, par: float,
		top_y: float, rear_info: Dictionary, brick: int) -> void:
	var z: float = -depth          # rear face; outward is -z
	var wins: Array = rear_info.wins
	# lintels: a stone slab over every window, standing 6 cm proud
	for r: Rect2 in wins:
		var x0: float = -r.end.x
		var x1: float = -r.position.x   # rear u runs along -x
		m.box(Vector3(x0 - 0.08, r.end.y, z - 0.06), Vector3(x1 + 0.08, r.end.y + 0.18, z), CELL.lintel, ["+z"])
	# corbelled cornice: three courses stepping out under the coping
	for k in 3:
		var y0: float = top_y - 0.35 + k * 0.1
		m.box(Vector3(-hx, y0, z - 0.04 * (k + 1)), Vector3(hx, y0 + 0.1, z), brick, ["+z"], 0.95)
	# back door canopy: a sloped sheet on two iron brackets
	var d: Rect2 = rear_info.door
	if d.size.x > 0.0:
		var x0: float = -d.end.x - 0.25
		var x1: float = -d.position.x + 0.25
		var y: float = d.end.y + 0.25
		m.rect(Vector3(0, y, z), Vector3.RIGHT, Vector3(0, -0.35, -0.9).normalized(), Vector3(0, 0.9, -0.35).normalized(),
			x0, x1, 0.0, 0.96, CELL.sheet_metal)
		m.rect(Vector3(0, y - 0.01, z), Vector3.LEFT, Vector3(0, -0.35, -0.9).normalized(), Vector3(0, -0.9, 0.35).normalized(),
			-x1, -x0, 0.0, 0.96, CELL.sheet_metal, 0.6)
		for bx: float in [x0 + 0.1, x1 - 0.1]:
			m.pipe(Vector3(bx, y - 0.55, z), Vector3(bx, y - 0.32, z - 0.85), 0.018, CELL.iron, false)
	# drainage: scupper, leader head, downspout with straps and a kick-out shoe
	var side: float = -1.0 if rng.randf() < 0.5 else 1.0
	var dx: float = side * (hx - 0.35)
	m.box(Vector3(dx - 0.12, top_y + 0.05, z - 0.04), Vector3(dx + 0.12, top_y + 0.17, z), CELL.flashing, ["+z"])
	m.box(Vector3(dx - 0.14, top_y - 0.45, z - 0.26), Vector3(dx + 0.14, top_y - 0.05, z - 0.02), CELL.flashing)
	m.pipe(Vector3(dx, top_y - 0.45, z - 0.14), Vector3(dx, 0.45, z - 0.14), 0.05, CELL.flashing, false)
	m.pipe(Vector3(dx, 0.45, z - 0.14), Vector3(dx, 0.08, z - 0.45), 0.05, CELL.flashing, false)
	var sy: float = 1.2
	while sy < top_y - 0.8:
		m.box(Vector3(dx - 0.07, sy, z - 0.2), Vector3(dx + 0.07, sy + 0.04, z), CELL.iron, ["+z"])
		sy += 1.6
	# soil stack: between the first two rear windows, through the corbels, venting above the coping
	var count: int = int(rear_info.count)
	var sx: float = -side * (hx - 0.8)
	if count >= 2:
		sx = -(-hx + hx * 2.0 / count)   # the pier between windows 0 and 1 (u runs along -x)
	m.pipe(Vector3(sx, 0.0, z - 0.32), Vector3(sx, par + 0.7, z - 0.32), 0.06, CELL.iron, true)
	for k in range(1, int((par) / 1.5) + 1):
		m.box(Vector3(sx - 0.08, k * 1.5, z - 0.4), Vector3(sx + 0.08, k * 1.5 + 0.05, z), CELL.iron, ["+z"])
	m.box(Vector3(sx - 0.09, par + 0.7, z - 0.41), Vector3(sx + 0.09, par + 0.76, z - 0.23), CELL.iron)   # vent cap
	# gas service: a pipe out of the ground, up to a meter, into the wall
	var gx: float = side * (hx - 1.1)
	m.pipe(Vector3(gx, -0.05, z - 0.2), Vector3(gx, 0.55, z - 0.2), 0.022, CELL.iron, false)
	m.box(Vector3(gx - 0.17, 0.55, z - 0.3), Vector3(gx + 0.17, 0.9, z - 0.08), CELL.conduit)
	m.pipe(Vector3(gx, 0.9, z - 0.2), Vector3(gx, 1.05, z - 0.2), 0.022, CELL.iron, false)
	m.pipe(Vector3(gx, 1.05, z - 0.2), Vector3(gx, 1.05, z), 0.022, CELL.iron, false)


static func side(m: MassMesh, t: HouseMassTuning, rng: RandomNumberGenerator, sd: int, kind: String, hx: float,
		depth: float, par: float, top_y: float, brick: int) -> void:
	if kind != "exposed":
		return
	var x: float = sd * hx
	var out: float = sd   # outward along x
	# a corbel course under the coping, as the rear has
	var lo: float = minf(x, x + out * 0.05)
	var hi: float = maxf(x, x + out * 0.05)
	m.box(Vector3(lo, par - 0.25, -depth), Vector3(hi, par - 0.15, 0.0), brick, ["-x" if sd > 0 else "+x"], 0.95)
	# conduit: up from a meter box near the back, along under the corbel to the front third
	var cz: float = -depth + rng.randf_range(1.0, 2.5)
	var cx: float = x + out * 0.03
	m.box(Vector3(minf(cx, cx + out * 0.12), 1.0, cz - 0.15), Vector3(maxf(cx, cx + out * 0.12), 1.4, cz + 0.15), CELL.conduit)
	m.pipe(Vector3(cx + out * 0.03, 1.4, cz), Vector3(cx + out * 0.03, par - 0.4, cz), 0.025, CELL.conduit, false)
	m.pipe(Vector3(cx + out * 0.03, par - 0.4, cz), Vector3(cx + out * 0.03, par - 0.4, -rng.randf_range(2.0, depth * 0.5)), 0.025, CELL.conduit, false)
	# an old stove flue, bracketed to the wall, from the second floor up past the coping
	if rng.randf() < 0.5:
		var fz: float = -rng.randf_range(depth * 0.35, depth * 0.75)
		var fx: float = x + out * 0.14
		m.pipe(Vector3(fx, 3.4, fz), Vector3(fx, par + 1.1, fz), 0.08, CELL.iron, true)
		m.pipe(Vector3(x, 3.4, fz), Vector3(fx, 3.4, fz), 0.08, CELL.iron, false)
		var by: float = 4.4
		while by < par:
			m.box(Vector3(minf(x, fx + out * 0.1), by, fz - 0.03), Vector3(maxf(x, fx + out * 0.1), by + 0.04, fz + 0.03), CELL.iron)
			by += 2.0
		m.box(Vector3(fx - 0.14, par + 1.1, fz - 0.14), Vector3(fx + 0.14, par + 1.16, fz + 0.14), CELL.iron)   # rain cap
