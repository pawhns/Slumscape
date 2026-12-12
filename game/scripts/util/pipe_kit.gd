class_name PipeKit
extends RefCounted
## The pipes on a rowhouse's back and exposed sides, built the way they are hung: tight to the brick
## (developer, 2026-12-11: closer to the wall, and better looking), held by straps nailed into the
## joints, with the joints that real runs have. A galvanised leader drops from a leader head through
## a gooseneck and kicks out onto a splash block; a cast-iron soil stack shows its hubs every 5 ft,
## a cleanout tee at the foot, an offset round the corbels and a lead collar and increaser where it
## vents above the coping; an old stove flue leaves the wall at a thimble and rises in crimped
## sections to a rain cap. Each climbable run is returned as a Dictionary for its climb volume:
## base (the axis at y = 0), out (away from the wall), r, y0 and y1 (the pipe's bottom and top).
##
## A wall frame is w (a point on the wall face at y = 0, under the pipe), out and al (along the
## wall). Both are axis-aligned, so straps and plates can be boxes.

const CELL: Dictionary = HouseMass.CELL
const GAP: float = 0.022 ## between a pipe's back and the brick: the thickness of a strap's standoff


static func downspout(m: MassMesh, w: Vector3, out: Vector3, al: Vector3, top_y: float) -> Dictionary:
	var r: float = 0.045
	var off: float = r + GAP
	var p := func(o: float, y: float) -> Vector3: return w + out * o + Vector3.UP * y
	# scupper through the parapet, and the leader head under it with a rolled lip
	_abox(m, p.call(0.0, top_y + 0.04) - al * 0.12, p.call(0.05, top_y + 0.16) + al * 0.12, CELL.flashing)
	_abox(m, p.call(0.02, top_y - 0.36) - al * 0.15, p.call(0.27, top_y - 0.02) + al * 0.15, CELL.flashing)
	_abox(m, p.call(0.02, top_y - 0.04) - al * 0.165, p.call(0.29, top_y) + al * 0.165, CELL.flashing, 0.85)
	# the head funnels down into the outlet, then the gooseneck brings the leader back to the wall
	m.tube([p.call(0.145, top_y - 0.36), p.call(0.145, top_y - 0.46)], [0.11, r], CELL.flashing)
	var path: Array = [p.call(0.145, top_y - 0.46), p.call(0.145, top_y - 0.58), p.call(off, top_y - 0.74),
		p.call(off, 0.42), p.call(off + 0.03, 0.3), p.call(off + 0.3, 0.1)]
	m.tube(path, [r, r, r, r, r, r], CELL.flashing)
	_seal(m, path[4], path[5], r, CELL.flashing)
	# lapped joints every 10 ft section, and straps between them
	var y: float = 0.42 + 3.0
	while y < top_y - 0.9:
		collar(m, p.call(off, y - 0.03), p.call(off, y + 0.03), r, r + 0.005, CELL.flashing, 0.9)
		y += 3.0
	y = 1.3
	while y < top_y - 0.9:
		strap(m, p.call(off, y), r, off, out, al, CELL.iron)
		y += 1.8
	# splash block under the shoe
	_abox(m, p.call(off + 0.12, 0.0) - al * 0.16, p.call(off + 0.7, 0.05) + al * 0.16, CELL.lintel)
	return {"base": p.call(off, 0.0), "out": out, "al": al, "r": r, "y0": 0.0, "y1": top_y - 0.02}


