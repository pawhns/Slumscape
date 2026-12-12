class_name MassDetail
extends RefCounted
## What hangs on a rowhouse's back and exposed sides (developer, 2026-12-11: texture, overhangs and
## pipes where they naturally would be). A flat rowhouse roof drains back: a scupper through the rear
## parapet into a leader head and a downspout to the yard. The kitchens and baths are at the back, so
## the cast-iron soil stack climbs the rear wall and vents above the parapet, and the gas comes in at
## grade through a meter. Rear windows have stone lintels, the rear wall a corbelled brick cornice,
## the back door a sheet-metal canopy. The pipes themselves are PipeKit's; rear() and side() return
## the climbable runs among them. Exposed sides carry a corbel course under the coping, a
## conduit run and now and then an old stove flue. Party sides stay plain: a neighbour hides them.

const CELL: Dictionary = HouseMass.CELL


static func rear(m: MassMesh, t: HouseMassTuning, rng: RandomNumberGenerator, hx: float, depth: float, par: float,
		top_y: float, rear_info: Dictionary, brick: int, avoid: Vector2 = Vector2(INF, -INF)) -> Array:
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
		# a closed sheet: top, underside, the turned-down front edge and both ends
		var run: Vector3 = Vector3(0, -0.35, -0.9).normalized() * 0.96
		var up_n: Vector3 = Vector3(0, 0.9, -0.35).normalized()
		var th: float = 0.025
		var b0 := Vector3(x0, y, z)
		var b1 := Vector3(x1, y, z)
		var f0: Vector3 = b0 + run
		var f1: Vector3 = b1 + run
		var dn := Vector3(0, -th, 0)
		m.quad(b0, b1, f1, f0, up_n, CELL.sheet_metal)
		m.quad(b0 + dn, f0 + dn, f1 + dn, b1 + dn, -up_n, CELL.sheet_metal, 0.6)
		m.quad(f0, f1, f1 + dn * 2.0, f0 + dn * 2.0, Vector3(0, -0.2, -1).normalized(), CELL.sheet_metal, 0.8)
		m.quad(f0 + dn * 2.0, f1 + dn * 2.0, f1 + dn, f0 + dn, Vector3(0, 0.3, 1).normalized(), CELL.sheet_metal, 0.5)
		m.quad(b0, f0, f0 + dn, b0 + dn, Vector3.LEFT, CELL.sheet_metal, 0.8)
		m.quad(b1, b1 + dn, f1 + dn, f1, Vector3.RIGHT, CELL.sheet_metal, 0.8)
		for bx: float in [x0 + 0.1, x1 - 0.1]:
			m.pipe(Vector3(bx, y - 0.55, z), Vector3(bx, y - 0.32, z - 0.85), 0.018, CELL.iron, false)
	# drainage, soil stack and gas: see PipeKit; pipes hang tight to the brick
	var runs: Array = []
	var out := Vector3.FORWARD
	# (avoid: a fire escape's bay, in house x, that no pipe may run up)
	var clear := func(x: float) -> bool: return x < avoid.x - 0.15 or x > avoid.y + 0.15
	var side: float = -1.0 if rng.randf() < 0.5 else 1.0
	if not clear.call(side * (hx - 0.35)):
		side = -side
	var dx: float = side * (hx - 0.35)
	if clear.call(dx):
		runs.append(PipeKit.downspout(m, Vector3(dx, 0, z), out, Vector3.RIGHT, top_y))
	# soil stack: on a pier between rear windows (the first two, else the first clear one), venting
	# above the coping
	var count: int = int(rear_info.count)
	var piers: Array = []
	for k in range(1, count):
		piers.append(-(-hx + hx * 2.0 * k / count))   # u runs along -x
	piers.append(-side * (hx - 0.8))
	for sx: float in piers:
		if clear.call(sx) and absf(sx - dx) > 0.5:
			runs.append(PipeKit.soil_stack(m, Vector3(sx, 0, z), out, Vector3.RIGHT, top_y, par, 0.12, par + t.coping_h_m))
			break
	# gas service: a pipe out of the ground, up to a meter, into the wall
	var gx: float = side * (hx - 1.1)
	var go: float = 0.045
	m.pipe(Vector3(gx, -0.05, z - go), Vector3(gx, 0.55, z - go), 0.022, CELL.iron, false)
	m.box(Vector3(gx - 0.17, 0.55, z - 0.24), Vector3(gx + 0.17, 0.9, z - 0.02), CELL.conduit)
	m.tube([Vector3(gx, 0.9, z - go), Vector3(gx, 1.05, z - go), Vector3(gx, 1.05, z)], [0.022, 0.022, 0.022], CELL.iron)
	return runs


static func side(m: MassMesh, t: HouseMassTuning, rng: RandomNumberGenerator, sd: int, kind: String, hx: float,
		depth: float, par: float, top_y: float, brick: int, plan: Dictionary = {}) -> Array:
	if kind != "exposed":
		return []
	var x: float = sd * hx
	var out: float = sd   # outward along x
	# a corbel course under the coping, as the rear has
	var lo: float = minf(x, x + out * 0.05)
	var hi: float = maxf(x, x + out * 0.05)
	m.box(Vector3(lo, par - 0.25, -depth), Vector3(hi, par - 0.15, 0.0), brick, ["-x" if sd > 0 else "+x"], 0.95)
	# conduit: up from a meter box near the back, along under the corbel to the front third; the
	# side's plan (SideDetail) chose where, clear of its other features
	var o := Vector3(out, 0, 0)
	var c: Vector2 = plan.get("conduit", Vector2(depth - rng.randf_range(1.0, 2.5), rng.randf_range(2.0, depth * 0.5)))
	var cz: float = -c.x
	m.box(Vector3(minf(x, x + out * 0.12), 1.0, cz - 0.15), Vector3(maxf(x, x + out * 0.12), 1.4, cz + 0.15), CELL.conduit)
	PipeKit.conduit(m, Vector3(x, 0, cz), o, Vector3.BACK, 1.4, par - 0.4, -c.y - cz)
	# an old stove flue, bracketed to the wall, from the second floor up past the coping
	var fu: float = float(plan.get("flue_u", -1.0))
	if fu > 0.0:
		return [PipeKit.flue(m, Vector3(x, 0, -fu), o, Vector3.BACK, 3.4, par)]
	return []