## corbel_out is how far the wall's corbelled cornice stands out (the stack jogs round it) and
## coping_y the coping's top, where the lead collar sits.
static func soil_stack(m: MassMesh, w: Vector3, out: Vector3, al: Vector3, top_y: float, par: float,
		corbel_out: float, coping_y: float) -> Dictionary:
	var r: float = 0.055
	var off: float = r + GAP + 0.008   # cast iron stands on riser clamps, a touch further than a leader
	var off2: float = corbel_out + r + 0.025
	var p := func(o: float, y: float) -> Vector3: return w + out * o + Vector3.UP * y
	var jog0: float = top_y - 0.95
	var jog1: float = top_y - 0.72
	var vent: float = par + 0.62
	m.tube([p.call(off, -0.05), p.call(off, jog0), p.call(off2, jog1), p.call(off2, vent)], [r, r, r, r], CELL.iron)
	# hubs: the bell of each 5 ft length, with a chamfer under it so it reads as cast
	var y: float = 0.75
	while y < vent - 0.3:
		if y < jog0 - 0.15 or y > jog1 + 0.1:
			var o: float = off if y < jog0 else off2
			m.tube([p.call(o, y - 0.035), p.call(o, y), p.call(o, y + 0.085)], [r, r * 1.3, r * 1.3], CELL.iron, false, 0.95)
			m.ring_cap(p.call(o, y + 0.085), Vector3.UP, r, r * 1.3, CELL.iron, 0.95)
		y += 1.52
	# a riser clamp at every floor
	y = 2.9
	while y < jog0 - 0.4:
		strap(m, p.call(off, y), r, off, out, al, CELL.iron, 0.05)
		y += 3.1
	# cleanout tee at the foot: a short branch along the wall closed by a square plug
	var tee: Vector3 = p.call(off, 0.45)
	m.tube([tee, tee + al * (r + 0.09)], [r * 0.85, r * 0.85], CELL.iron)
	var plug: Vector3 = tee + al * (r + 0.09)
	_abox(m, plug - Vector3.UP * 0.035 - out * 0.035, plug + al * 0.035 + Vector3.UP * 0.035 + out * 0.035, CELL.iron, 0.8)
	# where it passes the coping: a lead collar; above it an increaser, open to the sky
	m.tube([p.call(off2, coping_y - 0.02), p.call(off2, coping_y + 0.12)], [r + 0.025, r + 0.012], CELL.flashing, false)
	m.ring_cap(p.call(off2, coping_y + 0.12), Vector3.UP, r, r + 0.012, CELL.flashing)
	# the increaser is open to the sky: an inside wall and a rim, so looking in shows a dark bore
	m.tube([p.call(off2, vent - 0.08), p.call(off2, vent), p.call(off2, vent + 0.22)], [r, r * 1.35, r * 1.35], CELL.iron)
	m.tube([p.call(off2, vent + 0.1), p.call(off2, vent + 0.22)], [r * 1.2, r * 1.2], CELL.tar, false, 0.5, 8, true)
	m.ring_cap(p.call(off2, vent + 0.22), Vector3.UP, r * 1.2, r * 1.35, CELL.iron)
	disc(m, p.call(off2, vent + 0.1), r * 1.2, CELL.tar)
	return {"base": p.call(off, 0.0), "out": out, "al": al, "r": r, "y0": 0.0, "y1": vent}


## A stove flue from a thimble at y_from up past the parapet top (par) to a rain cap.
static func flue(m: MassMesh, w: Vector3, out: Vector3, al: Vector3, y_from: float, par: float) -> Dictionary:
	var r: float = 0.075
	var off: float = r + GAP + 0.03   # flues keep a hand's breadth more, for the heat
	var p := func(o: float, y: float) -> Vector3: return w + out * o + Vector3.UP * y
	var top: float = par + 1.0
	m.tube([p.call(0.0, y_from), p.call(off, y_from), p.call(off, top)], [r, r, r], CELL.sheet_metal)
	m.tube([p.call(0.0, y_from), p.call(0.04, y_from)], [r * 1.35, r * 1.35], CELL.iron, false, 0.9)   # thimble
	m.ring_cap(p.call(0.04, y_from), out, r, r * 1.35, CELL.iron, 0.9)
	m.ring_cap(p.call(off, top), Vector3.UP, 0.0, r, CELL.tar, 0.5)
	var y: float = y_from + 0.9
	while y < top - 0.1:
		collar(m, p.call(off, y - 0.02), p.call(off, y + 0.02), r, r + 0.006, CELL.sheet_metal, 0.85)   # crimp
		y += 0.9
	y = y_from + 1.0
	while y < par:
		strap(m, p.call(off, y), r, off, out, al, CELL.iron, 0.05)
		y += 2.0
	# rain cap: a cone hat on three legs
	m.tube([p.call(off, top + 0.1), p.call(off, top + 0.24)], [r * 2.1, 0.01], CELL.iron, true)
	m.ring_cap(p.call(off, top + 0.1), Vector3.DOWN, 0.0, r * 2.1, CELL.iron, 0.6)
	for k in 3:
		var a: float = TAU * k / 3.0
		var d: Vector3 = out * cos(a) + al * sin(a)
		m.pipe(p.call(off, top) + d * r * 0.95, p.call(off, top + 0.12) + d * r * 1.3, 0.008, CELL.iron, false)
	return {"base": p.call(off, 0.0), "out": out, "al": al, "r": r, "y0": y_from, "y1": top}


## Conduit: thin, tight to the wall on one-hole straps, an LB fitting where it turns along the wall.
static func conduit(m: MassMesh, w: Vector3, out: Vector3, al: Vector3, y0: float, y1: float, run_al: float) -> void:
	var r: float = 0.021
	var off: float = r + 0.008
	var p := func(o: float, y: float) -> Vector3: return w + out * o + Vector3.UP * y
	var corner: Vector3 = p.call(off, y1)
	m.tube([p.call(off, y0), corner, corner + al * run_al], [r, r, r], CELL.conduit, true)
	_abox(m, corner - Vector3.UP * 0.08 - al * 0.035 - out * 0.03, corner + Vector3.UP * 0.035 + al * 0.035 + out * 0.035, CELL.conduit, 0.9)
	var y: float = y0 + 0.5
	while y < y1 - 0.3:
		strap(m, p.call(off, y), r, off, out, al, CELL.conduit, 0.025)
		y += 1.2
	var s: float = 0.9
	while s < absf(run_al) - 0.3:
		_abox(m, corner + al * signf(run_al) * s - Vector3.UP * (r + 0.004) - out * off, corner + al * signf(run_al) * (s + 0.025) + Vector3.UP * (r + 0.004) + out * (r + 0.004), CELL.conduit)
		s += 1.2


## A strap round a pipe at c: a band round the front and two ears nailed flat to the brick either side.
## back is how far the axis stands off the wall.
static func strap(m: MassMesh, c: Vector3, r: float, back: float, out: Vector3, al: Vector3, cell: int, h: float = 0.035) -> void:
	collar(m, c - Vector3.UP * h * 0.5, c + Vector3.UP * h * 0.5, r, r + 0.005, cell, 0.9)
	for s: float in [-1.0, 1.0]:
		var side: Vector3 = c + al * s * (r + 0.004)
		var wall_pt: Vector3 = side - out * back
		_abox(m, wall_pt - Vector3.UP * h * 0.5, side + al * s * 0.004 + Vector3.UP * h * 0.5, cell, 0.85)
		var ear: Vector3 = wall_pt + al * s * 0.004   # the ear starts where the standoff ends: no shared faces
		_abox(m, ear - Vector3.UP * h * 0.5, ear + al * s * 0.031 + out * 0.004 + Vector3.UP * h * 0.5, cell, 0.85)


## A flat round disc facing up (inside an open pipe end, so it reads dark rather than hollow).
static func disc(m: MassMesh, c: Vector3, r: float, cell: int) -> void:
	m.ring_cap(c, Vector3.UP, 0.0, r, cell, 0.5)


## A band round a pipe from a to b (radius r) out to r1, closed top and bottom so it never shows
## a hollow slot round the pipe.
static func collar(m: MassMesh, a: Vector3, b: Vector3, r: float, r1: float, cell: int, shade: float = 1.0) -> void:
	var ax: Vector3 = (b - a).normalized()
	m.tube([a, b], [r1, r1], cell, false, shade)
	m.ring_cap(b, ax, r, r1, cell, shade)
	m.ring_cap(a, -ax, r, r1, cell, shade * 0.7)


## Seals an open pipe end at b (coming from a): a short dark bore just inside, so the inside of the
## pipe never shows through to the wall behind.
static func _seal(m: MassMesh, a: Vector3, b: Vector3, r: float, cell: int) -> void:
	var ax: Vector3 = (b - a).normalized()
	m.tube([b - ax * 0.06, b], [r * 0.9, r * 0.9], CELL.tar, false, 0.5, 8, true)
	m.ring_cap(b, ax, r * 0.9, r, cell)
	m.ring_cap(b - ax * 0.06, ax, 0.0, r * 0.9, CELL.tar, 0.4)


## A box between two corners in any order.
static func _abox(m: MassMesh, a: Vector3, b: Vector3, cell: int, shade: float = 1.0) -> void:
	m.box(Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z)), Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z)), cell, [], shade)


## Hangs a climb volume (VolumeArea of kind "pipe", the run in meta "run") on house for each run,
## and a collider round each run's pipe on body, so the player bumps into a pipe instead of
## walking through it. The volume reaches pipe_volume_m out from the wall and down below the pipe's
## foot so a player under a high pipe is inside it; PipeClimb decides whether they can reach.
static func add_climbs(house: Node3D, body: StaticBody3D, runs: Array, volume_m: Vector2 = Vector2(0.8, 2.4)) -> void:
	var k: int = 0
	for run: Dictionary in runs:
		var out: Vector3 = run.out
		var al: Vector3 = run.al
		var r: float = run.r
		var lo: float = float(run.y0) - volume_m.y
		var hi: float = float(run.y1) + 0.3
		var area := VolumeArea.new()
		area.kind = &"pipe"
		area.name = "pipe_climb_%d" % k
		area.set_meta("run", run)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = _abs(out) * volume_m.x + _abs(al) * volume_m.x + Vector3.UP * (hi - lo)
		cs.shape = box
		area.add_child(cs)
		area.position = (run.base as Vector3) + out * (volume_m.x * 0.5 - r) + Vector3.UP * (lo + hi) * 0.5
		house.add_child(area)
		var pc := CollisionShape3D.new()
		var ps := BoxShape3D.new()
		ps.size = _abs(out) * r * 2.0 + _abs(al) * r * 2.0 + Vector3.UP * (float(run.y1) - float(run.y0))
		pc.shape = ps
		pc.position = (run.base as Vector3) + Vector3.UP * (float(run.y0) + float(run.y1)) * 0.5
		body.add_child(pc)
		k += 1


static func _abs(v: Vector3) -> Vector3:
	return Vector3(absf(v.x), absf(v.y), absf(v.z))
